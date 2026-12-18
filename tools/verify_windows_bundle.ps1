# Verify that a `flutter build windows --release` output folder is self-contained.
#
# A Windows build is not just luyu.exe: it needs the Flutter engine, the AOT
# snapshot, bundled Flutter assets and the plugin DLLs. Since 0.8.0 the on-device
# speech recognizer also needs `sherpa-onnx-c-api.dll` and `onnxruntime.dll` from
# sherpa_onnx_windows. The DLLs must sit next to luyu.exe so Windows loads the
# bundled onnxruntime instead of an older copy from System32.
#
# Keep this file ASCII-only: Windows PowerShell 5.1 reads BOM-less scripts with
# the system code page, and non-ASCII text breaks parsing on non-UTF-8 systems.
param(
  [string]$ReleaseDir = "build\windows\x64\runner\Release"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $ReleaseDir -PathType Container)) {
  Write-Error "Windows release directory not found: $ReleaseDir (run flutter build windows --release first)"
  exit 1
}

$requiredFiles = @(
  "luyu.exe",
  "flutter_windows.dll",
  "audioplayers_windows_plugin.dll",
  "flutter_tts_plugin.dll",
  "record_windows_plugin.dll",
  "url_launcher_windows_plugin.dll",
  # On-device speech recognition (bundled libraries of sherpa_onnx_windows).
  "sherpa-onnx-c-api.dll",
  "onnxruntime.dll",
  "data\app.so",
  "data\icudtl.dat",
  "data\flutter_assets\AssetManifest.bin",
  "data\flutter_assets\assets\content\manifest.json",
  "data\flutter_assets\assets\content\features\guide_mfcc.json"
)

$missing = @()
foreach ($relative in $requiredFiles) {
  $full = Join-Path $ReleaseDir $relative
  if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
    $missing += $relative
  }
}
if ($missing.Count -gt 0) {
  Write-Error ("Windows bundle is missing required files: " + ($missing -join ", "))
  exit 1
}

# Reject empty or placeholder DLLs (onnxruntime is ~17MB, c-api is ~6MB in 2.0.4).
$minSizes = @{
  "sherpa-onnx-c-api.dll" = 1MB
  "onnxruntime.dll" = 5MB
}
foreach ($name in $minSizes.Keys) {
  $item = Get-Item -LiteralPath (Join-Path $ReleaseDir $name)
  if ($item.Length -lt $minSizes[$name]) {
    Write-Error "$name is too small: $($item.Length) bytes (expected at least $($minSizes[$name]) bytes)"
    exit 1
  }
  $version = $item.VersionInfo.FileVersion
  Write-Host "$name size=$($item.Length) FileVersion=$version"
}

# Demo audio and photos must ship inside flutter_assets, not only in the repo.
$audioDir = Join-Path $ReleaseDir "data\flutter_assets\assets\audio"
$mp3Count = @(Get-ChildItem -LiteralPath $audioDir -Filter *.mp3 -File -ErrorAction SilentlyContinue).Count
if ($mp3Count -lt 700) {
  Write-Error "Bundled demo audio is incomplete: $mp3Count mp3 files (expected at least 700)"
  exit 1
}
$imagesDir = Join-Path $ReleaseDir "data\flutter_assets\assets\images"
$imageCount = @(Get-ChildItem -LiteralPath $imagesDir -Recurse -File -Include *.jpg,*.png,*.webp -ErrorAction SilentlyContinue).Count
if ($imageCount -lt 20) {
  Write-Error "Bundled images are incomplete: $imageCount files (expected at least 20)"
  exit 1
}

Write-Host "Windows bundle OK: $ReleaseDir ($mp3Count demo audio files, $imageCount images, speech runtime present)"
