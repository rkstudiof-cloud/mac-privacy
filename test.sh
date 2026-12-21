#!/bin/bash
# Offline tests. No sudo, actual network changes or downloads. Run on a Mac.
set -euo pipefail
cd "$(dirname "$0")"
[[ $EUID -ne 0 && $(uname -s) == Darwin ]] || exit 1
# shellcheck source=setup.sh
source ./setup.sh
SELF=$PWD/setup.sh
choose_build
sandbox=$(mktemp -d /private/tmp/test-mac-privacy.XXXXXXXX)
trap 'if [[ "$sandbox" =~ ^/private/tmp/test-mac-privacy\.[a-zA-Z0-9]{8}$ && -O "$sandbox" && ! -L "$sandbox" ]]; then /bin/rm -rf "$sandbox"; fi' EXIT
reject() {
    if "$@" >/dev/null 2>&1; then fail "Expected failure in $1"; fi
    return 0
}
for ip in 0.0.0.0 127.0.0.1 ::1 224.1.2.3 999.0.0.1 fe80::1 '1.2.3.4#' 'example.org' '::' '::ffff:127.0.0.1'; do
    reject valid_ip "$ip"
done
valid_ip 192.168.1.1
valid_ip 2606:4700:4700::1111
route_policy speed 192.168.1.1
config 53 3480 dummy | grep '192.168.1.1' >/dev/null
route_policy encrypted ''
config 53 3480 dummy > "$sandbox/test.yaml"
grep -F 'fallback_dns: []' "$sandbox/test.yaml" >/dev/null
grep -F 'cache_optimistic: false' "$sandbox/test.yaml" >/dev/null
grep -F 'address: 127.0.0.1:3480' "$sandbox/test.yaml" >/dev/null
# shellcheck disable=SC2016
reject /bin/bash -c 'source ./setup.sh; validate_list "$1"' test "$sandbox/test.yaml"
reject /bin/bash -c 'source ./setup.sh; verify setup.sh invalid'
job "$GUARD" | plutil -lint -
job "$LABEL" | plutil -lint -
say 'PASS  input validation, rejected list, checksum failure, network choices and plists'

# Only fixture paths can be touched by the transaction. Stub all privileged operations.
sudo() { exit 90; }
networksetup() {
    case "$*" in
        '-getdnsservers Wi-Fi') cat "$sim/dns" ;;
        '-setdnsservers Wi-Fi 127.0.0.1 ::1') say switch >> "$sim/events"; say "$LOCAL" > "$sim/dns" ;;
        '-setdnsservers Wi-Fi Empty') say restore >> "$sim/events"; say "$AUTO" > "$sim/dns" ;;
        *) exit 91 ;;
    esac
}
launchctl() {
    local name
    case "$1" in
        bootstrap) name=$(basename "$3" .plist); : > "$sim/$name"; say "start $name" >> "$sim/events" ;;
        print) [[ -f "$sim/${2#system/}" ]] || return 1; say 'state = running' ;;
        bootout) say "stop ${2#system/}" >> "$sim/events"; rm "$sim/${2#system/}" ;;
        *) exit 92 ;;
    esac
}
install() { cp "$SELF" "$BASE/setup.sh"; }
stat() { [[ "$3" == "$BASE" ]] || return 1; say 0:755; }
sleep() { :; }
validate_list() { [[ -f "$1" ]]; }
network_ready() { [[ $(wifi_dns) == "$AUTO" ]]; }
primary_id() { say fake; }
is_wifi() { [[ "$1" == fake ]]; }
system_dns_ok() { [[ "$scenario" != bad_route ]]; }
healthy() { [[ "$scenario" != bad_local ]]; }

fixture() {
    scenario=$1
    sim="$sandbox/$scenario"
    BASE="$sim/base"
    DAEMONS="$sim/daemons"
    DATA="$BASE/resolver"
    mkdir -p "$DAEMONS" "$sim/input"
    say "$AUTO" > "$sim/dns"
    printf '#!/bin/bash\nexit 0\n' > "$sim/input/AdGuardHome"
    BIN_SHA=$(sha "$sim/input/AdGuardHome")
    : > "$sim/input/filter"
    [[ "$BASE" == "$sandbox"/* && "$DAEMONS" == "$sandbox"/* ]]
}
commit_fixture() {
    commit_install fake "$sim/input" dummy 192.168.1.1
}
fixture success
commit_fixture
[[ $(wifi_dns) == "$LOCAL" && -f "$sim/$LABEL" && ! -e "$sim/$GUARD" ]]
say '203.0.113.1' > "$sim/dns"
reject retire
[[ $(wifi_dns) == '203.0.113.1' && -f "$sim/$LABEL" ]]
say "$LOCAL" > "$sim/dns"
retire >/dev/null
[[ $(wifi_dns) == "$AUTO" && ! -e "$sim/$LABEL" ]]
[[ $(tail -2 "$sim/events") == "$(printf 'restore\nstop %s' "$LABEL")" ]]
say 'PASS  simulated installation, drift refusal, DNS-first undo'

for mode in bad_route bad_local; do
    fixture "$mode"
    set +e
    ( set -e; trap cleanup EXIT; commit_fixture ) > "$sim/errors" 2>&1
    status=$?
    set -e
    [[ $status == 1 && $(wifi_dns) == "$AUTO" && ! -e "$sim/$LABEL" && ! -d "$BASE" ]]
    if [[ "$mode" == bad_local ]]; then reject grep -q switch "$sim/events"; else grep -q restore "$sim/events"; fi
done
say 'PASS  failed local checks and post-switch failure recovery'
fixture timeout
commit_fixture
mv "$BASE/confirmed" "$BASE/pending"
guard
[[ $(wifi_dns) == "$AUTO" && -f "$BASE/timed-out" ]]
say 'PASS  interrupted switch recovery'
fixture conflict
commit_fixture
printf '\n' >> "$DAEMONS/$LABEL.plist"
reject retire
[[ $(wifi_dns) == "$LOCAL" && -f "$sim/$LABEL" ]]
say 'PASS  modified launch daemon preserved'

unused() { :; }
personal_mac() { :; }
current_server() { say 192.168.1.1; }
preview() { : > "$sim/tested"; }
ask() { return 1; }
fixture cancelled
install_flow <<< "" >/dev/null
[[ ! -e "$sim/tested" && ! -e "$BASE" ]]
install_flow <<< 2 >/dev/null
[[ -e "$sim/tested" && ! -e "$BASE" && $(wifi_dns) == "$AUTO" ]]
say 'PASS  decline before download and after preview'
