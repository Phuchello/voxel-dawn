const {PNG}=require('pngjs'), fs=require('node:fs'),assert=require('node:assert/strict')
const root='../../assets/sprites/hero_marksman_female/chuan_80px/'
let out='return {\n'
for(const name of ['front','front_hat','back','back_hat','rifle']){
 const p=PNG.sync.read(fs.readFileSync(root+(name==='rifle'?'':'marksman_')+name+'.png'))
 assert.equal(p.width,80);assert.equal(p.height,80)
 out+=name+'=buffer.fromstring("'+Array.from(p.data,x=>'\\x'+x.toString(16).padStart(2,'0')).join('')+'"),\n'
}
fs.writeFileSync('Sprites.luau',out+'}\n')
