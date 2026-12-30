#!/bin/bash
set -eu
v=external/versions.json
jq -er --arg arch aarch64 --arg version_url '' --arg os_update_repo '' -f operating-system/buildroot-external/package/hassio/os-release.jq "$v"
jq -er '.homeassistant["qemuarm-64"] as $tag | select($tag != null) | (.images.core|gsub("{machine}";"qemuarm-64"))+":"+$tag' "$v"
source operating-system/buildroot-external/meta
BR2_EXTERNAL_R5S_PATH=$PWD/external
source external/board/meta
source operating-system/buildroot-external/scripts/name.sh
test "$(haos_rauc_compatible)" = haos-nanopi-r5s
echo "$(haos_rauc_compatible) $(haos_version) $SUPERVISOR_MACHINE/$SUPERVISOR_ARCH"
