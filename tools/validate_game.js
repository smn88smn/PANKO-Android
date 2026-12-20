const fs = require('fs');
const path = require('path');
const os = require('os');
const { execFileSync } = require('child_process');

const file = path.join(__dirname, '../app/src/main/assets/index.html');
if (!fs.existsSync(file)) throw new Error('Game HTML is missing');

const html = fs.readFileSync(file, 'utf8');

const checks = [
  ['HTML document', /<!doctype html>/i],
  ['JavaScript module', /<script\s+type=["']module["']/i],
  ['Three.js import', /three@0\.160\.0\/build\/three\.module\.js/],
  ['WebGL renderer', /WebGLRenderer/],
  ['WebRTC support', /RTCPeerConnection/],
  ['Signaling WebSocket', /WebSocket/],
  ['Touch controls', /touchstart|pointerdown/i]
];

for (const [name, pattern] of checks) {
  if (!pattern.test(html)) throw new Error('Validation failed: ' + name);
  console.log('PASS:', name);
}

const match = html.match(/<script\s+type=["']module["'][^>]*>([\s\S]*?)<\/script>/i);
if (!match) throw new Error('Module script not found');

const temp = path.join(os.tmpdir(), 'panko-check-' + process.pid + '.mjs');
try {
  fs.writeFileSync(temp, match[1]);
  execFileSync('node', ['--check', temp], { stdio: 'inherit' });
} finally {
  if (fs.existsSync(temp)) fs.unlinkSync(temp);
}

console.log('PANKO validation successful.');
