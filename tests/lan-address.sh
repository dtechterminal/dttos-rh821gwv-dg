#!/bin/sh
# The LAN address, on a PC: a new router and one after a factory reset get the
# one of device/diffconfig, an updated one keeps its own. The real
# 98_rh821gwv-lan over a made-up uci, no image needed.
#   tests/lan-address.sh
set -u
cd "$(dirname "$0")/.."
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
fail=0
is() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1: '$2', not '$3'"; fail=1; fi; }
mkdir "$t/bin"
cat >"$t/bin/uci" <<'E'
#!/bin/sh
[ "$1" != -q ] || shift
k=${2%%=*} v=${2#*=}
case $1 in
get) cat "$D/$k" 2>/dev/null ;;
set | add_list) echo "$v" >"$D/$k" ;;
delete) rm "$D/$k" 2>/dev/null ;;
esac
E
chmod +x "$t/bin/uci"; PATH=$t/bin:$PATH
ip=$(sed -n 's/^CONFIG_TARGET_PREINIT_IP="\(.*\)"$/\1/p' device/diffconfig)
echo "pi_ip=\"$ip\"" >"$t/preinit"
sed "s|/lib/preinit/00_preinit.conf|$t/preinit|" device/files/etc/uci-defaults/98_rh821gwv-lan >"$t/98"
router() { D=$t/$1; export D; mkdir "$D"; echo "$2" >"$D/network.lan.ipaddr"; [ -z "${3:-}" ] || echo 1 >"$D/system.@system[0].g2425g_defaults"; sh "$t/98"; }
lan() { cat "$D/network.lan.ipaddr"; }

is "the address of all DTTOS routers" "$ip" 192.168.1.254
is "its broadcast address" "$(sed -n 's/^CONFIG_TARGET_PREINIT_BROADCAST="\(.*\)"$/\1/p' device/diffconfig)" "${ip%.*}.255"
router new 192.168.1.1/24; is "new, or after a factory reset" "$(lan)" "$ip/24"
is "  spanning tree off" "$(cat "$D/network.@device[0].stp")" 0
router old 192.168.10.1/24 1; is "updated from v2027.1.1: keeps 192.168.10.1" "$(lan)" 192.168.10.1/24
router own 10.0.0.1/24 1; is "updated, an address of its own" "$(lan)" 10.0.0.1/24
# no other file names the old or a second address
is "the old address is gone" "$(grep -rlF 192.168.10.1 device/files device/diffconfig install)" ""
exit $fail
