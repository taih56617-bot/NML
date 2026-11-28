#!/usr/bin/env bash
set -euo pipefail

# Run on the NML server. Updates only the monitoring frontend file.
target=/opt/nml-v2/ml-web/index.html
url=https://raw.githubusercontent.com/taih56617-bot/NML/080c0641ca6a9e8ad907a0095f00201b693445e0/ml-web/index.html
tmp=$(mktemp)
backup="${target}.bak.$(date +%Y%m%d%H%M%S)"
trap 'rm -f "$tmp"' EXIT

curl --fail --location --silent --show-error "$url" --output "$tmp"
grep -q '状态接口异常 · 遥测数据不可用' "$tmp"
echo '7d977441c901002e494d730a4abd34324ce54d3c29a50c939323b4945ae85eb0  '"$tmp" | sha256sum --check --status
test -s "$target"
cp -p "$target" "$backup"

restore() {
  cp -p "$backup" "$target"
  systemctl restart nml-server || true
  echo "验证失败，已恢复 $backup" >&2
}
trap 'restore' ERR
install -m 0644 "$tmp" "$target"
echo '7d977441c901002e494d730a4abd34324ce54d3c29a50c939323b4945ae85eb0  '"$target" | sha256sum --check --status

# A static file server picks up the new page without a restart.
# Restart only if the running server still serves the previous version.
page=$(curl --silent --max-time 3 http://127.0.0.1:9999/ || true)
if ! grep -q '状态接口异常 · 遥测数据不可用' <<< "$page"; then
  systemctl restart nml-server
fi

ready=0
for attempt in {1..30}; do
  if curl --fail --silent --max-time 2 http://127.0.0.1:9999/api/health >/dev/null; then
    ready=1
    break
  fi
  sleep 1
done
if [ "$ready" -ne 1 ]; then
  echo '后端在 30 秒内未通过健康检查' >&2
  false
fi
page=$(curl --fail --silent --show-error --max-time 10 http://127.0.0.1:9999/)
grep -q '状态接口异常 · 遥测数据不可用' <<< "$page"
curl --fail --silent --show-error --max-time 10 http://127.0.0.1:9999/api/status | python3 -c 'import json,sys; d=json.load(sys.stdin); assert isinstance(d,dict) and isinstance(d.get("running"),bool), "状态接口数据格式错误"'
curl --fail --silent --show-error --max-time 10 http://127.0.0.1:9999/api/nodes | python3 -c 'import json,sys; d=json.load(sys.stdin); assert isinstance(d,dict) and isinstance(d.get("nodes"),list), "节点接口数据格式错误"'
brain_tmp=$(mktemp)
brain_http=$(curl --silent --output "$brain_tmp" --write-out '%{http_code}' --max-time 10 http://127.0.0.1:9999/api/brain_state || true)
if [ "$brain_http" = 200 ] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert isinstance(d,dict), "大脑状态数据格式错误"' "$brain_tmp"; then
  brain_result='大脑状态接口可用'
else
  brain_result="大脑状态接口 HTTP $brain_http 或数据格式异常，需排查"
fi
rm -f "$brain_tmp"
trap - ERR
printf '验证通过：健康、状态、节点接口可用，手机布局及监控轮询修正版已加载；%s。备份：%s\n' "$brain_result" "$backup"
