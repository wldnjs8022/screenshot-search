# 스크린샷 검색

스크린샷 속 글자로 스크린샷을 찾는 맥 앱입니다. 한글을 덜 치거나 한/영 키를 잘못 눌러도 찾고, 오타도 대부분 고쳐서 찾습니다. 모든 처리는 맥 안에서 끝나고 네트워크를 쓰지 않습니다.

![dhkdlvkdl이라고 쳐도 와이파이 비밀번호를 적은 메모를 찾는다](docs/images/layout.png)

그림의 스크린샷은 모두 지어낸 것입니다.

| 이렇게 쳐도 | 이것을 찾습니다 |
|---|---|
| 요금ㅍ | 요금표 (치는 중) |
| 내시경 | 위내시경 |
| 요금 표 | 요금표 |
| dhkdlvkdl | 와이파이 |
| 김치찌게 | 김치찌개 |
| wifi, gpt4 | Wi-Fi, GPT-4 |
| 01012345678 | 010-1234-5678 |

**화면에 적힌 글자로만 찾습니다.** "파란 그래프"처럼 생김새로 찾거나, 한국어로 영어 화면을 찾지는 못합니다. 무엇을 얼마나 찾는지는 [평가 결과](eval/README.md)에, 왜 이렇게 만들었는지는 [계획](PLAN.md)에 있습니다.

## 설치

macOS 26 이상과 Command Line Tools가 필요합니다. Xcode는 없어도 됩니다. M5 맥, macOS 26.6.2, Swift 6.4(SDK 26.5와 27.0)에서만 시험했습니다.

```bash
xcode-select --install   # Command Line Tools가 없을 때만
git clone https://github.com/wldnjs8022/screenshot-search.git
cd screenshot-search
./scripts/make-app.sh
cp -R dist/ScreenshotSearch.app /Applications/
open /Applications/ScreenshotSearch.app
```

처음 켜면 설정 창이 열립니다. 스크린샷이 저장되는 폴더를 고르면 읽기 시작합니다. 빌드한 뒤 첫 장은 5초쯤, 그다음부터는 한 장에 0.3초쯤 걸리고, 읽는 동안에도 검색할 수 있습니다. 고른 폴더의 하위 폴더는 보지 않습니다. 외장 디스크의 폴더도 되고, 디스크를 빼면 전에 읽은 글자로 찾습니다.

새 버전으로 바꿀 때는 메뉴 막대에서 앱을 먼저 종료합니다. 켜져 있는 앱 위에 덮어쓰면 앱이 꺼지고, 새로 복사한 앱도 한동안 열리지 않습니다. 읽은 글자는 그대로 남습니다.

```bash
git pull
./scripts/make-app.sh
rm -r /Applications/ScreenshotSearch.app
cp -R dist/ScreenshotSearch.app /Applications/
open /Applications/ScreenshotSearch.app
```

## 쓰기

⌃⇧⌘2를 누르면 검색창이 뜹니다. 단축키는 설정에서 바꿀 수 있습니다.

| 키 | 하는 일 |
|---|---|
| ↑ ↓ | 고르기 |
| Return | 열기. 일부 단어만 맞는 결과가 숨어 있으면 보여주기 |
| ⌘Return | Finder에서 보기 |
| ⌘C | 이미지 복사 |
| ⌥⌘C | 이미지 속 글자 모두 복사 |
| ⌘, | 설정 |
| Esc | 검색어 지우기, 한 번 더 누르면 닫기 |

미리보기에서 줄을 누르면 그 줄만 복사합니다. 결과를 다른 앱으로 끌어다 놓을 수도 있습니다.

새로 찍은 스크린샷은 파일로 저장된 뒤 1초쯤이면 검색됩니다. macOS는 화면 모서리의 작은 미리보기가 사라져야 파일을 저장합니다.

## 개인정보

- 네트워크를 쓰는 코드가 없습니다. 사용 통계도 없습니다.
- 고른 폴더만 읽고, 스크린샷 파일은 고치거나 지우지 않습니다.
- 읽은 글자는 `~/Library/Application Support/ScreenshotSearch`에 암호화하지 않고 저장합니다. 이 맥의 다른 계정은 읽을 수 없지만, **내 계정에서 실행하는 다른 앱은 읽을 수 있습니다.** Time Machine 백업에서는 뺍니다.
- 스크린샷을 지우면 읽은 글자도 지웁니다. 앱이 꺼져 있었으면 다음에 켤 때 지웁니다. 폴더를 통째로 지우거나 옮겼으면 설정에서 그 폴더를 빼야 지워집니다.
- 복사한 것은 보통의 클립보드에 들어갑니다. 유니버설 클립보드를 켜 두었으면 가까이 있는 내 다른 Apple 기기에서도 붙여 넣을 수 있습니다.

## 찾지 못하는 것

- 화면에 없는 말. 뜻이 같은 다른 단어, 다른 언어, 생김새
- 두 글자 단어처럼 짧은 말에서 난 오타. 한 글쇠만 바꿔도 다른 단어가 되어서 고치지 않을 때가 많습니다
- 숫자의 오타. 다른 주문번호나 금액을 보여주지 않으려고 고치지 않습니다
- 파일로 저장하지 않고 클립보드에만 복사한 화면
- iCloud에만 있고 맥에 내려받지 않은 이미지

## 지우기

1. 설정에서 "로그인할 때 열기"를 끄고 "모두 지우기…"를 누릅니다. 앱만 버리면 읽은 글자가 남습니다.
2. 메뉴 막대에서 앱을 종료하고, 응용 프로그램 폴더의 앱을 휴지통에 넣습니다.
3. 남은 빈 색인과 설정까지 지우려면 아래 명령을 실행합니다.

```bash
rm -r ~/Library/Application\ Support/ScreenshotSearch
```

```bash
defaults delete local.screenshot-search
```

## 고치려면

```bash
./scripts/test.sh                           # 시험
./scripts/test.sh --filter HangulTests      # 시험 하나만
./scripts/check.sh                          # 시험, 점수, 앱 자체 점검, 네트워크 코드 검사
git config core.hooksPath scripts/hooks     # 커밋에 내 이름, 이메일, 폴더 경로가 들어가지 않게 막기
```

다시 빌드하면 macOS가 다른 앱으로 보고 폴더 권한을 다시 물을 수 있습니다. 키체인 접근에서 코드 서명용 자체 서명 인증서를 만들고 `SIGN_ID="인증서 이름" ./scripts/make-app.sh`로 빌드하면 피할 수 있을 것으로 보지만, 아직 시험하지 않았습니다. 인증서 이름은 앱에 들어가므로 본명을 쓰지 마세요.

진짜 스크린샷이나 거기서 읽은 글자는 저장소에 올리지 않습니다. 시험할 때는 `private/` 폴더에 두면 git이 무시합니다.

---

**In English:** a macOS menu bar app that finds your screenshots by the text in them. Built for Korean: it copes with half-typed syllables, the wrong input source and most typos, and works for English too. Everything stays on your Mac, with no server and no network code. It needs macOS 26 and the Command Line Tools; build it with `./scripts/make-app.sh`. The interface is in Korean.
