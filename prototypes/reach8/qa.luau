local ST = game:GetService("StudioTestService")
local ss = Instance.new("Script")
ss.Name = "ReachSmoke"
ss.Source = [=[
local ST=game:GetService("StudioTestService")
if ST:GetTestArgs()~="Reach" then return end
local log={}
local function done(msg)
 ST:EndTest(msg.." / "..table.concat(log," / "))
end
task.delay(135,done,"TIMEOUT")
local P=game.Players
local R=game.ReplicatedStorage
local w=workspace:WaitForChild("EmberReach")
local L=require(R.Layout)
local wire=Instance.new("RemoteEvent")
wire.Name="QaWire"
local seen={}
local ack={}
wire.OnServerEvent:Connect(function(p,action,msg)
 if action=="loaded" then seen[p]=true elseif action=="ack" then ack[p]=msg else table.insert(log,tostring(msg)) end
end)
wire.Parent=R
repeat task.wait(.2) local list=P:GetPlayers() until #list==2 and seen[list[1]] and seen[list[2]]
local a,b=table.unpack(P:GetPlayers())
repeat task.wait(.5) until a.Character and b.Character and a.Character:FindFirstChild("HumanoidRootPart") and b.Character:FindFirstChild("HumanoidRootPart")
task.wait(3)
local function check(name,ok)
 if not ok then done("FAIL "..name) error(name) end
 table.insert(log,name)
end
local function send(p,act,id,v)
 ack[p]=nil
 wire:FireClient(p,act,id,v)
 local t=os.clock()
 repeat task.wait(.1) until ack[p] or os.clock()-t>22
 check(act..id,ack[p])
 task.wait(.35)
end
local function both(zone)
 return a:GetAttribute("LocationZone")==zone and b:GetAttribute("LocationZone")==zone
end
a.Character.HumanoidRootPart:SetNetworkOwner(nil)
b.Character.HumanoidRootPart:SetNetworkOwner(nil)
local gatePos=L.Sites.Gate.Pos
a.Character:PivotTo(CFrame.new(gatePos+Vector3.new(1.5,3,3.5)))
b.Character:PivotTo(CFrame.new(gatePos+Vector3.new(-1.5,3,3.5)))
task.wait(1)
send(a,"use","Gate")
table.insert(log,tostring(a.Character.HumanoidRootPart.Position).." count "..tostring(w:GetAttribute("Count")).." total "..tostring(w:GetAttribute("Total")).." ver "..tostring(w:GetAttribute("Version")))
check("1/2",w:GetAttribute("Count")==1 and w:GetAttribute("Deadline")==0)
send(b,"use","Gate")
check("2/2",w:GetAttribute("Deadline")>0)
send(b,"back","Gate")
check("cancel",w:GetAttribute("Count")==1 and w:GetAttribute("Deadline")==0)
send(b,"use","Gate")
task.wait(4.5)
check("arena",both("Arena"))
send(a,"back","Gate",0)
check("stale",both("Arena"))
for i,pt in ipairs(L.Pads) do
 local p=if i%2==1 then a else b
 p.Character:PivotTo(CFrame.new(pt+Vector3.new(0,3,0)))
 task.wait(.8)
 if i<4 then check("pad"..i,w:GetAttribute("Mask")==2^i-1) end
end
check("return",both("Camp") and w:GetAttribute("Mask")==0)
a.Character:PivotTo(CFrame.new(L.Sites.Wardrobe.Pos+Vector3.new(0,3,2.5)))
b.Character:PivotTo(CFrame.new(L.Sites.Range.Pos+Vector3.new(0,3,2.5)))
task.wait(.8)
send(a,"use","Wardrobe")
check("hat",a:GetAttribute("Hat") and not b:GetAttribute("Hat"))
send(b,"use","Range")
send(b,"swap","Range")
send(b,"use","Range")
local report=table.concat(log," ")
check("range",report:find("22 damage") and report:find("114 damage"))
a.Character:PivotTo(CFrame.new(L.Sites.Guild.Pos+Vector3.new(0,3,2.5)))
task.wait(.8)
send(a,"use","Guild")
check("scores",table.concat(log," "):find(a.Name,1,true) and table.concat(log," "):find(b.Name,1,true))
done("PASS")
]=]
local cs = Instance.new("LocalScript")
cs.Name = "ReachDriver"
cs.Source = [=[
local R=game.ReplicatedStorage
local wire=R:WaitForChild("QaWire",60)
if not wire then return end
local event=R:WaitForChild("CampAction")
local w=workspace:WaitForChild("EmberReach")
wire.OnClientEvent:Connect(function(action,id,version)
 event:FireServer(action,id,version or w:GetAttribute("Version"))
 wire:FireServer("ack",true)
end)
event.OnClientEvent:Connect(function(msg) wire:FireServer("notice",msg) end)
game.Players.LocalPlayer.PlayerGui:WaitForChild("EmberReach7"):WaitForChild("Area")
task.wait(1)
wire:FireServer("loaded")
]=]
ss.Parent = game.ServerScriptService
cs.Parent = game.StarterPlayer.StarterPlayerScripts
workspace:SetAttribute("V8Report", "Waiting")
task.defer(function()
	local ok, r = pcall(function()
		return ST:ExecuteMultiplayerTestAsync(2, "Reach")
	end)
	ss:Destroy()
	cs:Destroy()
	workspace:SetAttribute("V8Report", tostring(ok) .. " " .. tostring(r))
	print("V8", ok, r)
end)
return "started"
