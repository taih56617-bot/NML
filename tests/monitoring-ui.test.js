// Read-only contract checks for the dashboard. No HTTP requests or actions are sent.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const path = require('node:path');
const html = fs.readFileSync(path.join(__dirname, '..', 'ml-web', 'index.html'), 'utf8');
const buttons = [...html.matchAll(/<button\b[^>]*\bid="([^"]+)"/g)].map(match => match[1]);
assert.equal(buttons.length, 9);
for (const id of buttons) {
  const byId = `getElementById("${id}")`;
  assert(html.includes(byId), `${id} has no event target`);
  assert(new RegExp(`\\b${id}\\b[^\\n]*\\.onclick\\s*=|getElementById\\("${id}"\\)\\.onclick\\s*=`).test(html), `${id} has no click handler`);
}
const els = new Map();
function element(id) {
  if (!els.has(id)) els.set(id, { textContent: '', innerText: '', innerHTML: '', style: {} });
  return els.get(id);
}
const ctx = {
  document: { getElementById: element },
  Date,
  nodesApiState: true, nodesOnlineCnt: 0, nodesTotalCnt: 0,
  attackStartTs: 0, attackDuration: 0,
};
vm.createContext(ctx);
const start = html.indexOf('      var lastTotal = -1, lastRpsTs = 0, rpsCache = 0;');
const end = html.indexOf('      function setStatusUnavailable(){', start);
assert(start >= 0 && end > start);
vm.runInContext(html.slice(start, end), ctx);
const status = { running: false, nodes_online: 10, nodes_total: 10, ok: 0, fail: 0, total: 0, rps: 0 };
ctx.updateStatusUI(status);
assert.equal(element('nodeMetricLine').innerText, '节点 0/0 在线 · 总请求 0');
assert.equal(element('atkInfo').innerHTML.includes('节点 0/0 在线'), true);
ctx.nodesApiState = null;
ctx.updateStatusUI(status);
assert.equal(element('nodeMetricLine').innerText, '节点 10/10 在线 · 总请求 0');
ctx.nodesApiState = false;
ctx.updateStatusUI(status);
assert.equal(element('nodeMetricLine').innerText, '节点数据不可用 · 总请求 0');

const logStart = html.indexOf('      function atkPushLog(msg){');
const logEnd = html.indexOf('      // 真实节点列表', logStart);
assert(logStart >= 0 && logEnd > logStart);
const logBox = { children: [], appendChild(node) { this.children.push(node); }, removeChild(node) { this.children.shift(); }, scrollHeight: 0, scrollTop: 0 };
const logCtx = {
  Date,
  document: {
    getElementById: id => id === 'logBox' ? logBox : null,
    createElement: tag => ({ tag, children: [], style: {}, appendChild(node) { this.children.push(node); } }),
    createTextNode: text => ({ text }),
  },
};
vm.createContext(logCtx);
vm.runInContext(html.slice(logStart, logEnd), logCtx);
logCtx.atkPushLog('<b style="color:red">提示</b><img src=x onerror=alert(1)>');
assert.equal(logBox.children.length, 1);
assert.equal(logBox.children[0].children[1].text, ' 提示<img src=x onerror=alert(1)>');
assert.equal(logBox.children[0].innerHTML, undefined);
console.log('9 buttons bound; node count states and plain-text log rendering passed');
