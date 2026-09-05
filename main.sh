#!/bin/bash
# Simple Bash script to download and extract the latest GMP snapshot from
# https://gmplib.org/download/snapshot/gmp-next/
# Requires: curl, tar (GNU tar with --zstd support or zstd command)

set -euo pipefail

BASE_URL="https://gmplib.org/download/snapshot/gmp-next"

echo "Fetching directory listing..."
LISTING=$(curl -sL "$BASE_URL/")

# Extract all .tar.zst filenames from the Apache directory listing
# (sort works because filenames contain YYYYMMDDHHMMSS timestamps)
LATEST_FILE=$(echo "$LISTING" | \
    sed -n 's/.*href="\([^"]*\.tar\.zst\)".*/\1/p' | \
    sort | tail -1)

if [[ -z "$LATEST_FILE" ]]; then
    echo "Error: Could not find any .tar.zst file on the server."
    exit 1
fi

echo "Latest GMP snapshot: $LATEST_FILE"
echo "Downloading..."

curl -L -O "$BASE_URL/$LATEST_FILE"

echo "Extracting $LATEST_FILE ..."

# Prefer native tar --zstd (most modern systems); fall back to zstd pipe
if tar --help 2>&1 | grep -q -- "--zstd"; then
    tar --zstd -xf "$LATEST_FILE"
else
    zstd -d -c "$LATEST_FILE" | tar -xf -
fi

echo "Done!"
echo "Extracted directory: $(tar --zstd -tf "$LATEST_FILE" 2>/dev/null | head -n 1 | sed 's:/.*::' || echo "$LATEST_FILE (see contents above)")"

# IsraelGPT was to dumb to write the code below
unlink "$LATEST_FILE"
mv gmp-* /tmp/gmp

tar \
	--directory='/tmp' \
	--create \
	--file=- \
	'gmp' | \
		xz \
			--threads='0' \
			--compress \
			-9 > '/tmp/gmp.tar.xz'

