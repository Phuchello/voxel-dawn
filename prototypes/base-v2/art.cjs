// Pixel rig. Coordinates in head and hair definitions are local to a 48 px cell.
const colors=['00000000','120f1b','ffcca6','e99e7c','fffefe','d8dfeb','303e61','212942',
 'e7ecf4','acbace','ffffff','7888a0','b57856','8a503b','d19169','63392f',
 '272c37','1b1e29','424a59','323746','d87b6a','f3ab85','f9c786']
const parts=['legR','legL','shorts','armR','armL','tank','tail','ears','head','face','hair','forearm']
const {stride}=require('./stride.cjs')
const poses=['idle','breath','blink','contact','load','push','flight','contact','load','push','flight','brake','settle','rest']
function draw(style,back,elf,f){
 const layers=Object.fromEntries(parts.map(p=>[p,new Uint8Array(48*48)]))
 let L,dy=0,dx=0
 const use=k=>L=layers[k]
 function pixel(x,y,c){
  y+=dy;x+=dx
  if(x<0||x>=48||y<0||y>=48)throw Error([style,f,x,y])
  L[y*48+x]=c
 }
 function box(a,b,x,y,c){for(let j=b;j<=y;j++)for(let i=a;i<=x;i++)pixel(i,j,c)}
 function row(y,x,w,c){box(x,y,x+w-1,y,c)}
 function poly(c,...v){
  for(let y=0;y<48;y++){
   const cuts=[]
   for(let i=0;i<v.length;i+=2){
    const [x0,y0]=v.slice(i,i+2),[x1,y1]=v.slice((i+2)%v.length,(i+2)%v.length+2)
    if((y0>y)!==(y1>y))cuts.push(Math.round(x0+(y+.5-y0)*(x1-x0)/(y1-y0)))
   }
   cuts.sort((a,b)=>a-b)
   for(let n=0;n<cuts.length;n+=2)row(y,cuts[n],cuts[n+1]-cuts[n],c)
  }
 }
 function edge(){
  const p=L.slice()
  for(let j=48;j<L.length-48;j++)if(!p[j]&&(p[j+1]||p[j-1]||p[j+48]||p[j-48]))L[j]=1
 }
 const moving=f>=3&&f<=10, phase=f-3, step=phase%4
 const lift=moving?[0,1,0,-1][step]:f===1||f===11?1:0
 if(moving){
  stride(phase,back,{use,box,row,edge,pixel})
 }else{
 for(const s of [-1,1]){
  const x=s===1?27:20
  use(s===1?'legR':'legL')
  const sole=44
  const foot=x+(f===11?s:0)
  const knee=x
  box(x-1,38+lift,x+1,40+lift,3)
  box(Math.min(knee,x)-1,39+lift,Math.max(knee,x)+1,Math.min(sole-1,41+lift),2)
  box(Math.min(knee,foot)-1,Math.min(sole-1,41+lift),Math.max(knee,foot)+1,sole-1,2)
  row(sole-1,foot-1-(s<0?1:0),4,2)
  pixel(foot+1,sole-1,3)
  edge()
  use(s===1?'armR':'armL')
  const a=s===1?29:18
  const [swing,h]=[0,36]
  const palm=a+s*(3+swing+(f===11?2:0)), elbow=a+s*(2+Math.max(0,swing-1))
  const y=h+lift
  function stroke(x0,y0,x1,y1){
   const n=Math.max(1,Math.abs(x1-x0),Math.abs(y1-y0))
   for(let k=0;k<=n;k++){
    const u=Math.round(x0+(x1-x0)*k/n),v=Math.round(y0+(y1-y0)*k/n)
    row(v,u-1,3,2);pixel(u-s,v,3)
   }
  }
  stroke(a,30+lift,elbow,33+lift);stroke(elbow,33+lift,palm,y)
  box(palm-1,y-1,palm+1,y,2);pixel(palm-s,y,3)
  edge()
 }
 dy=lift
 use('shorts')
 box(19,38,28,39,6);row(40,19,4,6);row(40,25,4,6)
 row(39,23,2,7);box(19,38,19,40,7);pixel(28,40,7);edge()
 use('tank')
 box(19,32,28,36,4);box(20,29,27,32,4);box(22,29,25,31,2)
 box(21,29,21,31,1);box(26,29,26,31,1);row(31,22,4,3)
 if(back){box(21,30,26,31,4);row(30,22,4,5)}
 box(19,33,19,36,5);box(28,33,28,36,5);edge()
 }
 dy=lift
 dx=moving?2:f===11?1:0
 use('ears')
 for(const s of [-1,1]){
  const x=s<0?11:36
  for(let k=0;k<3;k++){
   box(x+k*s,20, x+k*s,24-(k===2?1:0),2)
   if(k<2)box(x+k*s,21,x+k*s,23,3)
  }
  if(elf){
   for(let k=1;k<=6;k++){
    const top=20-Math.floor(k*.7), end=24-k
    box(x+k*s,top,x+k*s,end,2)
    if(k<6)box(x+k*s,top+1,x+k*s,end,3)
   }
  }
 }
 edge()
 use('head')
 const widths=[5,8,9,10,11,11,12,12,12,12,12,12,12,12,12,12,12,12,11,10,9,7]
 widths.forEach((w,i)=>{
  row(7+i,24-w,2*w,i===21?3:2)
  if(i>=6&&i<21){pixel(24-w,i+7,3);pixel(23+w,i+7,3)}
 })
 edge()
 if(!back){
  use('face')
  if(moving)dx+=3
  for(const x of [17,29]){
   box(x,f===2?22:19,x+1,f===2?22:23,1)
   if(f!==2)pixel(x,20,4)
  }
  row(24,15,2,3);row(24,31,2,3)
  pixel(22,24,1);pixel(25,24,1);row(25,23,2,1)
  if(moving)dx-=3
 }
 if(style){
  const [main,dark,shine,deep]=style===3?[12,13,14,15]:style===4?[16,17,18,19]:[8,9,10,11]
  if(style===2){
   use('tail')
   if(moving){
    // The loose end trails the head by a beat, like the cloth in the study.
    const h=[0,-2,0,2][step]
    poly(main,24,8,19,4,14,4,9,7+h,6,12+h,3,13+h,6,15+h,12,14+h,17,10,22,11)
    poly(dark,20,9,13,8+h,9,13+h,4,14+h,8,15+h,14,13+h)
    row(6,14,4,shine)
   }else{
    poly(main,24,9,28,3,33,3,37,8,38,14,40,16,36,16,32,14)
    poly(dark,27,7,31,4,35,9,37,15,31,13)
   }
   edge()
  }
  use('hair')
  if(back){
   box(15,24,32,27,dark)
   row(28,17,14,deep)
   const h=[0,6,7,6,7][style]
   poly(main,11,20,11,13,15,9,24,h,33,9,36,13,36,22,33,27,32,25,29,28,27,26,23,28,19,26,16,27,15,24,13,25)
   poly(dark,12,17,16,22,17,20,22,24,25,21,26,24,33,19,36,17,35,23,33,27,32,25,29,28,27,26,23,28,19,26,16,27,15,24,13,25)
  }
  if(style===1){
   poly(main,9,16,13,12,10,10,16,8,19,5,20,6,27,6,29,5,31,8,34,7,33,9,37,12,39,16,36,16,34,22,33,17,30,14,29,17,26,16,21,19,20,14,16,17,15,16,13,22,12,16)
   poly(dark,12,15,15,13,13,22);poly(dark,20,12,22,17,26,16,21,19)
   poly(dark,30,11,35,17,34,22,33,17);row(10,13,4,shine);row(11,16,4,shine)
   row(12,19,3,shine);row(12,25,2,shine);row(11,31,3,shine)
  }else if(style===2){
   poly(main,11,20,11,14,14,10,19,7,28,7,34,10,37,16,35,20,35,29,33,28,33,19,27,14,26,19,24,19,19,14,14,19,14,28,12,26)
   poly(dark,19,12,25,17,27,14,26,19,24,19)
   box(33,20,33,27,dark);box(12,17,12,24,dark)
   poly(shine,13,14,17,10,20,10,17,13);row(12,23,4,shine);row(11,30,2,shine)
  }else if(style===3){
   poly(main,10,17,10,14,12,12,11,9,16,9,20,5,26,5,30,7,33,7,37,11,38,17,35,21,34,18,31,17,28,14,27,17,23,19,19,15,15,18,14,22,12,17)
   poly(dark,11,12,14,16,19,13,14,21);poly(dark,20,11,24,17,28,14,26,18,23,19)
   poly(dark,30,14,35,17,37,14,35,21);row(11,15,3,shine);row(12,18,2,shine);row(11,29,3,shine)
  }else{
   poly(main,11,20,11,13,15,9,19,7,28,7,34,10,37,15,35,24,34,26,33,18,29,14,24,18,20,19,21,17,14,19,14,23,12,23)
   poly(dark,12,15,15,17,14,23,12,23);poly(dark,21,18,29,11,28,16,20,19)
   row(12,14,4,shine);row(13,17,3,shine);row(13,22,2,shine);row(11,30,3,shine)
   use('tail');box(11,20,36,27,dark);box(13,28,34,29,deep);edge();use('hair')
  }
  edge()
 }
 return layers
}
module.exports={draw,colors,parts,poses}
