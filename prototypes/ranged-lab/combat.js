const weapons=[
['rifle','Voxel Rifle','Slender graphite silhouette with a warm walnut stock, slim brass seam, two icy-blue sight pixels and a long thin straight barrel. Preserve the supplied rifle silhouette.','gold #FFE05A',125,1350],
['shotgun','Pixel Shotgun','A distinct broad blunt muzzle, squat indigo body, chunky amber front block and a low wedge-shaped mahogany stock. A tiny split-sun carving. Shorter, heavier and wider than the rifle. Do not recolor the rifle.','amber #FFAF46',625,1800],
['pistol','Dawn Pistol','A short square sun-brass cap over a midnight enamel grip, one bright notch, compact one-hand silhouette.','lemon gold',320,1100],
['smg','Cinder SMG','Compact rectangular charcoal body, short stock, burnt-orange vent stripes and one asymmetric brass loop.','orange',100,1400],
['carbine','Grove Carbine','Rounded teal casing with dark wood fore-end, olive wrapping and a tiny leaf-shaped brass inlay.','mint',200,1450],
['long','Moonwatch Longrifle','Long taper, slim blue-black stock, one oval moonstone lens low above the spine, restrained silver inlay.','ice blue',950,1900],
['arc','Beacon Arc Caster','A horseshoe-shaped brass emitter framing a turquoise floating prism, compact dark handle. Clearly magical.','aqua',440,1650],
['ember','Ember Cannon','A thick bell-shaped ceramic emitter, burgundy shell, three brass ribs and a small orange ember core. Chunky fantasy silhouette.','copper',800,2050],
['staff','Dawnroot Staff','A slender twisted rowan staff cradling a floating amber sun seed between two asymmetrical branches, indigo binding and a bronze foot.','honey gold',900,1200],
['bow','Briar Recurve','A vertical recurved ash bow with swept leaf tips, a taut ivory string and a central green leather grip.','spring green',760,480]]
const dirs={NW:'up-left',N:'up',NE:'up-right',W:'left',E:'right',SW:'down-left',S:'down',SE:'down-right'}
const groups={art:'01 · Kho vũ khí cơ bản',fight:'02 · Ngắm & tấn công',motion:'03 · Di chuyển khi chiến đấu',life:'04 · Trúng đòn & co-op',layers:'05 · Tách lớp cho B',fx:'06 · Hiệu ứng pixel',repair:'07 · Sửa lỗi'}
const actions={}
function add(g,id,title,ms,keys,qa){actions[id]={g,id,title,ms,keys:keys.split('|'),qa}}
add('art','master','Vũ khí gốc · nhìn ngang',0,'True right-facing profile. Isolated weapon only, no hand or character. Design the approved master. Keep a readable gap under the stock and separate the grip from the main body.','Thu nhỏ kiểm tra hình dáng từng khẩu. Nhìn bóng đen vẫn phải phân biệt được hai vũ khí.')
add('art','turn','Vũ khí rời · 8 góc',0,'Rotate the approved weapon to the given direction. Keep the same grip pivot. Show a little of the upper plane from above. Foreshorten along screen depth. Preserve design details without distorting the stock.','Kiểm tra nòng không lệch khỏi trục ngắm và độ dày không thay đổi vô cớ.')
add('art','icon','Icon HUD · 32 px',0,'Single inventory icon. Use a diagonal rising to the right. Emphasize one silhouette and one identifying color. No slot, border, count or lettering. Leave two pixels clearance.','So ở 32×32 trên nền HUD tối.')
add('art','pickup','Vật phẩm rơi',0,'One resting loot sprite at a gentle three-quarter angle, enough upper plane to read in a top-down arena. No ground, UI, sparkle or shadow baked into it.','Bóng và ánh nhặt đồ nằm riêng.')
add('fx','travel','Đường bay / thân tia',200,'Render the moving element on its own.','Kiểm tra độc lập với hướng chạy. Thân tia nối kín. Đĩa rời tay chỉ hiện một lần.')
add('fight','equip','Rút vũ khí',260,'Grip enters beside the hip|Lift in a smooth arc below ribs|Support hand meets fore-end|Stock settles at low ready|Finish in the reusable aim pose','Khung cuối nối đúng với tư thế ngắm.')
add('fight','aim','Ngắm chuẩn',0,'Neutral alert aiming key. Feet apart with soft knees. Lower shoulders. Leave a clear gap under the chin. The weapon line and gaze agree.','Duyệt dáng này trước khi tạo động tác bắn.')
add('fight','locate','Auto Aim · đổi mục tiêu',180,'Eyes turn toward the new target first|Shoulder and upper torso follow|Hands settle onto the new line|Lock aim without over-rotation','Chân giữ pha. Bản ghép chỉ minh họa chuyển hướng.')
add('fight','fire','Bắn → giật → hồi tâm','shot','Shot release. Weapon is on its aim line, elbows soft. No anticipation delay|Initial kick, move stock slightly into shoulder|Peak recoil, compress elbows and lift muzzle subtly, keep face visible|Absorb force through shoulders, muzzle starts descending|Recover along the original aim line|Settle exactly onto the approved ready pose','Không nhúng lửa vào vũ khí. Một phát chỉ giật một lần.')
add('fight','reload','Thay đạn','reload','Leave aim, lower stock|Angle weapon across waist|Support hand releases|Reach toward belt|Show a single stylized ammo token|Bring token toward weapon|Token seats, wrist turns|Settle weapon weight|Support hand returns|Lift to ready|Reacquire aim|Match the approved ready pose exactly','Nạp là diễn hoạt hình ảnh. Không suy thời điểm cấp đạn từ frame.')
add('fight','switch','Đổi vũ khí',350,'Lower old weapon|Old silhouette slides toward hip|Hands clear, weapon hidden for one beat|New silhouette enters low|Raise the new weapon|Settle on new aim','Vũ khí được chọn là món mới. Đính kèm cả hai ảnh.')
add('fight','empty','Hết đạn',240,'Small interrupted trigger-hand motion|Wrist pauses, no recoil|Glance toward weapon without head resize|Recover to low ready','Không có tia đạn hoặc chớp nòng.')
add('motion','strafe','Chạy & giữ ngắm',500,poses.concat(poses).join('|'),'Lấy chân từ đúng frame chạy đã duyệt, vai giữ ngắm độc lập.')
add('motion','movingShot','Chạy & bắn','shot',actions.fire.keys.join('|'),'Dùng đúng chân ở từng mốc. Không lặp lại bước chân sau mỗi phát.')
add('motion','dash','Dash giữ vũ khí',250,'Compress, tuck weapon near ribs|Push hard from planted foot|Body leans into dash, compact arms|Low fast glide|Legs collect beneath hips|Leading foot lands|Absorb braking force|Recover aim','Không nhúng dư ảnh. Giữ nét mặt và chiều dài chân.')
add('motion','stop','Hãm đà',200,'Lead foot brakes|Hips catch up|Shoulder eases back|Both feet grounded, regain aim','Không trượt gót ở hai frame cuối.')
add('life','hit','Trúng đòn',260,'Sharp shoulder flinch|Peak hit flinch, one eye narrows|Recover balance|Return to ready','Không máu, không phủ đỏ toàn thân.')
add('life','down','Gục & chờ cứu',720,'Lose balance|Lower the weapon safely|Drop to one knee|Hands brace near ground|Settle seated|Stable downed silhouette','Tách biểu tượng hồi sinh khỏi nhân vật.')
add('life','revive','Đứng dậy',800,'Seated downed pose|Look up|Brace on one hand|One knee forward|Rise with weight over feet|Straighten shoulders|Recover weapon|Alert ready pose','Nối từ frame cuối của Downed.')
add('life','victory','Thắng trận',950,'Lower weapon|Relax shoulders|Lift chin|Small closed-fist cheer|Smile with eyes|Return to rest','Giữ hình dáng dễ đọc khi thu nhỏ.')
for(let [id,label,part] of [['far','Tay xa','far sleeve and far hand behind the torso'],['near','Tay gần','near sleeve and foreground hand only, including the fingers overlapping the grip'],['held','Vũ khí theo tay','weapon only, recovering its continuous silhouette where the hand hid it'],['coat','Áo khi ngắm','clothed torso outer jacket only, preserving openings at shoulder seams, no arms'],['pack','Ba lô khi ngắm','backpack and only its visible straps']])add('layers',id,label,0,'Extract '+part+' from the approved full mockup. Leave all other pixels transparent. Preserve exact registration without recentering.','Chồng thử trên ảnh gốc. Đổi áo không làm tay hoặc vũ khí nhảy.')
for(let [id,label,ms,stages] of [
['flash','Chớp nòng',85,'Tiny hot seed|Short uneven starburst with a pale center|Three separated sparks|One fading fleck'],
['smoke','Khói nòng',310,'Compact blue-gray puff|Break into two irregular curls|Lift the upper curl|Open gaps and disperse|Two isolated motes'],
['hitFx','Đạn chạm đá',180,'Bright contact pixel|Split angular stone chips|Chips arc outward|Falling dust|Two settling specks'],
['crit','Chí mạng',190,'Bright amber core|Four pointed diamond glints|Broken tapered rays|Two small glints'],
['dashFx','Vệt Dash',200,'Small wind notch|Two tapered ribbons trailing opposite movement|Broken arcs|Dissipating pixels'],
['split','Fatebound · Split',160,'Single seed|Fork into two thin diverging strokes|Twin tips separate|Dissolve'],
['blast','Fatebound · Blast',260,'Compact warm center|Low broken shock ring|Expand ring with dark negative space|Small radial chips|Sparse cooling motes']])add('fx',id,label,ms,stages,'Tách khỏi Hero. Đảm bảo đòn cảnh báo của Boss vẫn dễ thấy.')
for(let [id,label,fix] of [['face','Vũ khí che mặt','Lower the grip and forearm just enough to reveal the full face. Preserve muzzle direction.'],['hand','Tay rời vũ khí','Restore clear hand contact on grip and support area, preserving wrist thickness and weapon shape.'],['drift','Vũ khí biến dạng','Restore the approved silhouette, colors and proportions from B while keeping A grip pivot and aim direction.'],['occlude','Xuyên người','Correct only depth ordering at sleeve, hand, stock and shoulder intersections.'],['step','Trượt chân','Restore the supporting shoe and knee exactly from B, keep A upper-body action.'],['tint','Đồng đội ám xanh','Remove the unintended cyan wash. Restore original fabric, skin and hair colors from B.']])add('repair',id,label,0,fix,'Nếu lỗi chỉ xuất hiện trong Studio, kiểm tra renderer và anchor trước khi tạo ảnh mới.')

const ranged={
staff:{pose:'Hold the shaft in one hand, free palm shaping magic below chin level. Preserve a rigid shaft. Direct the spell from the floating seed along aim.',origin:'floating seed',events:{
equip:['Rút trượng','Reach beside hip|Lift the shaft upright|Rotate crown clear of hair|Open free palm'],
fire:['Tụ → thi triển → thu thế','Open free palm near waist|Draw palm inward|Raise crown by two pixels|Focus gaze past seed|Extend palm, single cast release at seed|Fingers spread, sleeve follows|Lower wrist|Return to ready'],
reload:['Hồi phép','Lower crown|Rest free palm over heart|Inhale, shoulders rise|Seed settles between branches|Exhale|Reopen hand toward target'],
empty:['Cạn phép','Palm opens|Fingers curl back without casting|Lower crown'],
flash:['Ấn phép','Small amber diamond|Two broken radial arcs|Sun petals open|Petals disperse'],
smoke:['Dư âm phép','Three fine rune fragments|Drift apart|One last golden fleck']}},
bow:{pose:'Keep the front hand on the central grip, rear fingers controlling the string until release. Bend limbs with draw tension. Keep the arrow below the face and aligned with aim. Loaded arrow belongs on a separate layer.',origin:'arrow rest',events:{
equip:['Nâng cung','Reach around bow grip|Lift bow beside body|Turn limbs vertical|Bring draw hand to string'],
fire:['Kéo dây → thả tên → thu thế','Nocked ready stance|Draw string one quarter|Draw halfway, elbow travels back|Deep draw, limbs flex|Anchor draw hand below cheek|Release once, string snaps straight and arrow clears|Draw hand follows through|Lower elbow'],
reload:['Đặt tên','Relax string|Reach toward quiver|Bring one arrow forward|Place shaft on rest|Seat nock against string|Set fingers for next draw'],
empty:['Hết tên','Reach to empty quiver|Pause without drawing|Return empty hand'],
flash:['Bật dây','Short ivory crescent|Twin thin gusts|One wind notch|Dissolve'],
smoke:['Vệt gió','Narrow air ribbon|Split trailing end|Break into flecks|Fade']}}}
function actionFor(w,id){
 const a=actions[id],r=ranged[weapons[w][0]]
 if(!r)return a
 if(id==='travel'&&r===ranged.disc)return {...a,keys:[0,90,180,270].map(v=>'Spin '+v+' degrees clockwise about the same pivot.')}
 const e=r.events[id==='movingShot'?'fire':id]
 const keys=e?e[1].split('|'):a.keys.map(k=>k.replace(/stock/g,'frame').replace(/muzzle/g,r.origin))
 if(id==='master')keys[0]='Single isolated master in side view. Aim right. Keep the whole silhouette visible, string or branch gaps clearly readable.'
 if(id==='turn')keys[0]='Show the same weapon in the requested aim direction. Keep the pivot fixed and foreshorten with perspective.'
 return {...a,keys,title:e?(id==='movingShot'?'Đang chạy · ':'')+e[0]:id==='hitFx'?'Chạm đá':a.title,qa:r.check}
}
function buildC(w,id,d,n,m,gear){
const [key,name,design,color,shot,reload]=weapons[w],a=actionFor(w,id),r=ranged[key],g=a.g,hero=['fight','motion','life'].includes(g),moving=['strafe','movingShot','dash','stop'].includes(id)
if(['master','icon','pickup'].includes(id)||id==='travel'&&key==='tome')d='E'
let ms=a.ms==='shot'?shot:a.ms==='reload'?reload:a.ms, count=a.keys.length,time=Math.round(ms*n/count),frame=pad(n+1),view=q=>q.includes('N')?'back':q.includes('S')?'front':'side',base='base_'+view(d)+'.png'
let refs=[],attach='',guide='',size=id==='icon'?32:hero||g==='repair'||g==='layers'?96:64
let subject=hero?'one fully clothed chibi hero with the approved game weapon':g==='fx'?'one isolated game VFX element':g==='layers'?'one isolated registered transparent overlay':g==='repair'?'one corrected fully clothed hero pose':'one isolated fantasy game weapon'
let art='Original Emberfall pixel art. Produce '+subject+' in ONE square transparent PNG. One instant only. Target '+size+' by '+size+' logical pixels, crisp square clusters, transparent negative space, exact integer enlargement only. Shallow elevated 2.5D view. Dark plum selective outline, three flat values per material, upper-left warm highlights and cool slate shadows. Clear at native scale over #1C2130. No text, marks, grid, annotation arrows, labels, scene, UI, cast shadow, smears, blur, gradients, photorealism or multi-panel sheet.'
let direction='Screen direction '+d+' ('+dirs[d]+'). '+(d.includes('N')?'Rear view; hide the front of the face. Weapon passes behind the torso wherever they overlap.':d.includes('S')?'Front view. Weapon below chin in foreground.':'Readable side view, shoulder and elbow overlap cleanly.')
let lock='Keep A face, hair, outfit, proportions and original logical pixel scale. '+(gear?'Preserve every approved wardrobe item.':'Keep plain training shirt, trousers and shoes.')+' Center the 64px hero cell inside 96px with 16px padding. Root x48, standing baseline y78. Keep airborne feet above it. No limb duplication or resizing. Preserve hand contact and keep muzzle clear of face. '+(w===2?'One compact one-handed grip, free hand balances.':'Use two clearly separated hands on the weapon when aiming.')+' No embedded flashes, trails or projectiles.'
if(r)lock=lock.split('Preserve hand contact')[0]+' Ready pose reference only, override for release, interruption, switching or empty hands. '+r.pose+' Keep the face clear. No embedded effects.'
let tag=key+'_'+id+'_'+d+(moving?'_move'+m:'')+(hero&&gear?'_gear':'')+(count>1?'_F'+frame:'')
if(g==='art'){
if(id==='master'&&r){attach='Tạo mẫu độc lập, không cần ảnh súng.';guide=design}else if(id==='master'){refs=['rifle.png'];attach=w===0?'A · Rifle gốc bên dưới.':'A · Rifle bên dưới chỉ để tham chiếu nét vẽ và mật độ pixel.';guide=(w===0?'Refine the same weapon as A. ':'A sets pixel density only. Invent a distinct silhouette. ')+design}
else {attach='A · '+key+'_master_E.png đã duyệt.';guide='Lock material, proportion and silhouette to A. '+(id==='turn'?(r?'Aim toward screen ':'Barrel points screen ')+dirs[d]+'. ':'')}
guide+=' No hands, no character, no VFX.'+(['master','turn'].includes(id)?' Main grip pivot at (24,36) on the logical grid. Keep all tips inside two pixels of safe padding. Target overall profile length '+[34,29,17,24,30,39,26,32,46,42,30,25][w]+' pixels before foreshortening.':'')
}else if(hero){
const stride=moving&&['movingShot','strafe'].includes(id),leg=id==='strafe'?n+1:1+Math.floor(n*ms/count/500*16)%16
refs=[stride?'base_'+view(m)+'.png':base]
attach='A · '+(stride?view(m)+'_run_F'+pad(leg)+' đã duyệt'+(m.includes('W')?' (đổi chân theo hướng trái)':''):'Hero '+view(d)+' đã duyệt')+(gear?' mặc đúng bộ đồ':' mặc đồ tập')+'. B · '+key+'_turn_'+d+'.png. '+(id==='switch'?'C · vũ khí cũ.':id!=='aim'?'C · ảnh ngắm chuẩn cùng hướng nếu có.':'')+' PNG dưới đây là gốc #68 để đối chiếu.'
guide=lock+' B is the fixed '+name+' sprite. '+direction+(moving?' Feet and hips move screen '+dirs[m]+'. Keep upper-body aim independent. ':'')+(stride?'Preserve A leg phase. Follow the requested travel direction with a natural hip twist, never twist knees backward. ':'')+(id==='strafe'?'Stance half-cycle starts on anatomical '+(n<8?'right':'left')+' leg. ':'')+(id==='switch'?'C is the outgoing weapon. Never show both at once. ':'')+(['fire','movingShot'].includes(id)?(w===0?'Restrained quick one-pixel shoulder impulse. No head kick.':w===1?'One heavier two-pixel shoulder impulse, one simultaneous discharge, slower return.':'Keep one readable recoil arc.'):'')
}else if(g==='fx'){
attach='Không cần ảnh Hero. Từ F02 có thể đính kèm F01 để giữ bảng màu.';guide='Use '+color+' as the accent, cool shadows. Origin (32,32), axis screen '+dirs[d]+'. Keep the same pivot and radius budget across frames. Sparse hard-edged particles, no full-frame flash or white veil. No character, weapon, environment or damage numbers.'+(id==='flash'?(w===1?' One broad short fan for the entire shot.':' Narrow directional spark, low visual noise.'):'')
}else if(g==='layers'){attach='A · ảnh ghép chiến đấu 96×96 đã duyệt. B · ảnh gốc của lớp cần tách.';guide='Use A as the alignment reference, B for any hidden details. Return only the requested part. Preserve transparent space. '+direction}
else{attach='A · ảnh ghép lỗi 96×96. B · ảnh đúng của phần cần sửa, cùng hướng.';guide='Edit only the requested region of A using B as the reference. Preserve every other pixel cluster, outfit, pivot and timing. '+direction}
if(r){
 guide=guide.replace('Keep one readable recoil arc.','').replace('Narrow directional spark, low visual noise.','').replace('B is the fixed','B defines the design of the')
 if(['flash','smoke'].includes(id))guide+=' Align local origin with the '+r.origin+' for release effects.'
 if(id==='movingShot')guide+=' Keep legs in motion throughout.'
}
if(hero&&marks[key]&&['fire','movingShot'].includes(id))guide+=' Visual release or channel start is F'+pad(marks[key])+'. Follow the requested phase only. Never bake a projectile into the character.'

if(['hitFx','crit','blast'].includes(id))guide+=' Center on the impact point in world space, independent of the caster.'
if(id==='split')guide+=' Center at the projectile branching point.'
if(id==='dashFx')guide+=' Follow the body travel direction, independent of aim.'
if(id==='travel'){
 const flight={
 staff:'A compact amber sun seed bolt with a crisp forward tip. Keep trail separate.',
 bow:'A single slender fletched arrow. Center the shaft on the flight axis, tip forward.',
 tome:'A seamless middle segment of a narrow rune beam. Horizontal local axis, identical edge pixels at x0 and x63. No end caps, rotate at runtime.',
 disc:'The approved crescent from A spinning about its mass center. Preserve its original size and brass tip. No hand or painted trajectory.'
 }
 guide='Isolated flight layer. '+(key==='tome'?'Local horizontal tile for all aim directions. ':'Travel toward screen '+dirs[d]+'. ')+(flight[key]||'Short '+color+' tracer accent. A visual effect only, no change to hit timing.')+' No character, landscape, shadow or HUD.'
 if(key==='disc')attach='A · disc_master_E.png đã duyệt.'
}
let cue=(count>1?'Single frame '+(n+1)+' of '+count+' at '+time+' ms. ':'')+a.keys[n]
return {tag,ms,count,refs,attach,time,body:[art,guide,cue].join('\n\n')}}
function options(obj){return Object.entries(obj).map(([k,v])=>'<option value="'+k+'">'+v+'</option>').join('')}
$('weapon').innerHTML=options(weapons.map((x,i)=>x[1]+(i>1?' · Concept':'')))
$('group').innerHTML=options(groups);$('move').innerHTML=options(dirs)
let cd='E',cn=0,sequence=[],duration=500,active=0,playingC=true,startC=0,red=false
function setGroup(){ $('act').innerHTML=options(Object.fromEntries(Object.values(actions).filter(a=>a.g===$('group').value).map(a=>[a.id,actionFor(+($("weapon").value||0),a.id).title])))}
function current(n){return buildC(+$('weapon').value,$('act').value,cd,n,$('move').value,$('clothes').value==='gear')}
function fill(){
let id=$('act').value,w=+$('weapon').value,a=actionFor(w,id),p=current(cn),weapon=weapons[w]
$('spec').textContent=w===0?'8 phát/s · 30 viên · nạp 1,35 s':w===1?'1,6 phát/s · 6 viên · nạp 1,8 s':'Mẫu đề xuất · thời gian chỉ để xem thử'
$('aimPanel').hidden=['master','icon','pickup'].includes(id)||id==='travel'&&weapon[0]==='tome';$('movePanel').hidden=!['strafe','movingShot','dash','stop'].includes(id);$('clothesPanel').hidden=!['fight','motion','life'].includes(a.g)
$('compass').innerHTML=['NW','N','NE','W','','E','SW','S','SE'].map((v,i)=>v?'<button data-dir="'+v+'" class="'+(v===cd?'on':'')+'">'+['↖','↑','↗','←','','→','↙','↓','↘'][i]+' '+v+'</button>':'<span></span>').join('')
$('stepPanel').hidden=p.count===1;$('steps').innerHTML=a.keys.map((x,i)=>'<button data-n="'+i+'" class="'+(cn===i?'on':'')+'">F'+pad(i+1)+'</button>').join('')
$('marker').textContent=['fire','movingShot'].includes(id)?'Mốc hình tham khảo · F'+pad(marks[weapon[0]]||1)+' · '+(weapon[0]==='tome'?'bắt đầu tia':'phát đòn')+' · không dùng làm timer gameplay':'';
$('phase').textContent=p.count===1?'Một PNG riêng':p.time+' / '+p.ms+' ms · '+p.count+' khung tham chiếu'
$('fname').textContent=p.tag+'.png';$('attach').textContent=p.attach;$('accept').textContent=a.qa;$('feedback').textContent=''
$('wepRefs').innerHTML=p.refs.map(x=>'<a download="'+x+'" href="'+images[x]+'"><img src="'+images[x]+'"><span>↓ '+x+'</span></a>').join('')
$('combatText').value=p.body;duration=p.ms||500
}
function go(w,id,d='E',n=0){$('weapon').value=w;$('group').value=actions[id].g;setGroup();$('act').value=id;cd=d;cn=n;$('move').value='E';$('clothes').value='basic';fill()}
const tests=[[0,'master','Rifle'],[1,'master','Shotgun'],[0,'turn','Rifle hướng E'],[0,'aim','Ngắm ngang'],[0,'fire','Đỉnh giật',2],[0,'flash','Chớp nòng',1],[8,'master','Trượng'],[8,'fire','Thi triển',4],[9,'master','Cung'],[9,'fire','Thả tên',5],[10,'hold','Giữ tia'],[11,'reload','Bắt đĩa',2]]
$('picks').innerHTML=tests.map((x,i)=>'<button data-test="'+i+'">'+(i+1)+' · '+x[2]+'</button>').join('')
$('picks').onclick=e=>{let t=tests[e.target.dataset.test];if(t)go(t[0],t[1],'E',t[3]||0)}
$('compass').onclick=e=>{if(e.target.dataset.dir){cd=e.target.dataset.dir;fill()}}
$('steps').onclick=e=>{if(e.target.dataset.n!=null){cn=+e.target.dataset.n;fill()}}
for(let k of ['weapon','group','act','move','clothes'])$(k).onchange=()=>{if(k==='weapon'){const prev=$('act').value;setGroup();$('act').value=prev;cn=0}if(k==='group')setGroup();if(k==='group'||k==='act')cn=0;fill()}
$('copyC').onclick=async()=>{try{await navigator.clipboard.writeText($('combatText').value);$('feedback').textContent=' Đã chép'}catch{$('combatText').select();$('feedback').textContent=' Nhấn Ctrl+C'}}
function asText(p){return p.tag+'.png\n'+p.attach+'\n\n'+p.body}
$('batch').onclick=()=>{let p=current(0),a=document.createElement('a');a.href=URL.createObjectURL(new Blob([Array.from({length:p.count},(_,i)=>asText(current(i))).join('\n\n---\n\n')],{type:'text/plain;charset=utf-8'}));a.download=p.tag+'.txt';a.click();setTimeout(()=>URL.revokeObjectURL(a.href),2000)}
function tab(c){$('combat').hidden=!c;$('legacy').hidden=c;$('combatTab').classList.toggle('on',c);$('oldTab').classList.toggle('on',!c)}
$('combatTab').onclick=()=>tab(true);$('oldTab').onclick=()=>tab(false);go(0,'master');tab(true)
function showC(){if(!sequence.length)return;let f=sequence[active];$('csmall').src=$('cbig').src=f.src;$('cinfo').textContent=f.name+' · '+f.width+' px · '+duration+' ms/vòng'}
$('cfiles').onchange=async()=>{let batch=await Promise.all(Array.from($('cfiles').files).sort((a,b)=>a.name.localeCompare(b.name,undefined,{numeric:true})).map(async f=>{let im=new Image;im.name=f.name;im.src=URL.createObjectURL(f);await im.decode();return im}));if(!batch.length)return;if(batch.some(x=>x.width!==x.height||x.width!==batch[0].width||![32,64,96].includes(x.width))){batch.forEach(x=>URL.revokeObjectURL(x.src));return alert('Cần ảnh vuông cùng cỡ 32, 64 hoặc 96 px.')}sequence.forEach(x=>URL.revokeObjectURL(x.src));sequence=batch;active=0;startC=performance.now();showC()}
$('pauseC').onclick=()=>{playingC=!playingC;startC=performance.now()-duration*active/Math.max(1,sequence.length)}
$('nextC').onclick=()=>{playingC=false;active=(active+1)%(sequence.length||1);showC()}
$('changeC').onclick=()=>{red=!red;$('csmall').style.background=$('cbig').style.background=red?'#683943':'#1c2130'}
function loopC(t){if(playingC&&sequence.length&&!$('combat').hidden){let f=Math.floor(Math.max(0,t-startC)%duration/duration*sequence.length);if(f!==active){active=f;showC()}}requestAnimationFrame(loopC)}requestAnimationFrame(loopC)
