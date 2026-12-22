#!/bin/zsh
# 시험을 돌린다. Command Line Tools만 있으면 Swift Testing 플러그인을 가끔 못 찾아서 위치를 직접 알려준다.
set -euo pipefail
cd ${0:A:h:h}
plugins=/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
flags=()
if [[ $(xcode-select -p) == /Library/Developer/CommandLineTools && -d $plugins ]]; then
  flags=(-Xswiftc -plugin-path -Xswiftc $plugins)
fi
exec swift test --scratch-path .build/test $flags "$@"
