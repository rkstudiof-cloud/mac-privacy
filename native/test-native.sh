#!/bin/bash
# Exercise the production install and removal bridge in a disposable directory,
# without contacting any privileged API, network service, or real user setting.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $EUID -ne 0 && $(uname -s) == Darwin ]]
tmp=$(mktemp -d "${TMPDIR:-/tmp}/aagam-test.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Fixture.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp setup.sh "$app/Resources/"
sed -n '/^sudo() /,/^fixture success$/p' test.sh > "$tmp/fixtures"
cat >> "$tmp/fixtures" <<'MOCK'
unused() { :; }
personal_mac() { :; }
current_server() { say 192.168.1.1; }
fetch_resolver() { WORK="$sim/input"; }
MOCK
cat > "$tmp/main.swift" <<'SWIFT'
import Foundation
do {
    let fixtures = try String(contentsOfFile:CommandLine.arguments[1],encoding:.utf8)
    let key=UUID().uuidString
    let plan=try Engine.script(.install,password:key)
    let undo=try Engine.script(.remove)
    guard !plan.contains(key), plan.contains("commit_install"), undo.contains("retire"),
          fixtures.contains("networksetup()"),fixtures.contains("launchctl()") else {exit(2)}
    let fixture = plan.components(separatedBy:"[[ \"$EUID\"")[0] + """
    [[ $EUID -ne 0 ]] || exit 1
    sandbox=$(mktemp -d)
    """ + "\n" + fixtures + "\n" + "personal_mac\n" + plan.components(separatedBy:"personal_mac\n").last! + "\n" + """
    [[ "$BASE" == "$sandbox"/* && $(wifi_dns) == "$LOCAL" && -e "$BASE/confirmed" ]]
    """ + "\n" + undo.components(separatedBy:"trap 'exit 130' INT TERM HUP\n").last! + "\n" + """
    [[ $(wifi_dns) == "$AUTO" && ! -e "$BASE" ]]
    rm -rf "$sandbox"
    echo COMPLETE
    """
    let transport=String(decoding:Engine.approval(fixture),as:UTF8.self)
        .replacingOccurrences(of:" with administrator privileges",with:"")
    guard !transport.contains("administrator privileges") else {exit(2)}
    let output=try Engine.process("/usr/bin/osascript",["-"],stdin:Data(transport.utf8))
    guard output.hasSuffix("COMPLETE") else {exit(3)}
    print("PASS native install and undo through unprivileged test transport")
} catch { print(error.localizedDescription); exit(1) }
SWIFT
swiftc native/Actions.swift "$tmp/main.swift" -o "$app/MacOS/test"
"$app/MacOS/test" "$tmp/fixtures"
printf '\n' >> "$app/Resources/setup.sh"
if "$app/MacOS/test" "$tmp/fixtures"; then exit 1; fi
echo 'PASS altered resource rejected'
