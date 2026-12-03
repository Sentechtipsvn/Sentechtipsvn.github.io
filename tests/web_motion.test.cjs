const { test } = require('node:test');
const assert = require('node:assert/strict');
const vm = require('node:vm');
const fs = require('node:fs');
const path = require('node:path');
const script = fs.readFileSync(path.join(__dirname, '../assets/site.js'), 'utf8');

function element(extra = {}) {
  const listeners = {};
  const classes = new Set();
  return Object.assign({
    listeners, dataset: {}, style: {}, attrs: {}, textContent: '',
    classList: { add: value => classes.add(value), remove: value => classes.delete(value), contains: value => classes.has(value) },
    addEventListener(type, fn) { (listeners[type] ||= []).push(fn); },
    setAttribute(key, value) { this.attrs[key] = value; },
    async emit(type, event = {}) { for (const fn of listeners[type] || []) await fn(event); }
  }, extra);
}

function setup({ reduced = false, failCopy = false, withHandbook = true } = {}) {
  const root = element({scrollHeight: 2000, clientHeight: 500});
  const dark = element({dataset: {setTheme: 'dark'}});
  const light = element({dataset: {setTheme: 'light'}});
  const copy = element();
  const status = element();
  const source = element({textContent:'https://sentechtipsvn.github.io/'});
  const frames = [];
  const scrolls = [];
  const writes = [];
  const meta = {};
  const first = element({open: true});
  const second = element({open: false});
  const firstSummary = element({getBoundingClientRect: () => ({top:30,bottom:70})});
  const secondSummary = element({getBoundingClientRect: () => ({top:first.open ? 300 : 100,bottom:first.open ? 340 : 140})});
  first.querySelector = () => firstSummary;
  second.querySelector = () => secondSummary;
  const handbook = withHandbook ? element({querySelectorAll: () => [first,second]}) : null;
  const byId = {copy, copied:status, source, handbook};
  const doc = element({
    documentElement: root,
    body: {appendChild(el) { this.progress = el; }},
    querySelectorAll: () => [light,dark],
    querySelector: selector => selector.startsWith('meta') ? meta : null,
    getElementById: id => byId[id] || null,
    createElement: () => element()
  });
  const window = element({
    innerHeight:500, scrollY:0,
    matchMedia: query => element({matches: query.includes('reduced-motion') ? reduced : false}),
    setTimeout: () => 1, clearTimeout() {},
    requestAnimationFrame(fn) { frames.push(fn); return frames.length; },
    scrollBy(x,y) { scrolls.push(y); }
  });
  const clipboard = {async writeText(value) { if (failCopy) throw Error('denied'); writes.push(value); }};
  vm.runInNewContext(script,{document:doc,window,navigator:{clipboard},localStorage:{setItem(){} }});
  function flush() { while(frames.length) frames.shift()(); }
  return {root,dark,light,copy,status,first,second,secondSummary,doc,window,writes,scrolls,frames,flush};
}

test('theme switching and reduced-motion preference', async () => {
  const a = setup(); await a.dark.emit('click');
  assert.equal(a.root.dataset.theme,'dark');
  assert.equal(a.dark.attrs['aria-pressed'],'true');
  assert.ok(a.root.classList.contains('theme-transition'));
  const b = setup({reduced:true}); await b.dark.emit('click');
  assert.equal(b.root.dataset.theme,'dark');
  assert.ok(!b.root.classList.contains('theme-transition'));
});

test('copy confirmation reflects actual clipboard outcome', async () => {
  const a = setup(); await a.copy.emit('click');
  assert.deepEqual(a.writes,['https://sentechtipsvn.github.io/']);
  assert.ok(a.copy.classList.contains('is-copied'));
  assert.match(a.status.textContent,/Đã sao chép/);
  const b = setup({failCopy:true}); await b.copy.emit('click');
  assert.ok(!b.copy.classList.contains('is-copied'));
  assert.match(b.status.textContent,/Nhấn giữ/);
});

test('opening a topic closes the previous topic and keeps the tapped row anchored', async () => {
  const a = setup(); await a.secondSummary.emit('click');
  assert.equal(a.first.open,false);
  assert.deepEqual(a.scrolls,[-200]);
  // Native HTML performs the default open/close after the click handler.
  a.second.open = true;
  await a.secondSummary.emit('click');
  assert.equal(a.second.open,true);
  assert.deepEqual(a.scrolls,[-200]);
});

test('scroll progress is clamped, frame-coalesced and works without handbook', async () => {
  const a = setup({withHandbook:false}); a.flush();
  const progress = a.doc.body.progress;
  assert.equal(progress.attrs['aria-hidden'],'true');
  assert.equal(progress.style.transform,'scaleX(0)');
  a.window.scrollY = 750;
  await a.window.emit('scroll'); await a.window.emit('scroll');
  assert.equal(a.frames.length,1); a.flush();
  assert.equal(progress.style.transform,'scaleX(0.5)');
  a.window.scrollY = 2000; await a.window.emit('scroll'); a.flush();
  assert.equal(progress.style.transform,'scaleX(1)');
  a.root.scrollHeight = 500; await a.window.emit('resize'); a.flush();
  assert.equal(progress.style.transform,'scaleX(0)');
});
