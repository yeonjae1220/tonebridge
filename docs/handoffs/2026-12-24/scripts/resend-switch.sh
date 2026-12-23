#!/usr/bin/env bash
# ToneBridge 운영 메일 발송을 Gmail → Resend 로 바꾼다.
# API 키는 화면에 표시하지 않고 받아, ssh 의 표준입력으로만 lenovo 에 넘긴다.
set -euo pipefail

REMOTE_SCRIPT=/home/yeonjae/tonebridge-resend-apply.sh

printf 'Resend API 키를 붙여넣고 Enter (화면에 표시되지 않습니다): '
IFS= read -rs KEY
echo
if [ -z "$KEY" ]; then
  echo "중단: 입력이 비어 있습니다. 아무것도 바꾸지 않았습니다." >&2
  exit 1
fi

# stdin 으로 키를 넘기므로 ssh -n 을 쓰지 않는다.
printf '%s' "$KEY" | ssh -o ConnectTimeout=15 lenovo "sudo bash $REMOTE_SCRIPT"
unset KEY
