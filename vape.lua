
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

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local Debris            = game:GetService("Debris")

local env = (getgenv and getgenv()) or _G
if env.VapeFE_Stop then pcall(env.VapeFE_Stop) end

local Player = Players.LocalPlayer
local Mouse  = Player:GetMouse()

--=====================================================================
-- Wait for a usable R6 character (real games load slower than a baseplate)
--=====================================================================
if not Player.Character then Player.CharacterAdded:Wait() end
local Character = Player.Character
local Humanoid  = Character:WaitForChild("Humanoid", 10)
local Torso     = Character:WaitForChild("Torso", 5)
if not (Humanoid and Torso) then
	warn("[Vape] R6 avatar required. This game is using R15 (or another rig), so the script can't run here.")
	return
end
local Head      = Character:WaitForChild("Head", 5)
local Right_Arm = Character:WaitForChild("Right Arm", 5)
local Left_Arm  = Character:WaitForChild("Left Arm", 5)
local Right_Leg = Character:WaitForChild("Right Leg", 5)
local Left_Leg  = Character:WaitForChild("Left Leg", 5)
local rootPart  = Character:WaitForChild("HumanoidRootPart", 5)

if not (Head and Right_Arm and Left_Arm and Right_Leg and Left_Leg and rootPart) then
	warn("[Vape] Rig parts missing, aborting.")
	return
end

local Face        = Head:FindFirstChild("face")
local currentFace = Face and Face.Texture or ""

pcall(function() Humanoid.UseJumpPower = true end)

-- stop the default animation system from fighting our C0 animation
pcall(function() Humanoid:ClearAllChildren() end)
local animateScript = Character:FindFirstChild("Animate")
if animateScript then pcall(function() animateScript:Destroy() end) end

--=====================================================================
-- Joints (the rig's own Motor6Ds, set to the rest pose)
--=====================================================================
local RA_Weld    = Torso:WaitForChild("Right Shoulder", 5)
local LA_Weld    = Torso:WaitForChild("Left Shoulder", 5)
local RL_Weld    = Torso:WaitForChild("Right Hip", 5)
local LL_Weld    = Torso:WaitForChild("Left Hip", 5)
local Head_Weld  = Torso:WaitForChild("Neck", 5)
local Torso_Weld = rootPart:WaitForChild("RootJoint", 5)

if not (RA_Weld and LA_Weld and RL_Weld and LL_Weld and Head_Weld and Torso_Weld) then
	warn("[Vape] Missing R6 joints, aborting.")
	return
end

local c_new    = CFrame.new
local c_angles = CFrame.Angles
local i_new    = Instance.new

RA_Weld.C0    = c_new(1.5, 0.5, 0);   RA_Weld.C1    = c_new(0, 0.5, 0)
LA_Weld.C0    = c_new(-1.5, 0.5, 0);  LA_Weld.C1    = c_new(0, 0.5, 0)
RL_Weld.C0    = c_new(0.5, -1, 0);    RL_Weld.C1    = c_new(0, 1, 0)
LL_Weld.C0    = c_new(-0.5, -1, 0);   LL_Weld.C1    = c_new(0, 1, 0)
Torso_Weld.C0 = c_new(0, -1, 0);      Torso_Weld.C1 = c_new(0, -1, 0)
Head_Weld.C0  = c_new(0, 1.5, 0);     Head_Weld.C1  = c_new()

--=====================================================================
-- State
--=====================================================================
local Animations     = false
local followMouse    = false
local isSprinting    = false
local Angle          = 0
local angleSpeed     = 1
local currentAnim    = "Idling"
local Vaping         = false
local vapePower      = 2.5
local Release        = false
local movementLocked = false
local charging       = false
local gyro           = nil
local alive          = true
local conns          = {}

local function on(signal, fn)
	local c = signal:Connect(fn)
	conns[#conns + 1] = c
	return c
end

local function math_pos(f) if f < 0 then return 0 end return f end
local function math_neg(f) if f > 0 then return 0 end return f end

--=====================================================================
-- Quaternion / CFrame interpolation
--=====================================================================
local function QuaternionFromCFrame(cf)
	local mx, my, mz, m00, m01, m02, m10, m11, m12, m20, m21, m22 = cf:components()
	local trace = m00 + m11 + m22
	if trace > 0 then
		local s = math.sqrt(1 + trace)
		local recip = 0.5 / s
		return (m21 - m12) * recip, (m02 - m20) * recip, (m10 - m01) * recip, s * 0.5
	else
		local i = 0
		if m11 > m00 then i = 1 end
		if m22 > (i == 0 and m00 or m11) then i = 2 end
		if i == 0 then
			local s = math.sqrt(m00 - m11 - m22 + 1)
			local recip = 0.5 / s
			return 0.5 * s, (m10 + m01) * recip, (m20 + m02) * recip, (m21 - m12) * recip
		elseif i == 1 then
			local s = math.sqrt(m11 - m22 - m00 + 1)
			local recip = 0.5 / s
			return (m01 + m10) * recip, 0.5 * s, (m21 + m12) * recip, (m02 - m20) * recip
		else
			local s = math.sqrt(m22 - m00 - m11 + 1)
			local recip = 0.5 / s
			return (m02 + m20) * recip, (m12 + m21) * recip, 0.5 * s, (m10 - m01) * recip
		end
	end
end

local function QuaternionToCFrame(px, py, pz, x, y, z, w)
	local xs, ys, zs = x + x, y + y, z + z
	local wx, wy, wz = w * xs, w * ys, w * zs
	local xx, xy, xz = x * xs, x * ys, x * zs
	local yy, yz, zz = y * ys, y * zs, z * zs
	return CFrame.new(px, py, pz,
		1 - (yy + zz), xy - wz, xz + wy,
		xy + wz, 1 - (xx + zz), yz - wx,
		xz - wy, yz + wx, 1 - (xx + yy))
end

local function QuaternionSlerp(a, b, t)
	local cosTheta = a[1]*b[1] + a[2]*b[2] + a[3]*b[3] + a[4]*b[4]
	local startInterp, finishInterp
	if cosTheta >= 0.0001 then
		if (1 - cosTheta) > 0.0001 then
			local theta = math.acos(cosTheta)
			local invSinTheta = 1 / math.sin(theta)
			startInterp  = math.sin((1 - t) * theta) * invSinTheta
			finishInterp = math.sin(t * theta) * invSinTheta
		else
			startInterp, finishInterp = 1 - t, t
		end
	else
		if (1 + cosTheta) > 0.0001 then
			local theta = math.acos(-cosTheta)
			local invSinTheta = 1 / math.sin(theta)
			startInterp  = math.sin((t - 1) * theta) * invSinTheta
			finishInterp = math.sin(t * theta) * invSinTheta
		else
			startInterp, finishInterp = t - 1, t
		end
	end
	return a[1]*startInterp + b[1]*finishInterp,
	       a[2]*startInterp + b[2]*finishInterp,
	       a[3]*startInterp + b[3]*finishInterp,
	       a[4]*startInterp + b[4]*finishInterp
end

local function clerp(a, b, t)
	local qa = {QuaternionFromCFrame(a)}
	local qb = {QuaternionFromCFrame(b)}
	local ax, ay, az = a.X, a.Y, a.Z
	local bx, by, bz = b.X, b.Y, b.Z
	local _t = 1 - t
	return QuaternionToCFrame(_t*ax + t*bx, _t*ay + t*by, _t*az + t*bz,
		QuaternionSlerp(qa, qb, t))
end

--=====================================================================
-- Speed handling
--=====================================================================
local BASE_SPEED   = 16
local SPRINT_SPEED = 24

local function updateSpeed()
	if movementLocked then
		Humanoid.WalkSpeed = 0
		Humanoid.JumpPower = 0
	elseif isSprinting then
		Humanoid.WalkSpeed = SPRINT_SPEED
		Humanoid.JumpPower = 50
	else
		Humanoid.WalkSpeed = BASE_SPEED
		Humanoid.JumpPower = 50
	end
end

--=====================================================================
-- Vape
--=====================================================================
local function Vape()
	if vapePower <= 5 then
		Animations     = false
		Vaping         = false
		vapePower      = 2.5
		movementLocked = false
		updateSpeed()
		return
	end

	Vaping         = true
	movementLocked = true
	updateSpeed()

	local smoke = i_new("ParticleEmitter")
	smoke.Color = ColorSequence.new(Color3.new(1, 1, 1))
	smoke.Texture = "rbxassetid://382199579"
	smoke.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0, 0),
		NumberSequenceKeypoint.new(0.161235, 0.25, 0),
		NumberSequenceKeypoint.new(0.197256, 1.25, 0),
		NumberSequenceKeypoint.new(0.221269, 1.5, 0),
		NumberSequenceKeypoint.new(0.25729, 1.5, 0),
		NumberSequenceKeypoint.new(0.284734, 2, 0),
		NumberSequenceKeypoint.new(0.512865, 2.5, 0),
		NumberSequenceKeypoint.new(0.548885, 3.5, 0),
		NumberSequenceKeypoint.new(0.595197, 4.5, 0),
		NumberSequenceKeypoint.new(0.632933, 6.5, 0),
		NumberSequenceKeypoint.new(0.6741, 9, 0),
		NumberSequenceKeypoint.new(1, 10, 0),
	})
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1, 0),
		NumberSequenceKeypoint.new(0.0001, 0.999, 0),
		NumberSequenceKeypoint.new(0.154374, 0.89, 0),
		NumberSequenceKeypoint.new(0.310463, 0.79, 0),
		NumberSequenceKeypoint.new(0.504288, 0.69, 0),
		NumberSequenceKeypoint.new(0.638079, 0.79, 0),
		NumberSequenceKeypoint.new(0.765009, 0.999, 0),
		NumberSequenceKeypoint.new(1, 1, 0),
	})
	smoke.Speed             = NumberRange.new(1.5)
	smoke.EmissionDirection = Enum.NormalId.Front
	smoke.Acceleration      = Vector3.new(0, 0.075, 0)
	smoke.Lifetime          = NumberRange.new(vapePower / 0.5)
	smoke.Rate              = 15
	smoke.ZOffset           = 3
	smoke.RotSpeed          = NumberRange.new(100)
	smoke.Rotation          = NumberRange.new(100)
	smoke.Parent            = Head

	Animations = true
	for _ = 0, 3, 0.01 do
		if not alive then break end
		RA_Weld.C0    = clerp(RA_Weld.C0, c_new(1.5, 0.5, 0.1) * c_angles(math.rad(20), 0, math.rad(20)), 0.01)
		LA_Weld.C0    = clerp(LA_Weld.C0, c_new(-1.5, 0.5, 0.1) * c_angles(math.rad(20), 0, math.rad(-20)), 0.01)
		LL_Weld.C0    = clerp(LL_Weld.C0, c_new(-0.5, -1, 0) * c_angles(0, 0, math.rad(-5.5)), 0.005)
		RL_Weld.C0    = clerp(RL_Weld.C0, c_new(0.5, -1, 0) * c_angles(0, 0, math.rad(5.5)), 0.005)
		Torso_Weld.C0 = clerp(Torso_Weld.C0, c_new(0, -1, 0) * c_angles(0, 0, 0), 0.01)
		Head_Weld.C0  = clerp(Head_Weld.C0, c_new(0, 1.5, 0) * c_angles(math.rad(-5), 0, 0), 0.005)
		if Face then Face.Texture = "rbxassetid://7317691" end
		task.wait()
	end

	task.wait(7.5)

	if Face then Face.Texture = currentFace end
	smoke.Enabled = false
	Debris:AddItem(smoke, 2)

	Animations     = false
	movementLocked = false
	updateSpeed()
	task.wait(1)
	Vaping    = false
	vapePower = 2.5
end

--=====================================================================
-- Input
--=====================================================================
on(Mouse.Button1Down, function()
	if charging or Vaping then return end

	charging       = true
	Vaping         = true
	Release        = false
	Animations     = true
	movementLocked = true
	vapePower      = 2.5
	updateSpeed()

	while not Release and alive do
		vapePower = math.min(vapePower + 0.1, 10)

		RA_Weld.C0 = clerp(RA_Weld.C0,
			c_new(1.8, 1.4, -1) * c_angles(math.rad(60), math.rad(-25), math.rad(-80)) * c_angles(0, math.rad(150), 0), 0.1)
		LA_Weld.C0 = clerp(LA_Weld.C0,
			c_new(-1.5, 0.5, 0.1) * c_angles(math.rad(-12.5), math.rad(10), math.rad(-25)), 0.1)
		LL_Weld.C0 = clerp(LL_Weld.C0,
			c_new(-0.5, -1, 0) * c_angles(math.rad(-15), 0, math.rad(-5)), 0.01)
		RL_Weld.C0 = clerp(RL_Weld.C0,
			c_new(0.5, -1, 0) * c_angles(math.rad(-15), 0, math.rad(5)), 0.01)
		Head_Weld.C0 = clerp(Head_Weld.C0,
			c_new(0, 1.5, -0.05) * c_angles(math.rad(11.5), 0, 0), 0.05)
		Torso_Weld.C0 = clerp(Torso_Weld.C0,
			c_new(0, -1, 0) * c_angles(math.rad(15), 0, 0), 0.01)

		if Face and vapePower > 5 then
			Face.Texture = "rbxassetid://7317691"
		end
		task.wait()
	end

	charging   = false
	Animations = false
	if alive then Vape() end
end)

on(Mouse.Button1Up, function()
	if charging then Release = true end
end)

on(UserInputService.InputBegan, function(input, gameProcessed)
	if gameProcessed then return end

	if input.KeyCode == Enum.KeyCode.Z then
		followMouse = not followMouse
		if followMouse then
			gyro = i_new("BodyGyro")
			gyro.P         = 1e7
			gyro.D         = 1e3
			gyro.MaxTorque = Vector3.new(0, 1e7, 0)
			gyro.Parent    = rootPart
		elseif gyro then
			gyro:Destroy()
			gyro = nil
		end
	elseif input.KeyCode == Enum.KeyCode.LeftShift then
		isSprinting = true
		if not movementLocked then updateSpeed() end
	end
end)

on(UserInputService.InputEnded, function(input)
	if input.KeyCode == Enum.KeyCode.LeftShift then
		isSprinting = false
		if not movementLocked then updateSpeed() end
	end
end)

task.spawn(function()
	while alive do
		if followMouse and gyro and gyro.Parent then
			local dir = Mouse.Hit.Position - rootPart.Position
			if dir.Magnitude > 0.001 then
				gyro.CFrame = CFrame.lookAt(Vector3.zero, dir)
			end
		end
		task.wait()
	end
end)

--=====================================================================
-- Vepr model (geometry unchanged, built from a compact table)
--=====================================================================
local Vepr = i_new("Model")
Vepr.Name   = "Vepr"
Vepr.Parent = Character

local function CFR(x, y, z, r) return CFrame.new(x, y, z, table.unpack(r)) end

local R0  = {1, -9.83454888e-015, 8.94069672e-008, -7.10542736e-015, 1, 7.10542736e-015, 8.94069672e-008, 1.02581704e-014, 1}
local R1  = {1, -9.83454888e-015, 8.94069672e-008, -8.94069672e-008, -5.96041154e-008, -1, -1.24344979e-014, 1, -5.96040941e-008}
local RA  = {-0.707106829, 5.7016841e-008, 0.70710665, 8.64581722e-008, 1, 5.82424065e-009, -0.707106769, 6.52535093e-008, -0.707106948}
local RB  = {0.707106769, 2.99547696e-016, 0.707106948, -7.10542736e-015, 1, 7.10542736e-015, -0.707106829, 1.42076978e-014, 0.70710665}
local RC  = {8.94069672e-008, 5.70167558e-008, 1, 6.52536016e-008, 1, -5.70167309e-008, -1, 6.52536229e-008, -8.94069672e-008}
local RS  = {1, -9.83454888e-015, 8.94069672e-008, 8.94069672e-008, 1.02581704e-014, 1, 7.10542736e-015, -1, -7.10542736e-015}
local R30 = {0.86602515, -1.36460565e-014, -0.500000298, -7.10542736e-015, 1, 7.10542736e-015, 0.500000477, 3.96655577e-015, 0.866025209}
local R31 = {-0.500000477, -3.96655577e-015, -0.866025209, -7.10542736e-015, 1, 7.10542736e-015, 0.86602515, -1.36460565e-014, -0.500000298}
local R32 = {0.499999642, -1.38011093e-014, -0.866025567, -7.10542736e-015, 1, 7.10542736e-015, 0.866025627, -3.38788869e-015, 0.499999791}
local R33 = {-0.866025627, 3.38788869e-015, -0.499999791, -7.10542736e-015, 1, 7.10542736e-015, 0.499999642, -1.38011093e-014, -0.866025567}
local R35 = {-2.68220901e-007, -1.02581687e-014, -1, -7.10542736e-015, 1, 7.10542736e-015, 1, -9.83455057e-015, -8.94069672e-008}

local function newPart(name, mat, refl, transp, color, size)
	local fp = i_new("Part")
	fp.Parent        = Vepr
	fp.Reflectance   = refl
	fp.Transparency  = transp
	fp.CanCollide    = false
	fp.Locked        = true
	fp.Massless      = true
	fp.BrickColor    = BrickColor.new(color)
	fp.Name          = name
	fp.Size          = size
	fp.Material      = mat
	fp.Position      = Torso.Position
	fp.TopSurface    = Enum.SurfaceType.SmoothNoOutlines
	fp.BottomSurface = Enum.SurfaceType.SmoothNoOutlines
	fp.LeftSurface   = Enum.SurfaceType.SmoothNoOutlines
	fp.RightSurface  = Enum.SurfaceType.SmoothNoOutlines
	fp.FrontSurface  = Enum.SurfaceType.SmoothNoOutlines
	fp.BackSurface   = Enum.SurfaceType.SmoothNoOutlines
	return fp
end

local function addMesh(parent, kind, scale)
	local m
	if kind == "Sphere" then
		m = i_new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
	else
		m = i_new("CylinderMesh")
	end
	m.Scale = scale
	m.Parent = parent
end

local function weldTo(part0, part1, c0, c1)
	local w = i_new("Weld")
	w.Part0, w.Part1, w.C0, w.C1 = part0, part1, c0, c1
	w.Parent = Vepr
	return w
end

local Metal, Plastic = Enum.Material.Metal, Enum.Material.SmoothPlastic
local V = Vector3.new
local S4 = V(0.4, 0.2, 0.2)

local VeprHandle = newPart("Handle", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2))
local HANDLE_C1 = CFrame.new(0.677656174, -0.199986219, -0.745416641, 0.721854568, 0.692044795, -4.12490877e-008, 0, 5.96046377e-008, 1, 0.692044854, -0.721854508, 4.30258851e-008)
weldTo(Right_Arm, VeprHandle, CFrame.new(), HANDLE_C1)
addMesh(VeprHandle, "Cyl", V(0.85, 1, 0.85))

-- {name, material, reflectance, transparency, color, size, C1, meshKind, meshScale}
local parts = {
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-0.0770874023, 0.530002356, -0.00293064117, RA), "Cyl", V(0.1, 1.5, 0.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 0.530002356, 0.00412368774, R0), "Cyl", V(0.65, 1.5, 0.65)},
	{"ColoredPart", Metal, 1, 0, "Dark stone grey", S4, CFR(0.0150222778, 0.0528726578, 0.580010891, R1), "Cyl", V(0.075, 0.15, 0.075)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 1.12999749, 0.00412368774, R0), "Cyl", V(0.35, 0.5, 0.35)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, -0.299999952, 0.00412368774, R0), "Cyl", V(1.1, 0.25, 1.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-0.0799965858, 0.530002356, 0.00411891937, R0), "Cyl", V(0.1, 1.5, 0.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, -0.350000143, 0.00412368774, R0), "Cyl", V(1, 0.5, 1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 0.39999938, 0.00412368774, R0), "Cyl", V(1.1, 0.25, 1.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 1.20999694, 0.00412368774, R0), "Cyl", V(0.25, 0.5, 0.25)},
	{"ColoredPart", Plastic, 0, 0, "Really black", S4, CFR(1.06904175e-005, 1.26000762, 0.00412273407, R0), "Cyl", V(0.3, 0.1, 0.3)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.2, 0.2), CFR(-4.29153442e-006, 0.00412368774, 0.39999938, RS), "Sphere", V(1, 1, 1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 0.440000296, 0.00412368774, R0), "Cyl", V(1, 0.5, 1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 1.25999618, 0.00412368774, R0), "Cyl", V(0.35, 0.1, 0.35)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 1.06999803, 0.00412368774, R0), "Cyl", V(0.65, 0.5, 0.65)},
	{"ColoredPart", Metal, 1, 0, "Dark stone grey", S4, CFR(1.23977661e-005, 0.0528755188, 0.595012188, R1), "Cyl", V(0.075, 0.15, 0.075)},
	{"ColoredPart", Metal, 1, 0, "Dark stone grey", S4, CFR(-0.0149841309, 0.0528774261, 0.580010891, R1), "Cyl", V(0.075, 0.15, 0.075)},
	{"ColoredPart", Metal, 1, 0, "Dark stone grey", S4, CFR(1.23977661e-005, 0.0528755188, 0.565011501, R1), "Cyl", V(0.075, 0.15, 0.075)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(0.0829200745, 0.530002356, 0.00291061401, RB), "Cyl", V(0.1, 1.5, 0.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(0.0800065994, 0.530002356, 0.00412559509, R0), "Cyl", V(0.1, 1.5, 0.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(0.0841331482, 0.530002356, -1.09672546e-005, RC), "Cyl", V(0.1, 1.5, 0.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 0.759999275, 0.00412368774, R0), "Cyl", V(0.65, 1, 0.65)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(1.66893005e-005, 0.0508747101, 0.580010891, R1), "Cyl", V(0.3, 0.15, 0.3)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(0.082918644, 0.530002356, -0.00291919708, RA), "Cyl", V(0.1, 1.5, 0.1)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-0.0770807266, 0.530002356, 0.0029168129, RB), "Cyl", V(0.1, 1.5, 0.1)},
	{"TransparentPart", Plastic, 0, 0.25, "Teal", S4, CFR(-4.29153442e-006, 0.93999958, 0.00412368774, R0), "Cyl", V(0.4, 0.8, 0.4)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(-4.29153442e-006, 0.710000038, 0.00412368774, R0), "Cyl", V(1, 0.5, 1)},
	{"TransparentPart", Plastic, 0, 0.5, "Really black", S4, CFR(-4.29153442e-006, 0.93999958, 0.00412368774, R0), "Cyl", V(0.55, 0.8, 0.55)},
	{"Part", Metal, 1, 0, "Really black", S4, CFR(7.62939453e-006, 0.0458641052, 0.580001354, R1), "Cyl", V(0.35, 0.15, 0.35)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00204133987, 0, 0.0835571289, R30), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00356006622, 0, 0.0779504776, R31), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00355911255, 0, 0.0820550919, R32), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00206279755, 0, -0.0835399628, R33), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00206565857, 0, 0.0764513016, R33), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00410270691, 0, -0.0799913406, R35), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00410270691, 0, 0.0800023079, R35), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(4.76837158e-006, 0, -0.0758914948, R0), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.0020403862, 0, -0.0764379501, R30), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.00355911255, 0, -0.0820565224, R31), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(9.05990601e-006, 0, 0.0841112137, R0), "Cyl", V(0.15, 1, 0.15)},
	{"Part", Metal, 1, 0, "Really black", V(0.2, 0.8, 0.2), CFR(-0.0035533905, 0, -0.0779447556, R32), "Cyl", V(0.15, 1, 0.15)},
}

for _, d in ipairs(parts) do
	local p = newPart(d[1], d[2], d[3], d[4], d[5], d[6])
	weldTo(VeprHandle, p, CFrame.new(), d[7])
	addMesh(p, d[8], d[9])
end

-- optional: one of your hats stands in as the vape so everyone sees it
local hatName = env.VapeHat
if hatName then
	local acc = Character:FindFirstChild(hatName)
	local h = acc and acc:FindFirstChild("Handle")
	if h then
		local aw = h:FindFirstChild("AccessoryWeld")
		if aw then aw:Destroy() end
		local w = i_new("Weld")
		w.Part0, w.Part1 = Right_Arm, h
		w.C0 = CFrame.new()
		w.C1 = HANDLE_C1 * (env.VapeHatOffset or CFrame.new(0, 0.5, 0))
		w.Parent = h
	else
		warn("[Vape] VapeHat '" .. tostring(hatName) .. "' not found on your character.")
	end
end

--=====================================================================
-- Main animation loop
--=====================================================================
on(RunService.Stepped, function()
	if not alive or not Character.Parent then return end

	Angle = (Angle % 100) + angleSpeed / 10

	local walkingMagnitude = Vector3.new(rootPart.Velocity.X, 0, rootPart.Velocity.Z).Magnitude
	local jumpVel          = Torso.Velocity.Y
	local freeFalling      = Humanoid:GetState() == Enum.HumanoidStateType.Freefall

	if Humanoid.Jump and jumpVel > 1 then
		currentAnim = "Jumping"
	elseif freeFalling then
		currentAnim = "Falling"
	elseif walkingMagnitude < 2 then
		currentAnim = "Idling"
	elseif isSprinting then
		currentAnim = "Sprinting"
	else
		currentAnim = "Walking"
	end

	if Animations then return end

	if currentAnim == "Jumping" then
		angleSpeed = 1
		RA_Weld.C0    = clerp(RA_Weld.C0, c_new(1.5, 0.5, -0.1) * c_angles(math.rad(-10), 0, math.rad(10)), 0.15)
		LA_Weld.C0    = clerp(LA_Weld.C0, c_new(-1.5, 0.5, -0.1) * c_angles(math.rad(-10), 0, math.rad(-10)), 0.15)
		LL_Weld.C0    = clerp(LL_Weld.C0, c_new(-0.5, -1, 0) * c_angles(math.rad(-10), 0, math.rad(-10)), 0.15)
		RL_Weld.C0    = clerp(RL_Weld.C0, c_new(0.5, -1, 0) * c_angles(math.rad(-10), 0, math.rad(10)), 0.15)
		Torso_Weld.C0 = clerp(Torso_Weld.C0, c_new(0, -1, 0) * c_angles(0, 0, rootPart.RotVelocity.Y / 55), 0.4)
		Head_Weld.C0  = clerp(Head_Weld.C0, c_new(0, 1.5, 0) * c_angles(math.rad(15), 0, 0), 0.15)

	elseif currentAnim == "Falling" then
		angleSpeed = 1
		RA_Weld.C0    = clerp(RA_Weld.C0, c_new(1.5, 0.5, -0.1) * c_angles(0, 0, math.rad(65)), 0.125)
		LA_Weld.C0    = clerp(LA_Weld.C0, c_new(-1.5, 0.5, -0.1) * c_angles(0, 0, math.rad(-65)), 0.125)
		LL_Weld.C0    = clerp(LL_Weld.C0, c_new(-0.5, -0.4, -0.4) * c_angles(math.rad(-5), 0, math.rad(-2.5)), 0.125)
		RL_Weld.C0    = clerp(RL_Weld.C0, c_new(0.5, -0.4, -0.4) * c_angles(math.rad(-5), 0, math.rad(2.5)), 0.125)
		Torso_Weld.C0 = clerp(Torso_Weld.C0, c_new(0, -1, 0) * c_angles(math.rad(-20), 0, 0), 0.05)
		Head_Weld.C0  = clerp(Head_Weld.C0, c_new(0, 1.5, 0) * c_angles(math.rad(-17.5), 0, 0), 0.125)

	elseif currentAnim == "Idling" then
		angleSpeed = 0.25
		RA_Weld.C0    = clerp(RA_Weld.C0, c_new(1.5, 0.5 + math.sin(Angle) * 0.075, 0.1) * c_angles(math.rad(15) + math.sin(Angle) * 0.075, 0, math.rad(10) + math.sin(Angle) * 0.075), 0.125)
		LA_Weld.C0    = clerp(LA_Weld.C0, c_new(-1.5, 0.5 + math.sin(Angle) * 0.075, 0.1) * c_angles(math.rad(-10) + math.sin(Angle) * 0.075, 0, math.rad(-10) - math.sin(Angle) * 0.075), 0.125)
		LL_Weld.C0    = clerp(LL_Weld.C0, c_new(-0.5, -1.1 - math.sin(Angle) * 0.075, -0.25) * c_angles(math.rad(15), 0, math.rad(-7.5)), 0.125)
		RL_Weld.C0    = clerp(RL_Weld.C0, c_new(0.5, -1.1 - math.sin(Angle) * 0.075, -0.25) * c_angles(math.rad(-15), 0, math.rad(7.5)), 0.125)
		Torso_Weld.C0 = clerp(Torso_Weld.C0, c_new(0, -1 + math.sin(Angle) * 0.075, 0) * c_angles(math.rad(-5), 0, 0), 0.3)
		Head_Weld.C0  = clerp(Head_Weld.C0, c_new(0, 1.5, -0.05) * c_angles(math.rad(-5) + math.sin(Angle) * 0.05, 0, 0), 0.125)

	elseif currentAnim == "Sprinting" then
		angleSpeed = 2
		RA_Weld.C0    = clerp(RA_Weld.C0, c_new(1.5, 0.5, 0) * c_angles(-math.sin(Angle) * 2, math.rad(5) + math.sin(Angle) * 0.1, math.rad(5) + rootPart.RotVelocity.Y / 35), 0.15)
		LA_Weld.C0    = clerp(LA_Weld.C0, c_new(-1.5, 0.5, 0) * c_angles(math.sin(Angle) * 2, math.rad(-5) + math.sin(Angle) * 0.1, math.rad(-5) + rootPart.RotVelocity.Y / 35), 0.15)
		LL_Weld.C0    = clerp(LL_Weld.C0, c_new(-0.5, -1.15 + math_pos(-math.cos(Angle - 0.25) * 0.65), math_neg(math.asin(math.sin(Angle)) * 0.65)) * c_angles(-0.025 - math.asin(math.sin(Angle)), 0, -0.025 - math.asin(math.sin(Angle)) * 0.025 + rootPart.RotVelocity.Y / 25), 0.15)
		RL_Weld.C0    = clerp(RL_Weld.C0, c_new(0.5, -1.15 + math_pos(math.cos(Angle - 0.25) * 0.65), math_neg(-math.asin(math.sin(Angle)) * 0.65)) * c_angles(-0.025 + math.asin(math.sin(Angle)), 0, 0.025 - math.asin(math.sin(Angle)) * 0.025 + rootPart.RotVelocity.Y / 25), 0.15)
		Torso_Weld.C0 = clerp(Torso_Weld.C0, c_new(0, -1 + math.abs(math.sin(Angle) * 0.25), 0) * c_angles(math.rad(-20) + math.abs(math.sin(Angle) * 0.05) + rootPart.RotVelocity.Y / 35, math.sin(Angle) * 0.015, rootPart.RotVelocity.Y / 55), 0.15)
		Head_Weld.C0  = clerp(Head_Weld.C0, c_new(0, 1.5, 0) * c_angles(math.abs(math.sin(Angle / 2) * 0.5 * 0.05), math.sin(Angle) * -0.05 + rootPart.RotVelocity.Y / 15, 0), 0.15)

	elseif currentAnim == "Walking" then
		angleSpeed = 1
		RA_Weld.C0    = clerp(RA_Weld.C0, c_new(1.5, 0.5, 0) * c_angles(-math.sin(Angle) * 0.6, math.rad(5) + math.sin(Angle) * 0.05, math.rad(5)), 0.15)
		LA_Weld.C0    = clerp(LA_Weld.C0, c_new(-1.5, 0.5, 0) * c_angles(math.sin(Angle) * 0.6, math.rad(-5) + math.sin(Angle) * 0.05, math.rad(-5)), 0.15)
		LL_Weld.C0    = clerp(LL_Weld.C0, c_new(-0.5, -1.05 + math_pos(-math.cos(Angle - 0.25) * 0.35), math_neg(math.asin(math.sin(Angle)) * 0.35)) * c_angles(-0.025 - math.asin(math.sin(Angle)) * 0.4, 0, -0.025 - math.asin(math.sin(Angle)) * 0.025 - rootPart.RotVelocity.Y / 65), 0.15)
		RL_Weld.C0    = clerp(RL_Weld.C0, c_new(0.5, -1.05 + math_pos(math.cos(Angle - 0.25) * 0.35), math_neg(-math.asin(math.sin(Angle)) * 0.35)) * c_angles(-0.025 + math.asin(math.sin(Angle)) * 0.4, 0, 0.025 - math.asin(math.sin(Angle)) * 0.025 - rootPart.RotVelocity.Y / 65), 0.15)
		Torso_Weld.C0 = clerp(Torso_Weld.C0, c_new(0, -1 + math.abs(math.sin(Angle) * 0.05), 0) * c_angles(math.rad(-12.5) + math.abs(math.sin(Angle) * 0.05), math.sin(Angle) * 0.015, rootPart.RotVelocity.Y / 55), 0.15)
		Head_Weld.C0  = clerp(Head_Weld.C0, c_new(0, 1.5, 0) * c_angles(math.abs(math.sin(Angle / 2) * 0.5 * 0.05), math.sin(Angle) * -0.05 + rootPart.RotVelocity.Y / 45, 0), 0.15)
	end
end)

local function Stop()
	if not alive then return end
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	if gyro then pcall(function() gyro:Destroy() end) end
	pcall(function() Vepr:Destroy() end)
	if env.VapeFE_Stop == Stop then env.VapeFE_Stop = nil end
end
env.VapeFE_Stop = Stop
on(Humanoid.Died, Stop)

updateSpeed()
