// A made-up disk. Every entry is [parent, name, bytes, isFolder]; its place in the list is its number.
const GB = 1e9, MB = 1e6;

export function makeDisk() {
  const entries = [[-1, 'demo', 0, true]];
  let seed = 0x9e3779b9;
  const random = (low, high) => {
    seed = Math.imul(seed ^ (seed >>> 15), 0x2c1b3c6d) + 0x6d2b79f5 | 0;
    return low + ((seed ^ (seed >>> 13)) >>> 0) / 2 ** 32 * (high - low);
  };
  const file = (parent, name, bytes) => entries.push([parent, name, Math.round(bytes), false]) - 1;
  const folder = (parent, ...names) => names.reduce((at, name) => {
    const old = entries.findIndex((entry) => entry[0] === at && entry[1] === name);
    return old > 0 ? old : entries.push([at, name, 0, true]) - 1;
  }, parent);
  const files = (parent, prefix, ext, count, low, high) => {
    for (let i = 1; i <= count; i++) file(parent, `${prefix}${i}${ext}`, random(low, high) * MB);
  };

  const library = folder(0, 'Library');
  const xcode = folder(library, 'Developer', 'Xcode');
  for (const [name, size] of [['Macontrol-abc', 6.8], ['Radiant-cqa', 4.1], ['Weather-dzl', 2.2], ['Sketchbook-fgh', 1.2]]) {
    const project = folder(xcode, 'DerivedData', name);
    file(folder(project, 'Build'), 'Intermediates.noindex', size * 0.7 * GB);
    file(folder(project, 'Index.noindex'), 'DataStore', size * 0.3 * GB);
  }
  file(folder(xcode, 'Archives'), '2026-08-01.xcarchive', 2.1 * GB);
  const devices = folder(library, 'Developer', 'CoreSimulator', 'Devices');
  for (let i = 1; i <= 4; i++) file(devices, `Simulator-${i}`, (i * 1.1 + 2) * GB);
  const caches = folder(library, 'Caches');
  for (const [name, size] of [['Homebrew', 2.26], ['com.spotify.client', 0.84], ['com.example.Editor', 1.31], ['com.apple.Safari', 0.41]]) file(caches, name, size * GB);
  file(folder(caches, 'Google'), 'Chrome', 0.92 * GB);
  const support = folder(library, 'Application Support');
  for (const [name, size] of [['Orbit Racer', 12.4], ['Deep Mine', 8.1], ['Paper Town', 1.2]]) file(folder(support, 'Games'), name, size * GB);
  file(folder(support, 'MobileSync', 'Backup'), '00008110-001A', 18.7 * GB);
  file(support, 'Code', 2.1 * GB);
  files(support, 'app-support', '', 14, 1, 90);
  const logs = folder(library, 'Logs');
  file(logs, 'Editor', 120 * MB);
  files(logs, 'session-', '.log', 8, 1, 9);

  const pictures = folder(0, 'Pictures');
  for (const [year, size] of [['2024', 9], ['2025', 14], ['2026', 12]]) {
    for (const trip of ['Kapadokya', 'Home', 'Seaside']) {
      const album = folder(pictures, year, trip);
      files(album, 'IMG_', '.heic', 14, size * 6, size * 26);
    }
  }
  const movies = folder(0, 'Movies');
  file(movies, 'Holiday cut.mov', 14.4 * GB);
  files(folder(movies, 'Clips'), 'Clip', '.mov', 9, 200, 2400);

  // Eleven folders deep, so that every scale of Cosmos is there, down to a room.
  const projects = folder(0, 'projects');
  const shop = folder(projects, 'shop');
  const modules = folder(shop, 'node_modules');
  for (const name of ['bundler', 'icons', 'charts', 'router', 'styles', 'dates']) files(folder(modules, name), 'part-', '.js', 6, 5, 60);
  const main = folder(shop, 'app', 'src', 'main');
  files(folder(main, 'res'), 'image-', '.png', 8, 2, 30);
  files(folder(main, 'assets'), 'font-', '.ttf', 5, 1, 12);
  const java = folder(main, 'java');
  files(folder(java, 'org'), 'Legacy', '.java', 5, 1, 8);
  files(folder(java, 'generated'), 'Model', '.java', 7, 1, 20);
  const com = folder(java, 'com');
  for (const [name, count] of [['payments', 6], ['search', 4], ['maps', 7], ['media', 5]]) {
    for (let i = 1; i <= count; i++) files(folder(com, name, `part${i}`), 'File', '.java', 4, 1, 9);
  }
  const store = folder(com, 'example', 'store');
  for (const name of ['cart', 'login', 'orders']) files(folder(store, name), 'Screen', '.java', 5, 1, 12);
  const steps = folder(store, 'checkout', 'steps');
  files(folder(store, 'checkout'), 'Checkout', '.java', 3, 2, 12);
  files(steps, 'Step', '.java', 6, 1, 14);
  file(steps, 'recording.bin', 42 * MB);
  file(folder(projects, 'website'), 'build.zip', 1.9 * GB);
  file(folder(projects, 'datasets'), 'photos-subset.tar', 9.8 * GB);
  files(folder(projects, 'game-jam'), 'level', '.pak', 7, 80, 600);

  const downloads = folder(0, 'Downloads');
  file(downloads, 'Xcode_26.6.xip', 11.9 * GB);
  file(downloads, 'linux-desktop.iso', 6.1 * GB);
  files(downloads, 'Installer', '.dmg', 8, 40, 900);
  files(downloads, 'Invoice', '.pdf', 20, 0.05, 3);
  file(folder(0, 'Music'), 'Sound Library.bundle', 6.3 * GB);
  files(folder(0, 'Documents'), 'Report', '.pages', 24, 0.2, 40);
  file(0, 'old-laptop.img', 15.2 * GB);
  return entries;
}

export const CAPACITY = 494.38 * GB;
/** The system and other people's files: not in the scan. */
export const ELSEWHERE = 142 * GB;

/** What Clean offers. `safe` starts ticked, as in the app. */
export const CLEAN = [
  { title: 'Xcode build data', level: 'Safe', note: 'Xcode rebuilds this on the next build, which takes longer once.', paths: ['Library/Developer/Xcode/DerivedData/Macontrol-abc', 'Library/Developer/Xcode/DerivedData/Sketchbook-fgh'] },
  { title: 'App caches', level: 'Safe', note: 'Apps rebuild their caches when they need them.', paths: ['Library/Caches/Homebrew', 'Library/Caches/com.example.Editor', 'Library/Caches/com.spotify.client'] },
  { title: 'Chrome cache', level: 'Safe', note: 'Chrome rebuilds its cache. History, passwords and bookmarks are stored elsewhere.', paths: ['Library/Caches/Google/Chrome'] },
  { title: 'Simulator devices', level: 'Review', note: 'Apps and data inside these simulators are deleted with them.', paths: ['Library/Developer/CoreSimulator/Devices/Simulator-4'] },
  { title: 'App logs', level: 'Review', note: "Useful when you report a problem to an app's developer. Otherwise safe to remove.", paths: ['Library/Logs/Editor'] },
  { title: 'iPhone and iPad backups', level: 'Manual', note: "Delete old backups from Finder's device window once a newer one exists.", paths: ['Library/Application Support/MobileSync/Backup/00008110-001A'] },
];

const JAVA = 'projects/shop/app/src/main/java';
/** One removal for each scene, from the largest place to the smallest. `act` is what the engine must play there. */
export const SCENES = [
  { title: 'A galaxy', what: 'A folder of your home folder', act: 'CAT', path: 'Movies' },
  { title: 'A lone star', what: 'A big file beside the galaxies', act: 'MACHINE_MOON', path: 'old-laptop.img' },
  { title: 'A star system', what: 'A folder in a galaxy', act: 'VISITOR', path: 'Library/Caches' },
  { title: 'A planet', what: 'A folder in a star system', act: 'FLEET', path: 'projects/shop/node_modules' },
  { title: 'A country', what: 'A folder on a planet', act: 'LASER', path: 'Library/Developer/Xcode/DerivedData' },
  { title: 'A building', what: 'A folder in a neighbourhood', act: 'WRECKERS', path: `${JAVA}/com/maps` },
  { title: 'A floor', what: 'A folder in a building', act: 'MOVERS', path: `${JAVA}/com/example/store` },
  { title: 'A box', what: 'A file in a room', act: 'PRESS', path: `${JAVA}/com/example/store/checkout/steps/recording.bin` },
];

export function find(entries, path) {
  return path.split('/').reduce((at, name) => entries.findIndex((entry) => entry[0] === at && entry[1] === name), 0);
}
