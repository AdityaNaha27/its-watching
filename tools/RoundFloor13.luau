-- Third swap of plain blocks for real looking models: floor 13. The models are
-- made by art/props/floor13.py. Run once in Edit mode, after RoundHotel. The old
-- solid parts stay unseen and carry the attribute "Solid". A cover's new look is
-- put inside the cover, so it moves when players open it.
local F13 = workspace.Hotel.Floor13
local F = F13.Furniture
local Props = game:GetService("ServerStorage").Props
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models round
local V3 = Vector3.new
local FLOOR = 180
local count: { [string]: number } = {}

local function put(name: string, base: CFrame, parent: Instance, scale: Vector3?, tint: Color3?): MeshPart
	local s = scale or Vector3.one
	local master = Props[name]
	local p = master:Clone()
	local home: CFrame = master:GetAttribute("Home")
	p.Size = master.Size * s
	p.CFrame = base * CFrame.new((TURN * home).Position * s) * TURN
	for key in p:GetAttributes() do
		p:SetAttribute(key, nil)
	end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	if tint then
		p.SurfaceAppearance.Color = tint
	end
	p.Parent = parent
	count[name] = (count[name] or 0) + 1
	return p
end
local function retire(p: BasePart)
	if p.CanCollide then
		p.Transparency, p.CastShadow = 1, false
		p:SetAttribute("Solid", true)
	else
		p:Destroy()
	end
end
-- Every plain part of a model
local function clear(model: Instance)
	for _, p in model:GetChildren() do
		if p:IsA("Part") then
			retire(p)
		end
	end
end
local function onFloor(m: Model): CFrame
	local at = m:GetPivot()
	return CFrame.new(at.X, FLOOR, at.Z) * at.Rotation
end
local function below(p: BasePart): CFrame
	return p.CFrame * CFrame.new(0, -p.Size.Y / 2, 0)
end
local function by(s: Vector3, x: number, y: number, z: number): Vector3
	return V3(s.X / x, s.Y / y, s.Z / z)
end
local function largest(cover: Instance): BasePart
	local best: any = nil
	for _, p in cover:GetChildren() do
		if p:IsA("Part") and (not best or p.Size.Magnitude > best.Size.Magnitude) then
			best = p
		end
	end
	return best
end

-- Models that stand on the floor ----------------------------------------------
local coveredWasher = largest(F13.Hidden.Washer.Cover).Position
for _, m in F:GetChildren() do
	if not m:IsA("Model") then
		continue
	end
	local n = m.Name
	local at = onFloor(m)
	if n == "Counter" then
		local w = m.Top.Size.X
		if w > 11 then
			put("Counter13L", at * CFrame.new(0, 0, 0.05), m, V3(w / 14.1, 1, 0.97))
		else
			put("Counter13", at * CFrame.new(0, 0, 0.05), m, V3(w / 8.1, 1, 0.97))
		end
	elseif n == "Basin" then
		put("BasinOld", at, m, V3(0.73, 0.937, 0.86))
		put("OldMirror", m.Mirror.CFrame, m)
	elseif n == "Washer" then
		local base = CFrame.new(at.X, FLOOR, 1093.82)
		put("WasherBody", base, m)
		if math.abs(coveredWasher.X - at.X) > 1 then
			put("WasherDoor", base * CFrame.new(0, 1.7, -1.24), m)
		end
	elseif n == "Icebox" then
		put("FridgeBody", at, m)
	elseif n == "Oven" then
		put("CookerBody", at, m)
	elseif n == "Stove" then
		put("RangeStove", at, m)
	elseif n == "Piano" then
		put("OldPiano", at, m)
	elseif n == "GrandfatherClock" then
		put("OldClockBody", at, m)
	elseif n == "RockingHorse" then
		put("RockingHorse", at, m)
	elseif n == "Boiler" then
		put("BigBoiler", at, m)
	elseif n == "Trunk" then
		put("TrunkBody", at, m)
	elseif n == "ToyChest" then
		put("TrunkBody", at, m, V3(1, 1.8 / 1.7, 1), Color3.fromRGB(176, 196, 200))
	elseif n == "PackedCase" then
		put("TrunkBody", at, m, V3(0.942, 1.1 / 1.7, 0.903), Color3.fromRGB(214, 196, 176))
	elseif n == "Crate" then
		local s = m.Box.Size + V3(0.08, 0, 0.08)
		put("Crate", m.Box.CFrame * CFrame.new(0, -s.Y / 2, 0), m, by(s, 2.4, 1.9, 2.2), Color3.fromRGB(178, 172, 164))
	elseif n == "Stand" then
		put("Crate", at, m, by(m.Stand.Size, 2.4, 1.9, 2.2), Color3.fromRGB(178, 172, 164))
	elseif n == "Birdcage" then
		put("BirdcageOld", m:GetPivot(), m)
	elseif n == "Easel" then
		put("Easel", at, m)
		local c = m:FindFirstChild("Canvas")
		if c then
			put("OldCanvas", c.CFrame, m, by(c.Size, 2.8, 3.2, 0.14))
		end
	elseif n == "Newspapers" then
		for _, p in m:GetChildren() do
			put("PaperBundle", p.CFrame, m, by(p.Size, 1.5, 0.7, 1.1))
		end
	elseif n == "FallenBookcase" then
		put("OldBookcase", m:GetPivot() * CFrame.new(0.17, -3.29, -3.16), m, V3(1, 1, 0.95))
		for _, p in m:GetChildren() do
			if p.Name == "Book" then
				put("OldBook", p.CFrame, m, by(p.Size, 0.28, 0.95, 0.7), p.Color:Lerp(Color3.new(1, 1, 1), 0.2))
			end
		end
	elseif n == "Letterboxes" then
		for _, p in m:GetChildren() do
			if p.Name == "Flap" then
				put("LetterDoor", p.CFrame, m)
				p:Destroy()
			end
		end
		continue
	elseif n == "Shelves" then
		for i, p in m:GetChildren() do
			if p.Name ~= "Thing" then
				continue
			end
			local s = p.Size
			if s.Y > s.X * 1.15 then
				put(if i % 3 == 0 then "OldTin" else "OldJar", below(p), m, if i % 3 == 0 then by(V3(s.X, s.Y, s.X), 0.4, 0.55, 0.4) else by(V3(s.X, s.Y, s.X), 0.44, 0.69, 0.44))
			elseif s.Y < s.X * 0.7 then
				if i % 2 == 0 then
					put("LinenPile", below(p), m, by(s, 1.6, 0.6, 1.4))
				else
					put("PaperBundle", p.CFrame, m, by(s, 1.5, 0.7, 1.1))
				end
			else
				put(if i % 4 == 0 then "Crate" else "BoxShut", below(p), m, if i % 4 == 0 then by(s, 2.4, 1.9, 2.2) else by(s, 1.8, 1.5, 1.5), Color3.fromRGB(170, 162, 150))
			end
			p:Destroy()
		end
		continue
	elseif n == "CupboardOverHole" then
		for _, p in m:GetChildren() do
			if p.Name == "Jar" then
				put("OldJar", below(p), m)
				p:Destroy()
			end
		end
		continue
	elseif n == "Stairs" then
		for _, p in m:GetChildren() do
			if p.Name == "Baluster" then
				put("Baluster", p.CFrame, m)
				p:Destroy()
			end
		end
		continue
	elseif n == "Picture" then
		local f, c = m.Frame, m.Canvas
		put("FrameMirror", below(f) * CFrame.new(0, 0, 0.07), m, by(V3(f.Size.X, f.Size.Y, 0.18), 2.5, 3.1, 0.2), Color3.fromRGB(150, 146, 140))
		put("OldCanvas", c.CFrame, m, by(V3(f.Size.X * 0.86, f.Size.Y * 0.88, 0.05), 2.8, 3.2, 0.14))
	elseif n == "Fireplace" then
		local mantel = m.Mantel.CFrame
		put("Fireplace", CFrame.new(mantel.X, FLOOR, mantel.Z) * mantel.Rotation, m)
		local f, c = m.Frame, m.Picture
		put("FrameMirror", below(f) * CFrame.new(0, 0, 0.07), m, by(V3(3, 2.2, 0.2), 2.5, 3.1, 0.2), Color3.fromRGB(150, 146, 140))
		put("OldCanvas", c.CFrame, m, by(V3(2.6, 1.9, 0.05), 2.8, 3.2, 0.14))
		-- The chimney's brick stays.
		m.Soot:Destroy()
		for _, name in { "Mouth", "Mantel", "Ash", "Picture", "Frame", "Pillar", "Pillar" } do
			local p = m:FindFirstChild(name)
			while p and p:IsA("Part") and not p:GetAttribute("Solid") do
				retire(p)
				p = m:FindFirstChild(name)
			end
		end
		for _, p in m:GetChildren() do
			if p.Name == "Pillar" and not p:GetAttribute("Solid") then
				retire(p)
			end
		end
		continue
	else
		continue
	end
	clear(m)
end

-- Loose things -----------------------------------------------------------------
for i, p in F:GetChildren() do
	if not p:IsA("Part") or p:GetAttribute("Solid") then
		continue
	end
	local n, s = p.Name, p.Size
	if n == "Plate" then
		put("OldPlate", below(p), F)
	elseif n == "Food" then
		put("OldFood", CFrame.new(p.Position.X, p.Position.Y - 0.035, p.Position.Z) * p.CFrame.Rotation, F)
	elseif n == "Canvas" then
		put("OldCanvas", p.CFrame * (if i % 2 == 0 then TURN else CFrame.identity), F, by(s, 2.8, 3.2, 0.14))
	elseif n == "Curtain" then
		put("ShowerCurtain", p.CFrame, F)
	elseif n == "Hanging" then
		put("HangingSheet", p.CFrame * (if i % 2 == 0 then TURN else CFrame.identity), F, by(V3(s.X, s.Y, 1), 5.2, 6.4, 1))
	elseif n == "Screen" then
		put("StallPanel", p.CFrame * CFrame.Angles(0, math.pi / 2, 0), F)
	elseif n == "Folded" then
		put("LinenPile", below(p), F, by(s, 1.6, 0.6, 1.4))
	elseif n == "Case" then
		put("SuitcaseA", p.CFrame, F, by(s, 2.8, 1.9, 0.8), if i % 2 == 0 then Color3.fromRGB(170, 168, 160) else Color3.fromRGB(196, 178, 160))
	elseif n == "Tin" then
		put("OldTin", below(p), F)
	elseif n == "Block" then
		put("ToyBlock", p.CFrame, F, s, p.Color:Lerp(Color3.new(1, 1, 1), 0.25))
	elseif n == "Coal" then
		put("CoalLump", p.CFrame, F, s)
	elseif n == "Key" then
		put("RackKey", CFrame.new(p.Position.X, p.Position.Y + 0.3, 1137.1), F)
	elseif n == "KeyBoard" then
		put("FrameKeys", CFrame.new(p.Position.X, p.Position.Y - 1.6, 1137.34), F, V3(7.2 / 4.32, 3.2 / 3.24, 1), Color3.fromRGB(150, 146, 140))
		continue
	else
		continue
	end
	retire(p)
end

-- What hides the batteries --------------------------------------------------------
local H = F13.Hidden
for name, look in {
	Clock = { "OldClockDoor", V3(1, 1, 1) },
	Sheet = { "DustSheet", V3(1, 1, 1) },
	Icebox = { "FridgeDoor", V3(1, 1, 1) },
	Piano = { "PianoLid", V3(1, 1, 1) },
	Trunk = { "TrunkLid", V3(1, 1, 1) },
	ToyChest = { "TrunkLid", V3(1, 1, 1), Color3.fromRGB(176, 196, 200) },
	PackedCase = { "TrunkLid", V3(0.943, 0.62, 0.905), Color3.fromRGB(214, 196, 176) },
	Washer = { "WasherDoor", V3(1, 1, 1) },
	Birdcage = { "CageCloth", V3(1, 1, 1) },
	Oven = { "CookerDoor", V3(1, 1, 1) },
	Mattress = { "OldMattress", V3(1, 1, 1) },
	UnderStairs = { "PlankDoor", V3(1, 1, 1) },
} do
	local cover = H[name].Cover
	local piece = largest(cover)
	put(look[1] :: string, piece.CFrame, cover, look[2] :: Vector3, look[3] :: Color3?)
	for _, p in cover:GetChildren() do
		if p:IsA("Part") then
			p.Transparency, p.CastShadow = 1, false
			p:SetAttribute("Solid", true)
		end
	end
end
for _, name in { "Newspapers", "Wardrobe" } do
	local cover = H[name].Cover
	for _, p in cover:GetChildren() do
		if name == "Newspapers" then
			for k = -1, 1, 2 do
				put("PaperBundle", p.CFrame * CFrame.new(0, k * p.Size.Y / 4, 0), cover, by(V3(p.Size.X, p.Size.Y / 2, p.Size.Z), 1.5, 0.7, 1.1))
			end
		elseif p.Size.Y > 1 then
			put("SuitcaseA", p.CFrame, cover, by(p.Size, 2.8, 1.9, 0.8), Color3.fromRGB(180, 170, 158))
		end
		p.Transparency, p.CastShadow = 1, false
		p:SetAttribute("Solid", true)
	end
end

-- The things with batteries in them. Their small red light still blinks.
local INSIDE = {
	radio = { "Case", "OldRadio", V3(0, -0.36, -0.315) },
	["alarm clock"] = { "Case", "AlarmClock", V3(0, -0.17, -0.165) },
	lantern = { "Base", "OldLantern", V3(0, -0.02, -0.335) },
	["toy train"] = { "Engine", "ToyTrain", V3(0, 0.1, -0.595) },
}
for _, place in H:GetChildren() do
	local a = place.Appliance
	local look = INSIDE[a:GetAttribute("Label")]
	local at = a[look[1]].CFrame
	put(look[2], at, a)
	a.Light.CFrame = at * CFrame.new(look[3])
	for _, p in a:GetChildren() do
		if p:IsA("Part") and p.Name ~= "Light" then
			p.Transparency, p.CastShadow = 1, false
		end
	end
end
-- White things look too new in the pale light of this floor.
local WHITE = { FridgeBody = true, FridgeDoor = true, CookerBody = true, CookerDoor = true, WasherBody = true, WasherDoor = true, BasinOld = true, ShowerCurtain = true, HangingSheet = true, CageCloth = true, DustSheet = true, OldPlate = true, RockingHorse = true }
for _, p in F13:GetDescendants() do
	if WHITE[p.Name] and p:IsA("MeshPart") then
		p.SurfaceAppearance.Color = Color3.fromRGB(176, 180, 182)
	end
end

-- Lights ---------------------------------------------------------------------------
local O = F13.OldLights
put("LampStand", CFrame.new(91, FLOOR, 1044), O)
retire(O.Foot)
retire(O.Pole)
local shade = workspace.Hotel.Office.Props.Lamp.Shade:Clone()
for _, c in shade:GetChildren() do
	if c:IsA("Light") then
		c:Destroy()
	elseif c:IsA("SurfaceAppearance") then
		c.Color = Color3.fromRGB(150, 138, 118)
		c.EmissiveStrength *= 0.3
	end
end
shade.Name, shade.CastShadow = "LampShade", false
shade.CFrame = CFrame.new(91, 185.45, 1044) * CFrame.Angles(0, 0, math.rad(9))
shade.Parent = O
-- The glowing part keeps its tag and its light, but is only a bulb now.
O.Shade.Shape, O.Shade.Size = Enum.PartType.Ball, Vector3.one * 0.42
for _, p in O:GetChildren() do
	if p.Name == "Bulb" then
		p.Shape, p.Size = Enum.PartType.Ball, Vector3.one * 0.45
	end
end

local text = {}
for n, c in count do
	table.insert(text, n .. " " .. c)
end
table.sort(text)
return table.concat(text, ", ")
