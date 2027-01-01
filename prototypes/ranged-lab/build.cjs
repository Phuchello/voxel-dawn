const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict')
const {execFileSync}=require('node:child_process')
process.chdir(__dirname)
const read=f=>fs.readFileSync(f,'utf8').replace(/^\uFEFF/,'').replace(/\r\n/g,'\n')
const refs={},png=(n,b)=>refs[n]='data:image/png;base64,'+b.toString('base64')
const dir='../hero-custom-reference/art/'
for(const n of fs.readdirSync(dir).filter(n=>/^(base_|hair_|top_|bottom_|shoes_|back_pack_|run_side_).*\.png$/.test(n)).sort())png(n,fs.readFileSync(dir+n))
png('rifle.png',fs.readFileSync('../../assets/sprites/hero_marksman_female/chuan_80px/rifle.png'))
for(const n of ['front-16.png','back-16.png','Outfit-16.png']){
 const ref='af3291c7ca6e7c55962bad33a92642382443112b:prototypes/base-v2/review/'+n
 png(n,execFileSync('git',['show',ref]))
}
const combat=read('combat.js').replace('function actionFor',()=>read('families.js')+'\nfunction actionFor')
const html=read('template.html').replace('/*DATA*/',()=>JSON.stringify(refs))
 .replace('<section><b>Thử',()=>read('progress.html')+read('combat.html')+'<div id="legacy" hidden><section><b>Thử')
 .replace('<script>','</div><script>').replace('</script>',()=> '\n'+combat+'\n'+read('progress.js')+'\n</script>')
assert(!/file:\/\/|[a-z]:\\Users\\|undefinedpx/i.test(html))
const ids=[...html.matchAll(/ id="([^"]+)"/g)].map(x=>x[1])
assert.equal(ids.length,new Set(ids).size)
const el=Object.fromEntries(ids.map(x=>[x,{value:'',before(){},classList:{toggle(){}}}]))
el.dir.value='side';el.job.value='base'
const ctx=vm.createContext({localStorage:{getItem(){return null},setItem(k,v){this.last=v}},document:{getElementById:id=>el[id]},requestAnimationFrame(){},assert})
const run=code=>vm.runInContext(code,ctx)
run(html.split('<script>')[1].split('</script>')[0])
console.log(run(`
let checked=0
for(let w=0;w<weapons.length;w++)for(let a of Object.values(actions))for(let d of Object.keys(dirs)){
 go(w,a.id,d)
 for(let n=0;n<actionFor(w,a.id).keys.length;n++){
  let p=current(n)
  assert(p.refs.every(x=>images[x]))
  assert(!p.body.includes('undefined')&&p.body.length>400&&p.time>=0)
  if(w>=8)assert(!/muzzle|barrel|stock|trigger|rifle|magazine|shotgun/i.test(p.body),p.tag)
  checked++
 }
}
for(const [w,f] of [[0,1],[8,5],[9,6],[10,3],[11,4]]){
 go(w,'movingShot','N',f-1)
 assert($('marker').textContent.includes('F'+pad(f)))
 $('move').value='W'
 assert(current(f-1).body.includes('Feet and hips move screen left'))
}
for(let w=8;w<=11;w++){
 go(w,'hitFx');assert(current(0).body.includes('impact point'));assert(!current(0).body.includes('Align local origin'))
 go(w,'cancel');assert(!current(0).body.includes('recoil'))
}
go(11,'travel');assert.equal(current(0).count,4)
go(10,'travel','NW');assert.equal(current(0).tag,'tome_travel_E')
go(1,'fire','N',2);assert.equal(current(2).ms,625)
go(0,'reload');assert.equal(current(0).ms,1350)
tab(false);render(true);assert(!$('legacy').hidden)
for(let d of ['front','side','back'])for(let j of ['base','run','idle','layer','gun','fix']){
 $('dir').value=d;$('job').value=j;render(true)
 for(let n=1;n<=16;n++)for(let k=0;k<(choices[j]?.length||1);k++){
  let p=prompt(d,j,n,k);assert(p.refs.every(r=>images[r]));assert(!p.body.includes('undefined'))
 }
}
[weapons.length,Object.keys(actions).length,checked]
`),'weapons, actions, frame checks including shared directions')
run(`
tab(true);go(8,'fire','E',4)
const original=tracker.active()
$('trackDone').onclick()
assert.equal($('mark').value,'3')
$('pending').onclick();assert.equal(cn,5)
assert.equal($('mark').value,'0')
go(8,'fire','N',4);assert.equal($('mark').value,'0')
go(8,'fire','E',4);assert.equal($('mark').value,'3')
$('hideText').onclick();assert($('combatText').hidden&&$('out').hidden)
tab(false);$('job').value='run';$('extra').value='0';i=1;render(true)
$('mark').value='2';$('mark').onchange()
assert.equal($('mark').value,'2')
$('pending').onclick();assert.equal(i,2)
assert.equal($('mark').value,'0')
assert.equal(tracker.decode(localStorage.last).items.length,2)
assert.throws(()=>tracker.decode('{"version":1,"items":[["invalid",3]]}'))
assert(!localStorage.last.includes('Original Emberfall'))
$('hideText').onclick();assert(!$('out').hidden)
`)
run(`
localStorage.getItem=function(){return this.last}
tracker=undefined
`)
run(read('progress.js'))
run(`
tab(true);go(8,'fire','E',4);assert.equal($('mark').value,'3')
$('clothes').value='gear';fill();assert.equal($('mark').value,'0')
tab(false);i=1;render(true);assert.equal($('mark').value,'2')
`)
console.log('Progress checks passed including restore')
const write=(f,data)=>fs.writeFileSync(f,data.trimEnd()+'\n')
write('Hero-Banana.html',html)
write('Weapons.txt',run("weapons.map((v,w)=>asText(buildC(w,'master','E',0,'E',false)))").join('\n\n---\n\n'))
write('Pilot.txt',run("tests.map(([w,id,,n])=>asText(buildC(w,id,'E',n||0,'E',false)))").join('\n\n---\n\n'))
