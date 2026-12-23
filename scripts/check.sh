#!/bin/zsh
# 올리기 전에 한 번에 확인한다: 시험, 점수, 앱 부품, 네트워크를 쓰지 않는다는 약속.
set -euo pipefail
cd ${0:A:h:h}
mkdir -p .build

# 서로 상관없는 일은 동시에 하고, 하나라도 실패하면 그 기록을 보여주고 멈춘다.
together() {
  local -a jobs names; local name command failed=0
  for name command in "$@"; do ${(z)command} > .build/check-$name.log 2>&1 & jobs+=($!); names+=($name); done
  for i in {1..$#jobs}; do
    if wait $jobs[i]; then echo "통과: $names[i]"; else echo "실패: $names[i]"; cat .build/check-$names[i].log; failed=1; fi
  done
  return $failed
}
together 시험 "./scripts/test.sh" 앱 "./scripts/make-app.sh"
together 점수 "dist/shotsearch eval" 부품 "dist/ScreenshotSearch.app/Contents/MacOS/ScreenshotSearch --self-test eval .build/pictures"
cat .build/check-점수.log

# curl을 켜거나 주소를 조각내어 이으면 만든 파일에는 흔적이 남지 않는다. 그래서 소스부터 본다.
if grep -rnE 'URL\(string|URLComponents|URLRequest|URLSession|NSURL\(|AsyncImage|NWConnection|NetService|import +(Network|WebKit|CFNetwork)|CFStream|CFHTTP|socket\(|://|curl' Sources; then
  echo "네트워크를 쓰는 것으로 보이는 코드가 있습니다."; exit 1
fi
for binary in dist/shotsearch dist/ScreenshotSearch.app/Contents/MacOS/ScreenshotSearch; do
  # Data(contentsOf:)에 웹 주소를 주는 것은 파일을 여는 것과 기호가 같다. 그래서 쓰는 프레임워크와 들어 있는 주소도 본다. 애플 주소는 서명 인증서에 들어간다.
  if { nm -u $binary; otool -L $binary; strings -a $binary } | grep -v 'apple\.com' | grep -E '_(socket|connect|getaddrinfo|nw_.*|CFSocket.*|CFStreamCreatePairWithSocket.*|OBJC_CLASS_\$_NSURL(Session|Connection|Download).*|\$s7Network.*)$|/(WebKit|Network|CFNetwork)\.framework/|(https?|wss?|ftp)://'; then
    echo "네트워크를 쓰는 코드가 있습니다: $binary"; exit 1
  fi
  if LC_ALL=C grep -aqF "$HOME" $binary; then echo "빌드한 사람의 폴더 경로가 들어 있습니다: $binary"; exit 1; fi
done
echo "네트워크 코드와 개인 경로가 없습니다."
