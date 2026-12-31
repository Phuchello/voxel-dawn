// Optional preview overlay for a locally built M02/F02 copy of Ember Reach.
const fs=require('node:fs'),path=require('node:path')
const dir=path.resolve(process.argv[2])
const p=JSON.parse(fs.readFileSync(path.join(dir,'generated.project.json')))
const scripts=p.tree.StarterPlayer.StarterPlayerScripts
if(!scripts.World.Marksman)throw Error('Build the M02/F02 prototype first')
const convert=o=>{
 for(const [key,value] of Object.entries(o)){
  if(key==='$path')o[key]=path.relative(__dirname,path.resolve(dir,value)).split(path.sep).join('/')
  else if(typeof value==='object'&&value)convert(value)
 }
}
convert(p.tree)
scripts.BaseV2=require('./default.project.json').tree.StarterPlayer.StarterPlayerScripts.BaseV2
fs.writeFileSync('camp.project.json',JSON.stringify(p))
