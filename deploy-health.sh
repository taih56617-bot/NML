#!/usr/bin/env bash
set -euo pipefail

# Run on the NML server. Updates only the monitoring frontend file.
target=/opt/nml-v2/ml-web/index.html
url=https://raw.githubusercontent.com/taih56617-bot/NML/main/ml-web/index.html
tmp=$(mktemp)
backup="${target}.bak.$(date +%Y%m%d%H%M%S)"
trap 'rm -f "$tmp"' EXIT

curl --fail --location --silent --show-error "$url" --output "$tmp"
grep -q 'id="backendBadge"' "$tmp"
test -s "$target"
cp -p "$target" "$backup"

restore() {
  cp -p "$backup" "$target"
  systemctl restart nml-server || true
  echo "验证失败，已恢复 $backup" >&2
}
trap 'restore' ERR
install -m 0644 "$tmp" "$target"
systemctl restart nml-server

curl --fail --silent --show-error --max-time 10 http://127.0.0.1:9999/api/health >/dev/null
page=$(curl --fail --silent --show-error --max-time 10 http://127.0.0.1:9999/)
grep -q 'id="backendBadge"' <<< "$page"
trap - ERR
printf '验证通过：健康接口可用、首页已加载修正版。备份：%s\n' "$backup"
