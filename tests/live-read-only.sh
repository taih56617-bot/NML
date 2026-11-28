#!/usr/bin/env bash
set -euo pipefail

# Checks the already-running local service. GET only; no buttons are pressed.
python3 - <<'PY'
import json
import urllib.error
import urllib.request

base = 'http://127.0.0.1:9999'
opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))

def get(path):
    request = urllib.request.Request(base + path, headers={'Cache-Control': 'no-cache'})
    try:
        with opener.open(request, timeout=5) as response:
            body = response.read()
            if response.status != 200:
                raise ValueError('HTTP %s' % response.status)
            return body
    except (urllib.error.URLError, TimeoutError) as exc:
        raise RuntimeError('%s: %s' % (path, exc)) from exc

def data(path):
    try:
        result = json.loads(get(path))
    except (UnicodeError, json.JSONDecodeError) as exc:
        raise ValueError('%s: invalid JSON' % path) from exc
    if not isinstance(result, dict):
        raise ValueError('%s: expected JSON object' % path)
    return result

page = get('/').decode('utf-8')
if 'id="backendBadge"' not in page or 'id="nodeList"' not in page:
    raise ValueError('/: dashboard elements missing')
health = data('/api/health')
if health.get('ok') is not True:
    raise ValueError('/api/health: ok is not true')
status = data('/api/status')
if not isinstance(status.get('running'), bool):
    raise ValueError('/api/status: running is not boolean')
nodes = data('/api/nodes')
if not isinstance(nodes.get('nodes'), list):
    raise ValueError('/api/nodes: nodes is not an array')
brain = data('/api/brain_state')
print('PASS: live GET /, /api/health, /api/status, /api/nodes, /api/brain_state')
print('BASIC: running=%s, status.nodes_total=%s, nodes.count=%s, brain.fields=%s' %
      (status['running'], status.get('nodes_total'), len(nodes['nodes']), len(brain)))
PY
