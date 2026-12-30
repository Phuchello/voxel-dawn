const fs=require('fs'),{PNG}=require('pngjs'),read=f=>fs.readFileSync(f,'utf8'),png=f=>PNG.sync.read(fs.readFileSync(f+'.png'))
const old=png('sprites'),modern=png('atlas'),wolf=png('wolf'),all=require('./tiles.json'),extra=require('./rects.json')
for(let key in extra)all['r_'+key]=extra[key]
let frames=[]
for(const name of 'hero chest candle_light tool_rack west shade warm blue white camp_banner camp_bench grass moss ivy barrel books sack supply_crate anvil lamp_light fire hearth_base burning_bowl pine sun_pillar gate_light ready_ring ready_lit rail_end ember_spark cloud_bank beacon_dark beacon_pulse glow_pool'.split(' ').concat(Object.keys(extra).filter(k=>!['deck','ring','pit','cistern','awning','parapet','corner','flume','seam','lip','cap','postUnused','oven','stairs','abyss','rail'].includes(k)).map(k=>'r_'+k))){
 for(let [i,[x,y,w,h]] of all[name].entries())frames.push({name,i,x,y,w,h,img:name.startsWith('r_')?modern:old})
}
for(let i=0;i<6;i++)for(let flip=0;flip<2;flip++)frames.push({name:flip?'wolfW':'wolf',i,x:i*96,y:0,w:96,h:64,img:wolf,flip})
const parts=png('parts')
for(let i=0;i<10;i++)frames.push({name:'doll',i,x:i*48,y:0,w:48,h:48,img:parts})
const atlas=new PNG({width:1024,height:1024}),tiles={}
let left=1,top=1,line=0
for(const {name,i,x,y,w,h,img,flip} of frames.sort((a,b)=>b.h-a.h)){
 if(left+w>=1024){left=1;top+=line+2;line=0}
 if(top+h>=1024)throw Error(name+' overflow')
 for(let j=0;j<h;j++)for(let u=0;u<w;u++){
 let p=((y+j)*img.width+x+(flip?w-1-u:u))*4
 if(img.data[p+3])atlas.data.writeUInt32LE(img.data.readUInt32LE(p),((top+j)*1024+left+u)*4)
 }
 ;(tiles[name]??=[])[i]=[left,top,w,h];left+=w+2;line=Math.max(h,line)
}
fs.mkdirSync('out',{recursive:true})
console.log('used height',top+line)
fs.writeFileSync('out/atlas.png',PNG.sync.write(atlas))
fs.writeFileSync('out/tiles.json',JSON.stringify(tiles))
const decoder=read('../../tools/build_sprite_preview.py').split('DECODER = """')[1].split('"""')[0],packed=[]
for(let j=0;j<atlas.data.length;){const n=atlas.data.readUInt32LE(j),start=j;do{j+=4}while(j<atlas.data.length&&atlas.data.readUInt32LE(j)===n);packed.push(((j-start)/4).toString(16)+':'+n.toString(16)+';')}
fs.writeFileSync('out/Textures.luau',decoder+'\nadd("sprites",1024,1024,"'+packed.join('')+'")\nreturn images\n')
let client={$path:'Reach.client.luau',Game:{$path:'Game.lua'},Scene:{$path:'Scene.lua'},Textures:{$path:'out/Textures.luau'},Tiles:{$className:'StringValue',$properties:{Value:JSON.stringify(tiles)}}}
fs.writeFileSync('reach.project.json',JSON.stringify({name:'EmberReach',tree:{$className:'DataModel',Players:{$className:'Players',$properties:{CharacterAutoLoads:false}},StarterPlayer:{$className:'StarterPlayer',StarterPlayerScripts:{$className:'StarterPlayerScripts',Reach:client}}}},null,2))

const lua='local Game=(function()\n'+read('Game.lua')+'\nend)()\nlocal scene=(function()\n'+read('Scene.lua')+'\nend)()\nlocal tiles={}'
+Object.entries(tiles).map(([k,frames])=>'\ntiles.'+k+'={'+frames.map(f=>'{'+f.join(',')+'}').join(',')+'}').join('')+`
local s=Game.new()
return function(_,cmd,a,b,dt,x,y,draw,text,button)
 if cmd=='tap' then Game.tap(s,a+(s.ox or 0),b+(s.oy or 0))
 elseif cmd=='act' and (s.page~='camp' or a~=9) and (a~=8 or s.page=='camp') then Game.action(s,a==9 and 4 or a)
 elseif cmd=='use' then
 if s.page=='camp' then Game.action(s,4) elseif s.page=='gate' then Game.action(s,1) end
 end
 local n=math.max(1,math.ceil(dt*50))
 for _=1,n do Game.step(s,dt/n,x,y) end
 scene(Game,s,tiles,function(...) draw(nil,...) end,function(...) text(nil,...) end,function(...) button(nil,...) end)
 return s.page
end`
const lib=read('node_modules/fengari-web/dist/fengari-web.js'),license=read('node_modules/fengari-web/LICENSE')
fs.writeFileSync('out/EmberReach.html',read('web.html').replace('/*FENGARI*/',()=> '/*'+license+'*/\n'+lib).replace('/*LUA*/',()=>JSON.stringify(lua)).replace('/*TILES*/',()=>JSON.stringify(tiles)).replace('ATLASPNG',fs.readFileSync('out/atlas.png').toString('base64')))
