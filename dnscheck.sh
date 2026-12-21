#!/bin/bash

# Copyright (c) 2026 Brad Boegler <bradthx@gmail.com>. All rights reserved.

# Defaults can be set here or passed at runtime with CLI options.
DOMAIN="example.com"
NS1_HOST="ns1.example.com"
NS2_HOST="ns2.example.com"
EXPECTED_NS1_IP="203.0.113.10"
EXPECTED_NS2_IP="203.0.113.20"
OPTS="+time=1 +tries=1 +noall +noedns"

usage() {
    cat <<EOF
Usage: $(basename "$0") [options]

Checks NS A record propagation across Verisign gTLD servers and public resolvers.

Options:
  -d, --domain <domain>       Domain to verify
      --ns1-host <hostname>   NS1 hostname to resolve and compare
      --ns2-host <hostname>   NS2 hostname to resolve and compare
      --ns1-ip <ip>           Expected IPv4 address for NS1
      --ns2-ip <ip>           Expected IPv4 address for NS2
  -h, --help                  Show this help

You can set defaults directly in this script or override any value with CLI options.
EOF
}

normalize_fqdn() {
    local host="$1"
    host="${host%.}"
    printf "%s." "$host"
}

parse_args() {
    while [[ $# -gt 0 ]]
    do
        case "$1" in
            -d|--domain)
                if [[ -z "$2" || "$2" == -* ]]
                then
                    echo "Missing value for $1" >&2
                    usage
                    exit 1
                fi
                DOMAIN="$2"
                shift 2
                ;;
            --ns1-host)
                if [[ -z "$2" || "$2" == -* ]]
                then
                    echo "Missing value for $1" >&2
                    usage
                    exit 1
                fi
                NS1_HOST="$2"
                shift 2
                ;;
            --ns2-host)
                if [[ -z "$2" || "$2" == -* ]]
                then
                    echo "Missing value for $1" >&2
                    usage
                    exit 1
                fi
                NS2_HOST="$2"
                shift 2
                ;;
            --ns1-ip)
                if [[ -z "$2" || "$2" == -* ]]
                then
                    echo "Missing value for $1" >&2
                    usage
                    exit 1
                fi
                EXPECTED_NS1_IP="$2"
                shift 2
                ;;
            --ns2-ip)
                if [[ -z "$2" || "$2" == -* ]]
                then
                    echo "Missing value for $1" >&2
                    usage
                    exit 1
                fi
                EXPECTED_NS2_IP="$2"
                shift 2
                ;;
            -h|--help)
                usage
                exit 0
                ;;
            *)
                echo "Unknown option: $1" >&2
                usage
                exit 1
                ;;
        esac
    done
}

print_result() {
    local resolver="$1"
    local ip1="${2:-NO ANSWER}"
    local ip2="${3:-NO ANSWER}"
    local status="?"

    if [[ -n "$EXPECTED_NS1_IP" && -n "$EXPECTED_NS2_IP" ]]
    then
        status="X"
        if [[ "$ip1" == "$EXPECTED_NS1_IP" && "$ip2" == "$EXPECTED_NS2_IP" ]]
        then
            status="✓"
        fi
    fi

    printf "%-42s %-18s %-18s %s\n" \
        "$resolver" "$ip1" "$ip2" "$status"
}

parse_args "$@"

if [[ -z "$DOMAIN" || -z "$NS1_HOST" || -z "$NS2_HOST" ]]
then
    echo "DOMAIN, NS1_HOST, and NS2_HOST must be set." >&2
    usage
    exit 1
fi

NS1_FQDN="$(normalize_fqdn "$NS1_HOST")"
NS2_FQDN="$(normalize_fqdn "$NS2_HOST")"

printf "%-42s %-18s %-18s %s\n" \
    "RESOLVER" "NS1 IP" "NS2 IP" "STATUS"

printf '%80s\n' | tr ' ' '='

# Verisign authoritative TLD servers

for ns in {a..m}
do
    server="$ns.gtld-servers.net"

    result=$(dig @"$server" "$DOMAIN" NS \
        $OPTS +norecurse +additional)

    ip1=$(echo "$result" | awk -v host="$NS1_FQDN" '$1==host && $4=="A" {print $5; exit}')
    ip2=$(echo "$result" | awk -v host="$NS2_FQDN" '$1==host && $4=="A" {print $5; exit}')

    print_result "$server" "$ip1" "$ip2"
done

# Public recursive DNS resolvers

while read -r provider ip
do
    ip1=$(dig @"$ip" "$NS1_HOST" A $OPTS +answer |
        awk '$4=="A" {print $5}')

    ip2=$(dig @"$ip" "$NS2_HOST" A $OPTS +answer |
        awk '$4=="A" {print $5}')

    print_result "$provider ($ip)" "$ip1" "$ip2"

done <<EOF
Google 8.8.8.8
Google 8.8.4.4
Cloudflare 1.1.1.1
Cloudflare 1.0.0.1
Quad9 9.9.9.9
Quad9 149.112.112.112
Cisco-OpenDNS 208.67.222.222
Cisco-OpenDNS 208.67.220.220
AdGuard 94.140.14.140
AdGuard 94.140.14.141
Control-D 76.76.2.0
Control-D 76.76.10.0
CleanBrowsing 185.228.168.9
CleanBrowsing 185.228.169.9
DNS.SB 185.222.222.222
DNS.SB 45.11.45.11
EOF
