--[[
 Muhahhah pandora.lol
]]

if not getgenv then getgenv = function() return _G end end

-- ===== FE REANIMATE =====
local okRe = pcall(function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/CenteredSniper/Kenzen/master/newnetlessreanimate.lua", true))()
end)
if not okRe then warn("[Morph] Failed to load reanimation script.") end
if getgenv()._reanimate then pcall(getgenv()._reanimate) else getgenv()._reanimate = function() end end

local IN = Instance.new
local Plr = game:GetService("Players").LocalPlayer
if not Plr then error("No LocalPlayer") end
if not Plr.Character then Plr.CharacterAdded:Wait() end

local function waitFor(fn, timeout)
	local s = tick()
	while tick() - s < timeout do
		local r = fn()
		if r then return r end
		task.wait(0.1)
	end
end

task.wait(1.5) -- let the reanimate finish building its rig
local Char = waitFor(function() return getgenv().CloneRig end, 4) or Plr.Character
local Hum = Char:WaitForChild("Humanoid", 10)
if not Hum or Hum.RigType ~= Enum.HumanoidRigType.R6 then
	warn("[Morph] R6 avatar required. This game is using R15 (or another rig), so the script can't run here.")
	return
end
pcall(function() Hum.UseJumpPower = true end)

local Torso = Char:WaitForChild("Torso", 5)
local Head = Char:WaitForChild("Head", 5)
local RArm = Char:WaitForChild("Right Arm", 5)
local LArm = Char:WaitForChild("Left Arm", 5)
local RLeg = Char:WaitForChild("Right Leg", 5)
local LLeg = Char:WaitForChild("Left Leg", 5)
local Root = Char:WaitForChild("HumanoidRootPart", 5)
if not (Torso and Head and RArm and LArm and RLeg and LLeg and Root) then
	warn("[Morph] Rig parts missing, aborting.")
	return
end

-- ===== ASSETS =====
local SCRIPTUTIL
pcall(function() SCRIPTUTIL = game:GetObjects("rbxassetid://5276526474")[1] end)
if not SCRIPTUTIL then
	warn("[Morph] Asset pack failed to load, using empty placeholders (no morph/effects).")
	SCRIPTUTIL = IN("Folder")
end

local function ensureChild(parent, name, className)
	local child = parent:FindFirstChild(name)
	if not child then
		child = IN(className or "Folder")
		child.Name = name
		child.Parent = parent
	end
	return child
end

local EffectsFolder = ensureChild(SCRIPTUTIL, "Effects")
local ExplosionDeb = ensureChild(SCRIPTUTIL, "ExplosionDebris", "Part")
local GibParticles = ensureChild(SCRIPTUTIL, "gibBlood", "ParticleEmitter")
local CrushedHeadModel = ensureChild(SCRIPTUTIL, "CrushedHead", "Model")
local MorphModel = ensureChild(SCRIPTUTIL, "Morph", "Model")
local MistAttach = ensureChild(SCRIPTUTIL, "Mist", "Attachment")
ensureChild(MistAttach, "Mist", "ParticleEmitter")

-- ===== HELPERS =====
local function inBack(t, b, c, d, s)
	s = s or 1.70158
	t = t / d
	return c * t * t * ((s + 1) * t - s) + b
end
local function outBack(t, b, c, d, s)
	s = s or 1.70158
	t = t / d - 1
	return c * (t * t * ((s + 1) * t + s) + 1) + b
end

local Vector3Sequence, Vector3SequenceKeypoint = {}, {}
Vector3SequenceKeypoint.new = function(time, value, envelope)
	assert(typeof(time) == "number", "bad argument #1")
	assert(typeof(value) == "Vector3", "bad argument #2")
	return {Time = time, Value = value, Envelope = envelope}
end
Vector3Sequence.new = function(...)
	local tuple = {...}
	if #tuple == 2 then
		return Vector3Sequence.new {Vector3SequenceKeypoint.new(0, tuple[1]), Vector3SequenceKeypoint.new(1, tuple[2])}
	end
	local thing = tuple[1]
	if typeof(thing) == "Vector3" then
		return Vector3Sequence.new(thing, thing)
	elseif typeof(thing) == "table" then
		assert(#thing >= 2, "need at least 2 keypoints")
		local last
		for i, v in next, thing do
			assert(v.Value and v.Time and typeof(v.Value) == "Vector3", "invalid keypoint at " .. i)
			if not last or v.Time > last then last = v.Time else error("times must be ordered") end
		end
		return setmetatable({Keypoints = thing}, {__index = Vector3Sequence})
	else
		error("table expected")
	end
end

local CFrameSequence, CFrameSequenceKeypoint = {}, {}
CFrameSequenceKeypoint.new = function(time, value, envelope)
	assert(typeof(time) == "number", "bad argument #1")
	assert(typeof(value) == "CFrame", "bad argument #2")
	return {Time = time, Value = value, Envelope = envelope}
end
CFrameSequence.new = function(...)
	local tuple = {...}
	if #tuple == 2 then
		return CFrameSequence.new {CFrameSequenceKeypoint.new(0, tuple[1]), CFrameSequenceKeypoint.new(1, tuple[2])}
	end
	local thing = tuple[1]
	if typeof(thing) == "CFrame" then
		return CFrameSequence.new(thing, thing)
	elseif typeof(thing) == "table" then
		assert(#thing >= 2, "need at least 2 keypoints")
		local last
		for i, v in next, thing do
			assert(v.Value and v.Time and typeof(v.Value) == "CFrame", "invalid keypoint at " .. i)
			if not last or v.Time > last then last = v.Time else error("times must be ordered") end
		end
		return setmetatable({Keypoints = thing}, {__index = CFrameSequence})
	else
		error("table expected")
	end
end

local RNG = (function()
	local R = Random.new()
	return function(min, max, int)
		return int and R:NextInteger(min, max) or R:NextNumber(min, max)
	end
end)()

local S = setmetatable({}, {__index = function(s, i) return game:GetService(i) end})
local CF = {N = CFrame.new, A = CFrame.Angles, fEA = CFrame.fromEulerAnglesXYZ}
local C3 = {N = Color3.new, RGB = Color3.fromRGB}
local V3 = {N = Vector3.new}
local M = {
	C = math.cos, R = math.rad, S = math.sin, P = math.pi, H = math.huge,
	RNG = RNG, RRNG = function(...) return math.rad(RNG(...)) end,
}
local R3 = Region3.new
local De = S.Debris
local WS = workspace
local Plrs = S.Players
local Mouse = Plr:GetMouse()
local DamageColor = BrickColor.new("Really red")

-- ===== HEARTBEAT =====
local Heartbeat = IN("BindableEvent")
Heartbeat.Name = "Heartbeat"
Heartbeat.Parent = SCRIPTUTIL
local tf, frame = 0, 1 / 60
local hbConn = S.RunService.Heartbeat:Connect(function(s)
	tf = tf + s
	if tf >= frame then
		local n = math.floor(tf / frame)
		for _ = 1, n do Heartbeat:Fire() end
		tf = tf - frame * n
	end
end)

local function swait(num)
	if not num or num == 0 then
		Heartbeat.Event:Wait()
	else
		for _ = 1, num do Heartbeat.Event:Wait() end
	end
end

-- ===== INSTANCE CREATORS =====
local baseSound = IN("Sound")

local function Sound(parent, id, pitch, volume, looped, effect, autoPlay)
	local s = baseSound:Clone()
	s.SoundId = "rbxassetid://" .. tostring(id or 0)
	s.Pitch = pitch or 1
	s.Volume = volume or 1
	s.Looped = looped or false
	if autoPlay then
		coroutine.wrap(function()
			repeat swait() until s.IsLoaded or not s.Parent
			s.Playing = autoPlay
		end)()
	end
	if not looped and effect then
		s.Stopped:Connect(function()
			s.Volume = 0
			s:Destroy()
		end)
	end
	s.Parent = parent or WS
	return s
end

local function Part(parent, color, material, size, cframe, anchored, cancollide)
	local p = IN("Part")
	p[typeof(color) == "BrickColor" and "BrickColor" or "Color"] = color or C3.N(0, 0, 0)
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = 10, 10
	p.Size = size or V3.N(1, 1, 1)
	p.CFrame = cframe or CF.N()
	p.CanCollide = cancollide or false
	p.Anchored = anchored or false
	p.Parent = parent
	return p
end

local function Weld(part0, part1, c0, c1)
	local w = IN("Weld")
	w.Part0, w.Part1 = part0, part1
	w.C0, w.C1 = c0 or CF.N(), c1 or CF.N()
	w.Parent = part0
	return w
end

local function Joint(name, part0, part1, c0, c1, jtype)
	local j = IN(jtype or "Motor6D")
	j.Part0, j.Part1 = part0, part1
	j.C0, j.C1 = c0 or CF.N(), c1 or CF.N()
	j.Parent = part0
	j.Name = name or (part0.Name .. " to " .. part1.Name)
	return j
end

local function Animate(joint, c0, alpha, style, dir)
	if style == "Lerp" then
		joint.C0 = joint.C0:Lerp(c0, alpha)
	else
		local info = TweenInfo.new(alpha or 1, style or Enum.EasingStyle.Linear, dir or Enum.EasingDirection.Out, 0, false, 0)
		local tween = S.TweenService:Create(joint, info, {C0 = c0})
		tween:Play()
		return tween
	end
end

local function Q(j, cf, t) return Animate(j, cf, t, Enum.EasingStyle.Quint, Enum.EasingDirection.InOut) end

local function NewInstance(instance, parent, properties)
	local obj = IN(instance)
	if properties then
		for prop, val in next, properties do
			pcall(function() obj[prop] = val end)
		end
	end
	obj.Parent = parent
	return obj
end

local function Tween(object, properties, time, style, dir, repeats, reverse, delay)
	local info = TweenInfo.new(time or 1, style or Enum.EasingStyle.Linear, dir or Enum.EasingDirection.Out, repeats or 0, reverse or false, delay or 0)
	local tween = S.TweenService:Create(object, info, properties)
	tween:Play()
	return tween
end

local function CastRay(startPos, endPos, range, ignoreList)
	local ray = Ray.new(startPos, (endPos - startPos).unit * range)
	local part, pos, norm = WS:FindPartOnRayWithIgnoreList(ray, ignoreList or {Char}, false, true)
	return part, pos, norm, (pos and (startPos - pos).magnitude)
end

local function GetTorso(char)
	return char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso") or char:FindFirstChild("LowerTorso") or char:FindFirstChild("HumanoidRootPart")
end

-- ===== EFFECTS =====
local function ShowDamage(pos, txt, timer, clr)
	local nig = typeof(pos) == "Vector3" and CF.N(pos) or pos
	local part = Part(EffectsFolder, clr, Enum.Material.SmoothPlastic, V3.N(0.05, 0.05, 0.05), nig, true, false)
	part.Transparency = 1
	local bg = NewInstance("BillboardGui", part, {Adornee = part, LightInfluence = 0, Size = UDim2.new(2, 0, 1, 0)})
	local text = NewInstance("TextLabel", bg, {
		BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Font = Enum.Font.Fantasy,
		Text = txt, TextColor3 = part.Color, TextStrokeColor3 = C3.N(0, 0, 0), TextScaled = true,
		TextTransparency = 1, TextStrokeTransparency = 1,
	})
	coroutine.wrap(function()
		for i = 1, 0, -0.02 do
			part.CFrame = nig:Lerp(nig + V3.N(0, 3, 0), outBack(1 - i, 0, 1, 1, 6))
			text.TextTransparency = math.max(i - 0.02, 0)
			text.TextStrokeTransparency = math.max(text.TextStrokeTransparency - 0.01, 0)
			swait()
		end
		local start = tick()
		repeat swait() until tick() - start >= timer
		for i = 0, 1, 0.02 do
			part.CFrame = (nig + V3.N(0, 3, 0)):Lerp(nig + V3.N(0, -10, 0), inBack(i, 0, 1, 1, 6))
			text.TextTransparency = math.min(i + 0.02, 1)
			text.TextStrokeTransparency = math.min(text.TextStrokeTransparency + 0.01, 1)
			swait()
		end
		part:Destroy()
	end)()
end

local FXInformation = {}

local function EffectFunc(data)
	assert(typeof(data) == "table", "table expected")
	data.Parent = EffectsFolder

	local Lifetime = data.Lifetime or 1
	local Color = data.Color or C3.N(1, 1, 1)
	local EndColor = data.EndColor
	local Size = data.Size or V3.N(1, 1, 1)
	local EndSize = data.EndSize
	local Transparency = data.Transparency or 0
	local EndTransparency = data.EndTransparency or 1
	local Material = data.Material or Enum.Material.Neon
	local RefPart = typeof(data.RefPart) == "Instance" and data.RefPart or typeof(data.RefPart) == "string" and EffectsFolder:FindFirstChild(data.RefPart)
	local startCF = data.CFrame or CFrame.new(0, 10, 0)
	local EndCF = data.EndCFrame or data.EndPos
	local MeshData = data.MeshData or data.Mesh or {MeshType = Enum.MeshType.Brick}
	local Rotation = data.Rotation or {0, 0, 0}
	local UpdateCF = data.UpdateCFrame
	local Update = data.Update

	local CSQ, SSQ, TSQ, CFQ
	if typeof(Color) == "BrickColor" then Color = Color.Color end
	if typeof(EndColor) == "BrickColor" then EndColor = EndColor.Color end
	if typeof(Color) == "ColorSequence" then CSQ = Color
	elseif typeof(Color) == "Color3" and typeof(EndColor) == "Color3" then CSQ = ColorSequence.new(Color, EndColor)
	elseif typeof(Color) == "Color3" then CSQ = ColorSequence.new(Color)
	else CSQ = ColorSequence.new(C3.N(1, 1, 1)) end

	if typeof(Size) == "table" and Size.Keypoints and typeof(Size.Keypoints[1].Value) == "Vector3" then SSQ = Size
	elseif typeof(Size) == "Vector3" and typeof(EndSize) == "Vector3" then SSQ = Vector3Sequence.new(Size, EndSize)
	elseif typeof(Size) == "Vector3" then SSQ = Vector3Sequence.new(Size)
	else SSQ = Vector3Sequence.new(V3.N(1, 1, 1)) end

	if typeof(startCF) == "table" and startCF.Keypoints and typeof(startCF.Keypoints[1].Value) == "CFrame" then CFQ = startCF
	elseif typeof(startCF) == "CFrame" and typeof(EndCF) == "CFrame" then CFQ = CFrameSequence.new(startCF, EndCF)
	elseif typeof(startCF) == "CFrame" then CFQ = CFrameSequence.new(startCF)
	else CFQ = CFrameSequence.new(CFrame.new(0, 10, 0)) end

	if typeof(Transparency) == "NumberSequence" then TSQ = Transparency
	elseif typeof(Transparency) == "number" and typeof(EndTransparency) == "number" then TSQ = NumberSequence.new(Transparency, EndTransparency)
	elseif typeof(Transparency) == "number" then TSQ = NumberSequence.new(Transparency)
	else TSQ = NumberSequence.new(0, 1) end

	local part, mesh
	if not RefPart or not RefPart:IsA("BasePart") then
		part = IN("Part")
		mesh = IN("SpecialMesh", part)
	else
		part = RefPart:Clone()
		mesh = part:FindFirstChildOfClass("DataModelMesh")
	end
	part.Color = CSQ.Keypoints[1].Value
	part.Transparency = TSQ.Keypoints[1].Value
	part.Size = (not mesh and SSQ.Keypoints[1].Value or V3.N(1, 1, 1))
	part.Anchored = true
	part.CanCollide = false
	part.CFrame = CFQ.Keypoints[1].Value
	part.Material = Material
	part.Locked = true
	part.Parent = EffectsFolder
	if mesh then
		mesh.Scale = SSQ.Keypoints[1].Value
		mesh.MeshType = MeshData.MeshType or MeshData.Type or Enum.MeshType.Brick
		mesh.MeshId = MeshData.MeshId or MeshData.Id or ""
		mesh.TextureId = MeshData.TextureId or MeshData.Texture or ""
	end
	De:AddItem(part, Lifetime * 1.5)
	table.insert(FXInformation, {
		Part = part, Mesh = mesh, Lifetime = Lifetime, Create = tick(),
		ColorSeq = CSQ, SizeSeq = SSQ, TranSeq = TSQ, CFSeq = CFQ,
		ColorPoint = CSQ.Keypoints[1], SizePoint = SSQ.Keypoints[1],
		TranPoint = TSQ.Keypoints[1], CFPoint = CFQ.Keypoints[1],
		Rotation = Rotation, CurrRot = CFrame.new(),
		UpdateCF = (typeof(UpdateCF) == "function" and UpdateCF or nil),
		OnUpdate = (typeof(Update) == "function" and Update or nil),
	})
end

local function GetKeyframe(sequence, currentTime, lifeTime)
	local scale = currentTime / lifeTime
	for i = 1, #sequence.Keypoints do
		local keyframe = sequence.Keypoints[i]
		local nframe = sequence.Keypoints[i + 1]
		if not nframe or (keyframe.Time >= scale and keyframe.Time < nframe.Time) then
			return keyframe
		end
	end
	return sequence.Keypoints[1]
end

local running = true

coroutine.wrap(function()
	while running do
		swait()
		local queue = {}
		for i, dat in next, FXInformation do
			local part, mesh, lifetime, created = dat.Part, dat.Mesh, dat.Lifetime, dat.Create
			local csq, ssq, tsq, cfq = dat.ColorSeq, dat.SizeSeq, dat.TranSeq, dat.CFSeq
			local rot, ucf, upd = dat.Rotation, dat.UpdateCF, dat.OnUpdate
			local elapsed = tick() - created
			local cpoint = GetKeyframe(csq, elapsed, lifetime)
			local spoint = GetKeyframe(ssq, elapsed, lifetime)
			local tpoint = GetKeyframe(tsq, elapsed, lifetime)
			local cfpoint = GetKeyframe(cfq, elapsed, lifetime)

			if cpoint ~= dat.ColorPoint then
				Tween(part, {Color = cpoint.Value}, (cpoint.Time - dat.ColorPoint.Time) * lifetime)
				dat.ColorPoint = cpoint
			end
			if tpoint ~= dat.TranPoint then
				Tween(part, {Transparency = tpoint.Value}, (tpoint.Time - dat.TranPoint.Time) * lifetime)
				dat.TranPoint = tpoint
			end
			if spoint ~= dat.SizePoint then
				if mesh then
					Tween(mesh, {Scale = spoint.Value}, (spoint.Time - dat.SizePoint.Time) * lifetime)
				else
					Tween(part, {Size = spoint.Value}, (spoint.Time - dat.SizePoint.Time) * lifetime)
				end
				dat.SizePoint = spoint
			end
			if rot == "random" then
				dat.CurrRot = CFrame.Angles(math.rad(Random.new():NextInteger(0, 360)), math.rad(Random.new():NextInteger(0, 360)), math.rad(Random.new():NextInteger(0, 360)))
			elseif typeof(rot) == "table" then
				dat.CurrRot = dat.CurrRot * CFrame.Angles(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
			end
			if ucf then
				part.CFrame = ucf(dat)
			elseif #cfq.Keypoints == 2 then
				part.CFrame = cfq.Keypoints[1].Value:Lerp(cfq.Keypoints[2].Value, elapsed / lifetime) * dat.CurrRot
			elseif cfpoint ~= dat.CFPoint then
				Tween(part, {CFrame = cfpoint.Value}, (cfpoint.Time - dat.CFPoint.Time) * lifetime)
				dat.CFPoint = cfpoint
			end
			if upd then upd(dat) end
			if not part or not part.Parent then
				table.insert(queue, i)
			elseif elapsed >= lifetime then
				part:Destroy()
			end
		end
		for _, v in next, queue do FXInformation[v] = nil end
	end
end)()

-- ===== DAMAGE & COMBAT (local to your client: other players' health is server-side) =====
local function CheckWhitelisted(char)
	local player = Plrs:GetPlayerFromCharacter(char)
	return player and (player.UserId == 5719877 or player.UserId == 19081129 or player.UserId == 33104243) or false
end

local function DealDamage(data)
	local Who = data.Who
	local MinDam = data.MinimumDamage or 15
	local MaxDam = data.MaximumDamage or 30
	local MaxHP = data.MaxHP or 1e5
	local DamageIsPercentage = data.PercentageDamage
	if DamageIsPercentage == nil then DamageIsPercentage = true end
	local CritData = data.Crit or {}
	local CritChance = CritData.Chance or 0
	local CritMultiplier = CritData.Multiplier or 1
	local OnHitFunc = data.OnHit
	local DeathFunction = data.OnDeath

	assert(Who, "target required")
	local Humanoid = Who:FindFirstChildOfClass("Humanoid")
	if not Humanoid then return end
	local Critical = M.RNG(1, 100, true) <= CritChance
	local DoneDamage = M.RNG(MinDam, MaxDam, true) * (Critical and CritMultiplier or 1)
	if CheckWhitelisted(Who) then return end

	if Humanoid.MaxHealth >= MaxHP and Humanoid.Health > 0 then
		Who:BreakJoints()
		if DeathFunction then DeathFunction(Who, Humanoid) end
	else
		local c = IN("ObjectValue")
		c.Name = "creator"
		c.Value = Plr
		c.Parent = Hum
		De:AddItem(c, 0.35)
		if Who:FindFirstChild("Head") and Humanoid.Health > 0 then
			ShowDamage((Who.Head.CFrame * CF.N(0, 0, Who.Head.Size.Z / 2)).p + V3.N(0, 1.5, 0) + V3.N(M.RNG(-2, 2), 0, M.RNG(-2, 2)), DoneDamage, 1.5, DamageColor)
		end
		Humanoid.Health = Humanoid.Health - DoneDamage * (DamageIsPercentage and Humanoid.MaxHealth / 100 or 1)
		if Humanoid.Health <= 0 and DeathFunction then DeathFunction(Who, Humanoid) end
		if OnHitFunc then OnHitFunc(Who, GetTorso(Who)) end
	end
end

local function AoE(where, range, func, ignoreList)
	ignoreList = ignoreList or {Char}
	local hit = {}
	local parts = WS:FindPartsInRegion3WithIgnoreList(R3(where - V3.N(1, 1, 1) * range / 2, where + V3.N(1, 1, 1) * range / 2), ignoreList, 100)
	for _, v in next, parts do
		local hum = v.Parent and v.Parent:FindFirstChildOfClass("Humanoid")
		if hum and not hit[hum] then
			hit[hum] = true
			func(v.Parent, hum)
		end
	end
	return hit
end

local function GetClosestChar(where, range, includeWhitelist)
	local closestChar, closestDist
	AoE(where, range, function(char, hum)
		if CheckWhitelisted(char) and not includeWhitelist then return end
		local torso = GetTorso(char)
		if not torso then return end
		local dist = (where - torso.Position).magnitude
		if (not closestDist or dist < closestDist) and hum and hum.Health > 0 then
			closestDist, closestChar = dist, char
		end
	end, {Char})
	return closestChar, closestDist
end

local function Kill(char, bloodyMist)
	if CheckWhitelisted(char) then return end
	local torso = GetTorso(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or not torso then return end
	if bloodyMist then
		if hum.Health > 0 then Sound(torso, 429400881, 1, 1, false, true, true) end
		local mistAtt = MistAttach:Clone()
		mistAtt.Parent = WS.Terrain
		mistAtt.CFrame = torso.CFrame
		local mist = mistAtt:FindFirstChild("Mist")
		if mist then mist:Emit(15) end
		De:AddItem(mistAtt, 2.5)
	end
	hum.Health = 0
	char:BreakJoints()
end

local function CrushHead(char)
	if not char then return end
	local h = char:FindFirstChild("Head")
	if not h then return end
	local crushed = CrushedHeadModel:Clone()
	crushed.Parent = char
	if crushed.PrimaryPart then crushed:SetPrimaryPartCFrame(h.CFrame) end
	local prim = crushed.PrimaryPart
	if prim then prim:Destroy() end
	for _, v in next, crushed:GetChildren() do
		if v:IsA("BasePart") then
			v.Color, v.Material = h.Color, h.Material
			v.Anchored, v.CanCollide = false, true
		end
	end
	h:Destroy()
end

local function Gib(char)
	if CheckWhitelisted(char) then return end
	char:BreakJoints()
	for _, v in next, char:GetDescendants() do
		if v:IsA("Constraint") then v:Destroy() end
	end
	for _, v in next, char:GetChildren() do
		local n = v.Name:lower()
		if n:find("leg") or n:find("arm") or n:find("torso") or v.Name == "Head" then
			local prt = GibParticles:Clone()
			prt.Parent = v
			delay(1, function() if prt.Parent then prt.Enabled = false end end)
			local vel = IN("BodyVelocity")
			vel.P = 9e9
			vel.MaxForce = V3.N(M.H, M.H, M.H)
			vel.Velocity = CFrame.Angles(0, M.RRNG(0, 360), M.RRNG(0, 360)).LookVector * M.RNG(50, 100) + V3.N(0, M.RNG(50, 100), 0)
			vel.Parent = v
			De:AddItem(vel, 0.1)
		end
	end
	De:AddItem(char, 7)
end

-- ===== STATE =====
local WalkSpeed = 25
local NeutralAnims = true
local Attack = false
local legAnims = true
local Movement = 8
local Sine = 0
local Change = 1
local wsVal = 8
local ShakeFactor = 2

-- music
local MusicData = {Parent = Torso, ID = 4466439348, Pitch = 0.9, Volume = 2}
local Music = Sound(MusicData.Parent, MusicData.ID, MusicData.Pitch, MusicData.Volume, true, false, true)
Music.Name = "Music"

-- morph
local Morph = MorphModel
local MorphHighlights
do
	local oldHead = Morph:FindFirstChild("Head")
	if oldHead then oldHead:Destroy() end
	local ra = Morph:FindFirstChild("Right Arm")
	MorphHighlights = ra and ra:FindFirstChild("Highlights")
	for _, v in next, Char:GetChildren() do
		local mPart = Morph:FindFirstChild(v.Name)
		if mPart and v:IsA("BasePart") and mPart:IsA("Model") and mPart.PrimaryPart then
			mPart.Parent = Char
			mPart:SetPrimaryPartCFrame(v.CFrame)
			for _, c in next, mPart:GetDescendants() do
				if c:IsA("BasePart") and c ~= mPart.PrimaryPart then
					c.Massless = true
					c.Anchored = false
					Weld(v, c, CFrame.new(), c.CFrame:Inverse() * v.CFrame)
					c.CanCollide = false
				end
			end
			mPart.PrimaryPart:Destroy()
		end
	end
end

-- joints: remove the rig's own so ours don't fight them
for _, n in ipairs({"RootJoint"}) do
	local old = Root:FindFirstChild(n)
	if old then old:Destroy() end
end
for _, n in ipairs({"Neck", "Left Shoulder", "Right Shoulder", "Left Hip", "Right Hip"}) do
	local old = Torso:FindFirstChild(n)
	if old then old:Destroy() end
end

local RJ = Joint("RootJoint", Root, Torso, CF.N(), CF.N())
local NK = Joint("Neck", Torso, Head, CF.N(0, 1.5, 0), CF.N())
local LS = Joint("Left Shoulder", Torso, LArm, CF.N(-1.5, 0.5, 0), CF.N(0, 0.5, 0))
local RS = Joint("Right Shoulder", Torso, RArm, CF.N(1.5, 0.5, 0), CF.N(0, 0.5, 0))
local LH = Joint("Left Hip", Torso, LLeg, CF.N(-0.5, -2, 0), CF.N())
local RH = Joint("Right Hip", Torso, RLeg, CF.N(0.5, -2, 0), CF.N())

local LSC0, RSC0, NKC0, LHC0, RHC0, RJC0 = LS.C0, RS.C0, NK.C0, LH.C0, RH.C0, RJ.C0

-- stop default animations
pcall(function()
	for _, v in next, Hum:GetPlayingAnimationTracks() do v:Stop() end
end)
pcall(game.Destroy, Char:FindFirstChild("Animate"))
pcall(game.Destroy, Hum:FindFirstChild("Animator"))

local function reset()
	Attack = false
	NeutralAnims = true
	legAnims = true
	WalkSpeed = 8
end

-- ===== ABILITIES =====
local function Grenade()
	Attack = true
	NeutralAnims = false
	legAnims = false
	WalkSpeed = 2

	local G = IN("Part")
	G.Shape = Enum.PartType.Ball
	G.Size = V3.N(0.8, 0.8, 0.8)
	G.Material = Enum.Material.Neon
	G.Color = C3.N(0.8, 0, 0)
	G.Parent = Char
	G.Anchored = false
	local HW = Joint("HandleWeld", RArm, G, CF.N(0, -1.1, 0) * CF.A(M.R(-90), 0, 0))
	Q(HW, CF.N(0, -1.1, 0) * CF.A(M.R(-90), 0, 0), 0.6)
	Q(LS, CF.N(-1.3, 0.4, -0.6) * CF.A(M.R(83.3), M.R(10.9), M.R(39)), 0.6)
	Q(LH, CF.N(-0.5, -2, 0), 0.6)
	Q(RJ, CF.N(0, 0, 0), 0.6)
	Q(NK, CF.N(0, 1.5, -0.1) * CF.A(M.R(-11.7), 0, 0), 0.6)
	Q(RH, CF.N(0.5, -2, 0), 0.6)
	Q(RS, CF.N(1, 0.3, -0.7) * CF.A(M.R(97.4), M.R(20.5), M.R(-55.3)), 0.6)
	wait(0.4)
	Sound(RArm, 326088041, 1, 3, false, true, true)

	delay(2, function()
		De:AddItem(G, 7)
		G.Anchored = true
		G.CanCollide = false
		G.Transparency = 1
		Sound(G, 2011915907, 1, 5, false, true, true)
		local Sequences = {
			ColorSequence.new(C3.N(1, 0, 0)),
			ColorSequence.new(C3.N(1, 1, 0)),
			ColorSequence.new(C3.N(1, 0, 0), C3.N(1, 1, 0)),
			ColorSequence.new(C3.N(1, 0.75, 0)),
		}
		AoE(G.Position, 35, function(c, h)
			if h then Gib(c) end
		end, {G, Char})

		for _ = 1, 5 do
			local Size = M.RNG(32, 37)
			EffectFunc {
				Lifetime = M.RNG(0.6, 0.8),
				CFrame = G.CFrame * CF.N(M.RNG(-3, 3), M.RNG(-3, 3), M.RNG(-3, 3)),
				Transparency = 0,
				Mesh = {Type = Enum.MeshType.Sphere},
				Size = Vector3Sequence.new {
					Vector3SequenceKeypoint.new(0, V3.N(0, 0, 0)),
					Vector3SequenceKeypoint.new(0.5, V3.N(Size, Size, Size)),
					Vector3SequenceKeypoint.new(1, V3.N(Size + 2, Size + 2, Size + 2)),
				},
				Color = Sequences[M.RNG(1, #Sequences, true)],
			}
		end
		for _ = 1, M.RNG(5, 8, true) do
			local debris = ExplosionDeb:Clone()
			debris.CFrame = G.CFrame
			debris.Anchored = false
			debris.Parent = EffectsFolder
			local vel = IN("BodyVelocity")
			vel.P = 9e9
			vel.MaxForce = V3.N(M.H, M.H, M.H)
			vel.Velocity = CFrame.Angles(0, M.RRNG(0, 360), M.RRNG(0, 360)).LookVector * M.RNG(50, 100) + V3.N(0, M.RNG(50, 100), 0)
			vel.Parent = debris
			De:AddItem(vel, 0.1)
			De:AddItem(debris, 10)
		end
	end)

	Q(HW, CF.N(0, -1.1, 0) * CF.A(M.R(-90), 0, 0), 0.7)
	Q(LS, CF.N(-1.6, 0.5, 0.1) * CF.A(M.R(-0.9), M.R(7.1), M.R(-8.2)), 0.7)
	Q(LH, CF.N(-0.5, -2, 0), 0.7)
	Q(RJ, CF.N(0, 0, 0), 0.7)
	Q(NK, CF.N(0, 1.5, 0.1) * CF.A(M.R(1.6), 0, 0), 0.7)
	Q(RH, CF.N(0.5, -2, 0), 0.7)
	Q(RS, CF.N(1.5, 0.9, 0) * CF.A(M.R(-147.6), M.R(-4.7), M.R(-1.8)), 0.7)
	wait(0.6)

	G.Parent = WS
	HW:Destroy()
	G.CanCollide = true
	local vel = IN("BodyVelocity")
	vel.P = 9e9
	vel.MaxForce = V3.N(M.H, M.H, M.H)
	vel.Velocity = CFrame.new(G.CFrame.p, Mouse.Hit.p).LookVector * math.min((G.CFrame.p - Mouse.Hit.p).magnitude * 2, 150)
	vel.Parent = G
	De:AddItem(vel, 0.1)

	local QI = Enum.EasingStyle.Quad
	Animate(LS, CF.N(-1.5, 0.5, 0) * CF.A(M.R(-30.4), M.R(10.2), M.R(-3.7)), 0.1, QI, Enum.EasingDirection.In)
	Animate(LH, CF.N(-0.5, -2, 0), 0.1, QI, Enum.EasingDirection.In)
	Animate(RJ, CF.N(0, 0, 0) * CF.A(0, M.R(40.1), 0), 0.1, QI, Enum.EasingDirection.In)
	Animate(NK, CF.N(0, 1.5, 0.1) * CF.A(M.R(2.1), M.R(-40.1), M.R(1.4)), 0.1, QI, Enum.EasingDirection.In)
	Animate(RH, CF.N(0.5, -2, 0), 0.1, QI, Enum.EasingDirection.In)
	Animate(RS, CF.N(1.5, 0.6, -0.1) * CF.A(M.R(83), M.R(6.5), M.R(27.8)), 0.1, QI, Enum.EasingDirection.In).Completed:Wait()
	wait(0.1)
	reset()
end

local function Stomp()
	local Grabbed = GetClosestChar(Torso.CFrame * CF.N(0, 0, -2).p, 4)
	if not Grabbed then return end
	local GrabbedTors = GetTorso(Grabbed)
	if not GrabbedTors then return end

	Attack = true
	NeutralAnims = false
	Hum.AutoRotate = false
	legAnims = false
	WalkSpeed = 0
	local gRoot = Grabbed:FindFirstChild("HumanoidRootPart") or Grabbed:FindFirstChild("Torso")
	if not gRoot then Hum.AutoRotate = true reset() return end

	gRoot.Anchored = true
	gRoot.CFrame = Root.CFrame * CF.N(-2, -2.4, -1.2) * CF.A(M.R(90), 0, M.R(-90))

	Q(NK, CF.N(0, 1.5, 0), 0.4)
	Q(LS, CF.N(-1.5, 0.54, 0) * CF.A(0, 0, M.R(-8.2)), 0.4)
	Q(LH, CF.N(-0.5, -1.19, -0.63), 0.4)
	Q(RJ, CF.N(0, -0.15, 0.7) * CF.A(M.R(26.1), 0, 0), 0.4)
	Q(RH, CF.N(0.5, -1.86, 0.38) * CF.A(M.R(-26.1), 0, 0), 0.4)
	Q(RS, CF.N(1.5, 0.56, 0) * CF.A(0, 0, M.R(8.4)), 0.4)
	wait(0.4)

	Q(NK, CF.N(0, 1.5, 0), 0.1)
	Q(LS, CF.N(-1.5, 0.54, 0) * CF.A(0, 0, M.R(-8.2)), 0.1)
	Q(LH, CF.N(-0.5, -1.41, -1.14) * CF.A(M.R(19), 0, 0), 0.1)
	Q(RJ, CF.N(0, -0.33, -0.65) * CF.A(M.R(-19), 0, 0), 0.1)
	Q(RH, CF.N(0.5, -1.85, 0.28) * CF.A(M.R(-19.7), 0, 0), 0.1)
	Q(RS, CF.N(1.5, 0.56, 0) * CF.A(0, 0, M.R(8.4)), 0.1)
	wait(0.035)

	gRoot.Anchored = false
	Kill(Grabbed, false)
	local mistAtt = MistAttach:Clone()
	mistAtt.Parent = WS.Terrain
	mistAtt.CFrame = GrabbedTors.CFrame * CF.N(0, GrabbedTors.Size.Y / 2, 0)
	local mist = mistAtt:FindFirstChild("Mist")
	if mist then mist:Emit(15) end
	De:AddItem(mistAtt, 2.5)
	Sound(GrabbedTors, 429400881, 0.75, 2, false, true, true)
	CrushHead(Grabbed)
	wait(0.1)

	Hum.AutoRotate = true
	reset()
end

local function SnapNeck()
	local Grabbed = GetClosestChar(Torso.CFrame * CF.N(0, 0, -2).p, 4)
	if not Grabbed then return end
	local GrabbedTors = GetTorso(Grabbed)
	if not GrabbedTors then return end

	Attack = true
	NeutralAnims = false
	Hum.AutoRotate = false
	legAnims = false
	WalkSpeed = 0
	local gRoot = Grabbed:FindFirstChild("HumanoidRootPart") or Grabbed:FindFirstChild("Torso")
	if not gRoot then Hum.AutoRotate = true reset() return end

	gRoot.Anchored = true
	gRoot.CFrame = Root.CFrame * CF.N(0, 0, -0.95)

	Q(NK, CF.N(0, 1.5, 0), 0.4)
	Q(LS, CF.N(-1.35, 0.98, -0.64) * CF.A(M.R(91.3), M.R(-7.4), M.R(43.1)), 0.4)
	Q(LH, CF.N(-0.5, -1.99, 0.01), 0.4)
	Q(RJ, CF.N(0, 0.01, 0), 0.4)
	Q(RH, CF.N(0.5, -1.99, 0.02), 0.4)
	Q(RS, CF.N(1.29, 1.08, -0.4) * CF.A(M.R(135.4), 0, M.R(-30)), 0.4)
	wait(0.4)

	Q(NK, CF.N(0, 1.5, 0), 0.05)
	Q(LS, CF.N(-1.33, 0.58, 0.09) * CF.A(M.R(113.7), M.R(-1.8), M.R(15)), 0.05)
	Q(LH, CF.N(-0.5, -1.99, 0.01), 0.05)
	Q(RJ, CF.N(0, 0.01, 0), 0.05)
	Q(RH, CF.N(0.5, -1.99, 0.02), 0.05)
	Q(RS, CF.N(1.09, 0.86, -0.01) * CF.A(M.R(116.7), M.R(1.8), M.R(-5.4)), 0.05)
	gRoot.Anchored = false
	Sound(GrabbedTors, 363808674, 1, 2, false, true, true)
	Kill(Grabbed, false)
	wait(0.2)

	Hum.AutoRotate = true
	reset()
end

local function Screech()
	Attack = true
	NeutralAnims = false
	legAnims = false
	WalkSpeed = 0
	local Snd = Sound(Head, 198165368, 0.5, 5, false, false, false)
	Snd:Play()
	while Snd.Playing and Hum.Health > 0 do
		local A = 0.2
		Animate(NK, CF.N(0, 1.5, 0) * CF.A(M.RRNG(-5, 5), M.RRNG(-5, 5), M.RRNG(-5, 5)), A, "Lerp")
		Animate(LS, CF.N(-1.46, 0.61, 0.03) * CF.A(M.R(-70.1), M.R(2.2), M.R(-20)) * CF.A(M.RRNG(-5, 5), M.RRNG(-5, 5), M.RRNG(-5, 5)), A, "Lerp")
		Animate(LH, CF.N(-0.53, -1.92, 0.72) * CF.A(M.R(-40.8), M.R(-3.5), M.R(-2.3)), A, "Lerp")
		Animate(RJ, CF.N(0, -0.04, 0.69) * CF.A(M.R(40.8), M.R(4.1), M.R(-0.5)), A, "Lerp")
		Animate(RH, CF.N(0.46, -1.91, 0.8) * CF.A(M.R(-40.8), M.R(-3.5), M.R(-2.3)), A, "Lerp")
		Animate(RS, CF.N(1.43, 0.46, 0.11) * CF.A(M.R(-70.1), M.R(2.2), M.R(11.3)) * CF.A(M.RRNG(-5, 5), M.RRNG(-5, 5), M.RRNG(-5, 5)), A, "Lerp")
		AoE(Head.Position, 25, function(char, hum)
			if hum.Health > 0 then
				local tors = GetTorso(char)
				Kill(char, false)
				if tors then
					local mistAtt = MistAttach:Clone()
					mistAtt.Parent = WS.Terrain
					mistAtt.CFrame = tors.CFrame * CF.N(0, tors.Size.Y / 2, 0)
					local mist = mistAtt:FindFirstChild("Mist")
					if mist then mist:Emit(30) end
					De:AddItem(mistAtt, 2.5)
					Sound(tors, 429400881, 0.75, 2, false, true, true)
				end
				CrushHead(char)
			end
		end, {Char})
		swait()
	end
	reset()
end

local function Teleport(cfr)
	for _, v in next, Char:GetChildren() do
		if v:IsA("BasePart") and v.Transparency < 1 then
			local mesh = v:FindFirstChildOfClass("SpecialMesh")
			EffectFunc {
				Lifetime = 0.5,
				CFrame = v.CFrame,
				Color = MorphHighlights and MorphHighlights.Color or C3.N(0.5, 0.5, 1),
				Material = Enum.Material.Neon,
				Size = mesh and mesh.Scale or v.Size,
				Mesh = mesh and {MeshType = mesh.MeshType, MeshId = mesh.MeshId, TextureId = mesh.TextureId} or nil,
			}
		end
	end
	Root.CFrame = cfr
end

-- ===== INPUT =====
local conns = {}
table.insert(conns, S.UserInputService.InputBegan:Connect(function(io, gpe)
	if gpe or Attack then return end
	local k = io.KeyCode
	if k == Enum.KeyCode.Z then task.spawn(Grenade)
	elseif k == Enum.KeyCode.X then task.spawn(Stomp)
	elseif k == Enum.KeyCode.C then task.spawn(SnapNeck)
	elseif k == Enum.KeyCode.V then task.spawn(Screech)
	elseif k == Enum.KeyCode.E then Teleport(Mouse.Hit * CF.N(0, 2, 0))
	end
end))

-- random head twitch
coroutine.wrap(function()
	while running do
		if M.RNG(1, 25, true) == 1 then
			NK.C1 = CF.A(M.RRNG(-35, 35), M.RRNG(-35, 35), M.RRNG(-35, 35))
			if MorphHighlights then MorphHighlights.Color = C3.N(1, 0, 0) end
		elseif MorphHighlights then
			MorphHighlights.Color = C3.N(0.5, 0.5, 1)
		end
		swait(3)
	end
end)()

local EffectFolder = IN("Folder")
EffectFolder.Name = "Effects"
EffectFolder.Parent = Char

Hum.Died:Connect(function()
	running = false
	hbConn:Disconnect()
	for _, c in ipairs(conns) do c:Disconnect() end
end)

-- ===== MAIN LOOP =====
while running do
	swait()
	Sine = Sine + Change
	NK.C1 = NK.C1:Lerp(CF.A(M.RRNG(-ShakeFactor, ShakeFactor), M.RRNG(-ShakeFactor, ShakeFactor), M.RRNG(-ShakeFactor, ShakeFactor)), 0.3)

	if not Music or not Music.Parent then
		local tp = Music and Music.TimePosition or 0
		Music = Sound(MusicData.Parent, MusicData.ID, MusicData.Pitch, MusicData.Volume, true, false, true)
		Music.Name = "Music"
		Music.TimePosition = tp
	end
	Music.SoundId = "rbxassetid://" .. MusicData.ID
	Music.Parent = MusicData.Parent
	Music.Pitch = MusicData.Pitch
	Music.Volume = MusicData.Volume

	local Hit = CastRay(Root.Position, Root.Position - V3.N(0, 1, 0), 4)
	local Walking = Hum.MoveDirection.Magnitude > 0
	local State = (not Hit and Root.Velocity.Y < -1 and "Fall")
		or (not Hit and Root.Velocity.Y > 1 and "Jump")
		or (Walking and "Walk")
		or "Idle"

	if not EffectFolder or EffectFolder.Parent ~= Char then
		EffectFolder = IN("Folder")
		EffectFolder.Name = "Effects"
		EffectFolder.Parent = Char
	end

	local FwdDir = (Walking and Hum.MoveDirection * Root.CFrame.LookVector or V3.N())
	local RigDir = (Walking and Hum.MoveDirection * Root.CFrame.RightVector or V3.N())
	local Vec = {X = RigDir.X + RigDir.Z, Z = FwdDir.X + FwdDir.Z}

	Hum.WalkSpeed = WalkSpeed
	if legAnims then
		if State == "Walk" then
			Change = 1
			Animate(LH, CF.N(-0.5 - 0.5 * M.C(Sine / wsVal) * Vec.X, -1.9 + 0.15 * M.S(Sine / wsVal), 0 + 0.65 * M.C(Sine / wsVal) * Vec.Z)
				* CF.A(M.R(-5 - 45 * M.C(Sine / wsVal) + M.S(Sine / wsVal)) * Vec.Z, 0, M.R(0 - 30 * M.C(Sine / wsVal) + -M.S(Sine / wsVal)) * Vec.X), 0.2, "Lerp")
			Animate(RH, CF.N(0.5 + 0.5 * M.C(Sine / wsVal) * Vec.X, -1.9 - 0.15 * M.S(Sine / wsVal), 0 - 0.65 * M.C(Sine / wsVal) * Vec.Z)
				* CF.A(M.R(-5 + 45 * M.C(Sine / wsVal) + M.S(Sine / wsVal)) * Vec.Z, 0, M.R(0 + 30 * M.C(Sine / wsVal) + -M.S(Sine / wsVal)) * Vec.X), 0.2, "Lerp")
		elseif State == "Idle" then
			Change = 1
			if not NeutralAnims then
				Animate(LH, CF.N(-0.5, -2, 0) * CF.A(0, M.R(5.6), 0), 0.2, "Lerp")
				Animate(RH, CF.N(0.5, -2, 0) * CF.A(0, M.R(-5.6), 0), 0.2, "Lerp")
			end
		elseif State == "Jump" or State == "Fall" then
			Animate(LH, LHC0 * CF.A(0, 0, M.R(-5)), 0.1, "Lerp")
			Animate(RH, RHC0 * CF.N(0, 1, -1) * CF.A(M.R(-5), 0, M.R(5)), 0.1, "Lerp")
		end
	end

	if NeutralAnims then
		if State == "Idle" then
			local A = 0.1
			Animate(NK, CF.N(0, 1.5, 0) * CF.A(M.R(0 - 5 * M.S(Sine / 48)), 0, M.R(0 + 7 * M.S(Sine / 48))), A, "Lerp")
			Animate(LS, CF.N(-1.5, 0.5 + 0.2 * M.S(Sine / 24), 0) * CF.A(0, 0, M.R(-5 + 5 * M.C(Sine / 24))), A, "Lerp")
			Animate(LH, CF.N(-0.52, -2 - 0.2 * M.C(Sine / 24), -0.01) * CF.A(0, M.R(9.7), M.R(-5)), A, "Lerp")
			Animate(RJ, CF.N(0, 0 + 0.2 * M.C(Sine / 24), 0), A, "Lerp")
			Animate(RH, CF.N(0.57, -2 - 0.2 * M.C(Sine / 24), 0) * CF.A(0, M.R(-12.7), M.R(4.4)), A, "Lerp")
			Animate(RS, CF.N(1.45, 0.5 + 0.2 * M.S(Sine / 24), 0) * CF.A(M.R(180), 0, M.R(-20 + 2 * M.C(Sine / 24))), A, "Lerp")
		elseif State == "Walk" then
			local A = 0.2
			Animate(RJ, CF.N(0, 0, -0.2) * CF.A(M.R(-10 * Vec.Z), 0, M.R(-10 * Vec.X)) * CF.N(0, -0.1 - 0.15 * M.C(Sine / (wsVal / 2)), 0) * CF.A(0, M.R(0 - 15 * M.S(Sine / wsVal) / 2), 0), A, "Lerp")
			Animate(NK, NKC0, A, "Lerp")
			Animate(RS, RSC0 * CF.A(0, 0, M.R(3)) * CF.N(0, 0, 0 + 0.25 * M.C(Sine / wsVal) * Vec.Z) * CF.A(M.R(0 - 25 * M.C(Sine / wsVal) + -M.S(Sine / wsVal)) * Vec.Z, 0, 0), A, "Lerp")
			Animate(LS, LSC0 * CF.A(0, 0, M.R(-3)) * CF.N(0, 0, 0 - 0.25 * M.C(Sine / wsVal) * Vec.Z) * CF.A(M.R(0 + 25 * M.C(Sine / wsVal) + -M.S(Sine / wsVal)) * Vec.Z, 0, 0), A, "Lerp")
		elseif State == "Jump" then
			local A = 0.3
			Animate(LS, LSC0 * CF.A(M.R(-5), 0, M.R(-90)), A, "Lerp")
			Animate(RS, RSC0 * CF.A(M.R(-5), 0, M.R(90)), A, "Lerp")
			Animate(RJ, RJC0 * CF.A(math.min(math.max(Root.Velocity.Y / 100, -M.R(45)), M.R(45)), 0, 0), A, "Lerp")
			Animate(NK, NKC0 * CF.A(math.min(math.max(Root.Velocity.Y / 100, -M.R(45)), M.R(45)), 0, 0), A, "Lerp")
		elseif State == "Fall" then
			local A = 0.3
			local idk = math.min(math.max(Root.Velocity.Y / 50, -M.R(90)), M.R(90))
			Animate(LS, LSC0 * CF.A(M.R(-5), 0, M.R(-90) + idk), A, "Lerp")
			Animate(RS, RSC0 * CF.A(M.R(-5), 0, M.R(90) - idk), A, "Lerp")
			Animate(RJ, RJC0 * CF.A(math.min(math.max(Root.Velocity.Y / 100, -M.R(45)), M.R(45)), 0, 0), A, "Lerp")
			Animate(NK, NKC0 * CF.A(math.min(math.max(Root.Velocity.Y / 100, -M.R(45)), M.R(45)), 0, 0), A, "Lerp")
		end
	end

	if Hum.Health <= 0 then break end
end
