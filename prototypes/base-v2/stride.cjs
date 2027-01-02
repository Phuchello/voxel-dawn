// 3/4 view, moving to screen right. The other direction mirrors the full
// composite. Coordinates describe the old #66 stride in the shorter V2 rig.
// Rows are contact, load, pass, flight, repeated with the other foot leading.
// Each leg = knee x/y, pivot x/y, foot angle. Each arm = elbow x/y, fist x/y.
const nearLeg=[
 [19,39,15,43,2], [21,40,16,42,2], [26,38,20,42,2], [29,37,26,42,0],
 [28,39,30,44,-1], [27,40,26,44,0], [24,40,22,44,1], [20,38,16,43,2]
]
const farLeg=[
 [30,38,32,44,-1], [30,40,28,44,0], [26,40,24,44,1], [22,38,18,43,2],
 [21,39,16,42,2], [23,40,17,41,2], [28,38,21,42,2], [31,37,28,42,0]
]
const nearArm=[
 [20,35,25,32], [20,36,24,34], [17,35,20,36], [15,33,16,36],
 [14,32,15,35], [15,33,16,36], [17,35,20,36], [19,34,24,32]
]
const farArm=[
 [32,32,31,35], [31,34,31,36], [30,35,32,35], [30,34,34,32],
 [31,34,35,31], [31,35,34,33], [30,35,32,35], [31,33,31,35]
]
function stride(p,back,{use,box,row,edge,pixel}){
 const bob=[0,1,0,-1][p%4]
 const turn=[1,1,0,-1,-1,-1,0,1][p]
 // Thick, connected pixel paths. Hands, feet and head stay rigid.
 function line(x,y,u,v,r,c){
  const n=Math.max(1,Math.abs(x-u),Math.abs(y-v))
  for(let i=0;i<=n;i++){
   const a=Math.round(x+(u-x)*i/n),b=Math.round(y+(v-y)*i/n)
   box(a-r,b-r,a+r,b+r,c)
  }
 }
 for(const far of [true,false]){
  const [x,y,u,v,tilt]=(far?farLeg:nearLeg)[p]
  const hip=far?26:22
  const tone=far?3:2
  use(far?'legR':'legL')
  line(hip,36+bob,x,y,1,tone)
  // A bent shin and the heel trail the knee during recovery.
  const ankle=u-(tilt<0?0:1)
  line(x,y,ankle,v-2-Math.max(0,tilt),1,tone)
  if(tilt===2){
   row(v-3,u-2,3,tone);row(v-2,u-2,3,tone);row(v-1,u-1,2,tone)
  }else if(tilt===1){
   row(v-2,u-3,3,tone);row(v-1,u-2,3,tone)
  }else{
   row(v-1,u-1,tilt<0?2:4,tone);row(v-2,u,4,tone)
   if(tilt<0)row(v-3,u+2,2,tone)
  }
  // Shorts follow each thigh so the raised knee can cross the pelvis.
  const cuffX=Math.round(hip*.4+x*.6),cuffY=Math.round((36+bob)*.4+y*.6)
  line(hip,36+bob,cuffX,cuffY,1,far?7:6)
  row(cuffY,cuffX-2,4,far?7:6)
  row(cuffY+1,cuffX-1,3,far?7:6)
  edge()
  // On the rear view the fist in front of the chest is hidden by the shirt.
  use(!back&&!far?'forearm':far?'armR':'armL')
  const [ex,ey,hx,hy]=(far?farArm:nearArm)[p]
  const shoulder=far?29-turn:20+turn
  line(shoulder,30+bob,ex,ey,1,tone)
  if(back&&!far)line(18,30+bob,Math.min(ex,17),ey,1,tone)
  line(ex,ey,hx,hy,1,tone)
  box(hx-1,hy-1,hx+1,hy+1,2)
  row(hy+1,hx-1,3,3);pixel(hx-1,hy,3)
  edge()
 }
 use('shorts')
 box(20,35+bob,27,37+bob,6)
 row(37+bob,20,3,7)
 edge()
 use('tank')
 for(let y=29;y<=35;y++){
  const x=19+Math.round((35-y)/4)
  row(y+bob,x,10,4)
  row(y+bob,x,2,5)
  if(!back&&y<32)row(y+bob,x+4,4,y===31?3:2)
 }
 edge()
}
module.exports={stride,nearLeg,farLeg,nearArm,farArm}
