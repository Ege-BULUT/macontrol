// node scripts/demo/check.mjs: every scene the demo offers plays on the made-up disk, and how fast the engine draws.
import assert from 'node:assert';
import { Disk, Flight, Scene, View } from '../../site/demo/engine.js';
import { CLEAN, SCENES, find, makeDisk } from '../../site/demo/disk.js';

const entries = makeDisk();
const build = () => { const disk = new Disk('demo'); entries.slice(1).forEach((entry) => disk.add(...entry)); disk.finish(); return disk; };
for (const group of CLEAN) for (const path of group.paths) assert(find(entries, path) > 0, path);
for (const scene of SCENES) {
  const disk = build(), node = find(entries, scene.path);
  assert(node > 0, scene.path);
  const [home, before] = [0, disk.parent(node)].map((focus) => new View(disk, focus, 2, 840, 560));
  assert(Array.from({ length: before.count }, (_, i) => before.node(i)).includes(node), `${scene.path} is too small to see`);
  let start = performance.now(), frames = 0;
  const flight = new Flight(disk, home, before);
  for (let at = 0; at < flight.seconds; at += 0.2, frames++) { flight.move(at); flight.pixels; }
  const flying = (performance.now() - start) / Math.max(frames, 1);
  disk.remove(node);
  const play = new Scene(disk, before, new View(disk, before.focus, 2, 840, 560), 7);
  assert.equal(play.act, scene.act, scene.path);
  start = performance.now(); frames = 0;
  for (let at = 0; at < play.seconds; at += 0.2, frames++) assert.equal(play.frame(at).length, before.columns * before.rows);
  console.log(scene.act, before.scale, `${flying.toFixed(1)} ms a flight frame, ${((performance.now() - start) / frames).toFixed(1)} ms a scene frame`);
}
