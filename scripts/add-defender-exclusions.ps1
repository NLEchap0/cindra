# Adds Windows Defender exclusions for the Chromium checkout and build output.
# Run elevated (the caller triggers UAC).
$ErrorActionPreference = 'Stop'
$log = 'E:\Repositories\cindra\defender-exclusions.log'
try {
  Add-MpPreference -ExclusionPath 'E:\Repositories\cindra\chromium', 'E:\Repositories\cindra\chromium\src\out'
  "OK $(Get-Date -Format s): exclusions added" | Out-File $log -Encoding utf8
} catch {
  "FAILED $(Get-Date -Format s): $($_.Exception.Message)" | Out-File $log -Encoding utf8
}
