#!/bin/bash
# qml.sh <plugin dir> <out.qtd> '<commands in the lab>' [ready]: which bindings and functions the shell runs meanwhile, by Qt's
# own profiler. The debug port it needs would be open to the whole network: so the lab gets none (LAB_ALONE).
cd "$(dirname "$(readlink -f "$0")")"; export LAB_ID=${LAB_ID:-qml}
LAB_ALONE=1 LAB_ARGS="--debug 39777" ./lab up "$1" >/dev/null 2>&1; sleep 8
./lab sh "$3"
./lab sh "{ sleep 1.2; $3; $3; $3; echo r; sleep 1.5; echo "f $PWD/shots/x.qtd"; sleep 1.5; echo q; echo y; } | timeout 40 /usr/lib/qt6/bin/qmlprofiler --attach 127.0.0.1 --port 39777 --record on --interactive" >"$PWD/shots/qml.log" 2>&1
mv shots/x.qtd "$2"; ./lab down
