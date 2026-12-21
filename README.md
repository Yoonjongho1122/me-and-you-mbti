# 나와 상대방 조합 MBTI

나와 상대방의 MBTI, 관계 유형(연애·친구·직장)으로 궁합을 보고,
실제 상황을 입력하면 AI가 대응 방법과 답장을 추천해 주는 앱.

## 구조

| 폴더 | 내용 |
|---|---|
| `app/` | Flutter (iOS · Android) |
| `backend/` | Spring Boot (Java 21) |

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
