const fs = require('fs');
const vm = require('vm');

const htmlPath = 'app/src/main/assets/index.html';
const html = fs.readFileSync(htmlPath, 'utf8');

function assert(condition, message) {
  if (!condition) throw new Error(message);
}

assert(/<html[^>]*lang="fa"/i.test(html), 'Persian HTML document missing');
assert(/<meta[^>]*name="viewport"/i.test(html), 'Mobile viewport configuration missing');

const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/gi)].map(m => m[1]);
assert(scripts.length > 0, 'Inline game JavaScript missing');
const script = scripts.join('\n');
new vm.Script(script, { filename: 'panko-3d.js' });

const requiredFunctions = [
  'function build()',
  'function mk(',
  'function move(',
  'function shoot(',
  'function skill(',
  'function dash(',
  'function hit(',
  'function ai(',
  'function update(',
  'function loop(',
  'function start()',
  'function finish(',
  'function lobby3d()',
  'function showLobby()'
];

for (const token of requiredFunctions) {
  assert(script.includes(token), `Missing PANKO 3D system: ${token}`);
}

const requiredIds = [
  'c', 'hud', 'bA', 'bS', 'bD', 'jb', 'jk',
  'splash', 'login', 'lobby', 'play', 'shop',
  'menu', 'end', 'start', 'again'
];

for (const id of requiredIds) {
  assert(new RegExp(`id=["']${id}["']`).test(html), `Missing UI element: #${id}`);
}

assert(/three(?:\.min)?\.js/i.test(html), 'Three.js engine reference missing');
assert(/THREE\.WebGLRenderer/.test(script), 'Three.js WebGL renderer initialization missing');
assert(/requestAnimationFrame\(loop\)/.test(script), 'Gameplay render loop missing');
assert(/requestAnimationFrame\(lobbyLoop\)/.test(script), '3D lobby render loop missing');
assert(/touchstart/.test(script) && /touchmove/.test(script), 'Touch controls missing');
assert(/new THREE\.PerspectiveCamera/.test(script), '3D perspective camera missing');
assert(/function ai\(/.test(script), 'AI opponent system missing');
assert(/function shoot\(/.test(script) && /function skill\(/.test(script), 'Combat systems missing');
assert(/function build\(/.test(script) && /new THREE\.Scene/.test(script), '3D arena scene construction missing');

const externalScripts = [...html.matchAll(/<script[^>]+src=["']([^"']+)["']/gi)].map(m => m[1]);
const threeRemote = externalScripts.some(src => /three(?:\.min)?\.js/i.test(src));
assert(threeRemote, 'Expected Three.js CDN dependency not found');

console.log(
  `PANKO 3D validation passed: ${requiredFunctions.length} gameplay systems, ${requiredIds.length} UI elements, JavaScript syntax, Three.js renderer, arena/lobby loops, touch controls. External runtime dependencies: ${externalScripts.length} (Three.js CDN: ${threeRemote ? 'yes' : 'no'}).`
);
