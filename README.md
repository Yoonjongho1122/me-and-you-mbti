# 나와 상대방 조합 MBTI

나와 상대방의 MBTI, 관계 유형(연애·친구·직장)으로 궁합을 보고,
실제 상황을 입력하면 AI가 대응 방법과 답장을 추천해 주는 앱.

## 구조

| 폴더 | 내용 |
|---|---|
| `app/` | Flutter (iOS · Android) |
| `backend/` | Spring Boot (Java 21) |

### backend 패키지

기능(`auth`, `member`, `relationship`, `compatibility`, `consult`)으로 먼저 나누고, 그 안을 역할로 나눈다.

| 하위 패키지 | 역할 |
|---|---|
| `controller` | HTTP 요청을 받아 서비스를 부른다. 로직은 두지 않는다 |
| `service` | 업무 규칙과 트랜잭션 |
| `repository` | DB 접근 |
| `domain` | 엔티티, enum, 계산 규칙 |
| `dto` | 요청·응답 형식 |
| `client` | 외부 API 호출 (`consult`의 Gemini) |

공통 오류 처리는 `common`, 설정은 `config`에 둔다.

## 개발 규칙

- 브랜치: `main` + `feat/*`
- 커밋: `feat:` / `fix:` / `test:` / `chore:` / `docs:`
- 기능마다 PR → `--merge`로 머지 (squash 안 함)
- `.env`·키 파일은 커밋하지 않는다

## 로컬 실행

```bash
# backend (Docker 필요: 로컬 MySQL을 compose.yaml로 자동 실행)
export JWT_SECRET=$(openssl rand -base64 48)
cd backend && ./gradlew bootRun

# 진짜 AI 답변을 쓰려면 bootRun 전에 (안 하면 가짜 답변, 키는 파일이나 커밋에 넣지 않는다)
export LLM_PROVIDER=gemini
read -rs GEMINI_API_KEY && export GEMINI_API_KEY   # 엔터 → 키 붙여넣기 → 엔터

# app (서버를 먼저 켠다. 기본 주소는 iOS localhost:8090, Android 에뮬레이터 10.0.2.2:8090)
cd app && flutter run
# 다른 주소: flutter run --dart-define=API_URL=https://...

# 프리미엄 켜기·끄기 (결제 없이 개발할 때. 서버가 켜져 있을 때)
backend/scripts/dev-premium.sh 가입한이메일
backend/scripts/dev-premium.sh 가입한이메일 off
```

## 결제 시험 (RevenueCat Test Store)

애플·구글 개발자 계정 없이 가짜 결제로 전체 흐름을 볼 수 있다.

1. RevenueCat 프로젝트에 권한(entitlement) `premium`과 월 구독 상품을 만들고, 기본(current) offering의 monthly 패키지에 넣는다.
2. 서버: `sk_`로 시작하는 비밀 키를 환경변수로만 넣는다.

```bash
read -rs REVENUECAT_API_KEY && export REVENUECAT_API_KEY   # 엔터 → 키 붙여넣기 → 엔터
export REVENUECAT_ALLOW_TEST_STORE=true                    # 가짜 결제 인정. 배포 서버에서는 켜지 않는다
```

3. 앱: Test Store 공개 키를 넣고 디버그로 실행한다. 출시 빌드에 이 키를 넣으면 SDK가 앱을 종료한다.

```bash
cd app && flutter run --dart-define=REVENUECAT_KEY=공개키
```

로컬 서버는 알림(웹훅)을 받을 수 없지만, 앱이 구매 직후 `/subscription/sync`를 부르므로 프리미엄은 바로 켜진다.
배포한 뒤에는 알림 서명을 켜고 서명 키를 `REVENUECAT_WEBHOOK_SECRET`에 넣는다.
