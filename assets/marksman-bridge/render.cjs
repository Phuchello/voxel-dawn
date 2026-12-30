// Run from here with pngjs 7 and ImageMagick. See README for atlas provenance.
const fs = require("node:fs"), assert = require("node:assert/strict");
const {execFileSync} = require("node:child_process");
const {PNG} = require("pngjs");
const load = path => PNG.sync.read(fs.readFileSync(path));
const canvas = (width,height) => new PNG({width,height});
const save = (path,p) => fs.writeFileSync(path,PNG.sync.write(p));
const atlas = load(process.argv[2] || "../../prototypes/reach/atlas.png");
const views = ["front","front_hat","back","back_hat"].map(k =>
  load("../sprites/hero_marksman_female/chuan_80px/marksman_"+k+".png"));
const ink = 0x191729ff;
function dot(p,x,y,c){
  assert(x>=0 && x<p.width && y>=0 && y<p.height);
  p.data.writeUInt32BE(c,4*(p.width*y+x));
}
function pixel(p,x,y){return p.data.readUInt32BE(4*(p.width*y+x));}
function box(p,x,y,w,h,c){
  for(let i=0;i<w;i++) for(let j=0;j<h;j++) dot(p,x+i,y+j,c);
}
function recolor(c){
  const [r,g,b]=[c>>>24,c>>>16&255,c>>>8&255];
  if(r>g && g>b && r<210 && r-b>16)
    return [0x202339ff,0x283956ff,0x345782ff,0x488da0ff,0x8ac5bdff][Math.min(4,Math.floor(r/39))];
  if(b>r && g>r && b>45) return b>90?0xffaf53ff:0xae4535ff;
  return c;
}
// Source-space arm and scarf masks. Extend the coat under the moving sleeves.
const swing=[0,1,2,1,0,-1,-2,-1];
function pose(view,coat,step){
  const p=canvas(80,80), img=views[view], rear=view>=2;
  const running=step>=0, arm=running?swing[step]:0;
  const lift=running?Math.abs(arm):0;
  const dy=(rear?1:0)-lift;
  const layers=[[],[],[],[]];
  for(let y=0;y<80;y++)for(let x=0;x<80;x++){
    let c=pixel(img,x,y);
    if((c&255)<128)continue;
    c=(c|255)>>>0;
    const scarf=y>=43 && y<=51 && x<23;
    const sleeve=y>=48 && y<=61 && (x<29 || x>=51);
    const leg=y>=66 && (y>=70 || (x>=30 && x<=50));
    if(coat && y>=41 && y<=69 && !(sleeve && y>=57) && !leg)c=recolor(c);
    if(scarf){
      const lag=running?swing[(step+7)%8]:0;
      layers[2].push([x,y+dy+Math.round(lag*(23-x)/8),c]);
    }else if(leg){
      const side=x<41?1:-1;
      const raise=Math.max(0,arm*side);
      const shift=running?Math.round(swing[(step+2)%8]*side*(y-65)/10):0;
      const boot=y>69;
      layers[0].push([x+shift,y+(rear?1:0)+(side===-1 && arm>0 && boot?Math.min(y-69, rear?1:2):0)-raise*(boot?3:1),c]);
    }else if(sleeve){
      const side=x<40?1:-1;
      const push=Math.round(arm*side*(y-47)/10);
      layers[3].push([x-Math.abs(push)*side,y+dy+push,c]);
    }else layers[1].push([x,y+dy,c]);
  }
  if(running){
    box(p,31,60+dy,18,10,ink);
    if(arm>0)box(p,43,67,6,6,ink);
    box(p,26,49+dy,27,12,coat?0x283956ff:0x543125ff);
  }
  for(const layer of layers)for(const [x,y,c] of layer)dot(p,x,y,c);
  return p;
}
function blit(p,src,x,y){
  for(let a=0;a<src.width;a++)for(let b=0;b<src.height;b++){
    const c=pixel(src,a,b);
    if(c&255)dot(p,x+a,y+b,c);
  }
}
function small(src){
  const p=canvas(48,48);
  // Nearest sampling with explicit first and last opaque rows.
  for(let y=0;y<42;y++)for(let x=0;x<46;x++){
    const c=pixel(src,Math.round(40+(x-23)*71/41),5+Math.round(y*71/41));
    if(c&255)dot(p,x+1,y+3,c);
  }
  return p;
}
function bounds(p){
  const ys=[];
  for(let y=0;y<p.height;y++)for(let x=0;x<p.width;x++)if(pixel(p,x,y)&255)ys.push(y);
  return [Math.min(...ys),Math.max(...ys)];
}
const sheet=canvas(48*9,48*8);
for(let row=0;row<8;row++)for(let i=0;i<=8;i++){
  const p=pose(row%4,row>=4,i-1);
  assert.equal(bounds(p)[1],76);
  const tile=small(p);
  assert.equal(bounds(tile)[1],44);
  blit(sheet,tile,i*48,row*48);
}
save("poses.png",sheet);
const frames=[];
for(let t=0;t<32;t++){
  const frame=canvas(384,224);
  for(let y=0;y<224;y++)for(let x=0;x<384;x++){
    const v=y%112;
    const c=v>=48 && v<102?pixel(atlas,534+x%96,514+v-48):pixel(atlas,102+x%96,323+v%96);
    dot(frame,x,y,c);
  }
  const step=t>=6 && t<22?(t-6)%8:-1;
  const dx=Math.min(16,Math.max(0,t-5))*2-16;
  for(let row=0;row<2;row++)for(let col=0;col<4;col++){
    const view=(row*2)+((col+(t>=25?1:0))%2), base=86+112*row, x=48+96*col+dx;
    const p=pose(view,(col>=2)!==(t>=22),step);
    const src=col<2?p:small(p);
    const foot=col<2?76:44;
    const w=col<2?17:10;
    for(let u=-w;u<=w;u++) for(let v=-3;v<=3;v++)
      if((u/w)**2+(v/3)**2<1)dot(frame,x+u,base+v,0x202030ff);
    blit(frame,src,x-src.width/2,base-foot);
  }
  if(!t)execFileSync("convert",["-size","384x224","-depth","8","rgba:-","+dither","-colors","192","stand.png"],{input:frame.data});

  frames.push(frame.data);
}
execFileSync("convert",["-delay","10","-size","384x224","-depth","8","rgba:-","+dither","-remap","stand.png","-loop","0","-layers","Optimize","bridge.gif"],{input:Buffer.concat(frames)});
console.log("PASS 72 poses, grounded rows 76 and 44, 32 frames");
