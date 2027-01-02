// Audit the rendered alpha mask, not the intended joint transforms.
const {PNG}=require('pngjs'),fs=require('node:fs'),assert=require('node:assert/strict');
const root=process.argv[2]||'out';
const rows=JSON.parse(fs.readFileSync(root+'/frames.json')).rows;
let broken=0,total=0;
for(const name of rows){
 const p=PNG.sync.read(fs.readFileSync(root+'/'+name+'.png'));
 for(let t=0;t<18;t++){
  const solid=(x,y)=>p.data[((80*Math.floor(t/6)+y)*p.width+80*(t%6)+x)*4+3]>127;
  for(const [lo,hi] of [[28,40],[41,53]]){
   let bottom=76;
   const pixels=y=>Array.from({length:hi-lo+1},(_,j)=>lo+j).filter(x=>solid(x,y));
   while(bottom>=60&&!pixels(bottom).length)bottom--;
   let prev=pixels(60),ok=bottom>=70;
   for(let y=61;y<=bottom;y++){
    const next=pixels(y);
    // Keep only runs connected to the previous reachable row.
    const reachable=new Set(next.filter(x=>prev.includes(x)));
    for(const x of next)if(reachable.has(x-1))reachable.add(x);
    for(const x of next.reverse())if(reachable.has(x+1))reachable.add(x);
    prev=[...reachable];
    if(!prev.length)ok=false;
   }
   if(!ok)broken++;
   total++;
  }
 }
}
console.log(broken+' broken leg paths out of '+total);
assert.equal(broken,0);
