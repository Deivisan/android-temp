# install.ps1 - instalador do Arch Linux ARM (chroot) no rodin via PC (Windows + adb + su)
# uso: install.ps1 [-Serial SERIAL] [-Official] [-Local TARBALL] [-WithTermux] [-NoTermux] [-NoModule]
param(
  [string]$Serial = "",
  [switch]$Official,
  [string]$Local = "",
  [switch]$WithTermux,
  [switch]$NoTermux,
  [switch]$NoModule
)
$ErrorActionPreference = "Stop"

$Dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = $Dir
if (-not (Test-Path (Join-Path $Dir "module\ArchLinux"))) { $Root = Split-Path -Parent $Dir }
$Module = Join-Path $Root "module\ArchLinux"
$Apps = Join-Path $Root "apps"
$Key = Join-Path $env:USERPROFILE ".ssh\rodin_arch"

function Die([string]$m) { Write-Host "install: $m" -ForegroundColor Red; exit 1 }

if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
  Die "adb nao encontrado no PATH (instale Android platform-tools e adicione ao PATH)"
}

$script:UseSerial = $Serial
function Run-Adb {
  $all = @()
  if ($script:UseSerial) { $all += @("-s", $script:UseSerial) }
  $all += $args
  $out = & adb @all 2>&1
  $txt = ($out | ForEach-Object { "$_" }) -join "`n"
  return @{ Code = $LASTEXITCODE; Text = $txt }
}

# --- detecta aparelho ---
$dev = Run-Adb devices
$lines = @(($dev.Text -split "`n") | Where-Object { $_.Trim() -ne "" -and $_ -notmatch "^List of devices" -and $_ -notmatch "^\*" })
if ($Serial) {
  $st = ""
  foreach ($l in $lines) {
    $p = $l.Trim() -split "\s+"
    if ($p[0] -eq $Serial) { $st = $p[1] }
  }
  if ($st -ne "device") { Die "aparelho $Serial nao esta pronto (estado: $(if ($st) { $st } else { 'ausente' })). Aceite 'Permitir depuracao USB' ou reconecte o cabo." }
} else {
  if ($lines.Count -eq 0) { Die "nenhum aparelho no adb (conecte o cabo e ative a depuracao USB)" }
  if ($lines.Count -gt 1) { Die "mais de um aparelho conectado; use -Serial SERIAL" }
  $p = $lines[0].Trim() -split "\s+"
  $Serial = $p[0]
  if ($p[1] -ne "device") { Die "aparelho $Serial em estado '$($p[1])' (unauthorized: aceite o popup 'Permitir depuracao USB'; offline: reconecte o cabo)" }
  $script:UseSerial = $Serial
}

# --- root ---
$rid = Run-Adb shell "su -c id"
if ($rid.Text -notmatch "uid=0") { Die "sem root via su no aparelho (KernelSU Next ativo? autorize o popup do su)" }
Write-Host "install: aparelho $Serial com root ok"

# --- Termux (app, API, Styling): instala ou tenta atualizar; nunca desinstala ---
function Install-Apk([string]$pkg, [string]$file) {
  if (-not (Test-Path $file)) { Write-Host "install: APK ausente: $file (pulando $pkg)" -ForegroundColor Yellow; return }
  $r = Run-Adb install -r $file
  if ($r.Code -eq 0) {
    Write-Host "install: $pkg instalado/atualizado"
  } elseif ($r.Text -match "INSTALL_FAILED_UPDATE_INCOMPATIBLE") {
    Write-Host "install: $pkg ja instalado de outro canal (assinatura diferente) - mantido, sem desinstalar" -ForegroundColor Yellow
  } else {
    Write-Host "install: aviso: falha ao instalar $pkg : $($r.Text)" -ForegroundColor Yellow
  }
}
if ($WithTermux -and -not $NoTermux) {
  $null = Run-Adb shell "pm list packages"
  Install-Apk "com.termux" (Join-Path $Apps "termux-0.119.0-beta.3-arm64.apk")
  Install-Apk "com.termux.api" (Join-Path $Apps "termux-api-0.54.1.apk")
  Install-Apk "com.termux.styling" (Join-Path $Apps "termux-styling-0.32.1.apk")
}

# --- modulo ---
$PushedModule = $false
if (-not $NoModule) {
  if (-not (Test-Path $Module)) { Die "modulo nao encontrado em $Module" }
  $r = Run-Adb push $Module "/data/local/tmp/"
  if ($r.Code -ne 0) { Die "push do modulo falhou: $($r.Text)" }
  $PushedModule = $true
}

$LocalDevice = ""
if ($Local) {
  if (-not (Test-Path $Local)) { Die "tarball local nao existe: $Local" }
  $ext = "tar"
  if ($Local -match '\.(gz|tgz)$') { $ext = "tar.gz" }
  elseif ($Local -match '\.(zst|zstd)$') { $ext = "tar.zst" }
  $LocalDevice = "/data/local/tmp/rootfs-local.$ext"
  $r = Run-Adb push $Local $LocalDevice
  if ($r.Code -ne 0) { Die "push do tarball falhou: $($r.Text)" }
}

# --- chave SSH (ed25519, sem passphrase) ---
$sshDir = Split-Path -Parent $Key
if (-not (Test-Path $sshDir)) { New-Item -ItemType Directory -Path $sshDir -Force | Out-Null }
if (-not (Test-Path $Key)) {
  & ssh-keygen -q -t ed25519 -N '""' -f $Key -C "rodin-arch"
  if ($LASTEXITCODE -ne 0) { Die "ssh-keygen falhou (OpenSSH Client instalado?)" }
  Write-Host "install: chave SSH criada em $Key"
}
$r = Run-Adb push ($Key + ".pub") "/data/local/tmp/rodin_arch.pub"
if ($r.Code -ne 0) { Die "push da chave falhou: $($r.Text)" }

# --- motor no aparelho ---
if ($PushedModule) {
  $AINST = "/data/local/tmp/ArchLinux/bin/arch-install"
  $ArgsList = "install --module-from /data/local/tmp/ArchLinux"
} else {
  $AINST = "/data/adb/modules/ArchLinux/bin/arch-install"
  $ArgsList = "install"
}
$ArgsList += " --pubkey /data/local/tmp/rodin_arch.pub"
if ($Official) { $ArgsList += " --source official" }
elseif ($LocalDevice) { $ArgsList += " --source local $LocalDevice" }

Write-Host "install: rodando o motor no aparelho ($ArgsList)"
$r = Run-Adb shell "su -c 'sh $AINST $ArgsList'"
if ($r.Text) { Write-Host $r.Text }
if ($r.Code -ne 0) { Die "arch-install falhou (veja a saida acima)" }

if ($WithTermux -and -not $NoTermux) {
  $r = Run-Adb shell "su -c 'sh $AINST termux'"
  if ($r.Text) { Write-Host $r.Text }
  if ($r.Code -ne 0) { Die "wrapper do Termux nao aplicado" }
}

# --- IP + comando ssh ---
$ip = ""
$ipr = Run-Adb shell "ip -4 route get 1.1.1.1"
if ($ipr.Text -match "src\s+(\d+\.\d+\.\d+\.\d+)") { $ip = $Matches[1] }
Write-Host ""
Write-Host "Pronto."
if ($ip) {
  Write-Host "SSH: ssh -p 2222 -i `"$Key`" root@$ip"
} else {
  Write-Host "SSH: ssh -p 2222 -i `"$Key`" root@<ip-do-aparelho>"
}