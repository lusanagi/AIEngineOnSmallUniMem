#!/bin/bash
# script to force soft reboot with kexec
set -e
kexec -l /boot/efi/bzImage --initrd=/boot/efi/initrd.img --reuse-cmdline 2>/dev/null
exec kexec -e
