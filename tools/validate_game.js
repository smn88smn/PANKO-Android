const fs = require('fs');
const vm = require('vm');

const html = fs.readFileSync('app/src/main/assets/index.html', 'utf8');
const inlineScripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)];
if (inlineScripts.length !== 1) throw new Error(`Expected one inline game script, found ${inlineScripts.length}`);

const js = inlineScripts[0][1];
new vm.Script(js, { filename: 'PANKO-inline-game.js' });

const required = [
  'function startGame',
  'function startWave',
  'function spawnEnemy',
  'function castSpell',
  'function dash',
  'function openUpgrade',
  'function gameOver',
  'function updateEnemyBar',
  'localStorage',
  'attackRange',
  'enemyShot'
];
for (const token of required) {
  if (!js.includes(token)) throw new Error(`Missing required gameplay component: ${token}`);
}

const requiredIds = ['game','hud','menu','upgrade','result','stick','spell','dash','play','again','home'];
for (const id of requiredIds) {
  if (!new RegExp(`id=["']${id}["']`).test(html)) throw new Error(`Missing UI element: #${id}`);
}
if (!html.includes('three@0.160.0')) throw new Error('Three.js version reference missing');

console.log('PANKO validation passed: inline JavaScript parses and core gameplay/UI components are present.');
