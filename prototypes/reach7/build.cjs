// Pack the project's existing pixel sheets into one Studio-only texture.
const fs=require("fs"),{PNG}=require("pngjs")
const read=f=>fs.readFileSync(f,"utf8"), load=f=>PNG.sync.read(fs.readFileSync(f+".png"))
const frames=[],tiles={},atlas=new PNG({width:1024,height:1024})
function sheet(image,rects,names=Object.keys(rects),prefix=""){
 for(const key of names)rects[key].forEach(([x,y,w,h],index)=>frames.push({key:prefix+key,index,image,x,y,w,h}))
}
sheet(load("../reach/atlas"),require("../reach/rects.json"),"gate shutter ridge skyline pine dial hall records furnace spire bell bridge pier desk water slate brick drop wall bank awning trickle pavilion post hoist steps".split(" "),"r_")
sheet(load("../reach/sprites"),require("../reach/tiles.json"),"gate_light pine grass ivy moss barrel camp_banner camp_tent camp_bench tool_rack anvil lamp_light fire hearth_base burning_bowl supply_crate books training_dummy ready_ring ready_lit shade blue warm cloud_bank ember_spark beacon_dark beacon_pulse forge_light".split(" "))
for(const key of ["front","back","front_hat","back_hat"]){
 const img=load("../../assets/sprites/hero_marksman_female/chuan_80px/marksman_"+key)
 sheet(img,{[key]:[[0,0,80,80]]})
}
let x=1,y=1,line=0
for(const a of frames.sort((a,b)=>b.h-a.h)){
 if(x+a.w>=1024){x=1;y+=line+2;line=0}
 if(y+a.h>=1024)throw Error("atlas overflow: "+a.key)
 PNG.bitblt(a.image,atlas,a.x,a.y,a.w,a.h,x,y)
 ;(tiles[a.key]??=[])[a.index]=[x,y,a.w,a.h]
 line=Math.max(line,a.h);x+=a.w+2
}
fs.mkdirSync("out",{recursive:true})
const decoder=read("../../tools/build_sprite_preview.py").split('DECODER = """')[1].split('"""')[0]
const runs=[]
for(let i=0;i<atlas.data.length;){
 const n=atlas.data.readUInt32LE(i),start=i
 do{i+=4}while(i<atlas.data.length&&atlas.data.readUInt32LE(i)==n)
 runs.push(((i-start)/4).toString(16)+":"+n.toString(16)+";")
}
fs.writeFileSync("out/Textures.luau",decoder+'\nadd("world",1024,1024,"'+runs.join("")+'")\nreturn images\n')
fs.writeFileSync("out/tiles.json",JSON.stringify(tiles))
console.log("Frames",frames.length,"pixels high",y+line)
const project=JSON.parse(read("reach7.project.json"));project.tree.StarterPlayer.StarterPlayerScripts.World.Rects.$properties.Value=JSON.stringify(tiles);fs.writeFileSync("generated.project.json",JSON.stringify(project))
