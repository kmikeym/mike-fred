#!/usr/bin/env bash
# mike-fred-rescuetime-watch.sh
# The daily caller the health check never had. launchd runs this every morning on
# the laptop Mike works on (see launchd/com.kmikeym.rescuetime-watch.plist).
#
# Why: RescueTime stopped silently twice in 2026 (Jul 14 to 21, and from the Dec 10
# laptop switch). Both times the health check existed and nothing called it.
#
# What it does, in order:
#   1. If the RescueTime app is not running, start it. A stopped app is the usual
#      cause and the cheapest fix.
#   2. Run mike-fred-rescuetime-healthcheck.sh.
#   3. Append one dated line to ~/Library/Logs/mike-fred/rescuetime-watch.log.
#   4. If the data is stale or the check errored, put a dialog on screen that stays
#      until Mike dismisses it. A banner is too easy to miss; that is the lesson.
#
# It never edits a CSV and never talks to anything but RescueTime's API.
# Run by hand any time:  ./scripts/mike-fred-rescuetime-watch.sh
#   MIKE_FRED_RT_QUIET=1  skips the dialog (for testing).

set -uo pipefail
REPO="$(cd "$(dirname "$0")/.." && pwd)"
LOGDIR="$HOME/Library/Logs/mike-fred"
LOG="$LOGDIR/rescuetime-watch.log"
mkdir -p "$LOGDIR"
stamp="$(date '+%Y-%m-%d %H:%M')"

started=""
if ! pgrep -xq RescueTime; then
  if [ -d /Applications/RescueTime.app ]; then
    open -g -a RescueTime && started=" (app was not running; started it)"
  else
    started=" (RescueTime.app is NOT INSTALLED on this machine)"
  fi
fi

out="$("$REPO/scripts/mike-fred-rescuetime-healthcheck.sh" 2>&1)"
code=$?
echo "$stamp exit=$code $out$started" >> "$LOG"
echo "$out$started"

if [ "$code" -ne 0 ] && [ -z "${MIKE_FRED_RT_QUIET:-}" ]; then
  msg="$(printf '%s' "$out$started" | tr -d '"\\' | cut -c1-300)"
  /usr/bin/osascript -e "display dialog \"RescueTime is not logging.\n\n$msg\n\nOpen RescueTime from the menu bar and check it is signed in. The Productivity number on mike.quarterly.systems is built from it.\" with title \"MIKE FRED: RescueTime check\" buttons {\"OK\"} default button 1 with icon caution" >/dev/null 2>&1 &
fi
exit "$code"
