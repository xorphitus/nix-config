#!/usr/bin/env bash

set -euo pipefail

command="$1"

message=""

if [ "$command" = "ask" ]; then
    message="Claude Code needs approval."
else
    message="Claude Code has completed a task."
fi

case "$(uname -s)" in
    Linux*)
        notify-send "$message"
        ;;
    Darwin*)
        osascript -e "display notification \"$message\" with title \"Claude Code\""
        ;;
esac
