#!/bin/sh
# 로컬 DB에서 회원을 프리미엄으로 바꾼다. 결제(7주차)가 생기기 전까지 개발할 때만 쓴다.
# 사용법: backend/scripts/dev-premium.sh 이메일 [off]
set -eu
cd "$(dirname "$0")/.."

email=${1:?"사용법: $0 이메일 [off]"}
# SQL에 그대로 들어가므로 이메일에 쓰는 글자만 받는다.
case $email in
  *[!A-Za-z0-9@._+-]*) echo "이메일 형식이 아니에요: $email" >&2; exit 1 ;;
esac
until="'2099-01-01'"
[ "${2:-on}" = off ] && until=NULL

changed=$(docker compose exec -T -e MYSQL_PWD=local-dev-only mysql mysql -N -umeandyou meandyou \
  -e "update members set premium_until = $until where email = lower('$email'); select count(*) from members where email = lower('$email');")
[ "$changed" = 1 ] || { echo "가입한 회원이 없어요: $email" >&2; exit 1; }
echo "완료: $email 프리미엄 ${2:-on}. 앱 홈 화면을 아래로 당겨 새로고침하세요."
