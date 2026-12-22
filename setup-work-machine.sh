#!/usr/bin/env bash
# Run once on work machines to set machine-specific env vars.
# This machine will be treated as a work machine (no bind_to_monitor in GlazeWM).

set -euo pipefail

ZSHENV="$HOME/.zshenv"

if grep -q "GLAZEWM_MACHINE" "$ZSHENV" 2>/dev/null; then
    echo "GLAZEWM_MACHINE already set in $ZSHENV — edit manually if needed"
else
    printf '\nexport GLAZEWM_MACHINE=work\n' >> "$ZSHENV"
    echo "Added GLAZEWM_MACHINE=work to $ZSHENV"
fi
