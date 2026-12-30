#!/usr/bin/env bash
# Anyone can download the artifacts of a public repository, so a job with a one-time key keeps its logo and film encrypted with it.
# Usage: seal.sh close|open <token file> <file>...   Without a key it does nothing.
set -euo pipefail
what="$1" token="$2"; shift 2
[ -s "$token" ] || exit 0
for f in "$@"; do
  if [ "$what" = close ]; then openssl enc -aes-256-cbc -pbkdf2 -iter 200000 -salt -pass "file:$token" -in "$f" -out "$f.tmp"
  else openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass "file:$token" -in "$f" -out "$f.tmp"; fi
  mv "$f.tmp" "$f"
done
