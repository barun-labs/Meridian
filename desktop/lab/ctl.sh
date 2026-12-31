#!/bin/bash
source "/run/user/$UID/lab.env" 2>/dev/null
cd "$HOME"
exec 2>&1; eval "$(cat)"
