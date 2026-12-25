// The Cosmos film on the site and in the README: `scripts/demo/movie.sh`. Writes raw RGBA frames to the file it is given.
// The picture is the app's own, from engine.js: down a made-up disk to a room, a press, back out, and the cat.
import { openSync, writeSync } from 'node:fs';
import { Disk, Flight, Scene, View } from '../../site/demo/engine.js';
import { SCENES, find, makeDisk } from '../../site/demo/disk.js';

const FPS = 30, WIDTH = 840, HEIGHT = 480;
const entries = makeDisk(), disk = new Disk('demo');
entries.slice(1).forEach((entry) => disk.add(...entry));
disk.finish();
const file = openSync(process.argv[2], 'w');
let frames = 0, view = new View(disk, 0, 2, WIDTH, HEIGHT);
const { columns, rows } = view;

function write(colors) {
  const data = new Uint32Array(columns * rows);
  for (let i = 0; i < data.length; i++) data[i] = 0xff000000 | (colors[i] & 255) << 16 | colors[i] & 0xff00 | colors[i] >> 16 & 255;
  writeSync(file, new Uint8Array(data.buffer));
  frames++;
}
function rest(seconds) { for (let i = 0; i < seconds * FPS; i++) write(view.pixels); }
function fly(node) {
  const to = new View(disk, node, 2, WIDTH, HEIGHT), flight = new Flight(disk, view, to);
  for (let at = 0; at < flight.seconds; at += 1 / FPS) { flight.move(at); write(flight.pixels); }
  view = to;
}
function remove(node, act) {
  disk.remove(node);
  const after = new View(disk, view.focus, 2, WIDTH, HEIGHT), scene = new Scene(disk, view, after, 7);
  if (scene.act !== act) throw new Error(`${act} expected, ${scene.act} played`);
  for (let at = 0; at < scene.seconds; at += 1 / FPS) write(scene.frame(at));
  view = after;
}

const [cat, press] = ['CAT', 'PRESS'].map((act) => find(entries, SCENES.find((scene) => scene.act === act).path));
const way = disk.path(press).slice(1, -1), stops = ['Planet', 'Neighbourhood', 'Room'];
rest(1);
for (const node of way) {
  if (stops[0] !== new View(disk, node, 2, WIDTH, HEIGHT).scale) continue;
  stops.shift();
  fly(node);
  rest(0.7);
}
if (stops.length) throw new Error(`no ${stops} on the way`);
remove(press, 'PRESS');
rest(0.5);
fly(0);
rest(0.5);
remove(cat, 'CAT');
rest(1);
console.log(columns, rows, FPS, frames);
