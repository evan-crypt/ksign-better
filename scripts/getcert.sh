#!/bin/bash
# usage: getcert.sh dir
out="$1"
mkdir -p "$out"

try() {
	rm -f "$out"/server.* "$out/commonName.txt"
	curl -fsSL -m 30 --retry 2 -o "$out/server.crt" "$2" || return 1
	curl -fsSL -m 30 --retry 2 -o "$out/server.pem" "$3" || return 1
	openssl x509 -checkend 86400 -noout -in "$out/server.crt" >/dev/null || return 1
	crt=$(openssl x509 -in "$out/server.crt" -pubkey -noout) || return 1
	key=$(openssl pkey -in "$out/server.pem" -pubout) || return 1
	[ -n "$crt" ] && [ "$crt" = "$key" ] || return 1
	echo "$1" > "$out/commonName.txt"
	echo "Using certificate for $1"
	openssl x509 -in "$out/server.crt" -noout -enddate
}

try 127-0-0-1.local-ip.sh https://local-ip.sh/server.pem https://local-ip.sh/server.key && exit 0
try 127-0-0-1.local-ip.medicmobile.org https://local-ip.medicmobile.org/fullchain https://local-ip.medicmobile.org/key && exit 0

rm -f "$out"/server.* "$out/commonName.txt"
echo "::warning::No valid HTTPS certificate found, the app will fetch one itself"
