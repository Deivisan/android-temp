---
name: Rodin · Dispositivo
description: Estado e diagnóstico do aparelho Android e do chroot Arch (status, bateria, RAM, disco, rede, kernel, pacotes, logs). Use quando o usuário perguntar como está o aparelho, a bateria, a memória, a rede, ou antes de diagnosticar lentidão/queda.
---

# Rodin · Dispositivo

## Comandos
- `status` — modelo, Android/SDK/build, kernel/SoC, bateria, memória/swap, uptime, rede, Arch/edição/pacotes, disco, sessões tmux e sshd.
- `fetch` / `rodin-fetch` — logo do Arch (pirâmide) + resumo (fastfetch).
- `df -h / /mnt/sdcard`, `cat /sys/class/power_supply/battery/{capacity,status,temp}`, `ip -4 -o addr show scope global`.
- `servicos` (`rodin-boot status`) — boot, montagens, sessões, sshd.
- Logs do módulo (lado Android): `/data/adb/modules/ArchLinux/log/boot.log` e `install.log` via console/WebUI (`archctl logs`).

## Cuidado
- Não leia nem mostre SSID, IPs de terceiros, tokens ou chaves.
- Não toque em `/system`, `/vendor`, partições, bootloader, fastboot.
- Teste que altera energia/rede/boot só com ok do usuário.
