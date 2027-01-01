const fs=require('fs'),{PNG}=require('pngjs')
let src=fs.readFileSync('aim.rgba'),out=new PNG({width:640,height:320})
for(let k=0;k<8;k++)for(let y=0;y<160;y++){let off=((9*k)*160+y)*640;src.copy(out.data,((Math.floor(k/4)*160+y)*640+k%4*160)*4,off,off+640)}
fs.writeFileSync('Aim-1x.png',PNG.sync.write(out))
