# uninstall.ps1 - remove o modulo ArchLinux (e opcionalmente o chroot) no rodin via PC (Windows)
# uso: uninstall.ps1 [-Serial SERIAL] [-Purge] [-Yes]
param(
  [string]$Serial = "",
  [switch]$Purge,
  [switch]$Yes
)
$ErrorActionPreference = "Stop"

function Die([string]$m) { Write-Host "uninstall: $m" -ForegroundColor Red; exit 1 }

if ($Purge -and -not $Yes) {
  $ans = Read-Host "apagar /data/arch (dados do chroot)? [s/N]"
  if ($ans -notmatch "^(s|sim|y|yes)$") { Write-Host "uninstall: cancelado"; exit 1 }
  $Yes = $true
}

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

$null = Run-Adb shell "su -c 'rm -f /data/adb/arch-enter /data/data/com.termux/files/home/.termux/shell'"
$null = Run-Adb shell "su -c 'rm -rf /data/adb/modules/ArchLinux'"
if ($Purge -and $Yes) {
  $null = Run-Adb shell "su -c 'rm -rf /data/arch'"
  Write-Host "uninstall: modulo + wrapper + /data/arch removidos"
} else {
  Write-Host "uninstall: modulo e wrapper removidos; /data/arch preservado"
}