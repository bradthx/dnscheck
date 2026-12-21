# DNS Check

Author: Brad Boegler <bradthx@gmail.com>

Copyright (c) 2026 Brad Boegler <bradthx@gmail.com>

I use this script to verify DNS propagation for my NS host records across two groups of resolvers:

1. Verisign gTLD authoritative servers (a.gtld-servers.net through m.gtld-servers.net)
2. A set of public recursive resolvers across the internet

The script queries NS related A records for two hostnames and compares the returned IP addresses to expected values.

## What it checks

1. TLD path: asks each Verisign server for domain NS data and reads additional section A records for your NS hosts
2. Recursive path: asks public resolvers directly for A records of your NS hosts
3. Match status: prints a pass mark when both returned IPs match your expected values

## Configure values

You can configure values in two ways.

1. Edit defaults in dnscheck.sh
2. Pass values at runtime with CLI options

Default variables in the script:

1. DOMAIN
2. NS1_HOST
3. NS2_HOST
4. EXPECTED_NS1_IP
5. EXPECTED_NS2_IP

## Usage

Run with script defaults:

bash dnscheck.sh

Run with runtime options:

bash dnscheck.sh --domain example.com --ns1-host ns1.example.com --ns2-host ns2.example.com --ns1-ip 203.0.113.10 --ns2-ip 203.0.113.20

Show help:

bash dnscheck.sh --help

## Output

The script prints one row per resolver with:

1. Resolver name
2. NS1 IP answer
3. NS2 IP answer
4. Status

Status values:

1. ✓ means both returned IPs match the expected values
2. X means one or both values do not match
3. ? means expected values are not set

## Requirements

1. bash
2. dig
3. awk

## License

MIT. See LICENSE.
