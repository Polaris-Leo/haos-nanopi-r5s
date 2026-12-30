# NanoPi R5S · HAOS 19.0.rc1 下游 SD 测试版

**仅供开发。没有可刷写镜像，尚未通过实机启动验证。** 本项目用于独立 R5S，不支持 R5C。不会迁移或接管现有 HA。禁止向现有 eMMC、NVMe、USB 盘写入，禁止 eFlasher。不要在生产板上验证。

## 构建

使用隔离的 x86_64 Linux 虚拟机、普通用户、rootful Docker、可用 loop 设备、充足磁盘空间和联网环境。上游数据分区构建依赖特权 Docker、loop mount 和嵌套 Docker，宿主机不要挂载私人文件或数据盘。公开仓库使用标准 Ubuntu 运行器，手动执行 Actions 中的 R5S SD test image。下载产物后用 sha256sum -c *.sha256 校验。每次云构建使用一次性开发签名密钥，不支持跨次构建 OTA。仅在独立的自有构建环境中保留同一密钥时才测试 A/B 更新。下列命令用于独立 Linux 构建机。

```sh
git clone https://github.com/Polaris-Leo/haos-nanopi-r5s.git r5s
cd r5s
make init
make check
make container
cd output/images
sha256sum -c SHA256SUMS
```

make container 使用上游 Dockerfile，固定 /build/output。make config 单独配置，make build 是已装好上游依赖时的原生入口，默认输出在 operating-system/output/images。它们都用 BR2_EXTERNAL_EXTRA 加载 external，以 nanopi_r5s 为目标。第一次构建在 keys/ 生成本地自签开发密钥和证书，需自行离线保护并跨版本保留。不要提交或共享密钥。生成文件应为 haos_nanopi-r5s-19.0.rc1.img.xz 和同名 .raucb。请在独立构建机检查其中实际分区、DTB、固件、os-release、签名和校验和后再进入硬件测试。

固定 HAOS 6da9246eac44f918d185cde708505ec91c026a90 与 Buildroot c3ac9875ad93f900966d2fcba705665be6fe77c7。参考同 SoC ODROID-M1 的通用包、RK3568 DDR/BL31 和 Rockchip 32 KiB 引导布局。排除 M1 专用网口时序与电源补丁。采用真实 nanopi-r5s-rk3568_defconfig 及 rockchip/rk3568-nanopi-r5s.dtb。上游 Docker 基础镜像、软件源和容器标签仍可变，密钥按项目生成，不保证逐字节复现。

external/versions.json 是稳定版元数据快照。按上游流程预装 Supervisor、DNS、Audio、Observer 和 Core landingpage，完整 Core 首次启动联网下载。已查 GHCR 的 qemuarm-64-homeassistant:landingpage、qemuarm-64-homeassistant:2026.12.4 和 aarch64-hassio-supervisor:2026.12.4 清单均有 arm64。未拉取或运行这些容器。GenericAarch64 用于 OS Agent，qemuarm-64 用于 Supervisor 和 Core。独立 VARIANT_ID=nanopi-r5s，RAUC compatible=haos-nanopi-r5s，仅信任本地证书。官方版本表没有此板 OS 条目，未配置远程更新源。不要安装其他板卡的系统包。

## 核查记录

- 原生构建完成配置并进入主机 CMake 3.31.12 阶段。确认云机无 Docker 服务、loop-control 和 CAP_SYS_ADMIN 后主动停止。make container 因无 docker 命令返回 127。构建尝试后增加了版本快照和 Linux 写入约束，已在独立输出目录重跑配置。完整内核、SPL、U-Boot、RAUC、数据分区、最终镜像均未建成。
- U-Boot v2026.04 对 defconfig 合并上游及板卡 fragment 并运行 olddefconfig。用 cpp、dtc 单独编译加入板卡补丁的控制树和 Linux v6.18.70 树，经 tests/trees.sh 读取。未检查最终 FIT 内嵌树。制镜时再次从实际构建目录检查。Linux r8169 的 RTL8125B MAC 63 请求 rtl_nic/rtl8125b-2.fw，Buildroot RTL_8169 选项包含它，制镜前检查实体文件。实机仍需核对芯片修订、PHY 和固件加载。
- bash tests/metadata.sh 调用上游 jq 与 RAUC 命名逻辑。bash tests/layout.sh 需 genimage、mkenvimage、Python 3，用空占位文件检查 GPT 与环境 CRC。bash tests/boot.sh 用 Bash 模拟命令，覆盖 A、B 和拒写分支，未模拟 U-Boot hush 解析器。mkimage 仅验证可打包脚本。
- 调试版 SPL 指向 SD，U-Boot mmc1、Linux mmc0 均指 fe2b0000。两树关闭 eMMC fe310000 和 M.2 fe280000。控制树与 Kconfig 倒计时均为 5 秒。脚本核对型号、控制树、SD、分区及 CRC 后才写第 7 分区起始的 64 扇区。Linux 使用 udev 将 SD、分区号、名称、专用 UUID、大小和偏移都匹配的设备链接为 /dev/r5s-bootstate。UUID 识别此布局，不能区分逐字节克隆卡。仅插一张测试卡。双槽耗尽会停在串口。

## 安全验收顺序

1. 仅在独立测试 R5S 上用备用 microSD。先离线核对卡的型号、序列号、容量和校验和。移除所有 USB 存储和 NVMe。优先使用没有有效 eMMC 引导程序的专用板。SoC BootROM 和已有加载器早于本项目运行，eMMC 上的加载器可能先接管，不能保证插卡就从 SD 引导。若 eMMC 含需保护的系统且不能事先确认引导路径，停止测试。不要擦除、短接、改写引导区或用 MASK 强制安装。
2. 断电连接 3.3V TTL，GND 共地、TX/RX 交叉，不接 VCC。1500000 8N1 无流控，USB-C 稳定 5V/3A 或兼容 PD。先不插网线，全程记录串口。中断倒计时，仅读取 version、printenv bootcmd bootdelay、mmc list、mmc info、part list mmc 1。确认 2026.04、本项目 bootcmd、SD 为 1、无 eMMC、第 7 分区起始 0x128000 大小 0x4000。异常立即停止，不执行 saveenv。确认无误才 run bootcmd。
3. 先看 slot A、ttyS2、EROFS 和系统服务。HA 控制台 login 后检查 cat /proc/cmdline、lsblk、readlink -f /dev/r5s-bootstate、fw_printenv、rauc status、cat /etc/os-release。应只见测试卡，状态指向 mmcblk0p7。确认不存在 eMMC 和 NVMe。记录系统日志与串口。链路未确认前勿更新。
4. 在隔离 DHCP 网络逐个单独插线。先 WAN 的 GMAC0 + RTL8211F，再 LAN1、LAN2 的 RTL8125BG。用 ip -br link、nmcli device、ethtool -i 接口名、ethtool 接口名和 /sys/class/net/*/device 记录驱动、MAC、PCI 路径、协商速度和 DHCP，重启复核 MAC。两路 PCIe 为 fe260000 和 fe270000，面板顺序待测。检查 dmesg 中 r8169、firmware、PHY、PCIe 报错。用支持 2.5G 的对端验证两个高速口。
5. 每口分别测试网关、resolvectl query ghcr.io、curl -I https://ghcr.io/v2/，正常匿名访问通常返回 401，另需确认实际容器下载成功。检查 ha supervisor info、ha core info、ha core logs、ha os info、busctl status io.hass.os、容器镜像架构。访问 http://测试卡IP:8123 完成引导并确认完整 Core，不能只看 landingpage。
6. 新建测试实体，正常重启两次，复核实体、machine-id、MAC、启动计数和数据分区。无持久化或启动状态链接时停止。仅在可丢弃测试卡验证 A/B。准备同密钥签名、有可辨版本差异的下一版 R5S 包，先用 rauc info 验签和核对 compatible。确认没有任何其他磁盘，RAUC 安装钩子会改写测试卡共享引导区。rauc install /path/to/test.raucb 后重启，核对 B、mark-good、计数和数据。先确认 A 仍完好，再用 rauc status mark-bad booted 标记 B 并正常重启，检查回到 A。手动回滚与自动重试耗尽须分别验收，后者需专用不标记成功的测试构建。不得通过反复硬断电制造故障。

## 依据

[下游支持](https://github.com/home-assistant/operating-system/pull/5283) · [HAOS](https://github.com/home-assistant/operating-system/tree/19.0.rc1) · [U-Boot](https://github.com/u-boot/u-boot/blob/v2026.04/configs/nanopi-r5s-rk3568_defconfig) · [SPL 顺序](https://github.com/u-boot/u-boot/blob/v2026.04/arch/arm/dts/rk356x-u-boot.dtsi) · [Linux](https://github.com/gregkh/linux/blob/v6.18.70/arch/arm64/boot/dts/rockchip/rk3568-nanopi-r5s.dts) · [r8169](https://github.com/gregkh/linux/blob/v6.18.70/drivers/net/ethernet/realtek/r8169_main.c) · [PCIe 对应](https://lkml.iu.edu/hypermail/linux/kernel/2609.1/08754.html) · [厂商规格](https://www.friendlyelec.com/index.php?route=product/product&product_id=287)
