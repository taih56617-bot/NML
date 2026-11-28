#!/usr/bin/env bash
set -euo pipefail

# Runs the supplied NML backend on loopback and tests read-only UI contracts.
binary=${1:?Usage: tests/read-only-contract.sh /path/to/nml-server-bin [web-dir]}
web_dir=${2:-"$(cd "$(dirname "$0")/../ml-web" && pwd)"}
port=$(python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1]); s.close()')
test_dir=$(mktemp -d)
server_pid=
cleanup() {
  if [ -n "$server_pid" ]; then
    kill "$server_pid" 2>/dev/null || true
    wait "$server_pid" 2>/dev/null || true
  fi
  rm -rf "$test_dir"
}
trap cleanup EXIT
NML_ADDR="127.0.0.1:$port" NML_WEB_DIR="$web_dir" NML_DATA_DIR="$test_dir" \
NML_STATE_PATH="$test_dir/state.json" NML_REFLECTORS_PATH="$test_dir/reflectors.json" \
NML_NODE_IP=127.0.0.1 NML_STATS_MASTER_IP=127.0.0.1 \
"$binary" >"$test_dir/server.log" 2>&1 &
server_pid=$!
for attempt in 1 2 3 4 5 6 7 8 9 10; do
  if curl --noproxy '*' --fail --silent --max-time 1 "http://127.0.0.1:$port/api/health" >/dev/null; then break; fi
  sleep 0.2
done
NML_TEST_PORT="$port" python3 - <<'PY'
import json, os, urllib.request
base = 'http://127.0.0.1:' + os.environ['NML_TEST_PORT']

def get(route):
    with urllib.request.urlopen(base + route, timeout=2) as response:
        assert response.status == 200, route
        return json.load(response)

health = get('/api/health')
status = get('/api/status')
nodes = get('/api/nodes')
brain = get('/api/brain_state')
assert health.get('ok') is True, health
assert isinstance(status.get('running'), bool), status
assert isinstance(nodes.get('nodes'), list), nodes
assert isinstance(brain, dict), brain
with urllib.request.urlopen(base + '/', timeout=2) as response:
    page = response.read().decode('utf-8')
assert 'id="backendBadge"' in page and 'id="nodeList"' in page
print('PASS: /, /api/health, /api/status, /api/nodes, /api/brain_state (read-only)')
print('BASIC: running=%s, status.nodes_total=%s, nodes.count=%s' %
      (status['running'], status.get('nodes_total'), len(nodes['nodes'])))
PY
