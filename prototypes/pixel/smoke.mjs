import {pathToFileURL} from 'node:url'
import fs from 'node:fs'
// An optional luau-web module path allows running without a local npm install.
const {LuauState} = await import(process.argv[2] ? pathToFileURL(process.argv[2]) : "luau-web")
const state=await LuauState.createAsync()
const src=n=>fs.readFileSync('prototypes/pixel/Pixel'+n+'.luau','utf8')
const v=src('View')
const slice=(a,b)=>v.slice(v.indexOf(a),v.indexOf(b,v.indexOf(a)))
for(const name of ['Art','Floor','View'])state.loadstring(src(name),name,true)
const tests=`
local Color3={fromHex=function(s) return s end}
local Instance={new=function() return {} end}
local UDim2={fromOffset=function(x,y)return {X={Offset=x},Y={Offset=y}} end}
local Vector2={new=function()return {}end}
local sprites=(function()
${src('Art')}
end)()
local palette=sprites.palette
${slice("local function box(","local entries =")}
local n=0
for kind,faces in pairs(sprites) do
 if kind=='palette' then continue end
 local e={kind=kind}
 setup(e,{})
 for face,source in pairs(faces) do
  local p=pose(kind,face)
  assert(p.w==e.w and p.h==e.h,kind..face)
  local lines=0
  for row in source:gmatch("[^\\n]+") do
   assert(#row==p.w,kind..face..row)
   lines+=1
  end
  assert(lines==p.h)
  for step=-1,1 do
   for _,flash in ipairs({false,true}) do
    paint(e,face,step,flash,flash,flash)
    for i,r in ipairs(p.runs) do
     assert(e.parts[i].Visible and e.parts[i].BackgroundColor3~=nil)
     if r.eye and flash then assert(e.parts[i].BackgroundColor3==palette.y) end
    end
    n+=1
   end
  end
 end
end
${slice('local function aim(','local function toggle(')}
local cam={WorldToViewportPoint=function(_,p)return p end}
local frame={Position=UDim2.fromOffset(631,370)}
local e={gun={},root={Position=vector.create(631,340,0)},muzzle={Position=vector.create(660,333,0),IsA=function()return true end,IsDescendantOf=function()return true end}}
local tests=0
for _,scale in ipairs({2,4,7}) do
 for x=-1,1 do for y=-1,1 do
  if x==0 and y==0 then continue end
  aim(e,cam,frame,vector.create(x,y,0),scale)
  local angle=math.rad(e.gun.Rotation)
  assert(math.abs(631+scale*(e.gun.Position.X.Offset+math.cos(angle)*8)-660)<.01)
  assert(math.abs(370+scale*(e.gun.Position.Y.Offset+math.sin(angle)*8)-333)<.01)
  tests+=1
 end end
end
return n,tests`
const [frames, directions] = await state.loadstring(tests,'smoke',true)()
if(frames !== 114 || directions !== 24) throw Error('Unexpected case count')
console.log(frames, 'sprite cases,', directions, 'muzzle projection cases passed')
state.destroy()
