// Build a disposable Studio-only copy. Neither QA hooks nor counters ship in src.
const fs=require('node:fs'), path=require('node:path'), cp=require('node:child_process')
process.chdir(path.resolve(__dirname,'../../..'))
const project=JSON.parse(fs.readFileSync('default.project.json'))
const tree=project.tree
fs.mkdirSync('build',{recursive:true})
const dir=fs.mkdtempSync('build/check63-')
tree.ReplicatedStorage.Shared.$path='../../src/shared'
const control=process.argv.includes('--control')
tree.ReplicatedStorage.QAControl={$className:'BoolValue',$properties:{Value:control}}
tree.ServerScriptService.Server.$path='server'
tree.StarterPlayer.StarterPlayerScripts.Client.$path='client'
for(const k of ['client','server'])fs.cpSync('src/'+k,dir+'/'+k,{recursive:true})
function patch(p,from,to){
 const file=dir+'/'+p,s=fs.readFileSync(file,'utf8')
 if(!s.includes(from))throw Error(from)
 fs.writeFileSync(file,s.replace(from,to))
}
// Both variants contain #49 and #59. Only the #63 rendering modules differ.
for(const k of ['CombatVFX','PixelSpriteRenderer']){
 const file='client/'+k+'.luau'
 const old=cp.execFileSync('git',['show','55065e1:src/'+file],{encoding:'utf8'})
 fs.writeFileSync(dir+'/client/Control'+k+'.luau',old)
 patch(file,'--!strict','--!strict\nif game.ReplicatedStorage.QAControl.Value then return require(script.Parent.Control'+k+') end')
}
patch('client/ControlPixelSpriteRenderer.luau','sem:Emit(4)','_G.qa63Spark(sem); sem:Emit(4)')
patch('client/ControlPixelSpriteRenderer.luau','dem:Emit(7)','_G.qa63Spark(dem); dem:Emit(7)')
patch('client/CombatDetail.luau','em:Emit(math.round','_G.qa63Spark(em); em:Emit(math.round')
patch('client/CombatVFX.luau','item.gui.Enabled = true','item.gui.Enabled = true; _G.qa63Label(item.label,isCrit)')
patch('client/ControlCombatVFX.luau','label.Parent = bb','label.Parent = bb; _G.qa63Label(label,isCrit)')
patch('client/AdaptiveQuality.luau','Policy.sample(state, dt)','if _G.qa63Tier then state.level=_G.qa63Tier else Policy.sample(state,dt) end')
patch('client/init.client.luau','local Shared =','assert(game:GetService("RunService"):IsStudio())\nrequire(script.QA63)()\nlocal Shared =')
patch('server/WaveService.luau','local def = WAVES[waveIndex]\n\tif enemyApi then'.replaceAll('\n',fs.readFileSync(dir+'/server/WaveService.luau','utf8').includes('\r\n')?'\r\n':'\n'),
 'local def = WAVES[waveIndex]\n if enemyApi then\n table.clear(spawnQueue)\n enemyApi.SpawnEnemy("Walker",{CustomControlled=true,HealthMultiplier=150,SpawnPos=Vector3.new(0,1,-14)})')
fs.copyFileSync(path.join(__dirname,'Monitor.luau'),dir+'/client/QA63.luau')
fs.copyFileSync(path.join(__dirname,'Signals.server.luau'),dir+'/server/Signals.server.luau')
fs.writeFileSync(dir+'/test.project.json',JSON.stringify(project))
const local=process.argv.includes('--local')
if(local){
 const {PNG}=require('pngjs')
 const decoder=fs.readFileSync('tools/build_sprite_preview.py','utf8').match(/DECODER = """([\s\S]*?)"""/)[1]
 const lines=[decoder],folder='assets/sprites/package_a/'
 for(const name of Object.keys(JSON.parse(fs.readFileSync(folder+'atlas_manifest.json')).atlases)){
  const {width,height,data}=PNG.sync.read(fs.readFileSync(folder+name))
  let runs=''
  for(let i=0;i<data.length;){
   const value=data.readUInt32LE(i),start=i
   do {i+=4} while(i<data.length && data.readUInt32LE(i)===value)
   runs+=((i-start)/4).toString(16)+':'+value.toString(16)+';'
  }
  lines.push('add('+JSON.stringify(name)+','+width+','+height+',"'+runs+'")')
 }
 fs.writeFileSync(dir+'/client/StudioAtlasPreview.luau',lines.join('\n')+'\nreturn images\n')
}
const output=dir+(control?'/Combat63-Control.rbxl':local?'/Combat63-Local.rbxl':'/Combat63-QA.rbxl')
cp.execFileSync('rojo',['build',dir+'/test.project.json','-o',output],{stdio:'inherit'})
console.log(path.resolve(output))
