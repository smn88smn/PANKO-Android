const fs=require('fs'),path=require('path'),os=require('os'),{execFileSync}=require('child_process');
const root=path.join(__dirname,'..'),htmlPath=path.join(root,'app/src/main/assets/index.html');
const html=fs.readFileSync(htmlPath,'utf8');
const checks=[
 ['HTML document',/<!doctype html>/i],
 ['Three.js module import',/import\(['"]https:\/\/cdn\.jsdelivr\.net\/npm\/three@0\.160\.0\/build\/three\.module\.js/],
 ['startup error screen',/id="fatal"/],
 ['3D logo geometry',/TorusGeometry/],
 ['humanoid rig',/function humanoid/],
 ['touch joystick',/id="stick"/],
 ['spell actions',/function fire\(\)/],
 ['shield skill',/shieldUntil=performance\.now\(\)\+5000/],
];
for(const [n,re] of checks){if(!re.test(html))throw Error('FAIL '+n);console.log('PASS '+n)}
const m=html.match(/<script\s+type="module">([\s\S]*?)<\/script>/);if(!m)throw Error('No module');
const tmp=path.join(os.tmpdir(),'panko-v4-'+process.pid+'.mjs');try{fs.writeFileSync(tmp,m[1]);execFileSync('node',['--check',tmp],{stdio:'inherit'})}finally{if(fs.existsSync(tmp))fs.unlinkSync(tmp)}
const manifest=fs.readFileSync(path.join(root,'app/src/main/AndroidManifest.xml'),'utf8');
if(!manifest.includes('android.permission.INTERNET')||!manifest.includes('@drawable/panko_icon'))throw Error('Manifest icon/network permission missing');
console.log('PANKO v1.1 validation passed');
