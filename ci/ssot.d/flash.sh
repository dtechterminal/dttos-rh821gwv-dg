#!/bin/sh
# The flash layout. Its home is the device tree (openwrt-patches/0001): the
# installer's two halves run on a PC and on the stock firmware, device.sh in
# the build, so each has the numbers again.
bad=0
dts=device/openwrt-patches/0001-econet-en7528-add-Richerlink-RH821GWV-DG.patch
same() { [ -n "$2" ] && [ "$(($2))" = "$(($3))" ] || { echo "$1: '$2', the device tree has $3"; bad=1; }; }
# reg LABEL: "offset size" of that partition
reg() { sed -n "/^+[[:space:]]*label = \"$1\";\$/{n;s/^+[[:space:]]*reg = <\(0x[0-9a-f]* 0x[0-9a-f]*\)>;\$/\1/p;}" "$dts" | tail -n 1; }
py() { sed -n "s/^$1 = \(0x[0-9a-f]*\).*/\1/p" install/prepare.py; }
build() { sed -n "s/^$1=\$((\(0x[0-9a-f]*\)))\$/\1/p" device/device.sh; }

set -- $(reg tclinux_slave); slave=$1 slot=$2
set -- $(reg tclinux_kernel); kernel=$1
set -- $(reg bootmark); mark=$1 block=$2
set -- $(reg ubi); ubi=$1
[ -n "$slave" ] && [ -n "$kernel" ] && [ -n "$mark" ] && [ -n "$ubi" ] || { echo "$dts: partitions not found"; exit 1; }
same "$dts: the kernel partition's start" "$kernel" "$slave"
same "device.sh TRX_UBI_AT" "$(build TRX_UBI_AT)" $((ubi - slave))
same "device.sh TRX_MAX" "$(build TRX_MAX)" "$slot"
same "prepare.py SLOT" "$(py SLOT)" "$slot"
same "prepare.py GUARD" "$(py GUARD)" $((mark - slave))
same "prepare.py BLOCK" "$(py BLOCK)" "$block"
same "install.sh SLOT" "$(sed -n 's/^SLOT=//p' install/install.sh)" "$slot"
same "install.sh FLAG (prepare.py's)" "$(sed -n 's/^FLAG=//p' install/install.sh)" "$(py FLAG)"
for p in bootloader romfile tclinux config vendor reservearea; do
	set -- $(reg $p)
	size=$(sed -n '/^SIZES = {/,/}/p' install/prepare.py | grep -oE "\"$p\": (0x[0-9a-f]+|SLOT)" | sed "s/.*: //; s/SLOT/$(py SLOT)/")
	same "prepare.py SIZES $p" "$size" "$2"
	[ $p = tclinux ] || grep -qE "^\| $p[^|]*\| $1 \| $2 \|" notes/board-facts.md || { echo "notes/board-facts.md has no row '$p $1 $2'"; bad=1; }
done
grep -qE "^\| tclinux_slave [^|]*\| $slave \| $slot \|" notes/board-facts.md || { echo "notes/board-facts.md: tclinux_slave is not at $slave"; bad=1; }

# the start mark the bootloader stub, boot-guard and the installer share
tag=$(sed -n 's/^TAG=//p' device/files/sbin/boot-guard)
[ -n "$tag" ] || { echo "no TAG in boot-guard"; bad=1; }
grep -qF "static const char tag[] = \"$tag\";" "$dts" || { echo "the start stub's mark is not $tag"; bad=1; }
grep -qF "printf '${tag}TRY1'" "$dts" || { echo "the image's mark is not ${tag}TRY1"; bad=1; }
grep -qF "b\"${tag}TRY1\"" install/prepare.py || { echo "prepare.py looks for another mark than ${tag}TRY1"; bad=1; }

# the LAN sockets: the board's network setup and the bridge to the fibre
lan=$(sed -n 's/^+[[:space:]]*ucidef_set_interface_lan "\(.*\)"$/\1/p' device/openwrt-patches/0003-*.patch)
fibre=$(sed -n "s/.*lan_ifnames='\(.*\)'\$/\1/p" device/files/etc/uci-defaults/88-rh821gwv-fibre)
[ -n "$lan" ] && [ "$lan" = "$fibre" ] || { echo "LAN sockets: '$lan' in openwrt-patches/0003, '$fibre' in 88-rh821gwv-fibre"; bad=1; }
exit $bad
