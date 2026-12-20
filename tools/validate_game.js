const fs = require('fs');
const path = require('path');
const os = require('os');
const { execFileSync } = require('child_process');
const file = path.join(__dirname, '../app/src/main/assets/index.html');
if (!fs.existsSync(file)) throw new Error('Missing game/index.html');
const html = fs.readFileSync(file, 'utf8');
const checks = [
  ['HTML document', /<!doctype html>/i],
  ['Three.js ES module', /three@0\.160\.0\/build\/three\.module\.js/],
  ['WebGL renderer', /new THREE\.WebGLRenderer/],
  ['Human-like smooth character model', /CapsuleGeometry/],
  ['Arena and environment', /CylinderGeometry/],
  ['Touch joystick', /id="stick"/],
  ['Spell controls', /id="fire"/],
  ['Shield control', /id="shield"/],
  ['Hero selection', /id="heroCards"/],
  ['Outfit selection', /id="skinCards"/],
  ['Enemy waves', /function spawnEnemy/],
  ['Local save', /localStorage\.setItem/]
];
for (const [name, pattern] of checks) {
  if (!pattern.test(html)) throw new Error('FAIL: ' + name);
  console.log('PASS:', name);
}
const match = html.match(/<script\s+type=["']module["'][^>]*>([\s\S]*?)<\/script>/i);
if (!match) throw new Error('Module script missing');
const temp = path.join(os.tmpdir(), 'panko-check-' + process.pid + '.mjs');
try {
  fs.writeFileSync(temp, match[1]);
  execFileSync('node', ['--check', temp], { stdio: 'inherit' });
} finally {
  if (fs.existsSync(temp)) fs.unlinkSync(temp);
}
console.log('PANKO validation successful.');
