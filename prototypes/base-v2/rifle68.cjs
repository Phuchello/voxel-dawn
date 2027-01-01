// Register the repository rifle and both hands in the same 64px pose.
// No combat state or network messages. The unarmed layers remain untouched.
const fs=require('node:fs')
const path=require('node:path')
const {PNG}=require('pngjs')
const assert=require('node:assert/strict')
const rifle=PNG.sync.read(fs.readFileSync(path.join(__dirname,
  '../../assets/sprites/hero_marksman_female/chuan_80px/rifle.png')))
assert.equal(rifle.width,80)
const scale=.55
const pitch=[0,0,2,2,2,0,0,0]
const drawGun=(gx,gy,degrees)=>{
  const r=degrees*Math.PI/180,c=Math.cos(r),s=Math.sin(r)
  function socket(x,y){
    const dx=x-28,dy=y-46
    return [gx+Math.round(scale*(dx*c-dy*s)),gy+Math.round(scale*(dx*s+dy*c))]
  }
  const img=new PNG({width:64,height:64})
  // Nearest opaque texel within the destination footprint preserves the
  // single-pixel barrel and sight. No translucent interpolation.
  const best=new Float32Array(4096).fill(Infinity)
  for(let y=0;y<rifle.height;y++)for(let x=0;x<rifle.width;x++){
    const src=(80*y+x)*4
    if(!rifle.data[src+3])continue
    const [u,v]=socket(x,y)
    assert(u>=0 && u<64 && v>=0 && v<64,'rifle clipped')
    const err=(scale*((x-28)*c-(y-46)*s)+gx-u)**2+(scale*((x-28)*s+(y-46)*c)+gy-v)**2
    const i=64*v+u
    if(err<best[i]){
      best[i]=err
      rifle.data.copy(img.data,i*4,src,src+4)
    }
  }
  return {img,grip:socket(28,46),support:socket(53,40),muzzle:socket(76,36)}
}

module.exports=function equip({views,read,spans,lifts,drawArms}){
  const mounts={}
  for(const [view,sequence] of Object.entries(views)){
    const side=view==='side',back=view==='back'
    const body=read('base_'+view),coat=read('top_hoodie_'+view)
    mounts[view]=[]
    sequence.forEach((pose,f)=>{
      const idle=f===16
      const bob=(side||back?0:-1)+(idle?0:lifts[f%8])
      const sway=idle||side?0:Math.round(Math.cos((f-1)*Math.PI/8))*(back?-1:1)
      const gx=(side?34:back?29:31)+sway
      const gy=(side?43:back?42:44)+bob
      const angle=(side?8:back?-17:24)+(idle?0:pitch[f%8])
      const {img,grip,support,muzzle}=drawGun(gx,gy,angle)
      const gun=['rifle',spans(img,0)]
      mounts[view].push({grip,support,muzzle})
      const arms=drawArms({view,grip,support,bob,sway,body,coat})
      // The static side base contains baked arms. Replace its torso and
      // hoodie only while equipped to avoid a second pair of hands.
      if(side && idle){
        for(const [name,source,x0,x1] of [['body',body,26,41],['coat',coat,26,41]]){
          const trimmed=new PNG({width:64,height:64})
          source.data.copy(trimmed.data)
          for(let y=32;y<=50;y++)for(let x=0;x<64;x++){
            if(x<x0 || x>x1)trimmed.data.writeUInt32LE(0,4*(y*64+x))
          }
          const i=pose.findIndex(([k])=>k===name)
          pose.splice(i+1,0,['carry_'+name,spans(trimmed,0,-1)])
        }
      }
      const group=Object.entries(arms).map(([k,v])=>[k,spans(v,0)])
      const under=group.filter(([k])=>k.startsWith('holdFar'))
      const over=group.filter(([k])=>!k.startsWith('holdFar'))
      const at=k=>pose.findIndex(([name])=>name===k)
      if(back){
        // Carry across the chest, behind the body and backpack from the rear.
        pose.unshift(...under,gun,...over)
      }else{
        const cut=at('head')>=0?at('head'):at('hair')
        pose.splice(cut,0,...under,gun,...over)
      }
      for(const [x,y] of [grip,support]){
        assert(arms.holdHands.data[4*(arms.holdHands.width*y+x)+3],view+' missing hand contact')
      }
    })
  }
  return mounts
}
