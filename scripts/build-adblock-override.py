#!/usr/bin/env python3
"""Build Cindra's bundled ad-block extension artifacts.

Generates rules.json from the self-authored seed list, packages a deterministic
MV3 CRX3 using the stable local signing key, and copies the CRX into the
Chromium checkout where default_extensions packages it for the installer.

Usage:
  python scripts/build-adblock-override.py [--check]
  python scripts/build-adblock-override.py --print-id

Requires OpenSSL (found on PATH or in Git for Windows) and Python 3.11+.
The key is a local extension-identity key, not a TLS/Authenticode credential:
it only keeps the bundled extension ID stable across Cindra builds.
"""
import argparse
import hashlib
import io
import json
import os
import re
import shutil
import struct
import subprocess
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OVERRIDE_DIR = ROOT / 'src' / 'overrides' / 'adblock'
CHECKOUT_CRX = (ROOT / 'chromium' / 'src' / 'chrome' / 'browser' / 'extensions'
                / 'default_extensions' / 'cindra_adblock.crx')
EXTENSION_CONSTANTS = (ROOT / 'chromium' / 'src' / 'chrome' / 'common'
                       / 'extensions' / 'extension_constants.h')
KEY_PATH = OVERRIDE_DIR / 'cindra_adblock.key.pem'
MANIFEST_PATH = OVERRIDE_DIR / 'manifest.json'
DOMAINS_PATH = OVERRIDE_DIR / 'domains.txt'
RULES_PATH = OVERRIDE_DIR / 'rules.json'
CRX_PATH = OVERRIDE_DIR / 'cindra_adblock.crx'
ICONS = ['16.png', '32.png', '48.png', '128.png']

RESOURCE_TYPES = [
    'main_frame', 'sub_frame', 'stylesheet', 'script', 'image', 'font',
    'object', 'xmlhttprequest', 'ping', 'csp_report', 'media', 'websocket',
    'webtransport', 'webbundle', 'other',
]
MAX_RULES = 30000

# Protobuf field helpers for CRX3.
def pb_varint(value: int) -> bytes:
    out = bytearray()
    while True:
        b = value & 0x7F
        value >>= 7
        if value:
            out.append(b | 0x80)
        else:
            out.append(b)
            return bytes(out)


def pb_bytes(field: int, data: bytes) -> bytes:
    return pb_varint((field << 3) | 2) + pb_varint(len(data)) + data


def find_openssl() -> str:
    exe = shutil.which('openssl')
    if exe:
        return exe
    candidates = [
        Path(r'C:\Program Files\Git\usr\bin\openssl.exe'),
        Path(r'C:\Program Files\Git\mingw64\bin\openssl.exe'),
    ]
    for candidate in candidates:
        if candidate.exists():
            return str(candidate)
    raise SystemExit('openssl was not found; install Git for Windows or add OpenSSL to PATH.')


def load_domains() -> list[str]:
    domains = []
    seen = set()
    for raw in DOMAINS_PATH.read_text(encoding='utf-8').splitlines():
        line = raw.strip()
        if not line or line.startswith('#'):
            continue
        domain = line.lower().rstrip('.')
        if not domain or any(c in domain for c in ' /\\:*?\"<>|'):
            raise SystemExit(f'Invalid domain in domains.txt: {line!r}')
        if domain in seen:
            continue
        seen.add(domain)
        domains.append(domain)
    if not domains:
        raise SystemExit('domains.txt has no domains.')
    return domains


def build_rules() -> list[dict]:
    domains = load_domains()
    if len(domains) > MAX_RULES:
        raise SystemExit(f'Too many domains ({len(domains)} > {MAX_RULES}).')
    rules = []
    for index, domain in enumerate(domains, start=1):
        rules.append({
            'id': index,
            'priority': 1,
            'action': {'type': 'block'},
            'condition': {
                'urlFilter': f'||{domain}^',
                'resourceTypes': RESOURCE_TYPES,
            },
        })
    return rules


def write_rules(rules: list[dict]) -> None:
    text = json.dumps(rules, indent=2) + '\n'
    if RULES_PATH.exists() and RULES_PATH.read_text(encoding='utf-8') == text:
        return
    RULES_PATH.write_text(text, encoding='utf-8', newline='\n')


def validate_inputs() -> None:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding='utf-8'))
    if manifest.get('manifest_version') != 3:
        raise SystemExit('manifest.json must be Manifest V3.')
    if manifest.get('permissions') != ['declarativeNetRequest']:
        raise SystemExit('manifest.json must request only declarativeNetRequest.')
    resources = manifest.get('declarative_net_request', {}).get('rule_resources', [])
    if len(resources) != 1 or resources[0].get('path') != 'rules.json':
        raise SystemExit('manifest.json must reference rules.json as its only ruleset.')
    for icon in ICONS:
        if not (OVERRIDE_DIR / 'icons' / icon).is_file():
            raise SystemExit(f'Missing icon: icons/{icon}')
    rules = json.loads(RULES_PATH.read_text(encoding='utf-8'))
    if not isinstance(rules, list) or not rules:
        raise SystemExit('rules.json must be a non-empty array.')
    if len(rules) > MAX_RULES:
        raise SystemExit('rules.json exceeds the static rules budget.')
    ids = set()
    allowed = set(RESOURCE_TYPES)
    for rule in rules:
        rule_id = rule.get('id')
        if not isinstance(rule_id, int) or rule_id <= 0 or rule_id in ids:
            raise SystemExit(f'Invalid or duplicate rule id: {rule_id!r}')
        ids.add(rule_id)
        condition = rule.get('condition', {})
        types = set(condition.get('resourceTypes', []))
        if not types or not types <= allowed:
            raise SystemExit(f'Rule {rule_id} has unsupported resourceTypes.')
        if not condition.get('urlFilter', '').startswith('||'):
            raise SystemExit(f'Rule {rule_id} must use a domain-anchored urlFilter.')
        if rule.get('action', {}).get('type') != 'block':
            raise SystemExit(f'Rule {rule_id} must be a block rule.')


def read_lf(path: Path) -> bytes:
    return path.read_bytes().replace(b'\r\n', b'\n')


def build_zip() -> bytes:
    manifest = read_lf(MANIFEST_PATH)
    rules = read_lf(RULES_PATH)
    buffer = io.BytesIO()
    entries = [('manifest.json', manifest), ('rules.json', rules)]
    for icon in ICONS:
        entries.append((f'icons/{icon}', (OVERRIDE_DIR / 'icons' / icon).read_bytes()))
    with zipfile.ZipFile(buffer, 'w', compression=zipfile.ZIP_DEFLATED) as archive:
        for name, data in entries:
            info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            archive.writestr(info, data, compresslevel=9)
    return buffer.getvalue()


def openssl(args: list[str], data: bytes | None = None) -> bytes:
    result = subprocess.run([find_openssl(), *args], input=data,
                            stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if result.returncode != 0:
        raise SystemExit('openssl failed: ' + result.stderr.decode('utf-8', 'replace'))
    return result.stdout


def public_key_der() -> bytes:
    return openssl(['pkey', '-in', str(KEY_PATH), '-pubout', '-outform', 'DER'])


def extension_id(public_key: bytes) -> str:
    digest = hashlib.sha256(public_key).digest()[:16]
    hex_str = digest.hex()
    return ''.join(chr(ord('a') + int(ch, 16)) for ch in hex_str)


def iter_protobuf_fields(data: bytes):
    pos = 0
    while pos < len(data):
        key, pos = read_varint(data, pos)
        field, wire = key >> 3, key & 7
        if wire == 0:
            value, pos = read_varint(data, pos)
            yield field, value
        elif wire == 2:
            length, pos = read_varint(data, pos)
            yield field, data[pos:pos + length]
            pos += length
        else:
            raise SystemExit(f'Unsupported protobuf wire type {wire} in CRX header.')


def read_varint(data: bytes, pos: int):
    result = 0
    shift = 0
    while True:
        if pos >= len(data):
            raise SystemExit('Truncated varint in CRX header.')
        byte = data[pos]
        pos += 1
        result |= (byte & 0x7F) << shift
        if not (byte & 0x80):
            return result, pos
        shift += 7


def parse_crx(crx: bytes):
    if len(crx) < 12 or crx[:4] != b'Cr24':
        raise SystemExit('Not a CRX file.')
    version, header_size = struct.unpack('<II', crx[4:12])
    if version != 3 or 12 + header_size > len(crx):
        raise SystemExit('Unsupported or truncated CRX3 file.')
    header = crx[12:12 + header_size]
    archive = crx[12 + header_size:]
    public_key = None
    for field, value in iter_protobuf_fields(header):
        if field == 2:
            for proof_field, proof_value in iter_protobuf_fields(value):
                if proof_field == 1:
                    public_key = proof_value
    if not public_key:
        raise SystemExit('CRX header has no RSA public key.')
    return public_key, archive


def validate_crx_file(crx: bytes, expected_id: str, expected_version: str) -> None:
    public_key, archive = parse_crx(crx)
    crx_id = extension_id(public_key)
    if crx_id != expected_id:
        raise SystemExit(f'CRX extension id mismatch: {crx_id} != {expected_id}')
    with zipfile.ZipFile(io.BytesIO(archive)) as zf:
        names = set(zf.namelist())
        expected = {'manifest.json', 'rules.json'} | {f'icons/{icon}' for icon in ICONS}
        if names != expected:
            raise SystemExit(f'CRX archive entries mismatch: {sorted(names)}')
        manifest = json.loads(zf.read('manifest.json').decode('utf-8'))
        if manifest.get('version') != expected_version:
            raise SystemExit('CRX manifest version does not match expected version.')
        if zf.read('rules.json').replace(b'\r\n', b'\n') != read_lf(RULES_PATH):
            raise SystemExit('CRX rules.json is stale; rebuild with build-adblock-override.py.')
        if zf.read('manifest.json').replace(b'\r\n', b'\n') != read_lf(MANIFEST_PATH):
            raise SystemExit('CRX manifest.json is stale; rebuild with build-adblock-override.py.')
        for icon in ICONS:
            if zf.read(f'icons/{icon}') != (OVERRIDE_DIR / 'icons' / icon).read_bytes():
                raise SystemExit(f'CRX icon {icon} is stale; rebuild with build-adblock-override.py.')


def check_constants(expected_id: str, expected_version: str) -> None:
    if not EXTENSION_CONSTANTS.exists():
        return
    text = EXTENSION_CONSTANTS.read_text(encoding='utf-8')
    id_match = re.search(r'kCindraAdblockExtensionId\[\]\s*=\s*"([a-p]{32})"', text)
    ver_match = re.search(r'kCindraAdblockVersion\[\]\s*=\s*"([^"]+)"', text)
    if not id_match or id_match.group(1) != expected_id:
        raise SystemExit('extension_constants.h kCindraAdblockExtensionId is out of sync with the CRX key.')
    if not ver_match or ver_match.group(1) != expected_version:
        raise SystemExit('extension_constants.h kCindraAdblockVersion is out of sync with manifest.json.')


def build_crx() -> bytes:
    if not KEY_PATH.exists():
        raise SystemExit(f'Missing CRX key: {KEY_PATH}')
    archive = build_zip()
    public_key = public_key_der()
    crx_id = hashlib.sha256(public_key).digest()[:16]
    signed_header = pb_bytes(1, crx_id)
    signed_size = struct.pack('<I', len(signed_header))
    signed_data = b'CRX3 SignedData\x00' + signed_size + signed_header + archive
    signature = openssl(['dgst', '-sha256', '-sign', str(KEY_PATH)], signed_data)
    proof = pb_bytes(1, public_key) + pb_bytes(2, signature)
    header = pb_bytes(2, proof) + pb_bytes(10000, signed_header)
    return b'Cr24' + struct.pack('<II', 3, len(header)) + header + archive


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument('--check', action='store_true',
                        help='verify expected files are up to date without writing')
    parser.add_argument('--print-id', action='store_true')
    args = parser.parse_args()

    write_rules(build_rules())
    validate_inputs()
    if args.print_id:
        public_key = public_key_der()
        print('extension_id=' + extension_id(public_key))
        manifest = json.loads(MANIFEST_PATH.read_text(encoding='utf-8'))
        print('version=' + manifest['version'])
        print('rule_count=' + str(len(json.loads(RULES_PATH.read_text(encoding='utf-8')))))
        return 0

    manifest = json.loads(MANIFEST_PATH.read_text(encoding='utf-8'))
    if args.check:
        if not CRX_PATH.exists() or not CHECKOUT_CRX.exists():
            print('STALE: CRX file missing')
            return 1
        override_bytes = CRX_PATH.read_bytes()
        checkout_bytes = CHECKOUT_CRX.read_bytes()
        if override_bytes != checkout_bytes:
            print('STALE: overrides CRX differs from checkout CRX')
            return 1
        crx_public_key, _ = parse_crx(checkout_bytes)
        crx_id = extension_id(crx_public_key)
        validate_crx_file(checkout_bytes, crx_id, manifest['version'])
        check_constants(crx_id, manifest['version'])
        if KEY_PATH.exists():
            if extension_id(public_key_der()) != crx_id:
                print('STALE: CRX public key differs from the local signing key')
                return 1
            crx = build_crx()
            if override_bytes != crx:
                print('STALE: CRX bytes differ from deterministic rebuild')
                return 1
        print('adblock CRX up to date: id=' + crx_id +
              f' rules={len(json.loads(RULES_PATH.read_text(encoding="utf-8")))}')
        return 0
    crx = build_crx()

    CRX_PATH.write_bytes(crx)
    CHECKOUT_CRX.parent.mkdir(parents=True, exist_ok=True)
    CHECKOUT_CRX.write_bytes(crx)
    print('wrote', CRX_PATH)
    print('wrote', CHECKOUT_CRX)
    print('extension_id=' + extension_id(public_key_der()))
    print('rule_count=' + str(len(json.loads(RULES_PATH.read_text(encoding='utf-8')))))
    return 0


if __name__ == '__main__':
    sys.exit(main())
