# Verify that a `flutter build windows --release` output folder is self-contained.
#
# A Windows build is not just lvyu.exe: it needs the Flutter engine, the AOT
# snapshot, bundled Flutter assets and the plugin DLLs. Since 0.8.0 the on-device
# speech recognizer also needs `sherpa-onnx-c-api.dll` and `onnxruntime.dll` from
# sherpa_onnx_windows. The DLLs must sit next to lvyu.exe so Windows loads the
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
  "lvyu.exe",
  "flutter_windows.dll",
  "audioplayers_windows_plugin.dll",
  "flutter_tts_plugin.dll",
  "record_windows_plugin.dll",
  "url_launcher_windows_plugin.dll",
  # On-device speech recognition (bundled libraries of sherpa_onnx_windows).
  "sherpa-onnx-c-api.dll",
  "onnxruntime.dll",
  # On-device AI companion (llama.cpp b13465 CPU runtime, all next to lvyu.exe).
  "llama.dll",
  "ggml.dll",
  "ggml-base.dll",
  "libomp.dll",
  "data\app.so",
  "data\icudtl.dat",
  "data\flutter_assets\AssetManifest.bin",
  "data\flutter_assets\assets\content\manifest.json",
  "data\flutter_assets\assets\fonts\NotoSansSC-Regular.ttf"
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
  # b13465 win-cpu-x64: llama.dll ~4.5MB, ggml.dll ~78KB, ggml-base ~0.85MB,
  # libomp ~0.82MB. Lower bounds only reject empty/placeholder files.
  "llama.dll" = 2MB
  "ggml.dll" = 32KB
  "ggml-base.dll" = 512KB
  "libomp.dll" = 256KB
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

# llama.cpp dispatches to a matching CPU backend DLL; without at least one
# ggml-cpu-*.dll the app would bundle a core that cannot run inference.
$cpuBackends = @(Get-ChildItem -LiteralPath $ReleaseDir -Filter "ggml-cpu-*.dll" -File -ErrorAction SilentlyContinue)
if ($cpuBackends.Count -lt 1) {
  Write-Error "AI runtime is incomplete: no ggml-cpu-*.dll next to lvyu.exe"
  exit 1
}
foreach ($cpu in $cpuBackends) {
  if ($cpu.Length -lt 256KB) {
    Write-Error "$($cpu.Name) is too small: $($cpu.Length) bytes (expected at least 262144 bytes)"
    exit 1
  }
}
Write-Host "AI runtime present: llama.dll + ggml/ggml-base/libomp + $($cpuBackends.Count) ggml-cpu backend(s)"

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

Write-Host "Windows bundle OK: $ReleaseDir ($mp3Count demo audio files, $imageCount images, speech + AI runtime present)"
