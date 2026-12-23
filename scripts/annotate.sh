#!/usr/bin/env bash
# runs a command and, if it fails, shows its errors on the github run page
log=$(mktemp)
"$@" > "$log" 2>&1
code=$?
tail -80 "$log"
if [ $code -ne 0 ]; then
    lines=$(grep -E "error:|Fatal|fatal" "$log" | sort -u | head -20)
    [ -n "$lines" ] || lines=$(tail -25 "$log")
    # github wants newlines written as %0A
    echo "::error::$(printf '%s' "$lines" | sed 's/%/%25/g' | awk '{printf "%s%%0A", $0}')"
fi
exit $code
