#!/bin/bash
set -eu
# Arguments: U-Boot control DTB and Linux DTB
for tree in "$1" "$2"; do
    echo "$(fdtget "$tree" / compatible)"
    test "$(fdtget "$tree" /mmc@fe310000 status)" = disabled
    test "$(fdtget "$tree" /mmc@fe2b0000 status)" = okay
    test "$(fdtget "$tree" /pcie@fe280000 status)" = disabled
done
test "$(fdtget "$1" /config bootdelay)" = 5
test "$(fdtget "$1" /aliases mmc1)" = /mmc@fe2b0000
test "$(fdtget "$1" /chosen u-boot,spl-boot-order)" = /mmc@fe2b0000
test "$(fdtget "$2" /aliases mmc0)" = /mmc@fe2b0000
for path in /pcie@fe260000 /pcie@fe270000 /ethernet@fe2a0000; do
    test "$(fdtget "$2" "$path" status)" = okay
done
echo 'PASS control, SD, eMMC off, M.2 off, GMAC0 + both NIC root ports'
