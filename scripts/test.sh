#!/bin/zsh
# 시험을 돌린다. Command Line Tools만 있으면 Swift Testing 플러그인을 가끔 못 찾아서 위치를 직접 알려준다.
set -euo pipefail
cd ${0:A:h:h}
plugins=/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing
flags=(--scratch-path .build/test)
if [[ $(xcode-select -p) == /Library/Developer/CommandLineTools && -d $plugins ]]; then
  flags+=(-Xswiftc -plugin-path -Xswiftc $plugins)
fi
swift build --build-tests $flags

# 시험이 멈추면 끝없이 기다리지 않고 실패로 끝낸다. 보통 10초쯤 걸린다.
swift test --skip-build $flags "$@" & tests=$!
{ sleep 60; echo "1분이 지나도 끝나지 않는 시험이 있어서 멈춥니다."; pkill -P $tests; kill $tests } 2>/dev/null & limit=$!
result=0; wait $tests || result=$?
pkill -P $limit; kill $limit 2>/dev/null || true
exit $result
