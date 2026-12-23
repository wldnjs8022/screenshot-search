# 평가 자료

검색이 얼마나 잘 되는지 재는 데 쓰는 가상 스크린샷 88장과 검색어 126개입니다. 이름, 회사, 전화번호, 주소, 금액은 모두 지어낸 것이고 실제 사람의 화면은 한 장도 없습니다. 실제와 같은 이름이 있다면 우연입니다.

| 파일 | 내용 |
|---|---|
| `images/` | 2배 해상도 PNG 88장. 파일 이름에는 내용이 드러나지 않습니다 |
| `docs.jsonl` | 이미지마다 실제로 그린 글자와 종류 |
| `queries.jsonl` | 검색어, 종류, 정답 이미지 |
| `slips.jsonl` | 한 글쇠를 틀린 검색어 2,242개. 정답을 아는 검색어에서 옆 글쇠를 누르거나 두 글쇠의 순서를 바꾼 것을 빠짐없이 만들었습니다 |
| `ocr.jsonl` | 이 앱이 이미지에서 읽은 글자 |
| `spotlight.jsonl` | 같은 글자를 준 Spotlight의 답 |
| `unseen/` | 검색을 다듬는 데 쓰지 않은 화면 60장의 글자와 검색어 88개 |
| `generator/` | 이미지와 검색어를 만든 코드 |

검색어는 일곱 종류이고, 종류마다 18개입니다.

| 종류 | 뜻 | 예 |
|---|---|---|
| exact | 이미지에 그대로 있는 단어 | 공복 혈당 |
| partial | 단어의 일부, 다른 띄어쓰기 | 요금 표 |
| typo | 덜 친 글자, 맞춤법, 잘못 누른 글쇠, 한/영 실수 | 요금ㅍ, 환률, dhkdlvkdl |
| paraphrase | 뜻은 같고 단어가 다름 | 사이즈 안 맞는 옷 |
| crosslingual | 한국어로 영어 화면을, 또는 그 반대로 | 프로그램 튕김 |
| descriptive | 화면의 종류. 이미지에는 그 단어가 없음 | 논문 |
| visual | 생김새 | 파란 막대그래프 |

뒤의 네 종류는 이미지에 없는 말로 만든 검색어입니다. 글자로만 찾는 지금 버전은 하나도 찾을 수 없습니다. 나중에 뜻으로 찾기를 넣으면 얼마나 나아지는지 재려고 함께 두었습니다.

## 결과

정답이 1위인 검색어 수입니다. 5위 안에 든 수가 다르면 괄호에 적었습니다. 비슷하게 맞은 것끼리는 최근에 찍은 것이 앞에 오므로, 찍은 순서를 바꿔 가며(88장은 30번, 1만 장은 4번) 평균을 냈습니다.

| | exact (18) | partial (18) | typo (18) | 나머지 네 종류 (72) |
|---|---|---|---|---|
| 이 앱, 88장 | 18 | 18 | 17.0 (18) ¹ | 0 |
| 이 앱, 1만 장 ² | 17 | 16 | 11.8 (15) | 0 |
| Spotlight, 88장 ³ | 18 | 16 | 2 | 0 |

1. 3개는 일부 단어만 맞는 것이라 Return을 눌러야 보입니다.
2. 88장에 지어낸 화면 9,912장을 섞었습니다. 같은 단어가 든 다른 화면이 많아져서 정답이 뒤로 밀립니다.
3. 이 앱이 읽은 글자를 텍스트 파일로 주고 `mdfind -interpret`로 물었습니다. 순서를 알려주지 않아서, 순위와 상관없이 답에 정답이 있으면 찾은 것으로 셌습니다. macOS 26.6.2에서 Apple Intelligence를 끄고 쟀습니다. Spotlight 창을 직접 열어 재지는 않았습니다.

### 처음 보는 화면과 검색어

위의 점수는 검색을 다듬는 동안 계속 봤습니다. 그래서 검색을 다 만든 뒤에 다른 자료로 한 번만 더 쟀습니다. 화면과 검색어는 이 앱을 모르는 AI에게 따로 쓰게 했고, 정답을 정하는 규칙은 자료를 보기 전에 정했습니다. 규칙에 맞지 않는 검색어 두 개는 뺐습니다.

| | exact (30) | partial (28) | typo (30) |
|---|---|---|---|
| 88장에 60장을 더해서 | 30 | 28 | 27.4 (28) ¹ |
| 1만 장에 60장을 더해서 | 30 | 26.2 (26.8) | 21.5 (23.2) |

여기서도 typo 가운데 3개는 Return을 눌러야 보입니다. 이미지로 그려서 읽은 것이 아니라 글자를 바로 넣었으므로, 글자를 잘못 읽어서 못 찾는 경우는 빠져 있습니다.

### 한 글쇠를 틀렸을 때

2,242개 가운데 정답이 5위 안에 나오는 비율입니다. 여러 단어 가운데 일부만 맞은 것은 Return을 눌러야 보이므로 따로 적었습니다.

| | 88장 | 1만 장 |
|---|---|---|
| 모두 | 99.2% | 88.1% |
| 그중 바로 보이는 것 | 87.2% | 73.1% |
| 글쇠가 7개 이상인 단어, 바로 보이는 것 | 99.1% | 90.5% |
| 글쇠가 6개 이하인 단어, 바로 보이는 것 | 68.4% | 45.6% |

"모니터"가 글쇠 6개, "영수증"이 8개입니다. 짧은 말은 한 글쇠만 바꿔도 다른 단어가 되므로, 4개 이하면 고치지 않고 8개 이하면 이웃 글쇠나 비슷한 소리로 틀렸을 때만 고칩니다. 이 자료는 이웃 글쇠와 순서로만 틀리게 만든 것이라 그 규칙에 유리합니다.

### 글자 읽기와 속도

글자 읽기는 한글 단어 2,353개 중 2,348개, 영어 1,840개 중 1,836개, 숫자 853개 중 852개가 맞습니다.

1만 장에서 검색 한 번에 걸리는 시간입니다. 검색어 126개를 M5 맥에서 한 글쇠씩 치며 네 번 쟀고, 그중 가장 느린 값을 적었습니다.

| | 중간 | 95% | 가장 느릴 때 |
|---|---|---|---|
| 글쇠를 누를 때마다 | 3ms | 28ms | 64ms |
| 다 치고 멈춰서 오타까지 고칠 때 | 9ms | 39ms | 63ms |

## 숫자를 읽을 때

- 이미지, 검색어, 정답은 모두 이 프로젝트에서 직접 만들었습니다. 다른 사람의 진짜 스크린샷에서는 더 낮을 수 있습니다.
- 종류마다 18개나 30개뿐이라 한두 개 차이는 우연일 수 있습니다.
- 새로 그린 깨끗한 2배 해상도 이미지라 실제 스크린샷보다 글자를 읽기 쉽습니다.
- 일곱 종류의 비율은 실제 사용 비율이 아닙니다. 전체 평균보다 종류별 점수를 보세요.

## 다시 재기

먼저 `./scripts/make-app.sh`로 `dist/shotsearch`를 만듭니다.

```bash
dist/shotsearch eval --orders 30                    # 저장해 둔 글자로 잰 점수
dist/shotsearch eval --images --save eval/ocr.jsonl # 이미지를 다시 읽고 잰 점수
dist/shotsearch eval --queries eval/slips.jsonl     # 한 글쇠를 틀린 검색어
python3 eval/accuracy.py                            # 글자 읽기 정확도
python3 eval/spotlight.py ./spotlight-test          # Spotlight와 비교. 끝나면 폴더를 지웁니다

# 1만 장
python3 eval/generator/filler.py 10000 > .build/many.jsonl
dist/shotsearch eval --text .build/many.jsonl --orders 4
dist/shotsearch eval --text .build/many.jsonl --shuffle 1 --queries eval/slips.jsonl
dist/shotsearch speed --text .build/many.jsonl

# 처음 보는 화면. 1만 장은 ocr.jsonl 대신 .build/many.jsonl을 넣고 --orders 4로 잽니다
cat eval/ocr.jsonl eval/unseen/screens.jsonl > .build/unseen.jsonl
dist/shotsearch eval --text .build/unseen.jsonl --queries eval/unseen/queries.jsonl --orders 30
```

"1위"나 "5위 안" 옆의 "(일부만)"은 그중 Return을 눌러야 보이는 것의 수입니다.

### 내 스크린샷으로 재기

`private/` 폴더는 git에 올라가지 않습니다. 이미지를 `private/images/`에 넣고, `private/queries.jsonl`에 검색어를 한 줄에 하나씩 적습니다. `relevant`는 찾아야 할 이미지의 이름에서 확장자를 뺀 것입니다.

```json
{"id": "1", "text": "환불 규정", "type": "exact", "relevant": ["스크린샷 2026-12-22 오후 9.00.00"]}
```

```bash
dist/shotsearch eval --eval private --images --misses
```

### 자료를 다시 만들기

```bash
swiftc -O eval/generator/*.swift -o .build/gen
.build/gen eval                                      # 이미지와 docs.jsonl
python3 eval/generator/queries.py                    # 검색어
python3 eval/generator/slips.py > eval/slips.jsonl   # 한 글쇠를 틀린 검색어
```
