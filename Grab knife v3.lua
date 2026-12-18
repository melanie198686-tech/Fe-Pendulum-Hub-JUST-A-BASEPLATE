--[[
get yourself a hat
]]

if not getgenv then getgenv = function() return _G end end

-- reanimate (FE)
local okRe = pcall(function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/CenteredSniper/Kenzen/master/newnetlessreanimate.lua", true))()
end)
if not okRe then warn("[Knife] Failed to load reanimation script.") end
if getgenv()._reanimate then pcall(getgenv()._reanimate) else getgenv()._reanimate = function() end end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
if not Player.Character then Player.CharacterAdded:Wait() end

local function waitFor(fn, timeout)
	local s = tick()
	while tick() - s < timeout do
		local r = fn()
		if r then return r end
		task.wait(0.1)
	end
end

task.wait(1.5) -- let the reanimate finish building its rig
local me = waitFor(function() return getgenv().CloneRig end, 4) or Player.Character
local Humanoid = me:WaitForChild("Humanoid", 10)
if not Humanoid then warn("[Knife] Humanoid missing!") return end

local Torso = me:WaitForChild("Torso", 5)
if not Torso then
	warn("[Knife] R6 avatar required. This game is using R15 (or another rig), so the script can't run here.")
	return
end
local RightArm = me:WaitForChild("Right Arm", 5)
local LeftArm = me:WaitForChild("Left Arm", 5)
if not (RightArm and LeftArm) then warn("[Knife] Arms missing, aborting.") return end
local RightShoulder = Torso:WaitForChild("Right Shoulder", 5)
local LeftShoulder = Torso:WaitForChild("Left Shoulder", 5)
if not (RightShoulder and LeftShoulder) then warn("[Knife] Shoulder joints missing, aborting.") return end

math.randomseed(tick())

local usable, active, acting, canClick, stabbing, hit = true, false, false, true, false, false

-- knife -------------------------------------------------------------------
local knife = Instance.new("Model")
knife.Name = "Knife"

local root = Instance.new("Part")
root.Name = "Grab"
root.Shape = Enum.PartType.Cylinder
root.Size = Vector3.new(1, 0.25, 0.25)
root.BrickColor = BrickColor.new("Black")
root.Material = Enum.Material.Concrete
root.CanCollide, root.Massless, root.Anchored = false, true, false
root.CFrame = Torso.CFrame
root.Parent = knife

local function piece(class, name, size, offset, color, mat, shape)
	local p = Instance.new(class)
	p.Name = name
	p.Size = size
	p.BrickColor = BrickColor.new(color)
	p.Material = mat
	if shape then p.Shape = shape end
	p.CanCollide, p.Massless, p.Anchored = false, true, false
	p.CFrame = root.CFrame * offset
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = root, p, offset
	w.Parent = p
	p.Parent = knife
	return p
end

local Cyl, Ball, Blk = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
local Conc, Metal, Plastic = Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.SmoothPlastic

-- handle
piece("Part", "handletopcap", Vector3.new(.35, .35, .35), CFrame.new(-.48, 0, 0), "Black", Conc, Ball)
piece("Part", "handlebottomcap", Vector3.new(.25, .25, .25), CFrame.new(.52, 0, 0), "Black", Conc, Ball)
piece("Part", "handleguardmid", Vector3.new(.1, .35, .35), CFrame.new(-.505, 0, 0), "Black", Conc, Blk)
piece("Part", "handleguardcap1", Vector3.new(.1, .35, .35), CFrame.new(-.505, .18, 0), "Black", Conc, Cyl)
piece("Part", "handleguardcap2", Vector3.new(.1, .35, .35), CFrame.new(-.505, -.17, 0), "Black", Conc, Cyl)
-- blade (thin on Z)
piece("Part", "blade1", Vector3.new(.84, .28, .025), CFrame.new(-2.015, 0, 0), "Lily white", Metal, Blk)
local bladeMain = piece("Part", "blade2", Vector3.new(.29, .28, .025), CFrame.new(-.71, 0, 0), "Lily white", Metal, Blk)
piece("Part", "blade3", Vector3.new(.98, .16, .025), CFrame.new(-1.345, -.06, 0), "Lily white", Metal, Blk)
-- serrations + tip
for _, x in ipairs({-.956, -.9, -1.186, -1.286, -1.4, -1.5, -1.61, -1.7}) do
	piece("WedgePart", "serration", Vector3.new(.025, .2, .2), CFrame.new(x, .0088, 0) * CFrame.Angles(math.pi / 2, -math.pi / 4, -math.pi / 2), "Lily white", Metal)
end
piece("WedgePart", "knifetip", Vector3.new(.025, .2, .2), CFrame.new(-2.4362, 0, 0) * CFrame.Angles(math.pi / 2, -math.pi / 4, -math.pi / 2), "Lily white", Metal)
-- accents
piece("Part", "accent", Vector3.new(.05, .36, .36), CFrame.new(-.5, -.17, 0), "Institutional white", Plastic, Cyl)
piece("Part", "accent", Vector3.new(1.82, .1, .05), CFrame.new(-1.4725, 0, -.005), "Institutional white", Plastic, Blk)
piece("Part", "accent", Vector3.new(.05, .36, .36), CFrame.new(-.5, .18, 0), "Institutional white", Plastic, Cyl)
piece("Part", "accent", Vector3.new(.05, .32, .32), CFrame.new(-.57, 0, 0), "Institutional white", Plastic, Cyl)
piece("Part", "accent", Vector3.new(.05, .26, .26), CFrame.new(.49, 0, 0), "Institutional white", Plastic, Cyl)
piece("Part", "accent", Vector3.new(.05, .26, .26), CFrame.new(-.33, 0, 0), "Institutional white", Plastic, Cyl)

local audio = Instance.new("Sound", root)
audio.Volume = 2
local audio2 = Instance.new("Sound", root)
audio2.Volume = 2

knife.Parent = me

-- optional: use one of your hats as the blade so everyone sees it
local hatName = getgenv().KnifeHat
if hatName then
	local acc = me:FindFirstChild(hatName)
	local h = acc and acc:FindFirstChild("Handle")
	if h then
		local aw = h:FindFirstChild("AccessoryWeld")
		if aw then aw:Destroy() end
		local w = Instance.new("Weld", h)
		w.Part0, w.Part1, w.C0 = root, h, CFrame.new(-1.3, 0, 0)
		bladeMain.Transparency = 1
	else
		warn("[Knife] KnifeHat '" .. tostring(hatName) .. "' not found on the rig.")
	end
end

local STOW = CFrame.Angles(0, math.rad(90), 0) * CFrame.new(1, 0.8, 0.55)
local HAND = CFrame.fromEulerAnglesXYZ(1.55, math.rad(-90), 1.55) * CFrame.new(0, 0.95, 0)

local knifeweld = Instance.new("Weld", Torso)
knifeweld.Part0, knifeweld.Part1, knifeweld.C1 = Torso, root, STOW

-- arm control ---------------------------------------------------------------
-- RW/LW take the original "arm -> torso" C0 values; they are inverted here.
local RW = Instance.new("Weld", Torso)
RW.Part0, RW.Part1, RW.Enabled = Torso, RightArm, false
local LW = Instance.new("Weld", Torso)
LW.Part0, LW.Part1, LW.Enabled = Torso, LeftArm, false

local R0, L0 = CFrame.new(-1.5, 0, 0), CFrame.new(1.5, 0, 0)

local function setArms(r, l)
	if r then RW.C0 = r:Inverse() end
	if l then LW.C0 = l:Inverse() end
end

local function lock()
	RightShoulder.Enabled, LeftShoulder.Enabled = false, false
	setArms(R0, L0)
	RW.Enabled, LW.Enabled = true, true
end

local function unlock()
	RW.Enabled, LW.Enabled = false, false
	RightShoulder.Enabled, LeftShoulder.Enabled = true, true
end

local function alive()
	return me.Parent and me:FindFirstChild("Right Arm") and me:FindFirstChild("Torso") and Humanoid.Health > 0
end

local function equip()
	task.spawn(function()
		acting = true
		lock()
		local ra, la = R0, L0
		for i = 0, 1, 0.1 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(CFrame.new(-0.2, 0.2, -0.5) * CFrame.Angles(0, -3.1, 0.9), i)
			la = la:Lerp(CFrame.new(1.5, 0.6, 0) * CFrame.Angles(0, 0, 0.5), i)
			setArms(ra, la)
			task.wait()
		end
		task.wait(0.15)
		for i = 0, 1, 0.1 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(CFrame.new(-0.5, 2, 0) * CFrame.Angles(0, 0, -1.55), i)
			la = la:Lerp(CFrame.new(1.5, 0, 0), i)
			setArms(ra, la)
			task.wait()
		end
		task.wait(0.2)
		for i = 0, 1, 0.1 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(R0, i)
			setArms(ra, la)
			task.wait()
		end
		unlock()
		acting = false
	end)
end

local function unequip()
	task.spawn(function()
		acting = true
		lock()
		local ra, la = R0, L0
		for i = 0, 1, 0.1 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(CFrame.new(-0.2, 0.2, -0.5) * CFrame.Angles(0, -3.1, 0.9), i)
			la = la:Lerp(CFrame.new(1.5, 0.6, 0) * CFrame.Angles(0, 0, 0.5), i)
			setArms(ra, la)
			task.wait()
		end
		task.wait(0.25)
		for i = 0, 1, 0.1 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(R0, i)
			la = la:Lerp(L0, i)
			setArms(ra, la)
			task.wait(0.01)
		end
		unlock()
		acting = false
	end)
end

-- stab animation (no damage)
local function grabAnim()
	task.spawn(function()
		acting = true
		Humanoid.WalkSpeed = Humanoid.WalkSpeed + 3
		lock()
		local ra, la = R0, CFrame.new(1.5, 0, -0.3) * CFrame.Angles(0.3, 0.1, 0)
		setArms(ra, la)

		for i = 0, 1, 0.05 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(CFrame.new(-1.2, 1.3, 0.4) * CFrame.Angles(0.5, 0, -1.2), i)
			la = la:Lerp(CFrame.new(1.2, 1.3, 0) * CFrame.Angles(0, 0, 1.2), i)
			setArms(ra, la)
			knifeweld.C1 = CFrame.fromEulerAnglesXYZ(1.55, math.rad(-90), -1.55) * CFrame.new(0, 0.95, 0)
			task.wait(0.01)
		end

		stabbing = true
		audio2.SoundId = "rbxassetid://608537390"
		audio2:Play()

		for i = 0, 1, 0.1 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(CFrame.new(-0.9, 0.80, -1.1) * CFrame.Angles(-1.5, 0, -1.3), i)
			la = la:Lerp(CFrame.new(0.8, 1, -0.5) * CFrame.Angles(-1.5, 0, 1.1), i)
			setArms(ra, la)
			task.wait(0.01)
		end

		task.wait(0.35)
		stabbing = false
		Humanoid.WalkSpeed = Humanoid.WalkSpeed - 3

		for i = 0, 1, 0.1 do
			if not alive() then unlock() acting = false return end
			ra = ra:Lerp(R0, i)
			la = la:Lerp(L0, i)
			setArms(ra, la)
			knifeweld.C1 = HAND
			task.wait()
		end

		unlock()
		canClick = true
		hit = false
		acting = false
	end)
end

-- input ---------------------------------------------------------------------
local conns = {}

table.insert(conns, UserInputService.InputBegan:Connect(function(input, chatting)
	if chatting or not usable then return end

	if input.KeyCode == Enum.KeyCode.Z then
		if not active and not acting then
			active = true
			audio:Stop()
			audio.SoundId = "rbxassetid://608618332"
			equip()
			task.wait(0.6)
			audio:Play()
			knifeweld.Part0 = RightArm
			knifeweld.C1 = HAND
		elseif not acting then
			active = false
			audio:Stop()
			audio.SoundId = "rbxassetid://608538233"
			unequip()
			task.wait(0.3)
			audio:Play()
			knifeweld.Part0 = Torso
			knifeweld.C1 = STOW
			canClick = true
		end

	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		if active and canClick and not acting then
			canClick = false
			grabAnim()
		end
	end
end))

-- hit sound only (no damage)
for _, p in ipairs(knife:GetChildren()) do
	if p:IsA("BasePart") and p.Name:find("blade") then
		table.insert(conns, p.Touched:Connect(function(hitz)
			local c = hitz.Parent
			if c and c ~= me and c:FindFirstChildOfClass("Humanoid") and c:FindFirstChild("Torso") and acting and stabbing and not hit then
				hit = true
				audio:Stop()
				audio.SoundId = ({"rbxassetid://220833967", "rbxassetid://220833976", "rbxassetid://220834000"})[math.random(1, 3)]
				audio.PlaybackSpeed = 1
				audio:Play()
			end
		end))
	end
end

Humanoid.Died:Connect(function()
	usable = false
	for _, c in ipairs(conns) do c:Disconnect() end
end)
