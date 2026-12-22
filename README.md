# 나와 상대방 조합 MBTI

나와 상대방의 MBTI, 관계 유형(연애·친구·직장)으로 궁합을 보고,
실제 상황을 입력하면 AI가 대응 방법과 답장을 추천해 주는 앱.

## 구조

| 폴더 | 내용 |
|---|---|
| `app/` | Flutter (iOS · Android) |
| `backend/` | Spring Boot (Java 21) |

### backend 패키지

기능(`auth`, `member`, `relationship`, `compatibility`)으로 먼저 나누고, 그 안을 역할로 나눈다.

| 하위 패키지 | 역할 |
|---|---|
| `controller` | HTTP 요청을 받아 서비스를 부른다. 로직은 두지 않는다 |
| `service` | 업무 규칙과 트랜잭션 |
| `repository` | DB 접근 |
| `domain` | 엔티티, enum, 계산 규칙 |
| `dto` | 요청·응답 형식 |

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

# app
cd app && flutter run
```
