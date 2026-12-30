#!/bin/bash
set -eu
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/input" "$work/root" "$work/out"
export BOOT_SIZE=16M BOOT_SPL_SIZE=16M BOOTSTATE_SIZE=8M KERNEL_SIZE=24M SYSTEM_SIZE=256M OVERLAY_SIZE=96M PARTITION_TABLE_TYPE=hybrid SYSTEM_IMAGE=rootfs.img DATA_IMAGE=data.img
mkenvimage -s 0x8000 -o "$work/input/uboot-env.bin" external/board/state.txt
for f in spl.img boot.vfat kernel.img rootfs.img overlay.ext4 data.img; do truncate -s 1M "$work/input/$f"; done
cat >"$work/layout.cfg" <<'CFG'
image test.img {
 include("hdimage-hybrid.cfg")
 include("partition-spl-spl.cfg")
 include("partitions-os-hybrid.cfg")
}
CFG
genimage --rootpath "$work/root" --inputpath "$work/input" --outputpath "$work/out" --tmppath "$work/tmp" --includepath "$work:$PWD/external/board:$PWD/operating-system/buildroot-external/genimage" --config layout.cfg
python3 - "$work/out/test.img" <<'PY'
import sys,struct,uuid,zlib
with open(sys.argv[1],'rb') as f:
 f.seek(1024)
 for i in range(1,10):
  entry=f.read(128)
  a,b=struct.unpack_from('<QQ',entry,32)
  name=entry[56:].decode('utf-16-le').strip('\0')
  uid=str(uuid.UUID(bytes_le=entry[16:32]))
  print(i,name,hex(a),hex(b-a+1),uid)
  if i==7:
   assert (name,a,b-a+1,uid)==('hassos-bootstate',0x128000,0x4000,'c2122a3a-3539-4fe2-ad69-52f9cd66622e')
 f.seek(0x128000*512)
 data=f.read(32768)
 assert zlib.crc32(data[4:])==int.from_bytes(data[:4],'little')
 assert b'BOOT_ORDER=A B\0' in data
PY
