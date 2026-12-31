const fs=require('node:fs'),{PNG}=require('pngjs')
const src=fs.readFileSync('frames.rgba'),w=176,h=104
const sheet=new PNG({width:w*4,height:h*2})
for(const [col,i] of [0,24,36,63].entries())for(let j=0;j<2;j++){
 for(let y=0;y<h;y++) {
  const start=((i*2+j)*h+y)*w*4
  src.copy(sheet.data,((j*h+y)*4+col)*w*4,start,start+w*4)
 }
}
fs.writeFileSync('Marksman-1x.png',PNG.sync.write(sheet))
