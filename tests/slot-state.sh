#!/bin/sh
# What the web UI's firmware page is told (device/files/usr/share/rpcd/ucode/
# rh821gwv-slot.uc) while a start is judged and after that, on a PC: the real plugin
# with the real boot-guard. Made up: the flash, the uptime and the network. Without
# the image and an emulator; the page's buttons: tests/web-firmware-page.sh.
#
#   UCODE=<OpenWrt>/staging_dir/hostpkg/bin/ucode tests/slot-state.sh
. "$(dirname "$0")/apart.sh"
cd "$(dirname "$0")/.." || exit 1
UCODE=${UCODE:-openwrt/staging_dir/hostpkg/bin/ucode}
[ -x "$UCODE" ] || { echo "skip: no host ucode ($UCODE)"; exit 0; }
t=$(mktemp -d) || exit 1
trap 'kill $w 2>/dev/null; rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/proc" "$t/dev"
fail=0 w=

printf 'mtd2: 01800000 00020000 "tclinux"\nmtd4: 00020000 00020000 "bootmark"\n' >"$t/proc/mtd"
echo HDR2 >"$t/dev/mtd2"
printf '#!/bin/sh\n[ -e "%s/readonly" ] && exit 1\ncat >"%s/dev/mtd4"\n' "$t" "$t" >"$t/bin/mtd"
printf '#!/bin/sh\n:\n' >"$t/bin/logger"
chmod 755 "$t"/bin/*
sed -e "s#/dev/[\$]#$t&#g" -e "s#^PIDFILE=.*#PIDFILE=$t/pid#" device/files/sbin/boot-guard >"$t/boot-guard"
chmod 755 "$t/boot-guard"
sed -e "s#^const GUARD = .*#const GUARD = '$t/boot-guard';#" \
	-e "s#^return { 'g2425g.slot': methods };#const a = methods[ARGV[0]].call({ args: { dry_run: false } }); print(join(' ', map(slice(ARGV, 1), (k) => a[k] ?? a.deadman?.[k] ?? 'null')), '\\\\n');#" \
	device/files/usr/share/rpcd/ucode/rh821gwv-slot.uc >"$t/slot.uc"
export PATH="$t/bin:$PATH" BOOT_GUARD_PROC="$t/proc" BOOT_GUARD_HEALTHY="$t/healthy"
ask() { "$UCODE" -L "$(dirname "$UCODE")/../lib/ucode" "$t/slot.uc" "$@" 2>&1; }
at() { printf 'RH802W-BOOT:%s' "$1" >"$t/dev/mtd4"; echo "$2.00 0" >"$t/proc/uptime"; }
watch() { sleep 60 >/dev/null & w=$!; echo $w >"$t/pid"; }
ended() { kill $w; wait $w; w=; } 2>/dev/null
is() {	# what, "state check_failed next_slot armed"
	got=$(ask status state check_failed next_slot armed)
	if [ "$got" = "$2" ]; then echo "ok   $1"; else echo "FAIL $1: $got, not $2"; fail=1; fi
}

watch; at USE1 100; is "a new version is judged: nothing to press" "checking false A true"
at USE1 600; is "its time is over, the restart comes" "trial true A true"
at GOOD 110; ended; is "found good: OpenWrt stays" "committed false B false"
at USE1 110; is "not found good, or the mark could not be written" "trial true A false"
rm "$t/pid"; is "nobody judges it" "trial true A false"
watch; at USE1 30; is "restarted and judged again" "checking false A true"
at USE2 30; is "a later start is judged" "committed false A false"
ended; is "a later start was not found good" "trial true A false"
at STOP 300; is "somebody asked for stock" "trial false A false"
at XXXX 300; is "a strange mark" "unknown false A false"
at USE1 300
: >"$t/readonly"; ask keep ok >/dev/null; is "use it anyway, and the mark cannot be written" "trial true A false"
rm "$t/readonly"; ask keep ok >/dev/null; is "use it anyway" "committed false B false"

[ $fail = 0 ] && echo "all passed"
exit $fail
