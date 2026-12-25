// The demo's desktop. engine.js is the phone app's own map code (scripts/demo/build.sh); this file only shows it.
import { Disk, Flight, Scene, View } from './engine.js';
import { CAPACITY, CLEAN, ELSEWHERE, SCENES, find, makeDisk } from './disk.js';

const $ = (id) => document.getElementById(id);
const canvas = $('canvas'), chart = $('chart'), pen = canvas.getContext('2d');
const dark = matchMedia('(prefers-color-scheme: dark)');
const still = matchMedia('(prefers-reduced-motion: reduce)');
const COSMOS = 2, SUNBURST = 0, TREEMAP = 1;

const entries = makeDisk();
let disk, view, focus = 0, style = COSMOS, hovered = -1, picked = -1;
let pile = [];
/** Removals, newest first: { nodes, bytes, state: 'trash' | 'back' | 'gone' }. */
let history = [];
let unticked = new Set();
/** Set while something moves: a click then ends it. */
let moving = null;

// ---- The disk

function load() {
  disk = new Disk('demo');
  for (const entry of entries.slice(1)) disk.add(...entry);
  disk.finish();
  for (const batch of history) if (batch.state !== 'back') batch.nodes.forEach((node) => disk.remove(node));
}
const sum = (nodes) => nodes.reduce((bytes, node) => bytes + disk.size(node), 0);
const inTrash = () => history.filter((batch) => batch.state === 'trash');
const pathOf = (node) => entries[node][0] < 0 ? '~' : `${pathOf(entries[node][0])}/${entries[node][1]}`;

/** As the app writes sizes: 213.81 GB. */
function size(bytes) {
  if (bytes < 1000) return `${Math.round(bytes)} B`;
  let value = bytes / 1000, unit = 0;
  while (value >= 999.95 && unit < 3) { value /= 1000; unit++; }
  return `${+value.toFixed(Math.min(unit, 2))} ${['KB', 'MB', 'GB', 'TB'][unit]}`;
}
const count = (number, word = 'item') => `${number.toLocaleString('en')} ${word}${number === 1 ? '' : 's'}`;

function el(tag, props = {}, ...children) {
  const node = Object.assign(document.createElement(tag), props);
  node.append(...children);
  return node;
}

// ---- Drawing

const paper = document.createElement('canvas');
function pixels(colors, columns, rows, to = pen, width = view.width, height = view.height) {
  if (paper.width !== columns || paper.height !== rows) { paper.width = columns; paper.height = rows; }
  const image = new ImageData(columns, rows), data = new Uint32Array(image.data.buffer);
  for (let i = 0; i < data.length; i++) {
    const color = colors[i];
    data[i] = 0xff000000 | (color & 255) << 16 | color & 0xff00 | color >> 16 & 255;
  }
  paper.getContext('2d').putImageData(image, 0, 0);
  to.imageSmoothingEnabled = false;
  to.drawImage(paper, 0, 0, width, height);
}

const FONT = '11px -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif', BOLD = `600 ${FONT}`;
function measure(text, font) { pen.font = font; return pen.measureText(text).width; }
function fit(text, font, room) {
  if (measure(text, font) <= room) return text;
  let end = text.length;
  while (end > 0 && measure(`${text.slice(0, end)}…`, font) > room) end--;
  return `${text.slice(0, end)}…`;
}
function fold(text, room) {
  const lines = [];
  let row = '';
  for (const word of text.split(/(?<=[ _.-])/)) {
    if (row && measure((row + word).trim(), BOLD) > room) { lines.push(row.trim()); row = word; } else row += word;
  }
  return [...lines, row.trim()];
}
const nameOf = (at, index) => at.node(index) < 0 ? `${at.members(index)} smaller items` : disk.name(at.node(index));

/** Names in Cosmos: the chosen one first, then the largest; one without room is left out. The same rules as in the apps. */
function labels(at, chosen) {
  const letter = 6.5, line = 15, scaleX = at.width / at.columns, scaleY = at.height / at.rows, done = [];
  const tags = at.tags().sort((a, b) => (a[0] === chosen ? -1 : a[0]) - (b[0] === chosen ? -1 : b[0]));
  for (const [thing, tagX, tagY, tagWidth, centred, onThing, tagHeight, plate, oneLine, wraps] of tags) {
    const isChosen = thing === chosen, name = nameOf(at, thing), bytes = size(at.bytes(thing));
    const room = tagWidth * scaleX, high = tagHeight < 0 ? Infinity : tagHeight * scaleY;
    if (onThing && !isChosen && (room < 4 * letter || high < line)) continue;
    const least = onThing || wraps ? 0 : Math.min(measure(name, BOLD), 16 * letter);
    const limit = isChosen ? 30 * letter : wraps ? Math.max(room, 3 * letter) : Math.min(Math.max(room, least, 3 * letter), onThing ? Infinity : 22 * letter);
    const rows = oneLine ? [[`${fit(name, BOLD, Math.max(4 * letter, room - measure(`  ${bytes}`, BOLD)))}  ${bytes}`, BOLD]]
      : wraps && !isChosen ? fold(name, limit).slice(0, 3).map((text) => [fit(text, BOLD, limit), BOLD])
      : [[fit(name, BOLD, limit), BOLD], ...(isChosen || !onThing || high >= 2 * line ? [[bytes, FONT]] : [])];
    const across = Math.max(...rows.map(([text, font]) => measure(text, font))), down = rows.length * line;
    const x = Math.min(Math.max(tagX * scaleX - (centred ? across / 2 : 0), letter), Math.max(letter, at.width - across - letter));
    let y = Math.min(Math.max(tagY * scaleY, 0), Math.max(0, at.height - down));
    const free = (top) => !done.some((other) => x - 3 < other.x + other.across && x + across + 3 > other.x && top - 3 < other.y + other.down && top + down + 3 > other.y);
    if (!free(y)) continue;
    done.push({ x, y, across, down });
    pen.fillStyle = isChosen ? '#0a6ce0' : `rgba(5, 7, 13, ${plate ? 0.7 : 0.55})`;
    pen.beginPath(); pen.roundRect(x - 4, y - 2, across + 8, down + 4, 5); pen.fill();
    pen.fillStyle = '#fff';
    rows.forEach(([text, font], row) => {
      pen.font = font;
      pen.fillText(text, x + (centred ? (across - pen.measureText(text).width) / 2 : 0), y + 11 + row * line);
    });
  }
}

/** Marks on the picture: red stripes on what is in the pile. */
function marks(at) {
  const staged = new Set(Array.from({ length: at.count }, (_, i) => i).filter((i) => at.node(i) >= 0 && pile.includes(at.node(i))));
  if (!staged.size) return;
  const { columns, rows, owners } = at, scaleX = at.width / columns, scaleY = at.height / rows;
  pen.fillStyle = 'rgba(255, 77, 77, 0.62)';
  for (let y = 0; y < rows; y++) for (let x = 0; x < columns; x++) {
    if ((x + y) % 4 < 2 && staged.has(owners[y * columns + x])) pen.fillRect(x * scaleX, y * scaleY, scaleX, scaleY);
  }
}

function shape(at, place) {
  pen.beginPath();
  if (at.style === TREEMAP) return pen.rect(...place);
  const [start, end, inner, outer] = place, x = at.width / 2, y = at.height / 2, turn = -Math.PI / 2;
  pen.arc(x, y, Math.max(inner * at.radius, outer * at.radius - 1), start + turn, end + turn);
  pen.arc(x, y, inner * at.radius, end + turn, start + turn, true);
  pen.closePath();
}

function fills(at, places, isMoving) {
  const isDark = dark.matches;
  for (let i = 0; i < at.count; i++) {
    const place = places(i);
    if (!place) continue;
    const color = at.color(i, isDark);
    shape(at, place);
    pen.fillStyle = `rgba(${color >> 16}, ${color >> 8 & 255}, ${color & 255}, ${at.node(i) < 0 ? 0.55 : 1})`;
    pen.fill();
    if (!isMoving && pile.includes(at.node(i))) { pen.fillStyle = 'rgba(196, 35, 27, 0.6)'; pen.fill(); }
    pen.strokeStyle = isDark ? '#1c1c1e' : '#fbfbfd';
    pen.lineWidth = 1;
    pen.stroke();
    if (!isMoving && i === hovered) { pen.strokeStyle = isDark ? '#fff' : '#000'; pen.lineWidth = 2; pen.stroke(); }
  }
  if (at.style !== TREEMAP) return;
  for (let i = 0; i < at.count; i++) {
    const place = places(i), box = at.hasInside(i);
    if (!place || isMoving && box && at.depth(i) > 0) continue;
    const [x, y, width, height] = place;
    if (width < 40 || height < (box ? 16 : 22)) continue;
    const color = at.color(i, isDark), light = 0.2126 * (color >> 16) + 0.7152 * (color >> 8 & 255) + 0.0722 * (color & 255) > 150;
    pen.fillStyle = light || !isDark && at.node(i) < 0 ? 'rgba(0, 0, 0, 0.86)' : '#fff';
    const name = fit(nameOf(at, i), BOLD, width - 10);
    if (name.length < 2) continue;
    pen.font = BOLD;
    pen.fillText(name, x + 5, y + (box ? 0.5 : 3) + 11);
    const bytes = size(at.bytes(i));
    if (!box && height >= 38 && measure(bytes, FONT) <= width - 10) { pen.font = FONT; pen.fillText(bytes, x + 5, y + 29); }
  }
}

function clear() {
  const ratio = devicePixelRatio || 1;
  if (canvas.width !== Math.round(view.width * ratio) || canvas.height !== Math.round(view.height * ratio)) {
    canvas.width = Math.round(view.width * ratio);
    canvas.height = Math.round(view.height * ratio);
  }
  pen.setTransform(ratio, 0, 0, ratio, 0, 0);
  pen.clearRect(0, 0, view.width, view.height);
}

function draw() {
  clear();
  if (style === COSMOS) { pixels(view.pixels, view.columns, view.rows); marks(view); labels(view, hovered); } else fills(view, (i) => view.place(i), false);
  $('hub').hidden = style !== SUNBURST;
  $('hub').replaceChildren(disk.name(focus), el('b', { textContent: size(disk.size(focus)) }));
}

const makeView = (node) => new View(disk, node, style, Math.max(80, chart.clientWidth), Math.max(80, chart.clientHeight));

/** Calls `frame` with the seconds since the start until the time is up or someone clicks. */
function animate(seconds, frame) {
  return new Promise((done) => {
    let start = null, isSkipped = false;
    moving = () => { isSkipped = true; };
    const step = (now) => {
      start ??= now;
      const time = (now - start) / 1000;
      if (isSkipped || time >= seconds) { moving = null; return done(!isSkipped); }
      frame(time);
      requestAnimationFrame(step);
    };
    requestAnimationFrame(step);
  });
}

// ---- Going places

async function go(node) {
  if (moving || node === focus || !disk.isFolder(node)) return;
  hovered = picked = -1;
  const from = view, to = makeView(node);
  if (!still.matches) {
    const flight = new Flight(disk, from, to);
    $('hub').hidden = true;
    await animate(flight.seconds, (time) => {
      flight.move(time);
      clear();
      if (style === COSMOS) return pixels(flight.pixels, to.columns, to.rows);
      pen.globalAlpha = flight.outerOpacity;
      if (flight.outerOpacity > 0) fills(flight.outer, (i) => flight.outerPlace(i), true);
      pen.globalAlpha = flight.innerOpacity;
      if (flight.innerOpacity > 0) fills(flight.inner, (i) => flight.innerPlace(i), true);
      pen.globalAlpha = 1;
    });
  }
  focus = node;
  view = to;
  show();
}

/** Takes things off the disk; in Cosmos the ones on screen leave with their scene. */
async function remove(nodes, isShown = !still.matches) {
  // A folder takes along what is in it.
  nodes = nodes.filter((node) => !disk.isRemoved(node) && !nodes.some((other) => other !== node && disk.path(node).includes(other)));
  if (!nodes.length || moving) return;
  const before = view, bytes = sum(nodes);
  nodes.forEach((node) => disk.remove(node));
  history.unshift({ nodes, bytes, state: 'trash' });
  pile = pile.filter((node) => !disk.isRemoved(node));
  hovered = picked = -1;
  const lost = disk.isRemoved(focus);
  while (disk.isRemoved(focus)) focus = disk.parent(focus);
  view = makeView(focus);
  if (!lost && style === COSMOS && isShown && !$('app').hidden && !document.querySelector('[data-of=map]').hidden) {
    const scene = new Scene(disk, before, view, Math.floor(Math.random() * 65536));
    if (scene.seconds) {
      $('stage').textContent = 'Click to skip';
      $('stage').hidden = false;
      await animate(scene.seconds, (time) => { clear(); pixels(scene.frame(time), view.columns, view.rows); });
      $('stage').hidden = true;
    }
  }
  show();
}

function putBack(batch) {
  if (moving) return;
  batch.state = 'back';
  load();
  view = makeView(focus);
  show();
}

const wait = (ms) => new Promise((done) => setTimeout(done, ms));
async function play(scene) {
  const node = find(entries, scene.path);
  // The scene again, or something around it went before.
  for (const batch of history) if (batch.state !== 'back' && batch.nodes.some((gone) => disk.path(node).includes(gone))) batch.state = 'back';
  load();
  openScreen('map');
  setStyle(COSMOS);
  await go(disk.parent(node));
  hovered = Array.from({ length: view.count }, (_, i) => i).find((i) => view.node(i) === node) ?? -1;
  draw();
  await wait(900);
  await remove([node], true);
}

// ---- What is on screen

function setStyle(next) {
  style = next;
  document.querySelectorAll('[data-style]').forEach((button) => button.setAttribute('aria-pressed', +button.dataset.style === style));
  view = makeView(focus);
  show();
}

function openScreen(name) {
  $('app').hidden = false;
  document.querySelectorAll('[data-of]').forEach((screen) => { screen.hidden = screen.dataset.of !== name; });
  document.querySelectorAll('[data-screen]').forEach((button) => button.dataset.screen === name ? button.setAttribute('aria-current', 'page') : button.removeAttribute('aria-current'));
  if (name === 'map') { view = makeView(focus); show(); }
}

function toggle(node) {
  pile = pile.includes(node) ? pile.filter((other) => other !== node) : [...pile.filter((other) => !disk.path(other).includes(node)), node];
  show();
}

const isInside = (node) => disk.path(node).some((around) => around !== node && pile.includes(around));
const addButton = (node) => el('button', {
  type: 'button', disabled: isInside(node), title: isInside(node) ? 'Its folder is in the Discard Pile' : '', className: 'add', textContent: pile.includes(node) ? '−' : '+', ariaPressed: pile.includes(node),
  ariaLabel: `${pile.includes(node) ? 'Take' : 'Put'} ${disk.name(node)} ${pile.includes(node) ? 'out of' : 'in'} the Discard Pile`, onclick: () => toggle(node),
});

function showPicked() {
  const node = picked >= 0 && !disk.isRemoved(picked) ? picked : focus;
  const share = disk.size(0) > 0 ? disk.size(node) / disk.size(0) * 100 : 0;
  $('picked').replaceChildren(
    el('strong', { textContent: disk.name(node) }), el('span', { className: 'big', textContent: size(disk.size(node)) }),
    el('small', { textContent: `${node === focus && view.scale ? `${view.scale}, ` : ''}${count(disk.files(node) || 1, 'file')}, ${share < 0.1 ? 'under 0.1' : share.toFixed(1)}% of the disk map` }),
  );
}

function show() {
  if (moving) return;
  draw();
  $('up').disabled = focus === 0;
  $('crumbs').replaceChildren(...Array.from(disk.path(focus)).map((node) => el('li', {}, node === focus ? disk.name(node) : el('button', { type: 'button', textContent: disk.name(node), onclick: () => go(node) }))));
  const top = new Map(Array.from({ length: view.count }, (_, i) => i).filter((i) => view.depth(i) === 0).map((i) => [view.node(i), view.color(i, dark.matches)]));
  const children = Array.from(disk.children(focus));
  $('contents').replaceChildren(...children.map((node) => {
    const color = top.get(node) ?? 0x98989d, isFolder = disk.isFolder(node);
    const dot = el('i');
    dot.style.background = `#${color.toString(16).padStart(6, '0')}`;
    const open = el('button', {
      type: 'button', className: 'open', title: isFolder ? 'Fly in' : 'Show its size', onclick: () => { if (isFolder) go(node); else { picked = node; showPicked(); } },
    }, dot, el('span', { className: 'name', textContent: disk.name(node) + (isFolder ? '/' : '') }), el('span', { className: 'num', textContent: size(disk.size(node)) }));
    const row = el('li', {}, open, addButton(node));
    row.dataset.node = node;
    return row;
  }));
  if (!children.length) $('contents').append(el('li', { className: 'none', textContent: 'This folder is empty. Everything in it is in the Trash.' }));
  showPicked();
  canvas.ariaLabel = `${disk.name(focus)}, ${size(disk.size(focus))}, drawn as ${['a sunburst', 'a treemap', 'a place in space'][style]}. The list beside it has the same items.`;

  $('hint').hidden = pile.length > 0;
  $('staged').hidden = !pile.length;
  $('staged').replaceChildren(el('b', { textContent: `Discard Pile: ${count(pile.length)}, ${size(sum(pile))}` }), el('small', { textContent: pile.map((node) => disk.name(node)).join(', ') }));
  $('review').disabled = !pile.length;

  const gone = history.filter((batch) => batch.state === 'gone').reduce((bytes, batch) => bytes + batch.bytes, 0);
  $('free').textContent = `${size(CAPACITY - ELSEWHERE - total + gone)} free`;
  $('bin').classList.toggle('has', inTrash().length > 0);
  $('empty').disabled = !inTrash().length;
  $('trashed').replaceChildren(...inTrash().map((batch) => row(batch)));
  if (!inTrash().length) $('trashed').append(el('p', { className: 'none', textContent: 'The Trash is empty.' }));
  $('history').replaceChildren(...history.map((batch) => row(batch)));
  if (!history.length) $('history').append(el('p', { className: 'none', textContent: 'Nothing moved yet. What you move to the Trash is listed here, with a button that puts it back.' }));
  showClean();
}

const row = (batch) => el('div', { className: 'item' },
  el('span', { textContent: batch.nodes.length === 1 ? pathOf(batch.nodes[0]) : `${count(batch.nodes.length)}: ${batch.nodes.map((node) => entries[node][1]).join(', ')}` }),
  el('span', { className: 'num', textContent: size(batch.bytes) }),
  batch.state === 'trash' ? el('button', { type: 'button', className: 'back', textContent: 'Put Back', onclick: () => putBack(batch) })
    : el('span', { textContent: batch.state === 'back' ? 'Put back' : 'Deleted for good' }));

const cleanable = () => CLEAN.map((group) => ({ ...group, nodes: group.paths.map((path) => find(entries, path)).filter((node) => !disk.isRemoved(node)) })).filter((group) => group.nodes.length);
const ticked = () => cleanable().flatMap((group) => group.nodes.filter((node) => (group.level === 'Safe') !== unticked.has(node)));

function showClean() {
  const chosen = ticked(), groups = cleanable();
  $('clean').replaceChildren(...groups.map((group) => el('section', {},
    el('header', {}, el('h3', { textContent: group.title }), el('span', { className: `level ${group.level}`, textContent: group.level })),
    el('p', { textContent: group.note }),
    ...group.nodes.map((node) => el('label', { className: 'item' },
      el('input', { type: 'checkbox', checked: chosen.includes(node), onchange: () => { unticked.has(node) ? unticked.delete(node) : unticked.add(node); cleanSum(); } }),
      el('span', { textContent: pathOf(node) }), el('span', { className: 'num', textContent: size(disk.size(node)) }))))));
  if (!groups.length) $('clean').append(el('p', { className: 'none', textContent: 'Nothing left to clean.' }));
  cleanSum();
}
function cleanSum() {
  const chosen = ticked();
  $('clean-sum').textContent = `${count(chosen.length)} ticked, ${size(sum(chosen))}`;
  $('clean-go').disabled = !chosen.length;
}

function ask(nodes) {
  if (moving) return;
  $('confirm-title').textContent = `Move ${count(nodes.length)} to the Trash?`;
  $('confirm-items').replaceChildren(...nodes.map((node) => el('li', {}, pathOf(node), el('span', { className: 'num', textContent: size(disk.size(node)) }))));
  $('confirm').returnValue = 'no';
  $('confirm').onclose = () => { if ($('confirm').returnValue === 'yes') remove(nodes); };
  $('confirm').showModal();
}

/** Flies to where the pile's first item is, so that its scene can be seen. */
async function review() {
  const nodes = [...pile];
  if (style === COSMOS && !still.matches && !nodes.some((node) => disk.parent(node) === focus)) await go(disk.parent(nodes[0]));
  ask(nodes);
}

// ---- Buttons, pointer and keys

function at(event) {
  const box = canvas.getBoundingClientRect(), x = event.clientX - box.left, y = event.clientY - box.top;
  return { index: view.element(x, y), isCenter: view.isInCenter(x, y) };
}
canvas.addEventListener('pointermove', (event) => {
  if (moving || event.pointerType === 'touch') return;
  const { index, isCenter } = at(event);
  canvas.classList.toggle('on', isCenter ? focus !== 0 : index >= 0 && view.node(index) >= 0);
  if (index === hovered) return;
  hovered = index;
  draw();
  document.querySelectorAll('.contents li').forEach((item) => item.classList.toggle('lit', index >= 0 && +item.dataset.node === view.node(index)));
});
canvas.addEventListener('pointerleave', () => { if (!moving && hovered >= 0) { hovered = -1; draw(); } });
canvas.addEventListener('click', (event) => {
  if (moving) return moving();
  const { index, isCenter } = at(event);
  if (isCenter) return go(disk.parent(focus));
  const node = index < 0 ? -1 : view.node(index);
  if (node < 0) return;
  if (disk.isFolder(node)) return go(node);
  picked = node;
  hovered = index;
  draw();
  showPicked();
});
addEventListener('keydown', (event) => {
  if (event.key !== 'Escape' || document.querySelector('dialog[open]')) return;
  if (moving) moving(); else if (focus !== 0) go(disk.parent(focus));
});
$('up').onclick = () => go(disk.parent(focus));
$('review').onclick = review;
$('clean-go').onclick = () => ask(ticked());
document.querySelectorAll('[data-style]').forEach((button) => { button.onclick = () => { if (!moving) setStyle(+button.dataset.style); }; });
document.querySelectorAll('[data-screen]').forEach((button) => { button.onclick = () => { if (!moving) openScreen(button.dataset.screen); }; });
document.querySelectorAll('[data-hide]').forEach((button) => { button.onclick = () => { $(button.dataset.hide).hidden = true; }; });
document.querySelectorAll('[data-show]').forEach((button) => {
  button.onclick = () => {
    const isApp = button.dataset.show === 'app';
    $(button.dataset.show).hidden = isApp ? false : !$('trash').hidden;
    if (isApp && !moving) { view = makeView(focus); show(); }
  };
});
$('zoom').onclick = () => $('app').classList.toggle('full');
$('empty').onclick = () => { inTrash().forEach((batch) => { batch.state = 'gone'; }); show(); };
$('reset').onclick = () => { if (moving) return; history = []; pile = []; unticked = new Set(); focus = 0; load(); openScreen('map'); setStyle(COSMOS); };
$('scenes-button').onclick = () => { if (!moving) $('scenes').showModal(); };
$('scene-list').append(...SCENES.map((scene) => el('li', {}, el('button', { type: 'button', onclick: () => { $('scenes').close(); play(scene); } }, scene.title, el('small', { textContent: scene.what })))));

// A window moves by its bar and never leaves the desktop.
document.querySelectorAll('.grip').forEach((grip) => grip.addEventListener('pointerdown', (event) => {
  if (event.target.closest('button') || matchMedia('(max-width: 860px)').matches) return;
  const frame = grip.closest('.window'), desk = $('desktop').getBoundingClientRect(), box = frame.getBoundingClientRect();
  const [oldX, oldY] = (frame.dataset.moved ?? '0 0').split(' ').map(Number), startX = event.clientX, startY = event.clientY;
  grip.setPointerCapture(event.pointerId);
  grip.onpointermove = (move) => {
    const x = Math.min(Math.max(move.clientX - startX, desk.left - box.left - box.width + 120), desk.right - box.left - 120);
    const y = Math.min(Math.max(move.clientY - startY, desk.top - box.top), desk.bottom - box.top - 60);
    frame.dataset.moved = `${oldX + x} ${oldY + y}`;
    frame.style.transform = `translate(${oldX + x}px, ${oldY + y}px)`;
  };
  grip.onpointerup = grip.onpointercancel = () => { grip.onpointermove = null; };
}));

function sky() {
  const empty = new Disk('sky');
  empty.finish();
  const box = $('desktop').getBoundingClientRect(), picture = new View(empty, 0, COSMOS, Math.ceil(box.width), Math.ceil(box.height));
  $('sky').width = picture.columns;
  $('sky').height = picture.rows;
  pixels(picture.pixels, picture.columns, picture.rows, $('sky').getContext('2d'), picture.columns, picture.rows);
}

load();
const total = disk.size(0);
view = makeView(0);
show();
sky();
dark.addEventListener('change', show);
new ResizeObserver(() => {
  if (!chart.clientWidth || !chart.clientHeight || view.width === chart.clientWidth && view.height === chart.clientHeight) return;
  moving?.();
  view = makeView(focus);
  requestAnimationFrame(() => show());
}).observe(chart);
addEventListener('resize', sky);
