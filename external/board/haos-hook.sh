#!/bin/bash
haos_pre_image() {
    local boot dt ub
    bash "$BR2_EXTERNAL_R5S_PATH/../tests/trees.sh" "$BUILD_DIR/uboot-2026.04/u-boot.dtb" "$BINARIES_DIR/rk3568-nanopi-r5s.dtb"
    boot="$(path_boot_dir)"
    dt="$BINARIES_DIR/rk3568-nanopi-r5s.dtb"
    ub="$BUILD_DIR/uboot-2026.04"
    grep -qx 'CONFIG_BOOTDELAY=5' "$ub/.config"
    grep -qx 'CONFIG_ENV_IS_NOWHERE=y' "$ub/.config"
    grep -qx "CONFIG_R8169=m" "$BUILD_DIR/linux-6.18.70/.config"
    grep -qx "CONFIG_DWMAC_ROCKCHIP=y" "$BUILD_DIR/linux-6.18.70/.config"
    grep -qx "CONFIG_PHY_ROCKCHIP_SNPS_PCIE3=y" "$BUILD_DIR/linux-6.18.70/.config"
    grep -qx "CONFIG_PCIE_ROCKCHIP_DW_HOST=y" "$BUILD_DIR/linux-6.18.70/.config"
    test -s "$TARGET_DIR/usr/lib/firmware/rtl_nic/rtl8125b-2.fw"
    grep -qx 'VARIANT_ID=nanopi-r5s' "$TARGET_DIR/usr/lib/os-release"
    grep -qx 'SUPERVISOR_MACHINE=qemuarm-64' "$TARGET_DIR/usr/lib/os-release"
    grep -qx 'compatible=haos-nanopi-r5s' "$TARGET_DIR/etc/rauc/system.conf"
    cmp "$RAUC_CERT" "$TARGET_DIR/etc/rauc/keyring.pem"
    cp "$BINARIES_DIR/boot.scr" "$dt" "$boot/"
}
haos_post_image() {
    local img
    img="$(haos_image_name img)"
    cmp -n 32768 -i 620756992:0 "$img" "$BINARIES_DIR/uboot-env.bin"
    convert_disk_image_xz
    xz -t "$img.xz"
    (cd "$BINARIES_DIR" && sha256sum "$(basename "$img").xz" "$(basename "${img%.img}").raucb" > SHA256SUMS)
}
