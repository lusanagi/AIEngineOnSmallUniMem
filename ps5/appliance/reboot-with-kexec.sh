#!/bin/bash
# script to force soft reboot with kexec
set -eu
K=$(ls -1t /boot/vmlinuz-* 2>/dev/null | head -1)
if [ -z "$K" ]; then
    echo "reboot-with-kexec: no /boot/vmlinuz-* found" >&2
    exit 1
fi
I="/boot/initrd.img-${K##*/vmlinuz-}"
if [ ! -f "$K" ] || [ ! -f "$I" ]; then
    echo "reboot-with-kexec: missing $K or $I" >&2
    exit 1
fi
kexec -l "$K" --initrd="$I" --reuse-cmdline
exec kexec -e
