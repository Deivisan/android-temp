#!/bin/bash
# Teste dos scripts de PC para Windows (ps1 + bat): parse com pwsh se existir + asserts de conteudo.
set -euo pipefail
cd "$(dirname "$0")/.."

for f in pc/install.ps1 pc/uninstall.ps1 pc/install.bat pc/uninstall.bat; do
  [ -f "$f" ] || { echo "FAIL: falta $f" >&2; exit 1; }
done

grep -Fq 'Run-Adb push $Local $LocalDevice' pc/install.ps1 || { echo 'FAIL: destino fixo'; exit 1; }
grep -Fq 'tar.gz' pc/install.ps1
grep -Fq 'tar.zst' pc/install.ps1
test "$(grep -Fc 'if ($WithTermux -and -not $NoTermux)' pc/install.ps1)" = 2 || { echo "FAIL: Termux sem opt-in"; exit 1; }
ins=$(cat pc/install.ps1)
uni=$(cat pc/uninstall.ps1)

echo "$ins" | grep -q 'Get-Command adb'
echo "$ins" | grep -q 'unauthorized'
echo "$ins" | grep -q 'uid=0'
echo "$ins" | grep -q 'install -r'
echo "$ins" | grep -q 'INSTALL_FAILED_UPDATE_INCOMPATIBLE'
echo "$ins" | grep -q 'outro canal'
echo "$ins" | grep -q -- '--module-from /data/local/tmp/ArchLinux'
echo "$ins" | grep -q -- '--source official'
echo "$ins" | grep -q 'arch-install'
echo "$ins" | grep -q 'rodin_arch'
echo "$ins" | grep -q 'ssh -p 2222'
! echo "$ins" | grep -Eq '(^|[^a-z])adb +uninstall'
! echo "$ins" | grep -Eqi 'uninstall.*com\.termux'
echo "$uni" | grep -qi -- '-purge'
echo "$uni" | grep -q 'data/arch'

for b in install uninstall; do
  bat=$(cat "pc/$b.bat")
  echo "$bat" | grep -q 'powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0'$b'.ps1" %\*'
done

if command -v pwsh >/dev/null 2>&1; then
  pwsh -NoProfile -Command '
    $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path "pc/install.ps1"), [ref]$null, [ref]$errs)
    if ($errs -and $errs.Count -gt 0) { $errs | ForEach-Object { Write-Error $_.Message }; exit 1 }
    $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path "pc/uninstall.ps1"), [ref]$null, [ref]$errs)
    if ($errs -and $errs.Count -gt 0) { $errs | ForEach-Object { Write-Error $_.Message }; exit 1 }
  ' || { echo "FAIL: parse PowerShell" >&2; exit 1; }
  echo "PASS: pc Windows (ps1 parse ok com pwsh + bat + asserts)"
else
  echo "PASS: pc Windows (asserts de conteudo; NOT_TESTED: pwsh ausente para parse/execucao)"
fi
