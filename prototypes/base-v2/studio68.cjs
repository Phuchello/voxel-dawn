// node studio68.cjs <#68 art folder> <reach7 folder> <output folder>
const fs=require('node:fs'), path=require('node:path'), cp=require('node:child_process')
const [art,camp,out]=process.argv.slice(2).map(p=>path.resolve(p))
cp.execFileSync(process.execPath,[path.join(__dirname,'outfit68.cjs'),art,out,'--studio'],{stdio:'inherit'})
const project=JSON.parse(fs.readFileSync(path.join(camp,'generated.project.json')))
const rel=file=>path.relative(out,file).replaceAll('\\','/')
function rebase(o){
  for(const [key,v] of Object.entries(o)){
    if(key==='$path')o[key]=rel(path.resolve(camp,v))
    else if(v && typeof v==='object') rebase(v)
  }
}
rebase(project.tree)
// Solo QA only. Pass "inherit" to preserve the source place's spawn speed.
const qaSpeed=process.argv[5]??'5.6'
const starter=project.tree.StarterPlayer
starter.$properties={...starter.$properties,AutoJumpEnabled:false,CharacterJumpPower:0,CharacterJumpHeight:0}
// Optional solo test ledges. Leave both original maps untouched.
if(process.argv.includes('--fall-qa')){
  const campScript=project.tree.ServerScriptService.Camp
  const source=fs.readFileSync(path.resolve(out,campScript.$path),'utf8')
  const marker='deck("Plaza", 0, 0, 2, 38, 32)'
  if(!source.includes(marker))throw Error('Unexpected QA camp layout')
  fs.writeFileSync(path.join(out,'FallQA.server.luau'),source.replace(marker,marker+`
deck("FallQA", -10, 8, 2, 8, 6, "r_brick")
deck("FallArenaQA", -8, 8, -104, 8, 6, "r_brick")
`))
  campScript.$path='FallQA.server.luau'
}
if(qaSpeed!=='inherit'){
  const speed=Number(qaSpeed)
  if(!Number.isFinite(speed)||speed<=0)throw Error('Expected a positive QA speed or inherit')
  starter.$properties={...starter.$properties,CharacterWalkSpeed:speed}
}
const world=project.tree.StarterPlayer.StarterPlayerScripts.World
let code=fs.readFileSync(path.resolve(out,world.$path),'utf8')
// Allow a clean checkout of the original camp (#36) as well as M02/F02.
const edits=world.Marksman ? [
  ['if key ~= h.key or index ~= h.index then','if p~=me and (key ~= h.key or index ~= h.index) then'],
  ['h.anchor.Position = ground - L.Origin + Vector3.new(0, 0.12 + lift, 0)','$&\n if p==me then outfit.update(h.art,r.Position,vel) end'],
  ['style.Visible = not arena and not ready','style.Visible = false']
] : [
  ['if key ~= h.key then','if p~=me and key ~= h.key then'],
  ['h.art.Rotation = walking and math.sin(h.walk) * 3 or 0',
   `if p == me then
       local hum = c:FindFirstChildOfClass("Humanoid")
       local hip = if hum then hum.HipHeight else 2
       if hum and hum.RigType == Enum.HumanoidRigType.R6 then
         local leg = c:FindFirstChild("Left Leg")
         hip += if leg then leg.Size.Y else 2
       end
       local sole = r.Position - Vector3.new(0, hip + r.Size.Y/2, 0)
       local ground = if floor then floor.Position else sole
       h.anchor.Position = ground - L.Origin + Vector3.new(0, 0.12 + math.max(0,sole.Y-ground.Y), 0)
       outfit.update(h.art,r.Position,vel)
     else
       h.art.Rotation = walking and math.sin(h.walk) * 3 or 0
     end`]
]
edits.push(['local heroes = {}','local outfit=require(script.Outfit)\nlocal heroes = {}'])
for(const [from,to] of edits){
  if(code.split(from).length!==2)throw Error('Unexpected camp version: '+from)
  code=code.replace(from,to)
}
fs.writeFileSync(path.join(out,'Camp68.client.luau'),code)
world.$path='Camp68.client.luau'
world.Outfit={$path:rel(path.join(__dirname,'Outfit.luau')),Data:{$path:'OutfitData.luau'},Aim:{$path:rel(path.join(__dirname,'Aim.luau'))}}
world.Outfit.Dash={$path:rel(path.join(__dirname,'Dash.luau')),Config:{$path:rel(path.join(__dirname,'../../src/shared/Config/GameConfig.luau'))}}
world.Outfit.Rescue={$path:rel(path.join(__dirname,'Rescue.luau'))}
world.Outfit.Pickup={$path:rel(path.join(__dirname,'Pickup.luau'))}
world.Outfit.Idle={$path:rel(path.join(__dirname,'Idle.luau'))}
world.Outfit.Stride={$path:rel(path.join(__dirname,'Stride.luau'))}
world.Outfit.Life={$path:rel(path.join(__dirname,'Life.luau'))}
const file=path.join(out,'hero.project.json')
fs.writeFileSync(file,JSON.stringify(project))
cp.execFileSync('rojo',['build',file,'-o',path.join(out,'EmberReach-Hero68.rbxl')],{stdio:'inherit'})
