#!/bin/bash
# items.sh <layout as JSON>: how the bar is laid out, written the way Omarchy's own commands write it.
source "$(command -v omarchy-shell-config)"
commit '.bar.layout = ((.bar.layout // {}) + $layout)' --argjson layout "$1"
