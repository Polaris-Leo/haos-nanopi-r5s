#!/bin/sh
set -eu
mkdir -p "$1/usr/lib/udev/rules.d"
cat >"$1/usr/lib/udev/rules.d/99-r5s-state.rules" <<'RULE'
SUBSYSTEM=="block", KERNEL=="mmcblk0p7", ATTRS{type}=="SD", ATTR{start}=="1212416", ATTR{size}=="16384", ENV{ID_PART_ENTRY_UUID}=="c2122a3a-3539-4fe2-ad69-52f9cd66622e", ENV{ID_PART_ENTRY_NAME}=="hassos-bootstate", SYMLINK+="r5s-bootstate"
RULE
printf '/dev/r5s-bootstate\t0x0000\t0x8000\n' >"$1/etc/fw_env.config"
