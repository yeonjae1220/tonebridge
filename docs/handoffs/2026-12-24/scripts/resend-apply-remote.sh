#!/usr/bin/env bash
# lenovo 에서 root 로 실행된다. Resend API 키는 stdin 으로만 받는다(인자·환경변수·로그에 남기지 않는다).
# DRY_RUN=1 이면 서버 검증만 하고 Secret 을 바꾸지 않는다.
set -euo pipefail
umask 077

NS=tonebridge
SECRET=tonebridge-mail
MIN_KEY_LENGTH=20

KEY="$(cat)"
if [ "${#KEY}" -lt "$MIN_KEY_LENGTH" ] || [ "${KEY#re_}" = "$KEY" ]; then
  echo "중단: 입력이 Resend API 키 형식(re_ 로 시작, ${MIN_KEY_LENGTH}자 이상)이 아닙니다. 아무것도 바꾸지 않았습니다." >&2
  exit 1
fi
case "$KEY" in *[[:space:]]*)
  echo "중단: 키에 공백·줄바꿈이 섞여 있습니다. 아무것도 바꾸지 않았습니다." >&2
  exit 1 ;;
esac

b64() { printf '%s' "$1" | base64 -w0; }

PATCH="$(mktemp)"
trap 'shred -u "$PATCH" 2>/dev/null || rm -f "$PATCH"' EXIT

printf '{"data":{"MAIL_HOST":"%s","MAIL_PORT":"%s","MAIL_USERNAME":"%s","MAIL_FROM":"%s","MAIL_PASSWORD":"%s"}}\n' \
  "$(b64 smtp.resend.com)" "$(b64 587)" "$(b64 resend)" "$(b64 no-reply@mungji.com)" "$(b64 "$KEY")" > "$PATCH"

DRY_ARGS=()
if [ "${DRY_RUN:-0}" = "1" ]; then DRY_ARGS=(--dry-run=server); fi

kubectl patch secret "$SECRET" -n "$NS" --type merge --patch-file "$PATCH" "${DRY_ARGS[@]}" >/dev/null

if [ "${DRY_RUN:-0}" = "1" ]; then
  echo "DRY-RUN 통과: 패치 형식이 유효합니다. Secret 은 바뀌지 않았습니다."
  exit 0
fi

echo "적용 완료:"
for k in MAIL_HOST MAIL_PORT MAIL_USERNAME MAIL_FROM REPORT_ALERT_TO; do
  printf '  %s=%s\n' "$k" "$(kubectl get secret "$SECRET" -n "$NS" -o jsonpath="{.data.$k}" | base64 -d)"
done
printf '  MAIL_PASSWORD 길이=%s바이트 (값은 표시하지 않음)\n' \
  "$(kubectl get secret "$SECRET" -n "$NS" -o jsonpath='{.data.MAIL_PASSWORD}' | base64 -d | wc -c | tr -d ' ')"
echo "백엔드는 아직 예전 설정으로 떠 있습니다. Claude 에게 '실행했어'라고 알려주세요."
