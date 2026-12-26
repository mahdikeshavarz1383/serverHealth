#!/usr/bin/env bash
out=$(/home/mahdi/serverHealth/serverHealth.sh 2>&1)
echo "$out"
warns=$(grep -E '\[(WARN|FAIL)\]' <<<"$out")
[[ -z $warns ]] && exit 0
curl -sS --fail --max-time 20 \
  "https://api.telegram.org/bot${BOT_ID}/sendMessage" \
  --data-urlencode "chat_id=${CHAT_ID}" \
  --data-urlencode "text=${warns:0:4000}" >/dev/null




