#!/bin/bash
# Mac Privacy v0.1.1 • compatible with Apple's /bin/bash 3.2
# No shell profile, package manager, telemetry, saved queries or browser API.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin LC_ALL=C
unset CDPATH BASH_ENV ENV
umask 077
BASE=/Library/MacPrivacy
DATA="$BASE/resolver"
LABEL=local.macprivacy.resolver
GUARD=local.macprivacy.recovery
DAEMONS=/Library/LaunchDaemons
AGH=https://github.com/AdguardTeam/AdGuardHome/releases/download/v1.0.2
LIST=https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.plus.txt
STORE=https://chromewebstore.google.com/detail/ublock-origin-lite/ddkjiahejlhfcafbddmgiahcphecmpfh
FW=/usr/libexec/ApplicationFirewall/socketfilterfw
AUTO="There aren't any DNS Servers set on Wi-Fi."
LOCAL=$(printf '127.0.0.1\n::1')
SELF=$0
WORK='' PID='' MOUNT='' TRANSACTION=0

say() { printf '%s\n' "$*"; }
fail() { say "Stopped. $*" >&2; exit 1; }
exists() { [[ -e "$1" || -L "$1" ]]; }
ask() {
    local reply
    printf '%s [y/N] ' "$1" >/dev/tty
    IFS= read -r reply </dev/tty || exit 1
    case "$reply" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}
tty_only() { [[ -t 0 && -t 1 ]] || fail 'Run in an interactive Terminal window.'; }
help_text() {
    cat <<'PLAN'
Mac Privacy  •  v0.1.1 preview for personal Macs
  --plan       Read this plan. No network activity or changes.
  --preview    Download verified AdGuard Home and HaGeZi PRO++ and test
               Cloudflare HTTPS on temporary local ports. No admin access.
  --install    Preview, ask, install, verify, then offer the app steps.
  --apps       Just the optional firewall, LuLu, Chrome and Spark steps.
  --check      Query local DNS and public test names. Show health signals.
  --undo       Restore automatic Wi-Fi DNS, then retire our resolver only.

The installer targets unmanaged macOS 14+ with automatic DNS on the active
Wi-Fi service named Wi-Fi. Do not run on a shared, work or school Mac, with
a VPN, an existing DNS filter, special network rules or a captive portal.
Wi-Fi DNS follows you between networks and affects every user of this Mac.
Keep a backup. Have a second way to read the offline recovery instructions.
Emergency reset ONLY if the two entries below were installed by this tool:
System Settings > Wi-Fi > Details > DNS. Remove 127.0.0.1 and ::1. Click OK.
PLAN
}
choose_build() {
    case "$(uname -m)" in
        arm64|x86_64) ;;
        *) fail 'Apple silicon or Intel Mac required.' ;;
    esac
    if [[ $(uname -m) == arm64 || $(sysctl -n hw.optional.arm64 2>/dev/null || :) == 1 ]]; then
        ARCH=arm64
        ZIP_SHA=f812cfa792abbefbd66aca1296e3b971afe6e980e0628bc89a5b046d41e9ca8b
        BIN_SHA=03c52933503595c22e654e07571d5849f2dd9b472cb5dd1ad1005bf29140c413
    else
        ARCH=amd64
        ZIP_SHA=51ecd94db5fe05554488c8d5bdb8ac0c98bcb85068914eaf1d9aba29d1ee2f62
        BIN_SHA=1562b8fc30c65177ab8fa8339646756a3ebe98aec283b046e6b5b66db88544cc
    fi
}
sha() { /usr/bin/shasum -a 256 < "$1" | awk '{print $1}'; }
verify() { [[ $(sha "$1") == "$2" ]] || fail 'SHA-256 mismatch. No unverified program will run.'; }
download() {
    curl -q --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
        --retry 2 --max-filesize "$3" --connect-timeout 12 --max-time 360 -o "$2" "$1"
}
scratch() {
    if [[ -z "$WORK" ]]; then
        local tmp
        tmp=$(getconf DARWIN_USER_TEMP_DIR)
        [[ "$tmp" =~ ^(/private)?/var/folders/.+/T/$ && -O "$tmp" ]] || fail 'Cannot identify private temporary directory.'
        WORK=$(mktemp -d "${tmp}mac-privacy.XXXXXXXX")
        chmod 700 "$WORK"
        : > "$WORK/.temporary"
    fi
}
stop_preview() {
    if [[ -n "$PID" ]]; then
        kill "$PID" 2>/dev/null || :
        wait "$PID" 2>/dev/null || :
        PID=''
    fi
}
cleanup() {
    local rc=$?
    trap - EXIT HUP INT TERM
    set +e
    if [[ "$TRANSACTION" == 1 ]]; then
        say 'Setup interrupted. Checking the original DNS before stopping any service.'
        retire || say "Recovery needs attention. Keep the service running and use $BASE/setup.sh --undo."
    fi
    stop_preview
    if [[ -n "$MOUNT" ]]; then
        hdiutil detach "$MOUNT" -quiet || { say "Eject the disk at $MOUNT manually."; exit 1; }
    fi
    if [[ "$WORK" =~ ^(/private)?/var/folders/.+/T/mac-privacy\.[a-zA-Z0-9]{8}$ && ! -L "$WORK" &&
          -O "$WORK" && -f "$WORK/.temporary" ]]; then
        /bin/rm -rf -- "$WORK"
    fi
    exit "$rc"
}
validate_list() {
    # Refuse HTML, tiny or unusually large lists and unexpected rewrite rules.
    awk 'NR==2 && /^! Title: HaGeZi.*Multi PRO[+][+]/ {title=1}
         /^!|^\[Adblock Plus\]$|^$/ {next}
         /^\|\|[A-Za-z0-9._-]+\^$/ {n++; if ($0=="||doubleclick.net^") test=1; next}
         {bad=1}
         END {exit !(title && test && !bad && n>50000 && n<1000000)}' "$1" ||
        fail 'Unexpected PRO++ format. Check the latest project release.'
}
fetch_resolver() {
    scratch
    say "Checking the $ARCH release and the filter list…"
    download "$AGH/AdGuardHome_darwin_$ARCH.zip" "$WORK/agh.zip" 64000000
    verify "$WORK/agh.zip" "$ZIP_SHA"
    unzip -p "$WORK/agh.zip" AdGuardHome/AdGuardHome > "$WORK/AdGuardHome"
    verify "$WORK/AdGuardHome" "$BIN_SHA"
    chmod 700 "$WORK/AdGuardHome"
    download "$LIST" "$WORK/filter" 32000000
    validate_list "$WORK/filter"
}
# Accept only plain IP literals, never YAML fragments, hostnames or loopback.
valid_ip() {
    local addr=$1
    if [[ "$addr" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        awk -F. '$1==0 || $1==127 || $1>=224 || ($1==169 && $2==254) {exit 1}
                 {for(i=1;i<=4;i++) if($i>255 || $i ~ /^0[0-9]/) exit 1}' <<< "$addr"
    else
        [[ "$addr" =~ ^[23fF][0-9A-Fa-f]{3}:[0-9A-Fa-f:]+$ && ${#addr} -le 39 ]] &&
            [[ ! "$addr" =~ ^[fF][eEfF] ]]
    fi
}
route_policy() {
    case "$1" in
        encrypted)
            UPSTREAM="['https://[2606:4700:4700::1111]/dns-query', 'https://1.1.1.1/dns-query', 'https://1.0.0.1/dns-query']"
            FALLBACK='[]'
            TIMEOUT=5s
            MODE=parallel ;;
        speed)
            valid_ip "$2" || fail 'The Wi-Fi resolver is unsuitable.'
            UPSTREAM="['$2']"
            FALLBACK="['1.1.1.2', '1.0.0.2']"
            TIMEOUT=2s
            MODE=load_balance ;;
        *) fail 'Unknown DNS choice.' ;;
    esac
}
config() {
    cat <<YAML
schema_version: 35
http:
  address: 127.0.0.1:$2
users:
  - name: admin
    password: '$3'
auth_attempts: 5
block_auth_min: 15
dns:
  bind_hosts: ['127.0.0.1', '::1']
  port: $1
  upstream_dns: $UPSTREAM
  upstream_mode: $MODE
  upstream_timeout: $TIMEOUT
  bootstrap_dns: []
  fallback_dns: $FALLBACK
  use_private_ptr_resolvers: false
  hostsfile_enabled: false
  handle_ddr: false
  edns_client_subnet:
    enabled: false
  cache_enabled: true
  cache_size: 4194304
  cache_optimistic: false
  cache_ttl_min: 0
  cache_ttl_max: 0
querylog:
  enabled: false
  file_enabled: false
statistics:
  enabled: false
filters:
  - enabled: true
    url: $LIST
    name: HaGeZi Multi PRO++
    id: 1
filtering:
  filtering_enabled: true
  protection_enabled: true
  filters_update_interval: 8
  blocking_mode: default
dhcp:
  enabled: false
clients:
  runtime_sources:
    rdns: false
log:
  enabled: false
YAML
}
hash_password() { /usr/sbin/htpasswd -niB -C 12 admin | awk -F: '/^admin:/{print $2}'; }
check_hash() { [[ "$1" =~ ^\$2[ayb]\$12\$[A-Za-z0-9./]{53}$ ]] || fail 'Could not create dashboard password hash.'; }
new_password() {
    local pass again
    say 'Create a NEW AdGuard admin password (14–64 characters). Save it in your password manager.'
    say 'Do not use your Mac password. Both prompts hide what you type.'
    IFS= read -r -s -p 'New dashboard password: ' pass </dev/tty
    printf '\n'
    IFS= read -r -s -p 'Repeat dashboard password: ' again </dev/tty
    printf '\n'
    [[ "$pass" == "$again" && ${#pass} -ge 14 && ${#pass} -le 64 ]] || fail 'Check the password length and match.'
    HASH=$(printf '%s\n' "$pass" | hash_password)
    unset pass again
    check_hash "$HASH"
}
probe() {
    local ip=$1 port=$2 name=$3 kind=$4 proto=$5
    dig +tries=1 +time=7 +short "$proto" "@$ip" -p "$port" "$name" "$kind"
}
admin_locked() {
    [[ $(curl -q -s --noproxy '*' --max-time 2 -o /dev/null -w '%{http_code}' \
        "http://127.0.0.1:$1/control/status") == 401 ]]
}
healthy() {
    local n ip answer attempt
    for ((n=0; n<35; n++)); do
        if admin_locked "$2" && [[ $(probe 127.0.0.1 "$1" doubleclick.net A +notcp) == 0.0.0.0 ]]; then break; fi
        sleep 0.3
    done
    (( n < 35 )) || { say "Dashboard or block check failed on port $1."; return 1; }
    for ip in 127.0.0.1 ::1; do
        [[ $(probe "$ip" "$1" doubleclick.net A +notcp) == 0.0.0.0 ]] || { say "UDP blocking failed on $ip."; return 1; }
        [[ $(probe "$ip" "$1" doubleclick.net AAAA +tcp) == :: ]] || { say "TCP blocking failed on $ip."; return 1; }
        for n in example.org www.apple.com github.com; do
            for attempt in 1 2; do
                answer=$(probe "$ip" "$1" "$n" A +notcp) || answer=''
                if grep -Eq '^[1-9][0-9]*\.[0-9]+\.[0-9]+\.[0-9]+$' <<< "$answer"; then break; fi
                if [[ "$attempt" == 2 ]]; then say "Could not resolve $n via $ip."; return 1; fi
                say "Checking $n again after an empty or failed reply…"
                sleep 1
            done
        done
    done
}
preview() {
    local port web hash
    fetch_resolver
    port=$((18000+RANDOM%12000))
    web=$((31000+RANDOM%13000))
    hash=$(openssl rand -hex 24 | hash_password)
    check_hash "$hash"
    mkdir -p "$WORK/preview/data/filters"
    cp "$WORK/filter" "$WORK/preview/data/filters/1.txt"
    config "$port" "$web" "$hash" > "$WORK/preview/AdGuardHome.yaml"
    "$WORK/AdGuardHome" --no-check-update -w "$WORK/preview" -c "$WORK/preview/AdGuardHome.yaml" \
        --check-config || fail 'Preview configuration rejected.'
    "$WORK/AdGuardHome" --no-check-update -w "$WORK/preview" -c "$WORK/preview/AdGuardHome.yaml" \
        > /dev/null 2>&1 &
    PID=$!
    if ! healthy "$port" "$web" || ! kill -0 "$PID" 2>/dev/null; then
        fail 'Preview failed. Check connectivity, other filters or occupied ports. Wi-Fi DNS untouched.'
    fi
    stop_preview
    say 'Preview passed • local IPv4 and IPv6, UDP and TCP, three allowed names, one blocked domain, dashboard locked.'
}

wifi_dns() { networksetup -getdnsservers Wi-Fi; }
primary_id() { scutil <<< 'show State:/Network/Global/IPv4' | awk '/PrimaryService :/{print $3}'; }
is_wifi() {
    [[ "$1" =~ ^[0-9A-Fa-f-]{36}$ ]] &&
        scutil <<< "show Setup:/Network/Service/$1" | grep -Eq 'UserDefinedName : Wi-Fi$' &&
        scutil <<< "show Setup:/Network/Service/$1/Interface" | grep -Eq '(Hardware : AirPort|Type : IEEE80211)$'
}
current_server() { scutil --dns | awk '/^resolver #2/{exit} /nameserver\[/{print $3;exit}'; }
personal_mac() {
    local enrollment
    enrollment=$(profiles status -type enrollment 2>&1) || fail 'Cannot confirm that this Mac is unmanaged.'
    [[ "$enrollment" == *"Enrolled via DEP: No"* && "$enrollment" == *"MDM enrollment: No"* ]] ||
        fail 'Managed Mac or unknown enrollment. Ask your administrator.'
}
network_ready() {
    local id iface routes vpn
    id=$(primary_id)
    is_wifi "$id" || fail 'Use the active Wi-Fi service named Wi-Fi with IPv4 connectivity.'
    [[ "$id" == "$1" ]] || fail 'Wi-Fi service changed.'
    iface=$(scutil <<< 'show State:/Network/Global/IPv4' | awk '/PrimaryInterface :/{print $3}')
    routes=$(scutil --nwi | awk '/Network interfaces:/{print $0}')
    vpn=$(scutil --nc list)
    [[ "$iface" =~ ^en[0-9]+$ && "$routes" == "Network interfaces: $iface" &&
       "$vpn" != *"(Connected)"* && "$vpn" != *"(Connecting)"* ]] ||
        fail 'Multiple interfaces or VPN detected. Keep your network policy.'
    scutil --dns | awk '/^resolver #/{idx=$2} /nameserver\[/{n++; if(idx!="#1") bad=1}
        END{exit !(n && !bad)}' || fail 'Additional DNS routes or no working default. Keep existing DNS.'
    [[ $(wifi_dns) == "$AUTO" ]] || fail 'Wi-Fi DNS is already configured. No replacement attempted.'
    if [[ $(current_server) != "$2" ]] || ! valid_ip "$2"; then fail 'Wi-Fi resolver changed or unusable.'; fi
}
unused() {
    local f
    for f in "$BASE" /Library/AdGuardHome "$DAEMONS/local.privacy.adguardhome.plist" \
             "$DAEMONS/$LABEL.plist" "$DAEMONS/$GUARD.plist"; do
        if exists "$f"; then fail "Existing installation or conflict at $f. Use --check or --apps."; fi
    done
    if launchctl print "system/$LABEL" >/dev/null 2>&1 ||
       launchctl print "system/$GUARD" >/dev/null 2>&1 ||
       pgrep -x AdGuardHome >/dev/null 2>&1 ||
       lsof -nP -iTCP:53 -iTCP:3480 -sTCP:LISTEN 2>/dev/null | grep -q LISTEN ||
       lsof -nP -iUDP:53 2>/dev/null | awk '/UDP .*:53( |$)/ && !/->/ {busy=1} END {exit !busy}'; then
        fail 'An existing resolver or service uses a required port. No changes made.'
    fi
}
system_dns_ok() {
    [[ $(wifi_dns) == "$LOCAL" ]] &&
    scutil --dns | awk '/^resolver #2/{exit} /nameserver\[/ {n++;if($3!="127.0.0.1" && $3!="::1") bad=1}
        END {exit !(n && !bad)}' &&
    dscacheutil -q host -a name "mac-privacy-$(date +%s)-$RANDOM.doubleclick.net" |
        grep -Eq '^ip_address: 0\.0\.0\.0$' &&
    dscacheutil -q host -a name example.org | grep -Eq '^ip_address: [1-9]'
}
health_report() {
    local failed=0
    if [[ $(wifi_dns) == "$LOCAL" ]]; then
        if healthy 53 3480 && system_dns_ok; then
            say 'PASS  Local filtering, dashboard authentication and macOS DNS route.'
        else
            say 'CHECK Local DNS. Review the dashboard or run the matching recovery steps.'
            failed=1
        fi
    else
        say 'CHECK Wi-Fi is not set to the expected loopback pair. No test names sent.'
        failed=1
    fi
    "$FW" --getglobalstate || say 'Check Apple Firewall in System Settings.'
    if systemextensionsctl list | grep 'com.objective-see.lulu.extension' | grep -q 'activated enabled'; then
        say 'LuLu network extension is active. Check its rules in the app.'
    else
        say 'Optional LuLu extension not confirmed.'
    fi
    say 'Review Chrome, uBlock Origin Lite and Spark in the apps. Test logins and repeat after a restart.'
    return "$failed"
}

# A separate launchd job can restore DNS if the interactive installer dies.
# No paths, scripts or command lines from the network go into either plist.
job() {
    local label=$1
    cat <<XML
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>Label</key><string>$label</string>
<key>RunAtLoad</key><true/>
<key>Umask</key><integer>63</integer>
<key>StandardOutPath</key><string>/dev/null</string>
<key>StandardErrorPath</key><string>/dev/null</string>
XML
    if [[ "$label" == "$LABEL" ]]; then
        cat <<XML
<key>ProgramArguments</key><array>
<string>$DATA/AdGuardHome</string><string>-w</string><string>$DATA</string>
<string>-c</string><string>$DATA/AdGuardHome.yaml</string>
</array>
<key>WorkingDirectory</key><string>$DATA</string>
<key>KeepAlive</key><true/>
<key>ThrottleInterval</key><integer>5</integer>
XML
    else
        cat <<XML
<key>ProgramArguments</key><array>
<string>/bin/bash</string><string>-p</string><string>$BASE/setup.sh</string><string>__recover</string>
</array>
XML
    fi
    say '</dict></plist>'
}
own() {
    [[ -d "$BASE" && ! -L "$BASE" && -f "$BASE/owner" && ! -L "$BASE/owner" &&
        $(stat -f '%u:%Lp' "$BASE") == 0:755 && $(cat "$BASE/owner") == "mac-privacy-v1" ]]
}
load_job() {
    local file="$DAEMONS/$1.plist"
    job "$1" > "$BASE/$1.plist"
    plutil -lint "$BASE/$1.plist" >/dev/null
    chmod 644 "$BASE/$1.plist"
    # A hard link fails if there is already a job definition at that path.
    ln "$BASE/$1.plist" "$file"
    launchctl bootstrap system "$file"
}
same_job() {
    local file="$DAEMONS/$1.plist"
    [[ ! -L "$file" && -f "$file" && "$file" -ef "$BASE/$1.plist" ]] &&
        job "$1" | cmp -s - "$file"
}
drop_job() {
    local file="$DAEMONS/$1.plist"
    if ! exists "$file"; then
        if launchctl print "system/$1" >/dev/null 2>&1; then return 1; fi
        return 0
    fi
    same_job "$1" || return 1
    if launchctl print "system/$1" >/dev/null 2>&1; then
        launchctl bootout "system/$1" || return 1
    fi
    /bin/rm "$file"
}
restore_dns() {
    local id before now
    [[ -e "$BASE/routing" ]] || return 0
    id=$(cat "$BASE/service") || return 1
    is_wifi "$id" || return 1
    before=$(cat "$BASE/original") || return 1
    [[ "$before" == "$AUTO" ]] || return 1
    now=$(wifi_dns) || return 1
    if [[ "$now" == "$LOCAL" ]]; then
        networksetup -setdnsservers Wi-Fi Empty || return 1
        [[ $(wifi_dns) == "$before" ]] || return 1
    elif [[ "$now" != "$before" ]]; then
        say 'Wi-Fi DNS changed since installation. Leaving current settings and resolver intact.'
        return 1
    fi
    say 'Wi-Fi DNS is automatic.'
}
retire() {
    local archive
    own || return 1
    if exists "$DAEMONS/$LABEL.plist"; then same_job "$LABEL" || return 1; fi
    if exists "$DAEMONS/$GUARD.plist"; then same_job "$GUARD" || return 1; fi
    restore_dns || return 1
    drop_job "$GUARD" || return 1
    drop_job "$LABEL" || return 1
    archive="$BASE.retired-$(uuidgen)" || return 1
    if exists "$archive"; then return 1; fi
    mv "$BASE" "$archive" || return 1
    say "Resolver retired. Protected backup kept at $archive."
    say 'App choices and firewall settings are preserved. See the separate undo steps.'
}
guard() {
    own || exit 1
    sleep 150
    if [[ -f "$BASE/pending" ]] && mv "$BASE/pending" "$BASE/timed-out" 2>/dev/null; then
        restore_dns
    fi
}
root_install() {
    local choice=$1 id=$2 ns=$3 dir=$4 hash
    [[ "$EUID" == 0 ]] || fail 'Installer requires administrator consent.'
    personal_mac
    network_ready "$id" "$ns"
    unused
    route_policy "$choice" "$ns"
    IFS= read -r hash
    check_hash "$hash"
    [[ "$dir" =~ ^(/private)?/var/folders/.+/T/mac-privacy\.[a-zA-Z0-9]{8}$ && ! -L "$dir" ]] || fail 'Bad staging path.'
    commit_install "$id" "$dir" "$hash" "$ns"
}
commit_install() {
    local id=$1 dir=$2 hash=$3 ns=$4 n
    mkdir -m 755 "$BASE"
    say 'mac-privacy-v1' > "$BASE/owner"
    TRANSACTION=1
    install -m 755 -o root -g wheel "$SELF" "$BASE/setup.sh"
    mkdir -p "$DATA/data/filters"
    chmod 700 "$DATA"
    say "$id" > "$BASE/service"
    wifi_dns > "$BASE/original"
    [[ $(cat "$BASE/original") == "$AUTO" ]] || fail 'DNS changed during setup.'
    # Verify the final root-owned executable and validate data again before use.
    cat "$dir/AdGuardHome" > "$DATA/AdGuardHome"
    verify "$DATA/AdGuardHome" "$BIN_SHA"
    chmod 700 "$DATA/AdGuardHome"
    cat "$dir/filter" > "$DATA/data/filters/1.txt"
    validate_list "$DATA/data/filters/1.txt"
    config 53 3480 "$hash" > "$DATA/AdGuardHome.yaml"
    "$DATA/AdGuardHome" --no-check-update -w "$DATA" -c "$DATA/AdGuardHome.yaml" --check-config
    load_job "$LABEL"
    healthy 53 3480 || fail 'The final local DNS service did not pass.'
    launchctl print "system/$LABEL" | grep 'state = running' >/dev/null || fail 'Service is not running.'
    network_ready "$id" "$ns"
    : > "$BASE/pending"
    load_job "$GUARD"
    for ((n=0; n<25; n++)); do
        if launchctl print "system/$GUARD" | grep 'state = running' >/dev/null; then break; fi
        sleep 0.2
    done
    (( n < 25 )) || fail 'Recovery job did not start.'
    [[ -f "$BASE/pending" ]] || fail 'Recovery timer expired before DNS switch.'
    network_ready "$id" "$ns"
    : > "$BASE/routing"
    networksetup -setdnsservers Wi-Fi 127.0.0.1 ::1
    for ((n=0; n<6; n++)); do
        if system_dns_ok; then break; fi
        sleep 1
    done
    (( n < 6 )) && [[ $(primary_id) == "$id" ]] || fail 'macOS did not confirm the new route.'
    mv "$BASE/pending" "$BASE/confirmed"
    drop_job "$GUARD" || fail 'Recovery job cleanup failed.'
    TRANSACTION=0
    say 'DNS confirmed. Dashboard at http://127.0.0.1:3480 with username admin.'
    say 'Offline recovery: /bin/bash /Library/MacPrivacy/setup.sh --undo'
}


app_trusted() {
    local path=$1 bundle=$2 team=$3
    # Google ships Finder metadata that the extra strict resource check rejects.
    # Require Apple's recursive signature, publisher, bundle ID and Gatekeeper for both.
    if [[ "$bundle" == com.objective-see.lulu.app ]]; then
        codesign --verify --strict "$path" || return 1
    fi
    [[ -d "$path" && ! -L "$path" ]] &&
        codesign --verify --deep -R="anchor apple generic and identifier \"$bundle\" and certificate leaf[subject.OU] = \"$team\"" "$path" &&
        spctl --assess --type execute "$path"
}
offer_app() {
    local name=$1 url=$2 bundle=$3 team=$4 expected=$5 target="/Applications/$1.app"
    if exists "$target"; then
        say "$name is already present. Keeping your copy and settings."
        return 0
    fi
    if ! ask "Download $name from its publisher and copy the verified app to /Applications?"; then return 0; fi
    [[ -w /Applications ]] || fail 'Applications folder is not writable. Use the official app installer.'
    scratch
    download "$url" "$WORK/app.dmg" 600000000
    if [[ -n "$expected" ]]; then verify "$WORK/app.dmg" "$expected"; fi
    mkdir -p "$WORK/mount"
    hdiutil attach -readonly -nobrowse -noautoopen -mountpoint "$WORK/mount" "$WORK/app.dmg" -quiet
    MOUNT="$WORK/mount"
    app_trusted "$MOUNT/$name.app" "$bundle" "$team" || fail "$name publisher or Gatekeeper verification failed."
    if exists "$target"; then fail "Another $name appeared during setup."; fi
    # Stage in a private folder on the destination volume. Never merge app bundles.
    local dest
    dest=$(mktemp -d /Applications/.mac-privacy.XXXXXXXX)
    ditto "$MOUNT/$name.app" "$dest/$name.app"
    app_trusted "$dest/$name.app" "$bundle" "$team" || fail "Copied app failed verification. Check $dest."
    hdiutil detach "$MOUNT" -quiet
    MOUNT=''
    if exists "$target"; then fail "Another $name appeared. Check $dest."; fi
    mv -n "$dest/$name.app" "$target"
    rmdir "$dest"
    say "Installed $name. Its own permissions still require your approval."
}
apps() {
    local firewall
    personal_mac
    say 'Optional steps • each is independent. Write down old values before changing them.'
    firewall=$("$FW" --getglobalstate)
    if [[ "$firewall" == *'Firewall is disabled'* ]]; then
        if ask 'Turn on the Apple incoming firewall? Your sharing services may prompt for access.'; then
            sudo "$FW" --setglobalstate on
            "$FW" --getglobalstate | grep -i 'firewall is enabled' || fail 'Check System Settings > Network > Firewall.'
        fi
    else
        say "$firewall"
    fi
    say 'LuLu monitors outbound connections. Skip it if another network filter is installed.'
    offer_app LuLu 'https://github.com/objective-see/LuLu/releases/download/v4.6.0/LuLu_4.6.0.dmg' \
        com.objective-see.lulu.app VBG97UB4TA dae17df4829c0974376cba7d4340a6d69f0d54ab02e7f763cac81ba3f735c6f9
    if [[ -d /Applications/LuLu.app ]] && ask 'Open LuLu to review the network extension and filter?'; then
        app_trusted /Applications/LuLu.app com.objective-see.lulu.app VBG97UB4TA || fail 'Check LuLu publisher.'
        open /Applications/LuLu.app
        say 'Approve the extension and filter in macOS only if wanted. Start with Apple, existing apps, DNS and localhost allowed. Leave Block All and Passive Mode off. Review alerts individually.'
    fi
    say 'Chrome is optional. Review https://www.google.com/chrome/ and its terms before installing.'
    offer_app 'Google Chrome' 'https://dl.google.com/chrome/mac/universal/stable/GGRO/googlechrome.dmg' \
        com.google.Chrome EQHXZ8M8AV ''
    if [[ -d '/Applications/Google Chrome.app' ]]; then
        say 'Select your intended regular Chrome profile first. Chrome controls extension permissions.'
        if ask 'Open the official uBlock Origin Lite listing in Chrome?'; then
            app_trusted '/Applications/Google Chrome.app' com.google.Chrome EQHXZ8M8AV || fail 'Check Chrome publisher.'
            open -a '/Applications/Google Chrome.app' "$STORE"
        fi
    fi
    cat <<'GUIDE'
Chrome • manual steps in your chosen regular profile
Review uBlock Origin Lite by Raymond Hill. A new install may ask for access
to all sites. Skip it if uncomfortable. If accepted, restrict access before
browsing. Open Extensions > Manage extensions > uBlock Origin Lite > Details.
Start with Site access set to On click and Basic as the extension default.
Review existing exceptions before changing them. Check EasyPrivacy if offered.

Optional streaming exceptions • no browser permissions are set by this script
On www.primevideo.com and www.youtube.com, open uBlock Origin Lite separately.
Choose Optimal for this website only. Approve read/change access only for
the matching site, then reload. Keep Basic everywhere else. Check that Chrome
shows On specific sites with only those two hosts and test normal playback.
Ads may still appear. To undo, switch each site to Basic and remove its entry
from Site access. Confirm On click when no exceptions remain.

Chrome privacy settings
Settings > Privacy and security > Third-party cookies > Block.
Security > Safe Browsing > Standard or keep Enhanced. Leave stronger settings on.
Review Ad privacy where available. Only after verifying system filtering, decide
whether to turn off Chrome Secure DNS to follow the Mac. In speed mode this
means upstream DNS may be visible to the network. Keep existing exceptions.
Spark Classic users • Settings > General > Privacy > Load Remote Images off.
Other versions may differ. Review in Spark. No mailbox access is needed.
GUIDE
    say 'These app steps require your review. Recheck sign-ins, calls and file sharing.'
}
install_flow() {
    local id ns reply choice
    help_text
    personal_mac
    unused
    id=$(primary_id)
    ns=$(current_server)
    network_ready "$id" "$ns"
    cat <<'CHOICES'
Choose where unblocked DNS requests go. Both choices use normal caching.
1  Encrypted • Cloudflare public DNS over HTTPS, parallel IPv4 and IPv6.
   Cloudflare receives lookups. No plaintext fallback. Local names may fail.
2  Speed • save this network's first DNS server, plus 1.1.1.2 and 1.0.0.2
   as fallbacks. Unencrypted. Network operators may see lookups. That server
   stays fixed on other Wi-Fi networks. Avoid on a travelling laptop.
Enter stops. Preview contacts GitHub, HaGeZi and the selected resolvers.
CHOICES
    printf 'Preview option 1 or 2? '
    IFS= read -r reply
    case "$reply" in
        1) choice=encrypted ;;
        2) choice=speed ;;
        *) say 'Cancelled before downloading.'; return 0 ;;
    esac
    route_policy "$choice" "$ns"
    preview
    say "Selected: $choice. The admin step installs a root launchd service in $BASE."
    say 'It sets Wi-Fi DNS to 127.0.0.1 and ::1 after checks. PRO++ can block legitimate sites.'
    say "Recovery: /bin/bash $BASE/setup.sh --undo"
    if ! ask 'Install this resolver and switch automatic Wi-Fi DNS on this personal Mac?'; then
        say 'Cancelled. No persistent changes.'
        return 0
    fi
    new_password
    network_ready "$id" "$ns"
    say 'macOS will now request your administrator password if needed.'
    sudo -v
    printf '%s\n' "$HASH" | sudo -n /bin/bash -p "$SELF" __install "$choice" "$id" "$ns" "$WORK"
    unset HASH
    say 'DNS installed. Optional app choices are separate. Use --apps to resume them.'
    apps
    health_report
}
main() {
    [[ $# -le 1 || "$1" == __install ]] || fail 'Use one option. See --plan.'
    case "${1:---plan}" in
        --help|-h|--plan) help_text; return ;;
    esac
    [[ $(uname -s) == Darwin ]] || fail 'macOS only.'
    choose_build
    trap cleanup EXIT
    trap 'exit 130' INT TERM HUP
    if [[ $EUID == 0 ]]; then
        case "$1" in
            __install) [[ $# == 5 ]] || fail 'Invalid setup input.'; root_install "$2" "$3" "$4" "$5" ;;
            __recover) guard ;;
            __undo) retire || fail 'Cannot safely restore. Review Wi-Fi DNS and the saved service identity.' ;;
            *) fail 'Run without sudo. The installer requests permission when necessary.' ;;
        esac
        return
    fi
    case "$1" in
        --check) health_report ;;
        --undo)
            tty_only
            if ! exists "$BASE"; then say 'No installation by this tool. Nothing to undo.'; return; fi
            if ask 'Restore automatic Wi-Fi DNS and retire this resolver only?'; then
                sudo /bin/bash -p "$SELF" __undo
            fi ;;
        --preview|--apps|--install)
            [[ $(sw_vers -productVersion | cut -d. -f1) -ge 14 ]] || fail 'Requires macOS 14 or later.'
            case "$1" in
                --preview) route_policy encrypted ''; preview ;;
                --apps) tty_only; apps ;;
                --install) tty_only; install_flow ;;
            esac ;;
        *) fail 'Unknown option. Use --plan.' ;;
    esac
}
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
