#!/usr/bin/env bash
# Builds ATM.cob in a temp dir, feeds scripted sessions on stdin, checks the output.
# Needs GnuCOBOL 3.x (cobc). Run: bash test.sh
set -u
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cobc -x -free ATM.cob -o "$tmp/atm" || { echo "FAIL: compile"; exit 1; }

pass=0 fail=0
run() { printf '%b' "$1" | timeout 5 "$tmp/atm" 2>&1; }
# expect NAME INPUT TEXT [COUNT]: TEXT must appear (COUNT times, if given)
expect() {
    local n; n=$(run "$2" | grep -cF -- "$3")
    if { [ -z "${4:-}" ] && [ "$n" -gt 0 ]; } || [ "$n" = "${4:-x}" ]; then
        pass=$((pass + 1)); echo "ok   $1"
    else
        fail=$((fail + 1)); echo "FAIL $1 (found '$3' $n times)"
    fi
}
# reject NAME INPUT TEXT: TEXT must not appear
reject() {
    if run "$2" | grep -qF -- "$3"; then
        fail=$((fail + 1)); echo "FAIL $1 (found '$3')"
    else
        pass=$((pass + 1)); echo "ok   $1"
    fi
}

W='\n12345\n1111\n'   # idle Enter, then log in as 12345 (opening balance $1,000.50)
D='\n88888\n1985\n'   # idle Enter, then log in as 88888 (opening balance $5,000,000.00)
END='4\n9\n'          # log out, then shut down at the idle screen

expect "deposit 100.00"          "${W}2\n100.00\n${END}" '$1,100.50'
expect "withdraw 50"             "${W}3\n50\n${END}" '$950.50'
expect "deposit 100.5"           "${W}2\n100.5\n${END}" '$1,101.00'
expect "bad amounts refused"     "${W}2\n0\n2\n-5\n2\nabc\n2\n1.005\n2\n99999999\n${END}" 'INVALID AMOUNT.' 5
expect "bad amounts change nothing" "${W}2\n0\n2\n-5\n2\nabc\n2\n1.005\n1\n${END}" '$1,000.50'
reject "10 digits not truncated"  "${W}2\n1000000000\n${END}" 'DEPOSIT SUCCESSFUL.'
expect "88888 balance"           "${D}1\n${END}" '$5,000,000.00'
expect "overflow refused"        "${D}2\n5000000\n${END}" 'AMOUNT EXCEEDS ACCOUNT LIMIT.'
expect "overflow keeps balance"  "${D}2\n5000000\n1\n${END}" '$5,000,000.00'
reject "overflow no success"     "${D}2\n5000000\n${END}" 'DEPOSIT SUCCESSFUL.'
reject "account with junk"       "\n12345XYZ\n1111\n${END}" 'ACCESS GRANTED'
reject "long PIN refused"        "\n12345\n11119999\n${END}" 'ACCESS GRANTED'
F='\n12345\n9999\n'
expect "lockout after 3 failures" "${F}${F}${F}${W}${END}" 'ATM LOCKED'
reject "no login after lockout"  "${F}${F}${F}${W}${END}" 'ACCESS GRANTED'
expect "menu 9 is not shutdown"  "${W}9\n${END}" 'INVALID SELECTION.'
expect "idle 95 is not shutdown" '95\n9\n9\n' 'INVALID ACCOUNT FORMAT.'

echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
