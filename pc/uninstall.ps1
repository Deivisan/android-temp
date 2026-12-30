# uninstall.ps1 - remove o modulo ArchLinux no rodin via PC (Windows)
# uso: uninstall.ps1 [-Serial SERIAL] [-Purge] [-Yes]
param(
  [string]$Serial = "",
  [switch]$Purge,
  [switch]$Yes
)
$ErrorActionPreference = "Stop"

function Die([string]$m) { Write-Host "uninstall: $m" -ForegroundColor Red; exit 1 }

if ($Purge) { Die "purge bloqueado para proteger /data/arch" }

if (-not (Get-Command adb -ErrorAction SilentlyContinue)) { Die "adb nao encontrado no PATH" }

$script:UseSerial = $Serial
function Run-Adb {
  $all = @()
  if ($script:UseSerial) { $all += @("-s", $script:UseSerial) }
  $all += $args
  $out = & adb @all 2>&1
  $txt = ($out | ForEach-Object { "$_" }) -join "`n"
  return @{ Code = $LASTEXITCODE; Text = $txt }
}

$dev = Run-Adb devices
$lines = @(($dev.Text -split "`n") | Where-Object { $_.Trim() -ne "" -and $_ -notmatch "^List of devices" -and $_ -notmatch "^\*" })
if (-not $Serial) {
  if ($lines.Count -ne 1) { Die "conecte exatamente um aparelho (ou use -Serial)" }
  $p = $lines[0].Trim() -split "\s+"
  $Serial = $p[0]
  $script:UseSerial = $Serial
  if ($p[1] -ne "device") { Die "aparelho $Serial em estado '$($p[1])'" }
}

$r = Run-Adb shell "su -c 'sh /data/adb/modules/ArchLinux/bin/arch-install uninstall'"
if ($r.Code -ne 0) { Die "motor ausente ou desinstalacao falhou: $($r.Text)" }
Write-Host $r.Text
