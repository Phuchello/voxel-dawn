// node render.cjs | ffmpeg -f rawvideo -pix_fmt rgba -s 1440x840 -r 24 -i - -pix_fmt yuv420p comparison.mp4
const fs=require('node:fs'),{createCanvas,ImageData}=require('@napi-rs/canvas')
const frames=fs.readFileSync('frames.rgba'), meta=require('./frames.json')
const W=1440,H=840,c=createCanvas(W,H),ctx=c.getContext('2d')
const tiny=createCanvas(176,104),t=tiny.getContext('2d')
const cyan='#7ce8ff', cream='#f5f1de',amber='#ffc376',muted='#a2b8cd'
function box(x,y,w,h,col){ctx.fillStyle=col;ctx.fillRect(x,y,w,h)}
function text(s,x,y,size,color=cream,bold=true){
 ctx.font=(bold?'bold ':'')+size+'px "DejaVu Sans"';ctx.fillStyle=color;ctx.fillText(s,x,y)
}
function ring(x,y,color){ctx.lineWidth=2;ctx.strokeStyle=color;ctx.beginPath();ctx.arc(x,y,15,0,Math.PI*2);ctx.stroke()}
function panel(i,j,d){
 const X=32+j*696, Y=177, col=j?cyan:amber, off=(2*i+j)*176*104*4
 const img=new ImageData(new Uint8ClampedArray(frames.buffer,frames.byteOffset+off,176*104*4),176,104)
 t.putImageData(img,0,0)
 box(X,116,680,597,'#152339')
 text(j?'B    CĂN CHÂN + SÚNG':'A    MỐC GỐC',X+24,156,24,col)
 text(j?'5 STUD   /   +1 PX SAU':'5 STUD   /   0 PX',X+428,155,19,muted)
 const grad=ctx.createLinearGradient(0,Y,0,Y+432)
 grad.addColorStop(0,'#20364a');grad.addColorStop(1,'#324957')
 box(X,Y,680,432,grad)
 for(let x=0;x<680;x+=40)box(X+x,Y,1,432,'#b5e8ff0c')
 for(let y=0;y<432;y+=40)box(X,Y+y,680,1,'#b5e8ff0c')
 const ox=X-12,oy=Y+12
 const baseline=oy+88*4
 ctx.fillStyle='#09122488';ctx.beginPath();ctx.ellipse(ox+292,baseline,97,12,0,0,2*Math.PI);ctx.fill()
 box(X+18,baseline,644,2,'#9cedce')
 ctx.imageSmoothingEnabled=false
 ctx.drawImage(tiny,ox,oy,704,416)
 let shift=!j&&d.key.startsWith('back')?1:0
 const px=x=>ox+(33+x)*4+2, py=y=>oy+(11+y-shift)*4+2
 ring(px(d.hx),py(d.hy),amber);ring(px(d.mx),py(d.my),cyan)
 text('4×',X+20,Y+37,18,muted)
 text('Y 76',X+22,baseline-10,16,cream)
 ctx.drawImage(tiny,X+4,609)
 text('1×',X+156,667,17,muted)
 text('CHÂN',X+227,647,16,muted)
 text('Y '+(j?d.new:d.old),X+227,688,26,col)
 text('TAY',X+341,647,16,amber)
 text(d.hx+' · '+(d.hy-shift),X+341,688,24)
 text('ĐẦU NÒNG',X+483,647,16,cyan)
 text(d.mx.toFixed(1)+' · '+(d.my-shift).toFixed(1),X+483,688,21)
}
async function render(){
for(let i=0;i<meta.length;i++){
 let d=meta[i]
 box(0,0,W,H,'#0b1423')
 text('VOXEL DAWN     /     MARKSMAN',32,42,20,cyan)
 text('Chuyển hướng và ngắm bắn',32,88,34)
 text((d.key.startsWith('back')?'QUAY LƯNG':'MẶT TRƯỚC')+'     /     '+(d.key.includes('hat')?'ĐỘI MŨ':'BỎ MŨ')+'     /     '+(d.run?'CHẠY':'ĐỨNG'),786,80,22)
 panel(i,0,d);panel(i,1,d)
 text('Luau  •  Thử nghiệm ngoại tuyến  /  Cùng pha chuyển động, cùng khẩu rifle',34,762,21,muted,false)
 text('FRAME  '+String(i+1).padStart(3,'0')+'  /  288',1151,762,20,cream)
 box(32,795,1376,5,'#26374d');box(32,795,1376*(i+1)/288,5,cyan)
 if([0,36,60,100].includes(i))fs.writeFileSync('frame'+i+'.png',c.toBuffer('image/png'))
 if(!process.stdout.write(Buffer.from(ctx.getImageData(0,0,W,H).data.buffer)))await new Promise(r=>process.stdout.once('drain',r))
}
}
render()
