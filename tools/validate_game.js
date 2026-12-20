const fs = require('fs');
const vm = require('vm');
const htmlPath = 'app/src/main/assets/index.html';
const html = fs.readFileSync(htmlPath, 'utf8');
const script = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m => m[1]).join('\n');
if (!script) throw new Error('Game JavaScript block missing');
new vm.Script(script, { filename: 'panko-game.js' });
const required = [
  'function startBattle()', 'function finalRound()', 'function ai(', 'function cast(',
  'function hurt(', 'function settle(', "if(n=='daily')", "if(n=='gemshop')",
  "if(n=='wheel')", "if(n=='pass')", 'function ensureDaily()',
  'function heroT3(', 'function heroT2(', 'const GR=document.createElement',
  "id=\"bGuest\"", "id=\"pplay\""
];
for (const token of required) if (!html.includes(token)) throw new Error(`Missing game feature: ${token}`);
if (/https?:\/\//i.test(html)) throw new Error('Unexpected remote network dependency in offline game');
if (/three\.min\.js|firebase-app-compat|fonts\.googleapis/i.test(html)) throw new Error('External game dependency found');
if (!html.includes('localStorage')) throw new Error('Local save system missing');
console.log(`PANKO validation passed: ${required.length} feature checks, JavaScript syntax, offline dependency scan.`);
