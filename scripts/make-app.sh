#!/bin/zsh
# dist/ScreenshotSearch.app을 만든다. Command Line Tools만 있으면 된다.
# 자기 인증서로 서명하려면: SIGN_ID="인증서 이름" ./scripts/make-app.sh
set -euo pipefail
cd ${0:A:h:h}
swift build -c release
built=$(swift build -c release --show-bin-path)
app=dist/ScreenshotSearch.app

rm -rf $app
mkdir -p $app/Contents/MacOS $app/Contents/Resources
cp $built/ScreenshotSearch $app/Contents/MacOS/
cp $built/shotsearch dist/
cp Support/Info.plist $app/Contents/
# 실행 파일에 남는 빌드한 사람의 폴더 경로를 지운다.
strip -S -x $app/Contents/MacOS/ScreenshotSearch dist/shotsearch 2>/dev/null

if [[ ! -f .build/AppIcon.icns || scripts/icon.swift -nt .build/AppIcon.icns ]]; then
  swift scripts/icon.swift .build/AppIcon.iconset
  iconutil -c icns .build/AppIcon.iconset -o .build/AppIcon.icns
fi
cp .build/AppIcon.icns $app/Contents/Resources/

xattr -cr $app  # Finder나 iCloud가 붙인 표시가 있으면 서명할 수 없다
codesign --force --options runtime --sign "${SIGN_ID:--}" dist/shotsearch $app
codesign --verify --strict $app
echo "만들었습니다: $app"
