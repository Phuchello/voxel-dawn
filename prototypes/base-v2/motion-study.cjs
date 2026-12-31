// Data-only RUN study. No PNG generation, no changes to the game or gallery.
// Coordinates reproduce the existing 48px joint guides on the 80px canvas.
// They are not a fitted rig for the 64px Hero Custom reference.
const {nearLeg,farLeg,nearArm,farArm}=require('./stride.cjs')
const assert=require('node:assert/strict')
const CYCLE_PX=32, COUNTS=[8,16,24]
const bob=[0,1,0,-1,0,1,0,-1]
const turn=[1,1,0,-1,-1,-1,0,1]
const wrap=n=>{const r=n%1;return r<0?r+1:r||0}
const lerp=(a,b,t)=>a+(b-a)*t

function samplePose(phase){
 if(!Number.isFinite(phase))throw RangeError('Invalid phase')
 const pos=wrap(phase)*8,k=Math.floor(pos),t=pos-k,next=(k+1)%8
 const mix=arr=>arr[k].map((v,i)=>lerp(v,arr[next][i],t))
 const b=lerp(bob[k],bob[next],t),r=lerp(turn[k],turn[next],t)
 const pt=(x,y)=>[x+16,y+32]
 const limb=(far)=>{
  const [kx,ky,fx,fy,tilt]=mix(far?farLeg:nearLeg)
  const [ex,ey,hx,hy]=mix(far?farArm:nearArm)
  return {hip:pt(far?26:22,36+b),knee:pt(kx,ky),
   footPivot:pt(fx,fy),footTilt:tilt,
   shoulder:pt(far?29-r:20+r,30+b),elbow:pt(ex,ey),hand:pt(hx,hy)}
 }
 // Support intervals cover contact -> load -> push, excluding flight.
 const support=pos<=2?'far':pos>=4&&pos<=6?'near':null
 return {phase:wrap(phase),key:k,headRegistration:pt(26,7+b),
  pelvis:pt(24,36+b),near:limb(false),far:limb(true),support}
}

function frameAtDistance(distance,count){
 if(!Number.isFinite(distance)||!COUNTS.includes(count))throw RangeError('Invalid distance or count')
 return Math.floor(wrap(distance/CYCLE_PX)*count)
}

function schedule(count){
 if(!COUNTS.includes(count))throw RangeError('Invalid frame count')
 return Array.from({length:count},(_,i)=>samplePose(i/count))
}

function mirrorPoint([x,y]){return [79-x,y]}

// The support pivot travels backwards exactly 4 logical pixels per original
// key in the authored stance. Compare continuous anchors and held/rounded
// frames against that target; do not treat these as rendered-foot measurements.
function measure(count){
 const frames=schedule(count)
 let continuous=0,held=0,rounded=0
 for(let i=0;i<32000;i++){
  const distance=i/1000,p=distance/CYCLE_PX
  const actual=samplePose(p),side=actual.support
  if(!side)continue
  const contact=side==='far'?0:16
  const target=samplePose(contact/CYCLE_PX)[side].footPivot[0]+contact
  continuous=Math.max(continuous,Math.abs(actual[side].footPivot[0]+distance-target))
  const x=frames[frameAtDistance(distance,count)][side].footPivot[0]
  held=Math.max(held,Math.abs(x+distance-target))
  rounded=Math.max(rounded,Math.abs(Math.round(x)+distance-target))
 }
 return {count,cycleSeconds:0.6,poseHz:count/0.6,
  continuousPivotDriftPx:+continuous.toFixed(3),
  heldPivotDriftPx:+held.toFixed(3),roundedHeldPivotDriftPx:+rounded.toFixed(3),
  rgba64Bytes:count*64*64*4,rgba80Bytes:count*80*80*4}
}

function verify(){
 for(const count of COUNTS){
  const frames=schedule(count)
  assert.equal(frames.length,count)
  for(let i=0;i<count;i++)assert.equal(frameAtDistance(i*32/count,count),i)
  for(let k=0;k<8;k++)assert.deepEqual(frames[k*count/8],samplePose(k/8))
  assert.deepEqual(samplePose(0),samplePose(1))
  assert.deepEqual(samplePose(-0.125),samplePose(0.875))
  assert.equal(frameAtDistance(32,count),0)
  assert.equal(frameAtDistance(-0.01,count),count-1)
  for(const p of frames){
   for(const side of ['near','far']){
    const limb=p[side]
    for(const [key,value] of Object.entries(limb)){
     if(key==='footTilt')continue
     assert(value.every(v=>v>=0&&v<80))
     assert(mirrorPoint(mirrorPoint(value)).every((v,i)=>Math.abs(v-value[i])<1e-9))
    }
   }
   if(p.support)assert.equal(p[p.support].footPivot[1],76)
  }
  const m=measure(count)
  assert.equal(m.continuousPivotDriftPx,0)
  assert(m.heldPivotDriftPx<=32/count+0.001)
 }
 assert.throws(()=>schedule(12),RangeError)
 assert.throws(()=>samplePose(NaN),RangeError)
 assert.throws(()=>frameAtDistance(Infinity,16),RangeError)
 assert(measure(16).heldPivotDriftPx<measure(8).heldPivotDriftPx)
 assert(measure(24).heldPivotDriftPx<measure(16).heldPivotDriftPx)
}

if(require.main===module){
 verify()
 console.log('PASS: key registration, cycle seam, stance guide, distance phase, mirroring and sampling')
 console.table(COUNTS.map(measure))
}
module.exports={samplePose,frameAtDistance,schedule,mirrorPoint,measure,verify}
