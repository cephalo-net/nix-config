#!/usr/bin/env bash
# Deterministically pick a status-bar color from this machine's hostname,
# so the same tmux.conf gives every machine a different, stable color.
# Known machines get a fixed color so they can never collide with each
# other; any other hostname falls back to a hash over the remaining palette.
host=$(uname -n)

case "$host" in
  cuttlefish) echo "colour37";  exit 0 ;;
  octopus)    echo "colour160"; exit 0 ;;
  squid)      echo "colour33";  exit 0 ;;
esac

colors=(34 99 165 208 30 166 94)
hash=$(echo "$host" | cksum | cut -d' ' -f1)
idx=$(( hash % ${#colors[@]} ))
echo "colour${colors[$idx]}"
