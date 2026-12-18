--[[
	Neko v4 FE made by ellernate.lol HAVE FUN FUCKING SKIDDING
]]

if not getgenv then getgenv = function() return _G end end

-- reanimate (FE)
local okRe = pcall(function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/CenteredSniper/Kenzen/master/newnetlessreanimate.lua", true))()
end)
if not okRe then warn("[Neko] Failed to load reanimation script.") end
if getgenv()._reanimate then pcall(getgenv()._reanimate) else getgenv()._reanimate = function() end end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
if not Player.Character then Player.CharacterAdded:Wait() end

-- real games load slower than a baseplate: poll instead of reading once
local function waitFor(fn, timeout)
	local s = tick()
	while tick() - s < timeout do
		local r = fn()
		if r then return r end
		task.wait(0.1)
	end
end

task.wait(1.5) -- let the reanimate finish building its rig
local Character = waitFor(function() return getgenv().CloneRig end, 4) or Player.Character
local Humanoid = Character:WaitForChild("Humanoid", 10)
if not Humanoid then warn("[Neko] Humanoid missing!") return end
pcall(function() Humanoid.UseJumpPower = true end)

local Torso = Character:WaitForChild("Torso", 5)
if not Torso then
	warn("[Neko] R6 avatar required. This game is using R15 (or another rig), so the script can't run here.")
	return
end

local Head = Character:WaitForChild("Head", 5)
local LeftArm = Character:WaitForChild("Left Arm", 5)
local LeftLeg = Character:WaitForChild("Left Leg", 5)
local RightArm = Character:WaitForChild("Right Arm", 5)
local RightLeg = Character:WaitForChild("Right Leg", 5)
local RootPart = Character:WaitForChild("HumanoidRootPart", 5)
if not (Head and LeftArm and LeftLeg and RightArm and RightLeg and RootPart) then
	warn("[Neko] Rig parts missing, aborting.")
	return
end

-- fake rig (workspace.non), created by the reanimate; wait for it before faking one
local non = waitFor(function() return workspace:FindFirstChild("non") end, 10)
if not non then
	warn("[Neko] workspace.non missing, building fallback rig")
	non = Character:Clone()
	non.Name = "non"
	for _, v in ipairs(non:GetDescendants()) do
		if v:IsA("BasePart") then v.Transparency = 1 v.CanCollide = false end
		if v:IsA("Script") or v:IsA("LocalScript") then v:Destroy() end
	end
	non.Parent = workspace
end

local nonPlayer = non:FindFirstChild(Player.Name)
if nonPlayer then
	local dec = nonPlayer:FindFirstChild("Head") and nonPlayer.Head:FindFirstChildWhichIsA("Decal")
	if dec then dec.Transparency = 1 end
	for _, v in ipairs(nonPlayer:GetChildren()) do
		if v:IsA("BasePart") then v.Transparency = 1 end
	end
end

-- fedora claw hats
local function fedora(name, side)
	if non:FindFirstChild(name) and nonPlayer and nonPlayer:FindFirstChild(name) then
		local m1 = non[name].Handle:FindFirstChild("SpecialMesh")
		if m1 then m1:Destroy() end
		local m2 = nonPlayer[name].Handle:FindFirstChild("SpecialMesh")
		if m2 then m2:Destroy() end
		local h = non[name].Handle
		local aw = h:FindFirstChild("AccessoryWeld")
		if aw then aw:Destroy() end
		h.Parent = non.Torso
		h.Position = non.Torso.CFrame * Vector3.new(side * 0.5, 0.5, 0)
		local w = Instance.new("WeldConstraint", non.Torso)
		w.Part0, w.Part1 = non.Torso, h
		local vis = Instance.new("SelectionBox", h)
		vis.LineThickness = 0.05
		vis.Adornee = h
	end
end
fedora("International Fedora", -1)
fedora("InternationalFedora", 1)

-- asset pack
local folder
local okA = pcall(function() folder = game:GetObjects("rbxassetid://9206254000")[1] end)
if not okA or not folder then
	warn("[Neko] Failed to load asset pack, using empty one")
	folder = Instance.new("Folder")
	Instance.new("Folder", folder).Name = "noextrasnono"
end
folder.Parent = non

local function weldModel(model)
	local primary = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	if not primary then return end
	for _, part in ipairs(model:GetChildren()) do
		if part:IsA("BasePart") and part ~= primary then
			local w = Instance.new("Weld", primary)
			w.Part0, w.Part1 = primary, part
			w.C0 = primary.CFrame:toObjectSpace(part.CFrame)
		end
	end
end
for _, v in ipairs(folder:GetChildren()) do
	if v:IsA("Model") and v.Name ~= "Armor" then
		local m = v:FindFirstChildWhichIsA("Model")
		if m then weldModel(m) end
	end
end

for _, v in ipairs(non:GetChildren()) do
	if v:IsA("BasePart") and v.Name ~= "HumanoidRootPart" then v.Transparency = 1 end
end

local EffectPack = folder:FindFirstChild("noextrasnono")
if EffectPack then
	EffectPack = EffectPack:Clone()
	folder.noextrasnono:Destroy()
else
	EffectPack = Instance.new("Folder")
end

-- state
local agresive, attack = false, false
local Anim = "Idle"
local sine, change = 0, 1
local inairvel, Combo = 0, 0
local forWFB, forWRL = 0, 0
local WalkAnimMove = 0.05
local Hold = false
local playsong = true
local CurId, lastsongpos = 1, 0
local lastid = "http://www.roblox.com/asset/?id=3852221223"

local RJ = RootPart:WaitForChild("RootJoint", 5)
local Neck = Torso:WaitForChild("Neck", 5)
if not RJ or not Neck then warn("[Neko] Rig missing joints!") return end

local RootCF = CFrame.fromEulerAnglesXYZ(-1.57, 0, 3.14)
local NeckCF = CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, 0)

local Effects = Instance.new("Folder", Character)
Effects.Name = "Effects"

local cf, cn, CF = CFrame.new, CFrame.new, CFrame.new
local angles, ANGLES = CFrame.Angles, CFrame.Angles
local mr, rad = math.rad, math.rad
local cos, sin = math.cos, math.sin

-- music
local s2 = Instance.new("Sound", Torso)
s2.EmitterSize = 30
s2.SoundId = lastid
local s2c = s2:Clone()
task.spawn(function()
	if playsong then task.wait(2) s2:Play() else s2:Stop() end
end)

local function so(id, par, vol, pit)
	task.spawn(function()
		local S = Instance.new("Sound")
		S.Volume = vol
		S.Pitch = pit or 1
		S.SoundId = "http://www.roblox.com/asset/?id=" .. tostring(id)
		S.Parent = par or workspace
		task.wait()
		S:Play()
		Debris:AddItem(S, 6)
	end)
end

-- face (plain set)
local face = Head:FindFirstChild("face")
if face then face.Texture = "rbxassetid://0" end
task.wait(0.1)
local function mkDecal(tex)
	local d = Instance.new("Decal", Head)
	d.Face = "Front"
	d.Texture = "http://www.roblox.com/asset/?id=" .. tex
	return d
end
local eyes, mouth, brows = mkDecal("2801594973"), mkDecal("2801759774"), mkDecal("2801687635")
local function setFace(e, m, b)
	eyes.Texture = "http://www.roblox.com/asset/?id=" .. e
	mouth.Texture = "http://www.roblox.com/asset/?id=" .. m
	brows.Texture = "http://www.roblox.com/asset/?id=" .. b
end
local function faceDefault() setFace("2801594973", "2801759774", "2801687635") end

-- outfit + leg pads
task.spawn(function()
	task.wait(0.5)
	for _, v in pairs(Character:GetChildren()) do
		if v:IsA("Shirt") or v:IsA("Pants") or v:IsA("CharacterMesh") or v:IsA("BodyColors") then v:Destroy() end
		if (v:IsA("Accessory") or v:IsA("Hat")) and v:FindFirstChild("Handle") then v.Handle.Transparency = 1 end
	end
	for _, v in pairs(Player.Character:GetDescendants()) do
		if (v:IsA("Accessory") or v:IsA("Hat")) and v:FindFirstChild("Handle") then v.Handle.Transparency = 1 end
	end
	local outfit = EffectPack:FindFirstChild("notoutfit")
	if outfit then
		for _, v in pairs(outfit:Clone():GetChildren()) do
			if v:IsA("Shirt") or v:IsA("Pants") or v:IsA("BodyColors") or v:IsA("CharacterMesh") then v.Parent = Character end
		end
	end
	local function pad(name, limb)
		local p = Instance.new("Part")
		p.Name = name
		p.Parent = non
		p.Size = Vector3.new(1.04, 0.42, 1.06)
		p.BrickColor = BrickColor.new("Really black")
		p.CanCollide = false
		p.Material = Enum.Material.SmoothPlastic
		local w = Instance.new("Weld", p)
		w.Name = limb.Name
		w.C0 = CFrame.new(0, -0.8, 0)
		w.Part0, w.Part1 = p, limb
	end
	pad("Left", LeftLeg)
	pad("Right", RightLeg)
end)

-- artificial heartbeat
local hbContainer = Instance.new("Folder", workspace)
hbContainer.Name = "_NekoHB_" .. tostring(tick())
local ArtificialHB = Instance.new("BindableEvent", hbContainer)
local frame, tf = 1 / 30, 0
local art = RunService.Heartbeat:Connect(function(s)
	tf = tf + s
	if tf >= frame then
		local n = math.floor(tf / frame)
		for _ = 1, n do ArtificialHB:Fire() end
		tf = tf - frame * n
	end
end)

local function Swait(n)
	if not n or n == 0 then ArtificialHB.Event:Wait()
	else for _ = 1, n do ArtificialHB.Event:Wait() end end
end

local function weld(parent, p0, p1, c0)
	local w = Instance.new("Weld")
	w.Parent, w.Part0, w.Part1, w.C0 = parent, p0, p1, c0
	return w
end

local function joint(parent, p0, p1, c0)
	local w = Instance.new("Motor6D")
	w.Parent, w.Part0, w.Part1, w.C0 = parent, p0, p1, c0
	return w
end

local function rayCast(Pos, Dir, Max, Ignore)
	return workspace:FindPartOnRay(Ray.new(Pos, Dir.unit * (Max or 999.999)), Ignore)
end

local function SetTween(SPart, CFr, Style, Dir, T)
	if not SPart then return end
	TweenService:Create(SPart, TweenInfo.new(T, Enum.EasingStyle[Style], Enum.EasingDirection[Dir], 0, false, 0), CFr):Play()
end

-- claws
local RCW, LCW
do
	local part = EffectPack:FindFirstChild("Part")
	if part then
		local r = part:Clone()
		r.Parent, r.Name = Character, "RightClaw"
		RCW = weld(RightArm, RightArm, r, cf(0, 0, 0))
		local l = part:Clone()
		l.Parent, l.Name = Character, "LeftClaw"
		LCW = weld(LeftArm, LeftArm, l, cf(0, 0, 0))
	end
end

local tailw, tailc0
local tailPart = Torso:FindFirstChild("Tail")
if tailPart then
	tailw = tailPart:FindFirstChild("Weld")
	if tailw then tailc0 = tailw.C0 end
end

-- damage numbers + hit sound (visual / local)
local function ShowDamage(Pos, Text, Time, Color)
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.Transparency = true, false, 1
	part.Size = Vector3.new(0, 0, 0)
	part.Parent = workspace
	local bb = Instance.new("BillboardGui", part)
	bb.Size = UDim2.new(2, 0, 2, 0)
	local t = Instance.new("TextLabel", bb)
	t.BackgroundTransparency, t.Size = 1, UDim2.new(1, 0, 1, 0)
	t.Text = "DMG: " .. tostring(Text)
	t.TextColor3 = Color or Color3.new(1, 0, 1)
	t.TextScaled, t.Font, t.TextTransparency = true, Enum.Font.ArialBold, 1
	Debris:AddItem(part, Time + 0.1)
	task.spawn(function()
		part.CFrame = CFrame.new(Pos)
		task.wait()
		t.TextTransparency = 0
		local d = Time / 2
		SetTween(t, {TextTransparency = 1}, "Quad", "In", d)
		SetTween(t, {Rotation = math.random(-25, 25)}, "Elastic", "InOut", d)
		SetTween(part, {CFrame = CFrame.new(Pos + Vector3.new(math.random(-5, 5), math.random(1, 5), math.random(-5, 5)))}, "Linear", "InOut", d)
	end)
end

local function Damagefunc(Part, hit, minim, maxim)
	if hit.Parent == nil then return end
	local h = hit.Parent:FindFirstChildOfClass("Humanoid")
	if not h or h.Health < 0.001 then return end
	if hit.Parent:FindFirstChild("DebounceHit") then return end
	so("851453784", hit, 1, 1.2)
	ShowDamage(Part.CFrame * CFrame.new(0, 0, Part.Size.Z / 2).p + Vector3.new(0, 1.5, 0), -math.random(minim, maxim), 1.5, Color3.new(0, 0, 0))
	local d = Instance.new("BoolValue", hit.Parent)
	d.Name = "DebounceHit"
	Debris:AddItem(d, 0.1)
end

local function CFMagniDamage(HTCF, magni, mindam, maxdam)
	local DGP = Instance.new("Part")
	DGP.Parent, DGP.Size, DGP.Transparency = Character, Vector3.new(0.05, 0.05, 0.05), 1
	DGP.CanCollide, DGP.Anchored, DGP.CFrame = false, true, HTCF
	for _, c in pairs(workspace:GetChildren()) do
		local hum = c:FindFirstChild("Humanoid")
		local head = c:FindFirstChild("Head")
		if hum and head and c.Name ~= Player.Name and (head.Position - DGP.Position).Magnitude <= magni then
			Damagefunc(DGP, head, mindam, maxdam)
		end
	end
	Debris:AddItem(DGP, 0.05)
end

-- joints -> welds (tweened)
local RJW = weld(RJ.Parent, RJ.Part0, RJ.Part1, RJ.C0)
RJW.C1, RJW.Name = RJ.C1, RJ.Name
local NeckW = weld(Neck.Parent, Neck.Part0, Neck.Part1, Neck.C0)
NeckW.C1, NeckW.Name = Neck.C1, Neck.Name

local RW = weld(Torso, Torso, RightArm, cf(0, 0, 0))
local LW = weld(Torso, Torso, LeftArm, cf(0, 0, 0))
local RH = weld(Torso, Torso, RightLeg, cf(0, 0, 0))
local LH = weld(Torso, Torso, LeftLeg, cf(0, 0, 0))
RW.C1, LW.C1 = cn(0, 0.5, 0), cn(0, 0.5, 0)
RH.C1, LH.C1 = cn(0, 1, 0), cn(0, 1, 0)

-- pose helper: rj/nk are relative to RootCF/NeckCF, limbs are absolute C0
local function P(t, style, dir, rj, nk, rw, lw, rh, lh)
	if rj then SetTween(RJW, {C0 = RootCF * rj}, style, dir, t) end
	if nk then SetTween(NeckW, {C0 = NeckCF * nk}, style, dir, t) end
	if rw then SetTween(RW, {C0 = rw}, style, dir, t) end
	if lw then SetTween(LW, {C0 = lw}, style, dir, t) end
	if rh then SetTween(RH, {C0 = rh}, style, dir, t) end
	if lh then SetTween(LH, {C0 = lh}, style, dir, t) end
end

local ID = CFrame.new()
local RWd, LWd = CF(1.5, 0.5, 0), CF(-1.5, 0.5, 0)
local RHd, LHd = CF(.5, -1, 0), CF(-.5, -1, 0)

P(0.1, "Quad", "InOut", ID, ID, RWd, LWd, CF(.5, -.9, 0), CF(-.5, -.9, 0))

-- combo attacks
local function AT1()
	attack = true
	P(.2, "Quad", "InOut", angles(rad(20), 0, rad(-40)), angles(0, 0, rad(40)), RWd * angles(rad(30), 0, 0), LWd * angles(rad(30), 0, 0), CF(.5, -.6, -.4) * angles(rad(-20), 0, 0), CF(-.5, -1, 0) * angles(rad(20), 0, rad(20)))
	task.wait(.2)
	CFMagniDamage(RootPart.CFrame * CF(0, -1, -1), 7, 10, 20)
	P(.2, "Back", "Out", CF(0, -1, 0) * angles(rad(-40), 0, rad(40)), angles(0, 0, rad(-40)), RWd * angles(rad(-30), 0, 0), LWd * angles(rad(-30), 0, 0), RHd * angles(rad(120), 0, 0), LHd * angles(rad(-60), 0, rad(-20)))
	task.wait(.2)
	attack = false
end

local function AT2()
	attack = true
	P(.2, "Quad", "InOut", angles(rad(-20), 0, rad(60)), angles(0, 0, rad(-60)), RWd, LWd * angles(rad(90), 0, 0), CF(.5, -.5, -.4) * angles(rad(-20), 0, 0), LHd * angles(rad(-20), 0, 0))
	CFMagniDamage(RootPart.CFrame * CF(0, 0, -1), 9, 10, 15)
	task.wait(.2)
	P(.2, "Back", "Out", CF(0, -1, 0) * angles(0, 0, rad(-70)), angles(0, 0, rad(70)), RWd, LWd * angles(0, rad(-20), rad(-90)), RHd * angles(rad(20), 0, 0), LHd * angles(rad(-20), 0, 0))
	task.wait(.2)
	attack = false
end

local function AT3()
	attack = true
	P(.2, "Quad", "In", angles(rad(-20), 0, rad(120)), angles(0, 0, rad(-80)), RWd * angles(rad(90), 0, rad(20)), LWd * angles(rad(20), 0, 0), RHd * angles(rad(-20), 0, 0), CF(-.5, -.8, 0) * angles(rad(20), 0, 0))
	task.wait(.2)
	CFMagniDamage(RootPart.CFrame * CF(-2, -.25, -1), 9, 20, 30)
	P(.2, "Back", "Out", CF(0, -1, 0) * angles(rad(20), 0, 0), ID, RWd * angles(0, 0, rad(90)), LWd * angles(rad(20), 0, 0), RHd * angles(rad(-40), 0, 0), LHd)
	task.wait(.2)
	attack = false
end

local function AT4()
	attack = true
	P(.2, "Quad", "InOut", angles(rad(-20), 0, rad(-80)), angles(rad(20), 0, rad(80)), RWd, LWd * angles(rad(-20), rad(-70), rad(-90)), RHd * angles(rad(20), 0, 0), CF(-.5, -.5, -.4) * angles(rad(20), 0, 0))
	CFMagniDamage(RootPart.CFrame * CF(0, 0, -1), 9, 30, 45)
	so("3051417237", LeftArm, 3, math.random(100, 155) / 100)
	task.wait(.2)
	P(.2, "Back", "Out", CF(0, -1, 0) * angles(rad(20), 0, rad(45)), angles(rad(-20), 0, rad(-45)), RWd, LWd * angles(0, 0, rad(-90)), RHd * angles(rad(20), 0, 0), LHd * angles(rad(-10), 0, 0))
	task.wait(.2)
	attack = false
end

local function AT5()
	attack = true
	P(.2, "Quad", "InOut", angles(rad(-20), 0, rad(80)), angles(rad(20), 0, rad(-80)), RWd * angles(rad(-20), rad(70), rad(90)), LWd * angles(0, 0, rad(-90)), CF(.5, -.5, -.4) * angles(rad(20), 0, 0), LHd * angles(rad(20), 0, 0))
	CFMagniDamage(RootPart.CFrame * CF(0, 0, -1), 9, 30, 45)
	so("3051417237", RightArm, 3, math.random(100, 155) / 80)
	task.wait(.2)
	P(.2, "Back", "Out", CF(0, -1, 0) * angles(rad(20), 0, rad(-45)), angles(rad(-20), 0, rad(45)), RWd * angles(0, 0, rad(90)), LWd, RHd * angles(rad(-10), 0, 0), LHd * angles(rad(20), 0, 0))
	task.wait(.2)
	attack = false
end

local function AT6()
	attack = true
	P(.3, "Quad", "Out", CF(0, -1, -.3) * angles(rad(45), 0, 0), angles(rad(-20), 0, 0), CF(1.1, .5, -.3) * angles(rad(20), rad(115), rad(90)), CF(-1.1, .5, -.3) * angles(rad(20), rad(-115), rad(-90)), RHd * angles(rad(-60), 0, 0), LHd * angles(rad(60), 0, 0))
	so("3051417237", Torso, 3, math.random(140, 185) / 80)
	CFMagniDamage(RootPart.CFrame * CF(-1.4, 0, -1), 9, 40, 55)
	CFMagniDamage(RootPart.CFrame * CF(1.4, 0, -1), 9, 40, 55)
	task.wait(.175)
	P(.2, "Back", "Out", CF(0, -1.7, -.4) * angles(rad(45), 0, 0), ID, RWd * angles(0, 0, rad(90)), LWd * angles(0, 0, rad(-90)), RHd, LHd * angles(rad(65), 0, 0))
	task.wait(.2)
	attack = false
end

local function AT7()
	attack = true
	so("3051417237", Torso, 3, .8)
	task.spawn(function()
		for _ = 1, 2 do Swait(3) so("3051417087", RightArm, 3, math.random(100, 155) / 100) end
	end)
	for i = 1, 10 do
		P(.1, "Quad", "Out", CF(0, -1.7 + .17 * i, -.4) * angles(rad(25 - 5 * i), 0, rad(36 * i)), ID, RWd * angles(rad(180), 0, rad(90)), LWd * angles(0, 0, rad(-90)), RHd * angles(rad(-25), 0, 0), LHd * angles(rad(25), 0, 0))
		CFMagniDamage(RootPart.CFrame * CF(1.4, 0, -1 + .17 * i), 9, 10, 15)
		Swait()
	end
	attack = false
end

-- Z: grab attack (pulls the target visually along the player's own movement)
local function Attack1()
	attack = true
	Humanoid.JumpPower, Humanoid.WalkSpeed = 0, 0.1
	so("299058146", RightArm, 2, 2.5)
	P(.6, "Back", "Out", angles(rad(20), 0, rad(-20)), angles(0, 0, rad(20)), RWd * angles(rad(-10), 0, rad(20)), LWd * angles(0, 0, rad(-20)), RHd * angles(rad(-20), 0, 0), LHd * angles(rad(20), 0, 0))
	Swait(6)

	local handle = Instance.new("Part")
	handle.Transparency, handle.CanCollide, handle.Locked = 1, false, true
	handle.Name, handle.Size, handle.Parent = "BHandle", Vector3.new(2.5, 1, 2.5), Effects
	handle.CFrame = RootPart.CFrame
	weld(handle, RootPart, handle, cf(0, 0, -3))

	local IsHit = false
	handle.Touched:Connect(function(hit)
		if IsHit then return end
		local c = hit.Parent
		local h = c and c:FindFirstChild("Humanoid")
		if h and (c:FindFirstChild("Torso") or c:FindFirstChild("UpperTorso")) and c:FindFirstChild("Head") then
			IsHit = true
			handle:Destroy()
			local fly = Instance.new("Part")
			fly.Transparency, fly.Anchored, fly.Size, fly.Parent = 1, true, Vector3.new(1, 1, 1), Effects
			fly.CFrame = RootPart.CFrame
			local j = joint(fly, RootPart, fly, cf())

			so("231917750", Torso, 2, .9)
			for i = 1, 10, 0.4 do
				P(.05, "Quad", "InOut", CF(-.5 * sin(i), .5 * cos(i), 0) * angles(rad(25 - 4.5 * i), 0, rad(72 * i)))
				P(.15, "Quad", "InOut", nil, angles(rad(20), 0, rad(-80)), CF(1.5, .65, 0) * angles(rad(160 + 2 * i), 0, rad(30 - 3 * i)), LWd, RHd * angles(rad(6.5 * i), 0, 0), LHd * angles(rad(-6.5 * i), 0, 0))
				SetTween(j, {C0 = CFrame.new(0, -i * 2, i / 2)}, "Quad", "InOut", .05)
				Swait()
			end
			P(.3, "Back", "Out", angles(rad(-65), 0, 0), angles(rad(65), 0, 0), RWd * angles(rad(90), 0, rad(90)), LWd * angles(rad(90), 0, rad(-90)), CF(.5, -.7, -.2) * angles(rad(-40), 0, 0), LHd * angles(rad(-30), 0, 0))
			SetTween(j, {C0 = CFrame.new(0, -30, 5)}, "Back", "Out", .6)
			Swait(3)
			for i = 1, 2.5, .225 do
				P(.2, "Quad", "Out", CF(0, 2 - .75 * i, 20 - 1.8 * i) * angles(rad(15 + 60 * i), 0, 0), angles(rad(-25), 0, 0), RWd * angles(rad(170), 0, rad(90 - 45 * i)), LWd * angles(rad(170), 0, rad(-90 + 45 * i)), RHd * angles(rad(40), 0, 0), LHd * angles(rad(40), 0, 0))
				Swait()
				SetTween(j, {C0 = CFrame.new(0, -(20 - 1.8 * i), 13 - 1.2 * i)}, "Quad", "Out", .2)
			end
			SetTween(j, {C0 = CFrame.new(0, 0, 27)}, "Quad", "In", .3)
			P(.2, "Back", "Out", CF(0, 0, -.5) * angles(rad(85), 0, 0), angles(rad(-65), 0, 0), RWd * angles(rad(130), 0, 0), LWd * angles(rad(130), 0, 0), RHd * angles(rad(-25), 0, 0), LHd * angles(rad(-25), 0, 0))
			Swait(9)
			P(.25, "Back", "Out", ID, angles(rad(35), 0, 0), RWd * angles(rad(30), 0, rad(30)), LWd * angles(rad(30), 0, rad(-30)), RHd * angles(rad(10), 0, 0), LHd * angles(rad(-10), 0, 0))
			Swait(7)
			fly:Destroy()
			attack = false
		end
	end)
	Swait(15)
	if handle.Parent == Effects then
		handle:Destroy()
		attack = false
	end
	while attack do Swait() end
	Humanoid.JumpPower, Humanoid.WalkSpeed = 60, 16
end

local function ClickCombo()
	if Anim == "Fall" or Anim == "Jump" then return end
	if not agresive then
		if Combo == 0 then AT1() Combo = 1
		elseif Combo == 1 then AT2() Combo = 2
		elseif Combo == 2 then AT3() Combo = 0 end
	else
		if Combo == 0 then AT4() Combo = 1
		elseif Combo == 1 then AT5() Combo = 2
		elseif Combo == 2 then AT6() Combo = 3
		elseif Combo == 3 then AT7() Combo = 0 end
	end
end

-- NEW emotes ---------------------------------------------------------------
local function moving()
	return (Humanoid.MoveDirection * Vector3.new(1, 0, 1)).Magnitude > .5
end

local function Wave() -- X
	attack = true
	setFace("2801594973", "2801759774", "2801687635")
	P(.25, "Quad", "Out", angles(0, 0, rad(-10)), angles(0, 0, rad(10)), CF(1.4, .6, 0) * angles(0, 0, rad(150)), LWd, RHd, LHd)
	Swait(8)
	for i = 1, 8 do
		SetTween(RW, {C0 = CF(1.4, .6, 0) * angles(0, 0, rad(150 + (i % 2 == 0 and 25 or -25)))}, "Quad", "InOut", .12)
		if tailw then SetTween(tailw, {C0 = CF(0, 0, .3) * ANGLES(mr(90), 0, mr(i % 2 == 0 and 30 or -30))}, "Quad", "InOut", .12) end
		Swait(4)
	end
	P(.25, "Quad", "InOut", ID, ID, RWd, LWd, RHd, LHd)
	Swait(8)
	attack = false
end

local function Stretch() -- J
	attack = true
	P(.5, "Quad", "Out", CF(0, 0, .1) * angles(rad(-25), 0, 0), angles(rad(20), 0, 0), CF(1.3, .8, 0) * angles(rad(180), 0, rad(15)), CF(-1.3, .8, 0) * angles(rad(180), 0, rad(-15)), RHd * angles(rad(-5), 0, 0), LHd * angles(rad(-5), 0, 0))
	setFace("2801594656", "2801759987", "2801716156")
	if tailw then SetTween(tailw, {C0 = CF(0, 0, .3) * ANGLES(mr(120), 0, 0)}, "Quad", "Out", .5) end
	task.wait(1.4)
	P(.4, "Quad", "InOut", CF(0, -.3, -.2) * angles(rad(25), 0, 0), angles(rad(-15), 0, 0), RWd * angles(rad(20), 0, 0), LWd * angles(rad(20), 0, 0), RHd, LHd)
	task.wait(.6)
	P(.3, "Quad", "InOut", ID, ID, RWd, LWd, RHd, LHd)
	faceDefault()
	task.wait(.3)
	attack = false
end

local function Dance() -- B (loops until you move)
	attack = true
	setFace("2801594973", "2801759987", "2801687635")
	local t = 0
	repeat
		t = t + 1
		local s = sin(t / 3)
		local c = cos(t / 3)
		P(.1, "Linear", "InOut", CF(0, .08 * math.abs(s), 0) * angles(0, 0, rad(12 * s)), angles(0, 0, rad(-12 * s)), RWd * angles(rad(150 + 20 * c), 0, rad(30 + 15 * s)), LWd * angles(rad(150 - 20 * c), 0, rad(-30 + 15 * s)), RHd * angles(0, 0, rad(5 + 5 * s)), LHd * angles(0, 0, rad(-5 + 5 * s)))
		if tailw then SetTween(tailw, {C0 = CF(0, 0, .3) * ANGLES(mr(90), 0, mr(35 * s))}, "Linear", "In", .1) end
		Swait(3)
	until moving() or t > 600
	faceDefault()
	attack = false
end

local function Pounce() -- H
	attack = true
	Humanoid.WalkSpeed = 0.1
	P(.3, "Quad", "Out", CF(0, -1, -.4) * angles(rad(50), 0, 0), angles(rad(-30), 0, 0), CF(1.4, .3, -.3) * angles(rad(70), 0, rad(10)), CF(-1.4, .3, -.3) * angles(rad(70), 0, rad(-10)), CF(.5, -.5, -.6) * angles(rad(-70), 0, 0), CF(-.5, -.5, -.6) * angles(rad(-70), 0, 0))
	for i = 1, 6 do
		if tailw then SetTween(tailw, {C0 = CF(0, 0, .3) * ANGLES(mr(90), 0, mr(i % 2 == 0 and 25 or -25))}, "Linear", "InOut", .1) end
		Swait(3)
	end
	so("3051417237", Torso, 2, 1.4)
	RootPart.AssemblyLinearVelocity = RootPart.CFrame.LookVector * 45 + Vector3.new(0, 45, 0)
	P(.2, "Quad", "Out", CF(0, 0, -.3) * angles(rad(-15), 0, 0), angles(rad(10), 0, 0), CF(1.4, .5, 0) * angles(rad(170), 0, rad(15)), CF(-1.4, .5, 0) * angles(rad(170), 0, rad(-15)), CF(.5, -.6, .2) * angles(rad(25), 0, 0), CF(-.5, -.6, .2) * angles(rad(25), 0, 0))
	task.wait(.7)
	P(.2, "Quad", "InOut", ID, ID, RWd, LWd, RHd, LHd)
	task.wait(.2)
	Humanoid.WalkSpeed = 16
	attack = false
end

local function Nap() -- R (until you move)
	attack = true
	setFace("2801584953", "2801732538", "0")
	local laying = true
	while laying do
		P(.1, "Linear", "InOut", CF(0, 0, -2.20) * angles(rad(75), rad(5 * cos(sine / 8)), rad(5 * cos(sine / 8))), angles(rad(-40), rad(15 * sin(sine / 8)), 0), CF(1, .5, -.4) * angles(rad(160), rad(5 * cos(sine / 8)), rad(-50 + 5 * cos(sine / 8))), CF(-1, .5, -.4) * angles(rad(160), rad(5 * cos(sine / 8)), rad(40 + 5 * cos(sine / 8))), CF(.5, -.9 - .1 * cos(sine / 8), -.4 + .4 * cos(sine / 8)) * angles(rad(-50 + 35 * cos(sine / 8)), rad(5 * cos(sine / 8)), rad(-15 * cos(sine / 8))), CF(-.5, -.9 + .1 * cos(sine / 8), -.4 - .4 * cos(sine / 8)) * angles(rad(-50 - 35 * cos(sine / 8)), rad(5 * cos(sine / 8)), rad(-15 * cos(sine / 8))))
		if tailw then SetTween(tailw, {C0 = CF(-.2 * cos(sine / 8), 0, .30 + .15 * sin(sine / 4)) * ANGLES(mr(80 + 10 * sin(sine / 4)), mr(10 * cos(sine / 8)), mr(10 - 30 * cos(sine / 8)))}, "Linear", "In", .1) end
		Swait()
		if moving() then laying = false end
	end
	faceDefault()
	attack = false
end

local function Pose() -- T
	attack = true
	P(.3, "Back", "Out", angles(0, 0, rad(30)), angles(0, 0, rad(-30)), CF(1.3, .5, 0) * angles(rad(120), 0, rad(-40)), LWd, RHd, LHd)
	Swait(9)
	so("875978120", Torso, 4, .9)
	change = 4.3
	for _ = 1, 40 do
		P(.1, "Quad", "InOut", CF(0, 0, -.1 - .05 * cos(sine / 8)) * angles(rad(1 + cos(sine / 8)), 0, rad(30 + cos(sine / 8))), angles(0, 0, rad(-30 + cos(sine / 8))), CF(1.3, .5, 0) * angles(rad(120), 0, rad(-40)), LWd, CF(.5, -.95 + .05 * cos(sine / 8), -.2 + .05 * cos(sine / 8)) * angles(rad(-10 + cos(sine / 8)), rad(25 * cos(sine / 16)), 0), CF(-.5, -.95 + .05 * cos(sine / 8), 0) * angles(rad(1 + cos(sine / 8)), 0, 0))
		Swait()
	end
	attack = false
end

-- stance toggle
local function Stance()
	if not agresive then
		agresive = true
		if RCW and LCW then
			SetTween(RCW, {C0 = CF(0, -.75, 0)}, "Quad", "Out", .5)
			SetTween(LCW, {C0 = CF(0, -.75, 0)}, "Quad", "Out", .5)
		end
		so("3051417649", RightArm, 1.5, .8)
		so("3051417649", LeftArm, 1.5, .8)
		setFace("2801594973", "2801759987", "2801696705")
	else
		agresive = false
		if RCW and LCW then
			SetTween(RCW, {C0 = CF(0, 0, 0)}, "Quad", "In", .5)
			SetTween(LCW, {C0 = CF(0, 0, 0)}, "Quad", "In", .5)
		end
		so("3051417791", RightArm, 1.5, .8)
		so("3051417791", LeftArm, 1.5, .8)
		faceDefault()
	end
end

-- music
local songs = {
	"http://www.roblox.com/asset/?id=617334987",
	"http://www.roblox.com/asset/?id=3464477488",
	"http://www.roblox.com/asset/?id=198665867",
	"http://www.roblox.com/asset/?id=493674525",
	"http://www.roblox.com/asset/?id=2984966954",
	"http://www.roblox.com/asset/?id=3547074406",
}
local function NextSong()
	CurId = CurId % #songs + 1
	warn("now playing song Nr" .. CurId)
	lastid = songs[CurId]
	lastsongpos = 0
	if s2 then s2.TimePosition = 0 end
end

local function Button1DownF()
	Hold = true
	while Hold do
		if not attack then ClickCombo() end
		Swait()
	end
end
local function Button1UpF() Hold = false end

-- main animation loop
local alive = true
local function mainLoop()
	while alive do
		sine = sine + change
		local hitfloor = rayCast(RootPart.Position, Vector3.new(0, -1, 0), 4, Character)
		if Character:FindFirstChild("Sound") and Character:FindFirstChild("Sound") ~= s2 then
			Character:FindFirstChild("Sound"):Destroy()
		end
		local torvel = (Humanoid.MoveDirection * Vector3.new(1, 0, 1)).Magnitude
		local velderp = RootPart.Velocity.Y

		if velderp > 1 and hitfloor == nil then Anim = "Jump"
		elseif velderp < -1 and hitfloor == nil then Anim = "Fall"
		elseif Humanoid.Sit then Anim = "Sit"
		elseif torvel < 0.5 and hitfloor ~= nil then Anim = "Idle"
		elseif torvel > 0.5 and hitfloor ~= nil then Anim = "Walk"
		else Anim = "" end

		local Ccf = RootPart.CFrame
		local w1 = Humanoid.MoveDirection * Ccf.LookVector
		local w2 = Humanoid.MoveDirection * Ccf.RightVector
		forWFB = w1.X + w1.Z
		forWRL = w2.X + w2.Z

		task.spawn(function()
			if s2.Parent == nil then
				s2 = s2c:Clone()
				s2.Parent, s2.Name, s2.Pitch, s2.Volume = Torso, "BGMusic", 1, 1.5
				s2.Looped, s2.Archivable, s2.TimePosition = true, false, lastsongpos
				if playsong then s2:Play() else s2:Stop() end
			else
				lastsongpos = s2.TimePosition
				s2.Pitch, s2.Volume, s2.Looped = 1, 1.5, true
				s2.SoundId, s2.EmitterSize = lastid, 30
			end
		end)

		inairvel = math.min(torvel, 30) / 50 * 2

		if not attack then
			if Anim == "Jump" then
				change = 1.2
				P(.25, "Quad", "Out", cn(0, 0.01975 * cos(sine / 8), -0.1 + 0.0395 * cos(sine / 8)) * angles(rad(-6.5 - 1.5 * cos(sine / 8)) + (inairvel * forWFB) / 2, -(inairvel * forWRL) / 2, 0), angles(rad(-26.5 + 2.5 * cos(sine / 8)), 0, 0), cf(1.45, 0.5, 0) * angles(rad(140 - 2 * cos(sine / 8)), rad(-5), rad(8 + 4 * cos(sine / 8))), cf(-1.45, 0.5, 0) * angles(rad(140 - 2 * cos(sine / 8)), rad(5), rad(-8 - 4 * cos(sine / 8))), CF(.5, -0.85 + 0.05 * cos(sine / 15), -.2) * angles(rad(-15 - cos(sine / 10)), 0, 0), CF(-.5, -0.35 + 0.05 * cos(sine / 15), -.4) * angles(rad(-25 + cos(sine / 10)), 0, 0))
			elseif Anim == "Fall" then
				change = 1.2
				P(.3, "Quad", "Out", cn(0, 0.01975 * cos(sine / 8), -0.5 + 0.0395 * cos(sine / 8)) * angles(rad(5.5 - 1.5 * cos(sine / 8)) - (inairvel * forWFB) / 2, (inairvel * forWRL) / 2, 0), angles(rad(26.5 + 2.5 * cos(sine / 8)), 0, 0), cf(1.45, 0.5, 0) * angles(rad(105 - 2 * cos(sine / 8)), rad(-15), rad(80 + 4 * cos(sine / 8))), cf(-1.45, 0.5, 0) * angles(rad(105 - 2 * cos(sine / 8)), rad(15), rad(-80 - 4 * cos(sine / 8))), CF(.5, -0.15 + 0.05 * cos(sine / 15), -.4) * angles(rad(-15 - cos(sine / 10)), 0, 0), CF(-.5, -0.55 + 0.05 * cos(sine / 15), -.4) * angles(rad(cos(sine / 10)), 0, 0))
			elseif Anim == "Idle" then
				change = 0.60 * 1.75
				Humanoid.JumpPower, Humanoid.WalkSpeed = 60, 16
				if not agresive then
					P(.1, "Quad", "InOut", cn(0, 0, -0.1 + 0.0395 * cos(sine / 8)) * angles(rad(1.5 - cos(sine / 8)), 0, rad(-20)), angles(rad(6.5 - 3.5 * sin(sine / 8)), rad(2.5 - 5.5 * cos(sine / 16)), rad(20 - 6.5 * cos(sine / 15 + 0.4 * cos(sine / 10)))), cf(1.45, 0.5, 0) * angles(rad(3 * sin(sine / 8)), rad(-5), rad(4 + 4 * cos(sine / 8))), cf(-1.45, 0.5, 0) * angles(rad(3 * sin(sine / 8)), rad(5), rad(-4 - 4 * cos(sine / 8))), CF(.5, -0.95 - 0.04 * cos(sine / 8), 0) * angles(rad(1.5 - cos(sine / 8)), 0, rad(2.5)), CF(-.5, -0.95 - 0.04 * cos(sine / 8), 0) * angles(rad(1.5 - cos(sine / 8)), rad(20), rad(-2.5)))
				else
					P(.1, "Quad", "InOut", cn(0, 0, -0.1 + 0.0395 * cos(sine / 8)) * angles(rad(10.5 - cos(sine / 8)), 0, rad(-5)), angles(rad(-6.5 - 3.5 * sin(sine / 8)), rad(2.5 - 5.5 * cos(sine / 16)), rad(5 - 6.5 * cos(sine / 15 + 0.4 * cos(sine / 10)))), cf(1.45, 0.5, 0) * angles(rad(10 + 3 * sin(sine / 8)), rad(25), rad(40 + 4 * cos(sine / 8))), cf(-1.45, 0.5, 0) * angles(rad(10 + 3 * sin(sine / 8)), rad(-25), rad(-40 - 4 * cos(sine / 8))), CF(.5, -0.95 - 0.04 * cos(sine / 8), 0) * angles(rad(20.5 - cos(sine / 8)), 0, rad(2.5)), CF(-.5, -0.95 - 0.04 * cos(sine / 8), 0) * angles(rad(1.5 - cos(sine / 8)), rad(20), rad(-2.5)))
				end
			elseif Anim == "Walk" then
				if not agresive then
					change = 2.4
					Humanoid.JumpPower, Humanoid.WalkSpeed = 60, 16
					local RH2 = cf(-forWRL / 7 * cos(sine / 8), 0, forWFB / 7 * cos(sine / 8)) * angles(rad(-forWFB * 30) * cos(sine / 8), 0, rad(-forWRL * 30) * cos(sine / 8))
					local LH2 = cf(forWRL / 7 * cos(sine / 8), 0, -forWFB / 7 * cos(sine / 8)) * angles(rad(forWFB * 30) * cos(sine / 8), 0, rad(forWRL * 30) * cos(sine / 8))
					P(WalkAnimMove, "Linear", "InOut", CF(0, 0, -0.05 + 0.055 * cos(sine / 4) - sin(sine / 4) / 8) * angles(rad((forWFB * 2 - forWFB * cos(sine / 4)) * 7), rad((-forWRL * 2 + forWRL * cos(sine / 4)) * 5), rad(8 * cos(sine / 8))), CF(0, 0, 0.025 * cos(sine / 4)) * angles(rad((-forWFB + forWFB * cos(sine / 4)) * 7), rad((forWRL * 2 - forWRL * cos(sine / 4)) * 3.5), rad(-forWRL * 45 - 8 * cos(sine / 8))), cf(1.45, 0.5 + forWRL / 50 * cos(sine / 8), 0) * angles(rad(forWFB * 15 * cos(sine / 8)), 0, rad(8 + forWRL * 5 * cos(sine / 8))), cf(-1.45, 0.5 + forWRL / 50 * cos(sine / 8), 0) * angles(rad(-forWFB * 15 * cos(sine / 8)), 0, rad(-8 - forWRL * 5 * cos(sine / 8))), CF(.5, -0.85 + 0.15 * sin(sine / 8), -.15 + .15 * cos(sine / 8)) * RH2 * angles(rad(-5 * cos(sine / 8)), 0, rad(2.5)), CF(-.5, -0.85 - 0.15 * sin(sine / 8), -.15 - .15 * cos(sine / 8)) * LH2 * angles(rad(5 * cos(sine / 8)), 0, rad(-2.5)))
				else
					local speed = 1.6
					change = 2.5 * speed
					Humanoid.JumpPower, Humanoid.WalkSpeed = 60 * speed, 22 * speed
					local RH2 = cf(-forWRL / 7 * cos(sine / 8), 0, forWFB / 7 * cos(sine / 8)) * angles(rad(forWFB * 89) * cos(sine / 8), mr(-forWRL * 55 / 2 * cos(sine / 8)), rad(forWRL * 55 * cos(sine / 8)))
					local LH2 = cf(forWRL / 7 * sin(sine / 8), 0, -forWFB / 7 * cos(sine / 8)) * angles(rad(forWFB * 89) * cos(sine / 8), mr(forWRL * 55 / 2 * sin(sine / 8)), rad(-forWRL * 55 * sin(sine / 8)))
					P(WalkAnimMove / speed, "Linear", "InOut", CF(forWRL * sin(sine / 8), forWFB * sin(sine / 8), -0.5 - 0.255 * cos(sine / 8) - sin(sine / 8) / 8) * angles(rad(85 + (forWFB * cos(sine / 8)) * 20), rad((-forWRL * cos(sine / 4)) * 1), rad((-forWRL * cos(sine / 8)) * 10)), CF(0, 0, 0.025 * cos(sine / 4)) * angles(rad(-20 + (-forWFB + forWFB * cos(sine / 4)) * 5), rad((forWRL * 2 - forWRL * cos(sine / 4)) * 3.5), rad(-forWRL * 45 - 8 * cos(sine / 8))), cf(1.0, .5 - forWFB * 0.5 * sin(sine / 8), -.4) * angles(rad(95 - forWFB * 75 * sin(sine / 8)), 0, rad(-8 + (-forWRL * 55 * sin(sine / 8)) + 10 * cos(sine / 8))), cf(-1.0, .5 - forWFB * 0.5 * sin(sine / 8), -.4) * angles(rad(95 - forWFB * 75 * sin(sine / 8)), 0, rad(8 + (forWRL * 55 * cos(sine / 8)) - 10 * cos(sine / 8))), CF(.5, -0.85 - 0.25 * sin(sine / 8), -.15 - .25 * sin(sine / 8)) * RH2 * angles(rad(60 - 5 * cos(sine / 8)), 0, rad(-2.5)), CF(-.5, -0.85 - 0.25 * sin(sine / 8), -.15 - .25 * sin(sine / 8)) * LH2 * angles(rad(60 - 5 * sin(sine / 8)), 0, rad(2.5)))
					if tailw then
						SetTween(tailw, {C0 = CF(0, 0, .3) * ANGLES(mr(90 + 10 * cos(sine / 8)), 0, mr(20 * cos(sine / 16)))}, "Linear", "In", .1)
					end
				end
			elseif Anim == "Sit" then
				P(.1, "Quad", "InOut", ID, ID, RWd, LWd, RHd * angles(rad(90), 0, 0), LHd * angles(rad(90), 0, 0))
			end
		end

		if not attack and not (agresive and Anim == "Walk") and tailw and tailc0 then
			SetTween(tailw, {C0 = tailc0 * CF(0, .2, 0) * ANGLES(mr(4 + 2 * cos(sine / 8)), 0, mr(20 + 20 * cos(sine / 16)))}, "Linear", "In", .1)
		end

		Swait()
	end
end
task.spawn(mainLoop)

-- input
local keyMap = {
	f = function() if not attack then Stance() end end,
	z = function() if not attack then Attack1() end end,
	t = function() if not attack then Pose() end end,
	r = function() if not attack then Nap() end end,
	x = function() if not attack then Wave() end end,
	j = function() if not attack then Stretch() end end,
	b = function() if not attack then Dance() end end,
	h = function() if not attack then Pounce() end end,
	n = NextSong,
	m = function()
		playsong = not playsong
		if s2 then if playsong then s2:Resume() else s2:Pause() end end
	end,
}

local conns = {}
table.insert(conns, UserInputService.InputBegan:Connect(function(input, chatting)
	if chatting or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	local fn = keyMap[input.KeyCode.Name:lower()]
	if fn then task.spawn(fn) end
end))
local mouse = Player:GetMouse()
table.insert(conns, mouse.Button1Down:Connect(Button1DownF))
table.insert(conns, mouse.Button1Up:Connect(Button1UpF))

Humanoid.Died:Connect(function()
	alive = false
	art:Disconnect()
	ArtificialHB:Destroy()
	for _, c in ipairs(conns) do c:Disconnect() end
end)

-- hide the fake clone
for _, v in ipairs(non:GetDescendants()) do
	if v:IsA("BasePart") then
		v.Transparency = 1
		v.CanCollide = false
	end
end
