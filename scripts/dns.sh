#!/usr/bin/env bash
# █   ▄▀█ █▄▀ █▀ █░█ █▀▄▀█ █ █▄▀ ▄▀█ █▄░█ ▀█▀ ▄▀█
# █▄▄ █▀█ █░█ ▄█ █▀█ █░▀░█ █ █░█ █▀█ █░▀█ ░█░ █▀█
# Lakshmikanta Patra · https://github.com/frontendfixer/dots

set -euo pipefail

case "${1:-}" in
    --apply|--dry-run|--interactive|"") ;;
    *) echo "Usage: $0 [--dry-run|--apply|--interactive]" >&2; exit 2 ;;
esac
# Reuse the original path so existing NextDNS installations are replaced cleanly.
target=/etc/systemd/resolved.conf.d/90-dots-dns.conf
legacy=/etc/systemd/resolved.conf.d/90-dots-nextdns.conf
if [[ -e $legacy || -L $legacy ]]; then
    [[ ! -e $target ]] || { echo "Found both DNS drop-ins. Resolve the conflict first." >&2; exit 1; }
    target=$legacy
fi
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
config="$work/resolved.conf"
read_config() {
    local first=true line
    while IFS= read -r line || [[ -n $line ]]; do
        line=${line%$'\r'}
        [[ $line != END ]] || break
        printf '%s\n' "$line" >> "$work/input"
        if [[ $interactive == false && $first == true && $line =~ ^[[:space:]]*[[:alnum:]] && $line != *"="* ]]; then
            break
        fi
        first=false
    done
    [[ -s $work/input ]] || { echo "No configuration supplied." >&2; return 1; }

}

choose_dns() {
    local choice value
    while true; do
        cat >&2 <<'MENU'

DNS settings
  1) AdGuard  •  Block ads and trackers
  2) AdGuard  •  Family protection
  3) AdGuard  •  Unfiltered
  4) Personal AdGuard device ID or AdGuard link
  5) NextDNS configuration ID
  6) Paste a custom [Resolve] configuration
  7) Show current DNS servers
  0) Exit
MENU
        read -rp "Choose an option [0-7] > " choice || exit 0
        case "$choice" in
            1) value=adguard ;;
            2) value=adguard-family ;;
            3) value=adguard-unfiltered ;;
            4)
                read -rp "AdGuard device ID, hostname or link (Enter to go back) > " value || exit 0
                [[ -n $value ]] || continue
                if [[ $value =~ ^[a-zA-Z0-9-]+$ ]]; then
                    value="adguard:$value"
                elif [[ $value != *adguard-dns.com* && $value != adguard:* ]]; then
                    echo "Expected an AdGuard device ID or link." >&2
                    continue
                fi ;;
            5)
                read -rp "NextDNS ID (Enter to go back) > " value || exit 0
                [[ -n $value ]] || continue
                if [[ ! $value =~ ^[[:xdigit:]]{6}$ ]]; then
                    echo "Enter six hexadecimal characters." >&2
                    continue
                fi ;;
            6)
                echo "Paste your configuration. Type END on its own line to finish." >&2
                if read_config; then return 0; fi
                continue ;;
            7) resolvectl dns || echo "Cannot read current DNS settings." >&2; continue ;;
            0|q|Q) exit 0 ;;
            *) echo "Choose a number from 0 to 7." >&2; continue ;;
        esac
        printf '%s\n' "$value" > "$work/input"
        return 0
    done
}

render_config() {
python3 - "$work/input" > "$config" <<'PYTHON'
import ipaddress
import re
import sys
from pathlib import Path

data = Path(sys.argv[1]).read_text().strip()
# Public AdGuard DNS profiles. Private devices use a separate endpoint.
profiles = {
    "dns": "94.140.14.14 94.140.15.15 2a10:50c0::ad1:ff 2a10:50c0::ad2:ff",
    "family": "94.140.14.15 94.140.15.16 2a10:50c0::bad1:ff 2a10:50c0::bad2:ff",
    "unfiltered": "94.140.14.140 94.140.14.141 2a10:50c0::1:ff 2a10:50c0::2:ff",
}
aliases = {"adguard": "dns", "adguard-family": "family", "adguard-unfiltered": "unfiltered"}
device = r"([a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)"
private = (re.fullmatch("adguard:" + device, data) or
           re.fullmatch(r"https://d\.adguard-dns\.com/dns-query/" + device + "/?", data) or
           re.fullmatch(r"(?:(?:tls|quic)://)?" + device + r"\.d\.adguard-dns\.com(?::853)?/?", data))
public = re.fullmatch(r"(?:(?:tls|quic|https)://)?(dns|family|unfiltered)\.adguard-dns\.com(?::853|/dns-query)?/?", data)
profile = public[1] if public else aliases.get(data)
if private or profile:
    if private:
        host = private[1] + ".d.adguard-dns.com"
        addresses = "94.140.14.49 2a10:50c0::ded:ff"
    else:
        host = profile + ".adguard-dns.com"
        addresses = profiles[profile]
    print("Using AdGuard DNS over TLS (port 853).", file=sys.stderr)
    data = "DNS=" + " ".join(f"{ip}#{host}" for ip in addresses.split())
    data += "\nFallbackDNS=\nDomains=~.\nDNSOverTLS=yes"
elif re.fullmatch(r"[a-fA-F0-9]{6}", data):
    host = data + ".dns.nextdns.io"
    data = f"""DNS=45.90.28.0#{host} 2a07:a8c0::#{host}
DNS=45.90.30.0#{host} 2a07:a8c1::#{host}
Domains=~.
DNSOverTLS=yes"""

def hostname(value):
    return len(value) <= 253 and all(
        re.fullmatch(r"[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?", label)
        for label in value.rstrip(".").split(".")
    )

def server(value):
    address, sep, name = value.partition("#")
    if "%" in address or (sep and not hostname(name)):
        return False
    port = None
    if address.startswith("["):
        match = re.fullmatch(r"\[([0-9a-fA-F:.]+)\]:([0-9]{1,5})", address)
        if not match:
            return False
        address, port = match.groups()
    elif address.count(":") == 1:
        address, port = address.split(":")
    if port is not None and not (re.fullmatch("[0-9]{1,5}", port) and 0 < int(port) <= 65535):
        return False
    try:
        ip = ipaddress.ip_address(address)
    except ValueError:
        return False
    return not (
        ip.is_unspecified or ip.is_multicast or str(ip) in ("127.0.0.53", "127.0.0.54")
    )

lists = {"DNS": [], "FallbackDNS": [], "Domains": []}
modes = {"DNSOverTLS": ("yes", "no", "opportunistic"),
         "DNSSEC": ("yes", "no", "allow-downgrade"),
         "Cache": ("yes", "no", "no-negative"),
         "LLMNR": ("yes", "no", "resolve"), "MulticastDNS": ("yes", "no", "resolve")}
settings = {}
seen = set()
for number, raw in enumerate(data.splitlines(), 1):
    line = raw.strip()
    if not line or line.startswith(("#", ";")) or line == "[Resolve]":
        continue
    key, sep, value = (part.strip() for part in line.partition("="))
    if sep and key in lists:
        seen.add(key)
        if not value:
            lists[key].clear()
        for token in value.split():
            valid = (token == "~." or hostname(token.removeprefix("~"))) if key == "Domains" else server(token)
            if not valid:
                sys.exit(f"Invalid {key} on line {number}")
            lists[key].append(token)
    elif sep and value in modes.get(key, ()):
        settings[key] = value
    else:
        sys.exit(f"Unsupported directive or value on line {number}")
if not lists["DNS"]:
    sys.exit("Provide at least one DNS= server address.")
print("[Resolve]")
for key, values in lists.items():
    if key in seen:
        print(key + "=")
        for value in values:
            print(f"{key}={value}")
for key, value in settings.items():
    print(f"{key}={value}")
PYTHON

}

nm=/etc/NetworkManager/conf.d/20-omarchy-dns.conf
sync_nm=false
if [[ -f $nm ]]; then
    sync_nm=true
    cp -- "$nm" "$work/original-nm"
fi

prepare_nm() {
    # Omarchy reads the global address list before consulting resolved.conf.
    # TLS identities and ports belong only in the resolved drop-in.
    local servers
    servers=$(sed -nE '/^DNS=./ { s/^DNS=//; s/#.*//; s/^\[([^]]+)\]:[0-9]+$/\1/; s/^([0-9.]+):[0-9]+$/\1/; p; }' "$config" | paste -sd,)
    awk -v servers="$servers" '
        /^\[/ { global = ($0 == "[global-dns-domain-*]") }
        global && /^servers=/ { print "servers=" servers; count++; next }
        { print }
        END { if (count != 1) exit 1 }
    ' "$work/original-nm" > "$work/nm" || {
        echo "Unexpected Omarchy NetworkManager configuration. No changes made." >&2
        exit 1
    }
    echo "Omarchy global DNS servers: $servers"
}

interactive=false
if [[ -t 0 || ${1:-} == --interactive ]]; then interactive=true; fi
while true; do
    : > "$work/input"
    if $interactive; then choose_dns; else read_config; fi
    if ! render_config; then
        if $interactive; then continue; fi
        exit 1
    fi
    echo "Proposed $target"
    cat "$config"
    if $sync_nm; then prepare_nm; fi
    if ! grep -q '^FallbackDNS=' "$config"; then
        echo "Existing fallback DNS settings remain in effect."
    fi
    [[ ${1:-} != --dry-run ]] || exit 0
    [[ ${1:-} != --apply ]] || break
    prompt="Install and restart systemd-resolved? [y/N] "
    if $interactive; then prompt="Apply and restart systemd-resolved? [y/N/b to go back] "; fi
    read -rp "$prompt" answer || exit 0
    case "${answer,,}" in
        y|yes) break ;;
        b|back) if $interactive; then continue; fi; exit 0 ;;
        *) echo "No changes made."; exit 0 ;;
    esac
done

sudo install -d -m 0755 /etc/systemd/resolved.conf.d
if $sync_nm && { sudo test -L "$nm" || ! sudo cmp -s "$work/original-nm" "$nm"; }; then
    echo "NetworkManager configuration changed or is symlinked. Stopping." >&2
    exit 1
fi
if sudo test -L "$target"; then
    echo "Refusing a symlinked DNS file." >&2
    exit 1
fi
if sudo cmp -s "$config" "$target" && { ! $sync_nm || sudo cmp -s "$work/nm" "$nm"; }; then
    echo "DNS configuration already matches."
    exit 0
fi
sudo mkdir -p /var/backups
backup=$(sudo mktemp -d /var/backups/dots-dns-XXXXXXXX)
echo "Recovery directory: $backup"
if sudo test -e "$target"; then
    sudo cp -a -- "$target" "$backup/previous"
else
    sudo touch "$backup/previously-absent"
fi
if $sync_nm; then
    sudo cp -a -- "$nm" "$backup/networkmanager.conf"
fi

activate_dns() {
    if $sync_nm; then sudo nmcli general reload conf || return 1; fi
    sudo systemctl restart systemd-resolved || return 1
    if $sync_nm; then sudo nmcli general reload dns-full || return 1; fi
    resolvectl dns
}

if ! sudo install -m 0644 "$config" "$target" ||
   { $sync_nm && ! sudo install -m 0644 "$work/nm" "$nm"; } ||
   ! activate_dns; then
    if $sync_nm; then sudo cp -a -- "$backup/networkmanager.conf" "$nm"; fi
    if sudo test -f "$backup/previous"; then
        sudo cp -a -- "$backup/previous" "$target"
    else
        sudo rm -f -- "$target"
    fi
    echo "DNS file change reverted." >&2
    activate_dns || echo "Check DNS service status after rollback." >&2
    exit 1
fi
echo "DNS configuration installed. Check effective settings with resolvectl status."
