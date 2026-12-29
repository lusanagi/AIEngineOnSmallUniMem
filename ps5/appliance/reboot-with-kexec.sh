#!/bin/bash
# script to force soft reboot with kexec
set -e
K=$(ls -1t /boot/vmlinuz-* | head -1)
[ -n "$K" ] || K=/boot/vmlinuz
I="/boot/initrd.img-${K##*/vmlinuz-}"
kexec -l "$K" --initrd="$I" --reuse-cmdline 2>/dev/null
exec kexec -e
