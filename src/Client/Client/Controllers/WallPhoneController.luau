--!strict
-- What this player sees and hears of the old telephone on floor 13 and the gate
-- beside it: the receiver swinging on its cord, the crackle of the line, her
-- humming somewhere beyond the gate, and the gate folding back.
-- WallPhoneService decides when. Settings are under WallPhone in ScareConfig.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ScareConfig = require(Shared:WaitForChild("ScareConfig"))
local Config = ScareConfig.WallPhone
local FoldingGate = require(Shared:WaitForChild("FoldingGate"))
local HotelController = require(script.Parent:WaitForChild("HotelController"))

local WallPhoneController = {}

-- Seen from the middle of the telephone: the receiver on its hooks, the
-- receiver at the end of its cord, and where the cord goes in.
local ON_HOOKS = CFrame.new(0, 0.99, -0.5)
local HANGING = CFrame.new(-0.72, -2.5, -0.28) * CFrame.Angles(0, 0, math.rad(-90))
local HINGE = CFrame.new(-0.45, -0.55, -0.34)
local OFF_HOOK = { Talking = true, Humming = true, Listening = true, Dead = true }
local LINE_ON = { Talking = true, Humming = true, Listening = true }
-- It sticks once on the way.
local STICKS_AT, STICKS_FOR = 0.42, 0.16

local swingCount = 0
local gateCount = 0

local function makeSound(name: string, id: number, isLooped: boolean): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = `rbxassetid://{id}`
	sound.Looped = isLooped
	sound.Volume = 0
	sound.Parent = SoundService
	return sound
end

local function playOnly(sound: Sound, region: NumberRange)
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = region
end

local function equalize(sound: Sound, low: number, mid: number, high: number)
	local equalizer = Instance.new("EqualizerSoundEffect")
	equalizer.LowGain, equalizer.MidGain, equalizer.HighGain = low, mid, high
	equalizer.Parent = sound
end

local function setReceiver(phone: Model, isOff: boolean, degrees: number)
	local at = phone:GetAttribute("At") :: CFrame
	local receiver = phone:FindFirstChild("Handset") :: BasePart
	local up, down = phone:FindFirstChild("CordUp") :: BasePart, phone:FindFirstChild("CordDown") :: BasePart
	up.Transparency = if isOff then 1 else 0
	down.Transparency = if isOff then 0 else 1
	local swing = HINGE * CFrame.Angles(0, 0, math.rad(degrees)) * HINGE:Inverse()
	receiver.CFrame = at * (if isOff then swing * HANGING else ON_HOOKS) * (receiver:GetAttribute("Home") :: CFrame)
	down.CFrame = at * swing * (down:GetAttribute("Home") :: CFrame)
end

-- Dropped, it swings until it hangs still.
local function swing(phone: Model)
	swingCount += 1
	local this = swingCount
	local begun = os.clock()
	while swingCount == this do
		local passed = os.clock() - begun
		local left = math.exp(-passed / Config.SwingSettles)
		if left < 0.02 then
			break
		end
		setReceiver(phone, true, Config.Swing * left * math.cos(passed / Config.SwingSeconds * 2 * math.pi))
		RunService.PreRender:Wait()
	end
end

-- It is far away for anyone still by the lift.
local function getLoudness(gate: Model): number
	local distance = (Workspace.CurrentCamera.CFrame.Position - gate:GetPivot().Position).Magnitude
	return math.clamp(1 - (distance - 15) / 60, Config.FarLoudness, 1)
end

-- Pulled along quickly, by somebody nobody can see.
local function slamGate(gate: Model, rattle: Sound, bang: Sound)
	gateCount += 1
	local this = gateCount
	local loudness = getLoudness(gate)
	rattle.Volume = Config.ShutVolume * loudness
	rattle.PlaybackSpeed = 1.5
	rattle:Play()
	local begun = os.clock()
	while gateCount == this do
		local part = math.min((os.clock() - begun) / Config.ShutSeconds, 1)
		FoldingGate.place(gate, 1 - part ^ 1.6)
		if part == 1 then
			rattle:Stop()
			bang.Volume = Config.BangVolume * loudness
			bang:Play()
			break
		end
		RunService.PreRender:Wait()
	end
end

local function foldGate(gate: Model, rattle: Sound, creak: Sound)
	gateCount += 1
	local this = gateCount
	rattle.Volume = Config.GateVolume
	rattle.PlaybackSpeed = 1
	rattle:Play()
	local hasCreaked = false
	local begun = os.clock()
	while gateCount == this do
		local part = math.min((os.clock() - begun) / Config.OpenSeconds, 1)
		-- Slows to a stop where it sticks, then gives.
		local moved = if part < STICKS_AT then part / STICKS_AT * 0.35
			elseif part < STICKS_AT + STICKS_FOR then 0.35
			else 0.35 + 0.65 * TweenService:GetValue((part - STICKS_AT - STICKS_FOR) / (1 - STICKS_AT - STICKS_FOR), Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		FoldingGate.place(gate, moved)
		if part > STICKS_AT + STICKS_FOR * 0.6 and not hasCreaked then
			hasCreaked = true
			creak:Play()
		end
		if part == 1 then
			break
		end
		RunService.PreRender:Wait()
	end
end

function WallPhoneController.Start()
	local line = makeSound("PhoneLine", Config.LineId, true)
	-- Thin, like a voice down a wire.
	equalize(line, -40, 2, -6)
	local dead = makeSound("PhoneDead", Config.DeadId, false)
	dead.Volume = Config.DeadVolume
	playOnly(dead, Config.DeadRegion)
	equalize(dead, -30, 3, -4)
	local rattle = makeSound("GateRattle", Config.GateId, false)
	rattle.Volume = Config.GateVolume
	playOnly(rattle, Config.GateRegion)
	local creak = makeSound("GateCreak", Config.CreakId, false)
	creak.Volume = Config.CreakVolume
	local bang = makeSound("GateBang", Config.BangId, false)
	playOnly(bang, Config.BangRegion)
	-- Far away, round a corner.
	local hum = makeSound("FarHum", ScareConfig.Woman.HumId, true)
	equalize(hum, 0, -3, -14)
	local echo = Instance.new("ReverbSoundEffect")
	echo.DecayTime, echo.DryLevel, echo.WetLevel = 3.4, -5, 0
	echo.Parent = hum

	local floor = Workspace:WaitForChild("Hotel"):WaitForChild("Floor13")
	local phone = floor:WaitForChild("WallPhone") :: Model
	local gate = floor:WaitForChild("Gate") :: Model

	local function onCall()
		local call = phone:GetAttribute("Call")
		local isHeard = HotelController.isInside()
		if type(call) ~= "string" then
			return
		end
		if call == "Talking" then
			task.spawn(swing, phone)
		elseif not OFF_HOOK[call] then
			swingCount += 1
			setReceiver(phone, false, 0)
		elseif swingCount == 0 then
			-- Joined later.
			setReceiver(phone, true, 0)
		end

		if LINE_ON[call] and isHeard then
			if not line.IsPlaying then
				line:Play()
			end
			line.Volume = Config.LineVolume
		else
			line:Stop()
		end
		if call == "Humming" and isHeard then
			hum.Volume = 0
			hum:Play()
			TweenService:Create(hum, TweenInfo.new(Config.HumFadeSeconds), { Volume = Config.HumVolume }):Play()
		else
			-- Dead, in the middle of a note.
			hum:Stop()
		end
		if call == "Dead" and isHeard then
			dead:Play()
		end
	end

	local function onGate()
		if gate:GetAttribute("Open") then
			if HotelController.isInside() then
				task.spawn(foldGate, gate, rattle, creak)
			else
				FoldingGate.place(gate, 1)
			end
		elseif HotelController.isInside() then
			task.spawn(slamGate, gate, rattle, bang)
		else
			gateCount += 1
			FoldingGate.place(gate, 0)
		end
	end

	phone:GetAttributeChangedSignal("Call"):Connect(onCall)
	gate:GetAttributeChangedSignal("Open"):Connect(onGate)
	onCall()
	onGate()
end

return WallPhoneController
