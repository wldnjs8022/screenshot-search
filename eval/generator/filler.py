"""Fills the evaluation set up to many images with made-up text, to see how much harder searching gets.

    python3 eval/generator/filler.py 10000 > .build/many.jsonl
    dist/shotsearch eval --text .build/many.jsonl --orders 4

The first 88 lines are eval/ocr.jsonl. The rest are random words in the shapes screens have: short lines, prices, dates,
English, code. Every word list was written for this file; nothing is read from the machine.
"""
import bisect, itertools, json, math, random, sys
from pathlib import Path

NOUNS = """
결제 주문 배송 상품 가격 할인 쿠폰 포인트 적립 환불 교환 반품 문의 후기 장바구니 구매 판매 재고 품절 택배 송장 주소 연락처 이름 번호 비밀번호 아이디 계정 로그인 로그아웃 회원 가입 탈퇴 설정 알림 화면
메뉴 버튼 목록 검색 결과 필터 정렬 저장 삭제 수정 편집 복사 붙여넣기 공유 다운로드 업로드 파일 폴더 문서 사진 동영상 이미지 음악 앨범 카메라 갤러리 메모 달력 일정 회의 약속 예약 확인 취소 변경 신청
접수 승인 거절 완료 진행 대기 오류 경고 안내 공지 업데이트 버전 설치 실행 종료 시작 중지 재시작 백업 복원 동기화 연결 해제 네트워크 서버 데이터 데이터베이스 저장소 용량 메모리 속도 성능 배터리 충전 전원
밝기 소리 진동 언어 지역 시간 날짜 요일 오전 오후 어제 오늘 내일 주말 평일 휴일 연휴 방학 학교 학원 수업 강의 교수 학생 과제 시험 성적 등록금 장학금 도서관 논문 발표 보고서 자료 표 그래프 통계 분석
연구 실험 이론 문제 정답 풀이 해설 교재 단원 회사 부서 팀장 과장 대리 사원 대표 직원 채용 면접 이력서 자기소개서 급여 연봉 월급 상여금 세금 보험 연금 계약 계약서 서명 도장 결재 품의 지출 예산 매출
이익 비용 영업 마케팅 광고 고객 상담 거래처 견적서 세금계산서 영수증 은행 통장 계좌 이체 송금 입금 출금 잔액 이자 대출 적금 예금 펀드 주식 환율 달러 카드 한도 청구서 명세서 자동이체 수수료 병원 진료
검사 처방전 약국 약 증상 두통 감기 기침 열 혈압 혈당 체중 운동 헬스장 요가 달리기 산책 식단 칼로리 단백질 비타민 수면 건강 치과 안과 피부과 내과 접종 백신 의사 간호사 환자 여행 항공권 비행기 공항 탑승
수속 여권 비자 호텔 숙소 펜션 체크인 체크아웃 관광 지도 길찾기 경로 버스 지하철 기차 택시 정류장 역 출구 환승 요금 주차 주차장 운전 면허 자동차 자전거 고속도로 휴게소 바다 산 강 호수 섬 해변 캠핑 텐트
날씨 기온 비 눈 바람 미세먼지 습도 우산 태풍 폭염 한파 음식 식당 맛집 메뉴판 커피 카페 디저트 케이크 빵 과자 과일 사과 바나나 딸기 포도 수박 채소 양파 마늘 대파 감자 고구마 당근 배추 김치 찌개 국 밥
라면 국수 냉면 비빔밥 불고기 삼겹살 치킨 피자 햄버거 샐러드 파스타 초밥 회 생선 새우 오징어 달걀 우유 치즈 버터 설탕 소금 간장 고추장 된장 참기름 레시피 재료 조리 냄비 프라이팬 오븐 집 아파트 빌라 원룸
전세 월세 보증금 관리비 이사 부동산 중개 등기 매매 평수 방 거실 주방 욕실 화장실 베란다 침대 소파 책상 의자 옷장 냉장고 세탁기 건조기 에어컨 청소기 전자레인지 텔레비전 모니터 키보드 마우스 노트북 컴퓨터
태블릿 스마트폰 이어폰 스피커 충전기 케이블 어댑터 옷 셔츠 바지 치마 원피스 코트 패딩 신발 운동화 가방 지갑 모자 양말 장갑 목도리 사이즈 색상 재질 세탁 가족 부모님 아버지 어머니 동생 언니 오빠 형 누나
친구 연인 남편 아내 아이 아기 강아지 고양이 생일 선물 결혼 결혼식 청첩장 돌잔치 장례식 모임 동창회 회식 파티 축하 감사 사랑 행복 걱정 고민 추억 영화 드라마 예능 배우 감독 예매 상영관 좌석 공연 콘서트
전시회 박물관 미술관 책 소설 만화 작가 독서 게임 점수 랭킹 아이템 캐릭터 뉴스 기사 신문 정치 경제 사회 문화 스포츠 축구 야구 농구 선수 경기 승리 패배 우승 정부 대통령 국회 선거 투표 법원 판결 경찰
사건 사고 화재 지진 홍수 구조 피해 환경 에너지 전기 가스 수도 요금표 고지서 신고 민원 증명서 주민등록 등본 인감 시청 구청 동사무소 우체국 편지 소포 코드 함수 변수 배열 문자열 객체 클래스 모듈 패키지
라이브러리 프레임워크 배포 빌드 테스트 디버그 로그 커밋 브랜치 병합 충돌 리뷰 이슈 요청 응답 캐시 토큰 인증 권한 암호화 보안 취약점 방화벽 포트 도메인 인증서 컨테이너 클라우드 인스턴스 모델 학습 추론
정확도 손실 가중치 벡터 임베딩 색인 질의 사용자 관리자 운영자 기획 디자인 개발 품질 출시 일정표 마감 목표 전략 방향 의견 제안 결론 요약 참고 첨부 수신 발신 제목 내용 답장 전달 받은편지함 보낸편지함
휴지통 스팸
""".split()
STEMS = """
확인하 신청하 완료하 취소하 변경하 등록하 삭제하 저장하 선택하 입력하 사용하 이용하 시작하 종료하 진행하 준비하 예약하 결제하 주문하 문의하 안내하 제공하 포함하 제외하 추가하 연결하 설정하 실행하 설치하
다운로드하 공유하 참고하 도착하 출발하 필요하 가능하 불가능하 감사하 축하하 반갑 미안하 죄송하 보내 받 가 오 먹 마시 자 일어나 앉 서 걷 뛰 타 내리 사 팔 쓰 읽 듣 말하 보 찾 놓 두 넣 꺼내 열 닫 켜
끄 만들 고치 바꾸 줄이 늘리 올리 내려가 올라가 기다리 만나 헤어지 배우 가르치 알 모르 좋 나쁘 크 작 많 적 높 낮 길 짧 빠르 느리 쉽 어렵 비싸 싸 맛있 재미있 바쁘 피곤하 아프 건강하 행복하 슬프
""".split()
ENDINGS_HA = "합니다 했습니다 해주세요 하세요 하는 한 할 하고 하면 해서 했어요 할게요 하지않습니다 하기 됩니다 되었습니다".split()
ENDINGS = "습니다 었습니다 어요 는 은 을 고 으면 어서 지않다 을까요 기 네요 는데".split()
PARTICLES = [""] * 6 + "을 를 이 가 은 는 의 에 에서 으로 로 와 과 도 만 까지 부터 보다 처럼 에게 한테".split()
ADVERBS = "매우 아주 정말 조금 많이 다시 함께 먼저 바로 곧 이미 아직 항상 자주 가끔 전혀 모두 각각 별도 약 최대 최소 총 매월 매주 매일 현재 이후 이전 다음 지난 이번 그리고 하지만 또는 및 등 단 특히".split()
FAMILY, GIVEN = "김 이 박 최 정 강 조 윤 장 임 한 오 서 신 권 황 안 송 류 홍".split(), "민준 서연 도윤 하은 지호 수아 예준 지우 현우 다은 준서 유진 태윤 소율 은우 채원 시우 가은 건우 나연".split()
PLACES = "서울 부산 대구 인천 광주 대전 울산 세종 수원 성남 용인 고양 창원 청주 전주 천안 강릉 속초 여수 제주 강남 홍대 신촌 잠실 판교 분당 일산 종로 명동 이태원".split()
SYLLABLES = "가나다라마바사아자하거너더러머버서어저허고노도로모보소오조호구누두루무부수우주후기니디리미비시이지히경성진현영정연한산강원유인신대태선별빛달솔"
ENGLISH = """
account action active add address agree airport album alert all allow amount and answer app apply approve april
archive area arrive article ask assign attach audio august average avoid back backup badge bag balance bank battery
beach before begin below best bill block blue board book boot both box branch bread break bridge bright bring browser
bug build bus button buy cable cache calendar call camera cancel car card care cart case cash catch center change
channel charge chart chat check choose city class clean clear click clock close cloud code coffee collect color
comment commit company compare complete confirm connect contact content continue copy corner cost count coupon course
cover create credit current customer daily dark dashboard data date day deadline debug december default delete deliver
demo deploy design desk detail device dinner direct disable discount disk display doctor document done door double
download draft drive drop due early edit email empty enable end engine enter entry error estimate evening event every
example exit expense expire export extra face fail family fast february feedback field file fill filter final find
finish first fix flight floor folder follow food force forget form forward free friday friend from front full game
garden general gift glass goal good grade grant green grid group guest guide half hand happy header health heart heavy
height hello help hidden high history holiday home hotel hour house image import inbox include income index info input
insert install invite invoice issue item january job join july june keep key keyboard kitchen label language large
last late launch layer layout learn leave left length less letter level library license light like limit line link
list little live load local location lock login long lost low lunch machine main make manage manual map march mark
market master match may meal meeting member memory menu merge message meter middle minute missing mobile mode model
monday money monitor month more morning mouse move museum music name near network never new news next night none
normal note notice november number object october offer office often old online only open option orange order other
outside owner page paint paper park part partner party pass paste patch path pause pay pending people percent person
phone photo picture pin place plan plant platform play please point policy pool popular port position post power
practice preview price print privacy private problem process profile progress project prompt public publish purchase
push quality question queue quick quiet quote rain rate reach read ready reason receipt receive recent recipe record
recover red reduce refresh refund region register reject related release reload remind remove rename renew repair
repeat replace reply report request require reserve reset resolve response restart restore result resume return review
right road role room round route row rule run safe sale same sample saturday save scale scan schedule school score
screen scroll search season seat second section secure select sell send september series server service session set
settings setup several shape share sheet ship shoe shop short show side sign silver simple single site size skip sleep
small snow soft sort sound source space speaker special speed spend spring stage standard star start state station
status step stock stop storage store story street strong student style submit subscribe summary summer sunday support
sure swim switch sync system table tag take target task tax team test text thank theme thursday ticket time tip title
today together token tomorrow tool top total touch tour track trade train transfer trash travel trial trip true trust
tuesday turn type under unit unlock until update upgrade upload urgent use user valid value vendor version video view
visit volume wait walk wallet warm warning watch water weather website wednesday week weekend welcome white window
winter wireless wish with word work worker world write wrong year yellow yes yesterday zone zoom
""".split()
CODE = "func let var if else return import struct class enum switch case for while in guard throw try catch async await self nil true false const export function interface type extends new this def print range len None select from where join group order limit insert update delete create index".split()

rng = random.Random(11)
for words in (NOUNS, STEMS, ENGLISH): rng.shuffle(words)

def picker(words):
    """A few words come up often and most of them rarely, as in real text."""
    total = list(itertools.accumulate(1 / (i + 2.7) ** 1.02 for i in range(len(words))))
    return lambda: words[bisect.bisect(total, rng.random() * total[-1])]
common_noun, stem, english_word = picker(NOUNS), picker(STEMS), picker(ENGLISH)

def choose(options):
    """options: (share, function) pairs."""
    point = rng.random() * sum(share for share, _ in options)
    for share, make in options:
        point -= share
        if point < 0: return make()
    return options[-1][1]()

def noun():
    return choose([(17, lambda: common_noun() + common_noun()),
                   (3, lambda: "".join(rng.choices(SYLLABLES, k=rng.choice([2, 3, 3, 4])))),  # invented names: the vocabulary never stops growing
                   (80, common_noun)])

def verb():
    base = stem()
    return base[:-1] + rng.choice(ENDINGS_HA) if base.endswith("하") else base + rng.choice(ENDINGS)

def number():
    return choose([(30, lambda: f"{rng.randint(1, 999)},{rng.randint(0, 9)}00원"), (20, lambda: f"{rng.randint(1, 12)}월 {rng.randint(1, 28)}일"),
                   (15, lambda: f"{rng.randint(0, 23):02d}:{rng.randint(0, 59):02d}"), (10, lambda: f"{rng.randint(1, 100)}%"),
                   (10, lambda: f"2026-{rng.randint(1, 12):02d}-{rng.randint(1, 28):02d}"), (15, lambda: str(rng.randint(1, 99999)))])

def korean():
    return choose([(60, lambda: noun() + rng.choice(PARTICLES)), (18, verb), (8, lambda: rng.choice(ADVERBS)),
                   (4, lambda: rng.choice(FAMILY) + rng.choice(GIVEN) + rng.choice(["", "님"])),
                   (3, lambda: rng.choice(PLACES) + rng.choice(["", "시", "역", "점", "에서"])), (7, number)])

def english():
    return choose([(70, english_word), (16, lambda: english_word().capitalize()), (6, number),
                   (8, lambda: "".join(rng.choices("abcdefghijklmnopqrstuvwxyz", k=rng.randint(4, 9))))])

def source():
    a, b = english_word(), english_word()
    return choose([(40, lambda: rng.choice(CODE)), (10, lambda: f"{a}{b.capitalize()}()"), (10, lambda: f"{a}_{b}"), (10, lambda: f"{a}.{b}"), (10, lambda: f'"{a}"'),
                   (20, lambda: rng.choice(["=", "+=", "==", "->", "{", "}", "()", "[]", "//", "&&"]))])

KINDS = {"korean": (55, [(93, korean), (7, english)]), "mixed": (22, [(55, korean), (45, english)]), "english": (13, [(1, english)]), "code": (10, [(1, source)])}

def screen():
    """One made-up screen: a window or phone, a full page, or a crowded desktop."""
    size = choose([(60, lambda: rng.lognormvariate(math.log(260), 0.55)), (30, lambda: rng.lognormvariate(math.log(900), 0.45)),
                   (10, lambda: rng.lognormvariate(math.log(2500), 0.35))])
    words = rng.choices([mix for _, mix in KINDS.values()], [share for share, _ in KINDS.values()])[0]
    lines = []
    while sum(map(len, lines)) + len(lines) < size:
        lines.append(" ".join(choose(words) for _ in range(max(1, min(int(rng.lognormvariate(1.35, 0.75)), 16)))))
    return lines

real = (Path(__file__).resolve().parent.parent / "ocr.jsonl").read_text(encoding="utf-8").splitlines()
print("\n".join(real))
for i in range(int(sys.argv[1]) - len(real)):
    print(json.dumps({"id": f"filler-{i:06d}", "lines": [{"text": line, "box": [0, 0, 0, 0]} for line in screen()]}, ensure_ascii=False))
