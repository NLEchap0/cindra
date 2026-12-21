param([string]$Version = '1')

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$optDir = Join-Path $root 'docs\ui-exploration\options'
$contentDir = Join-Path $root '.superpowers\brainstorm\897-1797449941\content'
$out = Join-Path $contentDir "galleria-20-v$Version.html"

$names = [ordered]@{
  '01-aurora'     = 'Aurora'
  '02-notte'      = 'Notte'
  '03-carta'      = 'Carta'
  '04-terminale'  = 'Terminale'
  '05-vetro'      = 'Vetro'
  '06-bauhaus'    = 'Bauhaus'
  '07-svizzera'   = 'Svizzera'
  '08-zen'        = 'Zen'
  '09-neon-tokyo' = 'Neon Tokyo'
  '10-erbario'    = 'Erbario'
  '11-industriale'= 'Industriale'
  '12-riva'       = 'Riva'
  '13-cobalto'    = 'Cobalto'
  '14-sabbia'     = 'Sabbia'
  '15-olografico' = 'Olografico'
  '16-quotidiano' = 'Quotidiano'
  '17-kiwi'       = 'Kiwi'
  '18-lava'       = 'Lava'
  '19-azzurro'    = 'Azzurro'
  '20-mono'       = 'Mono'
}

$head = @'
<style>
.gx { font-family: 'Segoe UI', system-ui, -apple-system, sans-serif; color: #1d1d1f; }
.gx * { box-sizing: border-box; }
.gx-hero { max-width: 880px; margin: 0 auto 30px; padding: 0 4px 22px; border-bottom: 1px solid #e5e5e7; }
.gx-hero h1 { font-size: 30px; font-weight: 700; letter-spacing: -0.02em; margin: 0 0 8px; }
.gx-hero p { margin: 0 0 18px; color: #6e6e73; font-size: 14.5px; line-height: 1.5; max-width: 640px; }
.gx-index { display: flex; flex-wrap: wrap; gap: 6px; }
.gx-chip { display: inline-flex; align-items: center; gap: 6px; padding: 5px 11px; border: 1px solid #d1d1d6; border-radius: 999px; font-size: 12.5px; color: #1d1d1f; text-decoration: none; background: #fff; }
.gx-chip:hover { border-color: #0071e3; color: #0071e3; }
.gx-chip b { font-family: ui-monospace, Consolas, monospace; font-weight: 500; color: #86868b; font-size: 11px; }
.gx-pick { max-width: 880px; margin: 0 auto 40px; border: 2px solid #e5e5e7; border-radius: 14px; overflow: hidden; cursor: pointer; transition: border-color .15s ease, box-shadow .15s ease; background: #fff; }
.gx-pick:hover { border-color: #b9b9c0; }
.gx-pick.sel { border-color: #0071e3; box-shadow: 0 0 0 4px rgba(0,113,227,.12); }
.gx-head { display: flex; align-items: center; gap: 10px; padding: 10px 16px; background: #fafafa; border-bottom: 1px solid #e5e5e7; font-size: 13.5px; }
.gx-num { font-family: ui-monospace, Consolas, monospace; font-size: 11.5px; color: #86868b; }
.gx-name { font-weight: 600; }
.gx-mark { margin-left: auto; font-size: 12px; color: #86868b; }
.gx-mark::before { content: '○  clicca per selezionare'; }
.gx-pick.sel .gx-mark { color: #0071e3; }
.gx-pick.sel .gx-mark::before { content: '●  selezionata'; }
.gx-foot { max-width: 880px; margin: 10px auto 60px; color: #86868b; font-size: 13px; text-align: center; }
</style>

<div class="gx">
  <div class="gx-hero">
    <h1>Cindra - 20 direzioni visive</h1>
    <p>Clicca le opzioni che ti piacciono (anche pi&ugrave; di una): restano selezionate. Poi scrivimi in chat cosa ti colpisce di ciascuna, cosa non ti convince, o se vuoi mescolarne due. Se nessuna ti convince, dimmelo: riparto da un'altra idea.</p>
    <div class="gx-index">
'@

$index = ''
foreach ($k in $names.Keys) {
  $num = $k.Substring(0, 2)
  $index += "      <a class='gx-chip' href='#pk-$num'><b>$num</b>$($names[$k])</a>`n"
}

$mid = @'
    </div>
  </div>
'@

$body = ''
$files = Get-ChildItem $optDir -Filter '*.html' | Sort-Object Name
foreach ($f in $files) {
  $slug = $f.BaseName
  $num = $slug.Substring(0, 2)
  $name = $names[$slug]
  if (-not $name) { $name = $slug }
  $frag = [System.IO.File]::ReadAllText($f.FullName)
  $body += @"
<div class="gx-pick" data-choice="$slug" id="pk-$num">
  <div class="gx-head"><span class="gx-num">$num</span><span class="gx-name">$name</span><span class="gx-mark"></span></div>
  $frag
</div>

"@
}

$tail = @'
  <div class="gx-foot">Cindra &middot; esplorazione UI &middot; 20 direzioni</div>
</div>

<script>
document.querySelectorAll('.gx-pick').forEach(function (el) {
  el.addEventListener('click', function () { el.classList.toggle('sel'); });
});
</script>
'@

$html = $head + $index + $mid + "`n" + $body + $tail
[System.IO.File]::WriteAllText($out, $html, [System.Text.UTF8Encoding]::new($false))
Write-Output "Galleria scritta in: $out"
Write-Output ("Opzioni incluse: " + $files.Count)
