// Import the transparent 3x2 study into foot-aligned, independently animated parts.
// Sample hard texels at source landmarks. No continuous image filtering.
const fs=require('fs'),{PNG}=require('pngjs')
const src=PNG.sync.read(fs.readFileSync('study.png'))
const out=new PNG({width:48*10,height:48})
const rows=[15,27,38,49,60,71,82,94,106,117,129,140,152,164,176,186,194,206,218,226,238,244,255,264,273,284,296,306,317,329,340,351,363,372,384,397,412,421,432,442,454,465,479,497]
for(let h=0;h<3;h++)for(let y=0;y<44;y++)for(let x=0;x<48;x++){
 const dx=x-24
 if(y>=24&&h!==0)continue
 let scarf=y<29&&Math.abs(dx)<=28-y
 let hand=Math.abs(dx)>=8
 let part=y<24?h:scarf?5:y>=36?(dx<0?7:8):hand&&y>=34?9:3
 for(let j=0;j<=(part===3||part===5?1:0);j++){
 let u=Math.round([285,768,1252][h]+dx*11.55)
 let v=rows[y]+j*512
 let k=(v*src.width+u)*4
 if(src.data[k+3]<128)continue
 const a=((y+2)*out.width+(part+j)*48+x)*4
 src.data.copy(out.data,a,k,k+3)
 out.data[a+3]=255
 }
}
fs.writeFileSync('parts.png',PNG.sync.write(out))
