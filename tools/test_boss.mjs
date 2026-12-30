import fs from 'node:fs'
import {pathToFileURL} from 'node:url'
const {LuauState}=await import(pathToFileURL(process.argv[2]))
const vm=await LuauState.createAsync()
const read=p=>fs.readFileSync('src/'+p+'.luau','utf8')
let src=read('server/BossService')
const test=`
local now=10
local spawned,cb,late,last,death,phase2,runners,shield,fail=nil,nil,nil,nil,0,0,0,false,false
local task={spawn=function(f) spawned=coroutine.create(f); assert(coroutine.resume(spawned)) end, wait=coroutine.yield,delay=function(_,fn) late=fn end}
local Vector3={new=function(x,y,z) return {X=x,Y=y,Z=z} end}
local Random={new=function()return {}end}
local joined
local ev={OnServerEvent={Connect=function(_,f)joined=f end},FireClient=function(_,pl,data)last=data end,FireAllClients=function(_,data)
 if data.AttackType=='PhaseShift' then phase2+=1 elseif data.AttackType=='BossDefeat' then assert(data.Duration==1.3);death+=1 end end}
local srv={Players={PlayerRemoving={Connect=function() end},GetPlayers=function()return {1,2}end},
 Workspace={GetServerTimeNow=function()return now end},ReplicatedStorage={Shared={Config={GameConfig={ARENA_SIZE=96}},Remotes={GetEvent=function() return ev end}}}}
local game={GetService=function(_,s)return srv[s] end}
local require=function(m)return m end
local sweep,limit
local boss=(function()
${src.replace("return table.freeze(BossService)", "sweep,limit=chargeContains,clampRayLength\nreturn table.freeze(BossService)")}
end)()
local v=Vector3.new
local a,b=v(0,0,0),v(32/0.42*0.03,0,0)
assert(sweep(a,b,v(b.X/2,0,3.5)))
assert(not sweep(a,b,v(b.X/2,0,3.61)))
assert(sweep(a,b,v(-3.59,0,0)) and sweep(a,b,v(b.X+3.59,0,0)))
assert(not sweep(a,b,v(b.X+3.61,0,0)))
assert(sweep(a,a,v(0,0,3.6)) and not sweep(a,a,v(0,0,3.61)))
assert(limit(v(41,0,0),v(1,0,0),32,42)==1)
assert(limit(v(-42,0,0),v(-1,0,0),32,42)==0)
local snap={HP=3600,MaxHP=3600,Model={GetDescendants=function()return {}end},Position=Vector3.new(0,1,-34)}
boss.Init({GetEnemyState=function()return snap end,SpawnEnemy=function(k) if fail then return nil end if k=="Runner" then runners+=1 end return 42 end,SetOnEnemyDamaged=function(f)cb=f end,SetEnemyInvulnerable=function(id,v)shield=v end})
assert(boss.SpawnBoss() and shield and boss.IsIntroActive())
now=10.5;joined({Parent=true});assert(last.IntroActive and last.IntroEndsAt==11.8)
cb(42,"",1700,3600);assert(phase2==0)
now=11.79;assert(coroutine.resume(spawned));assert(shield)
now=11.8;assert(coroutine.resume(spawned));assert(not shield and not boss.IsIntroActive())
cb(42,"",1800,3600);cb(42,"",1100,3600);assert(phase2==1 and runners==4)
cb(42,"",0,3600);cb(42,"",0,3600);assert(death==1 and not boss.IsBossAlive())
assert(boss.SpawnBoss());local old=spawned;boss.ClearBoss();assert(not boss.IsIntroActive());assert(boss.SpawnBoss());assert(coroutine.resume(old));assert(shield and boss.IsIntroActive())
boss.ClearBoss();fail=true;assert(not boss.SpawnBoss() and not boss.IsIntroActive())
return "PASS Blood Charge sweep and boundaries, BossService mock: intro, snapshot, phase 2 x1, 4 runners, defeat x1, cancel/restart, spawn failure"
`
try {console.log(await vm.loadstring(test,'boss',true)())} finally {vm.destroy()}
