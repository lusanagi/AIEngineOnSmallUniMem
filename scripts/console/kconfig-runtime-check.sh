#!/bin/bash
# Runtime capability probe for the PS5 kernel — for images that ship neither
# /boot/config-$(uname -r) nor /proc/config.gz (prebuilt PS5-CachyOS images).
# Checks what the kernel actually does, which is what the engine needs.
rc=0
ok()   { printf '  ok    %s\n' "$1"; }
fail() { printf '  FAIL  %s\n' "$1"; rc=1; }
note() { printf '  note  %s\n' "$1"; }
echo "kernel: $(uname -r) (runtime probe, no config file needed)"

[ -d /sys/kernel/mm/hugepages/hugepages-2048kB ] \
  && ok "HUGETLBFS (2 MiB hugepages present)" \
  || fail "HUGETLBFS: /sys/kernel/mm/hugepages/hugepages-2048kB missing"

[ -e /proc/sys/vm/compact_memory ] \
  && ok "COMPACTION (/proc/sys/vm/compact_memory)" \
  || fail "COMPACTION: /proc/sys/vm/compact_memory missing"

if [ -e /dev/udmabuf ] || [ -d /sys/module/udmabuf ] || modinfo udmabuf >/dev/null 2>&1; then
  ok "UDMABUF (built-in or module present)"
else
  fail "UDMABUF: no /dev/udmabuf, no /sys/module/udmabuf, no module file"
fi

if command -v python3 >/dev/null 2>&1; then
  python3 -c "
import ctypes, errno, sys
libc = ctypes.CDLL(None, use_errno=True)
r = libc.syscall(425, 4, ctypes.byref(ctypes.create_string_buffer(120)))  # io_uring_setup
if r >= 0:
    print('  ok    IO_URING (io_uring_setup returns fd)')
elif errno.errorcode.get(ctypes.get_errno()) == 'ENOSYS':
    print('  FAIL  IO_URING: syscall missing (ENOSYS)')
    sys.exit(1)
else:
    print('  ok    IO_URING (setup errno %s, kernel has it)' % ctypes.get_errno())
" || rc=1
else
  note "IO_URING: python3 missing, cannot probe"
fi

modinfo nvme >/dev/null 2>&1 && ok "BLK_DEV_NVME" || fail "BLK_DEV_NVME: module not found"
modinfo uas  >/dev/null 2>&1 && ok "USB_UAS" || note "USB_UAS: module not found (only needed for --pack-mirror)"

if modinfo amdgpu >/dev/null 2>&1; then
  ok "DRM_AMDGPU"
  if modinfo amdgpu 2>/dev/null | grep -q "^parm:.*ps5_cu_unlock"; then
    ok "amdgpu.ps5_cu_unlock (ps5-linux patch set present)"
  else
    note "ps5_cu_unlock param not visible: kernel may be a stock distro kernel, not the ps5-linux tree"
  fi
else
  fail "DRM_AMDGPU: module not found"
fi

if [ "$(id -u)" = 0 ] && [ -r /boot/efi/bzImage ] && [ -r /boot/efi/initrd.img ]; then
  if kexec -l /boot/efi/bzImage --initrd=/boot/efi/initrd.img 2>/dev/null; then
    ok "KEXEC (load test passed)"; kexec -u 2>/dev/null
  else
    fail "KEXEC: kexec -l failed"
  fi
elif command -v kexec >/dev/null; then
  note "KEXEC: kexec tools present; load-test needs root (run: sudo bash this script)"
else
  fail "KEXEC: kexec tool missing"
fi

note "HUGETLB_PAGE_OPTIMIZE_VMEMMAP, PREEMPT_DYNAMIC, KEXEC_HANDOVER: not runtime-probeable;"
note "the ps5-linux config baseline has all three (kconfig-check.sh on an old install)."
exit $rc
