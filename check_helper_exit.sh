#!/bin/sh
set -eu
fixture=$(mktemp)
trap 'rm -f "$fixture"' EXIT
printf '%s\n' '#!/bin/sh' 'echo geometry:10:20:800:600' 'echo exit' > "$fixture"
chmod 700 "$fixture"
NOVR_HELPER_FIXTURE="$fixture" timeout 10s "$1" --headless -debug --script check_helper_exit.gd --quit-after 60
