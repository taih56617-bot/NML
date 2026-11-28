// Isolated UI bridge check. All fetch calls are intercepted; no network traffic.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');

const html = fs.readFileSync(path.join(__dirname, '..', 'ml-web', 'index.html'), 'utf8');
const start = html.indexOf('      function doStop(){');
const end = html.indexOf('      // 实时刷新：', start);
assert(start >= 0 && end > start, 'button bridge code found');

const elements = new Map();
const requests = [];
const logs = [];
const element = id => {
  if (!elements.has(id)) elements.set(id, {
    value: '', style: {}, children: [], scrollHeight: 0,
    addEventListener() {}, dispatchEvent() {}, focus() {}, scrollIntoView() {},
    appendChild(child) { this.children.push(child); }, remove() {},
  });
  return elements.get(id);
};
element('atkTarget').value = '176.65.148.63';
element('brainChatInput').value = 'hello';

let attackClicks = 0;
const context = {
  API: '', attackStartTs: 10, atkPushLog: message => logs.push(message),
  document: {
    getElementById: element,
    createElement: () => ({ style: {}, appendChild() {}, remove() {} }),
    createTextNode: value => ({ value }),
  },
  Event: class Event { constructor(name) { this.type = name; } },
  doAttack: () => attackClicks++,
  escHtml: value => String(value),
  prompt: message => message.includes('类型') ? 'DNS' : '1',
  setInterval: () => 1,
  clearInterval() {},
  fetch: async (url, options = {}) => {
    requests.push({ url, options });
    const responses = {
      '/api/stop': {},
      '/api/brain_chat': { content: 'ok' },
      '/api/recon': { protections: [], ips: [], services: [] },
      '/api/scan/distributed': { started: false },
      '/api/reflectors/stop_scan': { stopped: true },
    };
    if (!(url in responses)) throw new Error('unexpected URL: ' + url);
    return { ok: true, text: async () => JSON.stringify(responses[url]), json: async () => responses[url] };
  },
};
vm.createContext(context);
vm.runInContext(html.slice(start, end), context);

async function click(id, url, body) {
  assert.equal(typeof element(id).onclick, 'function', `${id} click bound`);
  const before = requests.length;
  element(id).onclick();
  await new Promise(resolve => setImmediate(resolve));
  assert.equal(requests.length, before + 1, `${id} sends one mocked request`);
  const request = requests.at(-1);
  assert.equal(request.url, url);
  assert.equal(request.options.method, 'POST');
  if (body) assert.equal(JSON.parse(request.options.body)[body.key], body.value);
}

(async () => {
  await click('btnReset', '/api/stop');
  await click('btnBrainSend', '/api/brain_chat', { key: 'message', value: 'hello' });
  await click('btnEvolve', '/api/recon', { key: 'target', value: '176.65.148.63' });
  await click('btnScanReflect', '/api/scan/distributed');
  await click('btnStopScan', '/api/reflectors/stop_scan');
  element('btnAuto').onclick();
  assert.equal(attackClicks, 1, 'attack button delegates to existing handler');
  element('btnBrain').onclick();
  assert(logs.some(line => line.includes('已停止攻击')));
  assert(logs.some(line => line.includes('扫描已停止')));
  console.log('PASS: 5 mocked POST bridges, 2 local button delegates, response logs; 0 network requests');
})().catch(error => { console.error(error); process.exitCode = 1; });
