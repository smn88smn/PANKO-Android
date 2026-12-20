from pathlib import Path
import sys

target = Path("app/src/main/assets/index.html")
if not target.exists():
    print("ERROR: این اسکریپت را داخل پوشه اصلی پروژه PANKO اجرا کن.")
    sys.exit(1)

html = target.read_text(encoding="utf-8")
original = html

patches = [
    (
        "// boots and legs\nfor(let s of [-1,1]",
        """// enemy health indicator
const healthGroup=new THREE.Group();healthGroup.position.set(0,2.55,0);g.add(healthGroup);
const healthBack=new THREE.Mesh(new THREE.PlaneGeometry(.92,.105),new THREE.MeshBasicMaterial({color:0x171b27,transparent:true,opacity:.9,side:THREE.DoubleSide}));
healthGroup.add(healthBack);
const healthFill=new THREE.Mesh(new THREE.PlaneGeometry(.86,.065),new THREE.MeshBasicMaterial({color:0x62e39b,side:THREE.DoubleSide}));
healthFill.position.z=.006;healthGroup.add(healthFill);healthGroup.visible=!isPlayer;
// boots and legs
for(let s of [-1,1]"""
    ),
    (
        "g.userData={robe,glow,cape,crystal,staff,phase:Math.random()*6};",
        "g.userData={robe,glow,cape,crystal,staff,phase:Math.random()*6,healthGroup,healthFill};"
    ),
    (
        "// tiled grass/stone patches\nfor(let i=0;i<170;i++",
        """// procedural arena ground texture
const groundCanvas=document.createElement('canvas');groundCanvas.width=groundCanvas.height=512;
const gctx=groundCanvas.getContext('2d');gctx.fillStyle='#b9b48e';gctx.fillRect(0,0,512,512);
for(let i=0;i<4200;i++){const x=Math.random()*512,y=Math.random()*512,r=.5+Math.random()*2.2;
gctx.fillStyle=['rgba(65,91,67,.12)','rgba(238,222,171,.22)','rgba(90,83,60,.10)'][i%3];
gctx.beginPath();gctx.ellipse(x,y,r*1.7,r,Math.random()*Math.PI,0,Math.PI*2);gctx.fill()}
const groundTex=new THREE.CanvasTexture(groundCanvas);groundTex.wrapS=groundTex.wrapT=THREE.RepeatWrapping;
groundTex.repeat.set(3,3);groundTex.colorSpace=THREE.SRGBColorSpace;
const groundDetail=mesh(new THREE.CircleGeometry(22.65,96),new THREE.MeshStandardMaterial({map:groundTex,roughness:1}),0,.018,0);
groundDetail.rotation.x=-Math.PI/2;groundDetail.receiveShadow=true;
// tiled grass/stone patches
for(let i=0;i<170;i++"""
    ),
    (
        "e.userData.hp=65;e.userData.maxHp=65;e.userData.speed=1.5+Math.random()*.45;e.userData.hit=0;",
        "e.userData.hp=65;e.userData.maxHp=65;e.userData.speed=1.5+Math.random()*.45;e.userData.hit=0;e.userData.attackAt=0;"
    ),
    (
        "e.userData.hp-=dmg;e.userData.hit=performance.now()+140;e.userData.robe.color.setHex(0xff9b8b);",
        "e.userData.hp-=dmg;e.userData.hit=performance.now()+140;e.userData.robe.color.setHex(0xff9b8b);if(e.userData.healthFill)e.userData.healthFill.scale.x=Math.max(.001,e.userData.hp/e.userData.maxHp);"
    ),
    (
        "}else if(Math.random()<dt*.75){hp=Math.max(0,hp-5);updateHUD();if(hp<=0){running=false;setTimeout(()=>endGame(false),500)}}",
        "}else if(performance.now()>(e.userData.attackAt||0)){e.userData.attackAt=performance.now()+900;hp=Math.max(0,hp-7);updateHUD();if(hp<=0){running=false;setTimeout(()=>endGame(false),500)}}"
    ),
]

for old, new in patches:
    count = html.count(old)
    if count < 1:
        print(f"ERROR: بخش موردنظر پیدا نشد: {old[:75]!r}")
        print("هیچ تغییری ذخیره نشد.")
        sys.exit(2)
    html = html.replace(old, new)

if html == original:
    print("هیچ تغییری اعمال نشد.")
    sys.exit(3)

backup = target.with_suffix(".html.backup")
backup.write_text(original, encoding="utf-8")
target.write_text(html, encoding="utf-8")

print("PANKO upgrade patch applied successfully.")
print(f"Backup: {backup}")
print("Changes:")
print("- Procedural arena ground texture")
print("- Enemy health bars")
print("- More consistent enemy attack cooldown")
print("- Health bar feedback when enemies take damage")
