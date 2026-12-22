#!/bin/bash
# 커밋하는 사람의 개인정보가 저장소에 들어가지 않게 막는다.
#   켜기: git config core.hooksPath scripts/hooks
#
# 찾을 말(계정 이름, 이메일, 컴퓨터 이름, 홈 폴더)은 실행할 때 이 맥에서 알아낸다. 그래서 이 파일에는 적혀 있지 않다.
pats=()
add() { local s="${1:-}" min="${2:-5}"; if [ "${#s}" -ge "$min" ]; then pats+=(-e "$s"); fi; }
add "$HOME"
add "$(id -un)"
add "$(id -F 2>/dev/null)" 2
add "$(git config --global user.email)"
add "$(scutil --get LocalHostName 2>/dev/null)"
add "$(scutil --get ComputerName 2>/dev/null)"
# 임시 폴더의 경로에도 계정의 흔적이 있다. 이 파일이 스스로 걸리지 않게 나눠 적는다.
add "/private/""tmp/"
add "/var/""folders/"

shopt -s nocasematch  # IMG_0001.PNG도 그림이다
bad=0
say() { echo "막음: $*" >&2; bad=1; }
has() { LC_ALL=C grep -aqiF "${pats[@]}"; }

case "$1" in
  pre-commit)
    for who in GIT_AUTHOR_IDENT GIT_COMMITTER_IDENT; do
      ident=$(git var $who)
      [[ "$ident" == *'@users.noreply.github.com>'* ]] ||
        say "$who: 이메일이 GitHub의 noreply 주소가 아닙니다. GitHub 설정의 Emails에 나오는 주소를 git config user.email <주소>로 적으세요"
      printf '%s' "${ident%% <*}" | has && say "$who: 이름에 개인정보. git config user.name <공개할 이름>으로 바꾸세요"
    done
    while IFS= read -r -d '' f; do
      printf '%s' "$f" | has && say "파일 이름에 개인정보: $f"
      git show ":$f" | has && say "파일 안에 개인정보: $f"
      case "$f" in
        eval/images/*|docs/images/*)
          # 그림 속에 찍힌 글자는 위의 검사로 알 수 없다. 이 프로젝트의 도구로 읽어서 본다.
          if [ -x dist/shotsearch ]; then
            picture=$(mktemp -t picture).png; git show ":$f" > "$picture"
            if words=$(dist/shotsearch read "$picture"); then printf '%s' "$words" | has && say "그림 속에 개인정보: $f"
            else say "그림을 읽지 못해서 검사하지 못했습니다: $f"; fi
            rm -f "$picture" "${picture%.png}"
          else say "그림을 검사하려면 먼저 ./scripts/make-app.sh를 실행하세요: $f"; fi ;;
        *.png|*.jpg|*.jpeg|*.heic|*.heif|*.tif|*.tiff|*.webp|*.gif|*.bmp|*.svg|*.pdf) say "그림은 eval/images와 docs/images에만 둡니다: $f" ;;
      esac
    done < <(git diff --cached --name-only --diff-filter=ACMR -z)
    ;;
  commit-msg)
    has < "$2" && say "커밋 메시지에 개인정보"
    ;;
  pre-push)
    # --no-verify로 만든 커밋도 여기서 걸린다.
    # git이 올릴 것을 한 줄에 하나씩 준다: 로컬 이름, 로컬 커밋, 원격 이름, 원격 커밋. 지울 때는 로컬 커밋이 0뿐이다.
    while read -r _ tip name _; do
      [ -n "${tip//0/}" ] || continue
      printf '%s' "$name" | has && say "브랜치나 태그의 이름에 개인정보: $name"
      if [ "$(git cat-file -t "$tip")" = tag ]; then
        git cat-file tag "$tip" | has && say "$name: 태그에 개인정보"
        git cat-file tag "$tip" | grep '^tagger ' | grep -qv '@users.noreply.github.com>' && say "$name: noreply가 아닌 이메일"
      fi
      for commit in $(git rev-list "$tip" --not --remotes); do
        git show -s --format='%ae%n%ce' "$commit" | grep -v '@users.noreply.github.com$' | grep -qv '^noreply@github.com$' && say "$commit: noreply가 아닌 이메일"
        git show -s --format='%an%n%cn%n%B' "$commit" | has && say "$commit: 이름이나 메시지에 개인정보"
        LC_ALL=C git grep -aqiF "${pats[@]}" "$commit" -- && say "$commit: 파일 안에 개인정보"
      done
    done
    ;;
esac
exit $bad
