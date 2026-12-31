-- Second swap of plain blocks for real looking models, in the hotel and the lobby.
-- The models are made by art/props/hotel.py. Run once in Edit mode, after
-- RoundFurniture. The old solid parts stay unseen and carry the attribute "Solid".
local H = workspace.Hotel
local L = workspace.Lobby
local Props = game:GetService("ServerStorage").Props
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models round
local V3 = Vector3.new
local X, Z = Vector3.xAxis, Vector3.zAxis
local count: { [string]: number } = {}

local function put(name: string, base: CFrame, parent: Instance, scale: Vector3?): MeshPart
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
	p.Parent = parent
	count[name] = (count[name] or 0) + 1
	return p
end
local function hide(p: BasePart)
	p.Transparency = 1
	p.CastShadow = false
end
-- What was solid stays solid and unseen. The rest goes.
local function retire(p: BasePart)
	if p.CanCollide then
		hide(p)
		p:SetAttribute("Solid", true)
	else
		p:Destroy()
	end
end
local function all(folder: Instance, names: { [string]: boolean })
	for _, p in folder:GetChildren() do
		if names[p.Name] and p:IsA("BasePart") then
			retire(p)
		end
	end
end
local function named(folder: Instance, name: string): { any }
	local list = {}
	for _, p in folder:GetChildren() do
		if p.Name == name and not p:GetAttribute("Solid") then
			table.insert(list, p)
		end
	end
	return list
end
local function face(at: Vector3, way: Vector3): CFrame
	return CFrame.lookAt(at, at + way)
end
local function rod(p: Part) -- a square rod becomes a round one
	local s = p.Size
	local long = math.max(s.X, s.Y, s.Z)
	local turn = if s.Y == long then CFrame.Angles(0, 0, math.pi / 2) elseif s.Z == long then CFrame.Angles(0, math.pi / 2, 0) else CFrame.identity
	local thin = math.min(s.X, s.Y, s.Z)
	p.Shape = Enum.PartType.Cylinder
	p.CFrame *= turn
	p.Size = V3(long, thin, thin)
end

-- Suitcases, wherever they are ---------------------------------------------
for _, place in { H, L } do
	for _, set in place:GetDescendants() do
		if set.Name == "Suitcases" and set:IsA("Model") then
			for _, p in set:GetChildren() do
				if p.Name == "Case" then
					put(if p.Size.X > 2.5 then "SuitcaseA" else "SuitcaseB", p.CFrame, set)
				end
			end
			for _, p in set:GetChildren() do
				if p:IsA("Part") then
					retire(p)
				end
			end
		end
	end
end
-- Luggage carts -------------------------------------------------------------
for _, cart in { H.GroundFloor.Furniture.Trolley, H.Floor12.Dressing.Trolley } do
	put("Trolley", cart.Deck.CFrame * CFrame.new(0, -0.75, 0), cart)
	all(cart, { Deck = true, Post = true, Wheel = true, Rail = true, Bar = true })
end

local G = H.GroundFloor.Furniture
-- Staff room ----------------------------------------------------------------
put("StaffCounter", face(V3(27.8, 0, 930), Z), G.Staff)
all(G.Staff, { Counter = true, Worktop = true, Sink = true, Tap = true })
put("FrameMirror", face(V3(19.9, 3.72, 948.96), -Z), G.Staff, V3(1.28, 1.15, 1))
put("FrameMirror", face(V3(31.4, 4.05, 948.96), -Z), G.Staff, V3(1.04, 1.06, 1))
-- Electrical room -----------------------------------------------------------
local E = G.Electrical
put("BoilerTank", face(V3(37, 0, 931), V3(0.35, 0, 1).Unit), E)
for _, p in named(E, "Cabinet") do
	put("ElecCabinet", face(V3(p.Position.X, 0, p.Position.Z), -X), E)
end
for _, p in named(E, "Conduit") do
	rod(p)
end
for _, p in named(E, "Breaker") do
	local isUp = false
	for _, l in named(E, "Lever") do
		if (l.Position - p.Position).Magnitude < 0.4 then
			isUp = l.Position.Y > p.Position.Y
			l:Destroy()
		end
	end
	put("Breaker", face(V3(p.Position.X, p.Position.Y, 929.33), Z) * CFrame.Angles(0, 0, if isUp then math.pi else 0), E)
	p:Destroy()
end
all(E, { Tank = true, Cabinet = true, Door = true, Handle = true })
-- Storeroom -----------------------------------------------------------------
local S = H.GroundFloor.Storeroom
put("StoreShelf", face(V3(50, 0, 975), Z), S)
put("StoreShelf", face(V3(50, 0, 991), -Z), S)
for i, p in named(S, "Box") do
	local s = p.Size
	put(if i % 3 == 0 and s.Y < 1.4 then "BoxOpen" else "BoxShut", p.CFrame * CFrame.new(0, -s.Y / 2, 0), S, V3(s.X / 1.8, s.Y / 1.5, s.Z / 1.5))
end
all(S, { Shelf = true, Post = true, Box = true })
-- Corridor and cleaning things ----------------------------------------------
for _, p in named(G.Corridor, "Crate") do
	local s = p.Size
	put("Crate", p.CFrame * CFrame.new(0, -s.Y / 2, 0), G.Corridor, V3(s.X / 2.4, s.Y / 1.9, s.Z / 2.2))
end
all(G.Corridor, { Crate = true })
local carved = S.Door.CarvedDoor
for _, p in named(G.Corridor, "OldDoor") do
	local d = carved:Clone()
	d:ClearAllChildren()
	carved:FindFirstChildOfClass("SurfaceAppearance"):Clone().Parent = d
	d.Name, d.CFrame, d.Anchored, d.Parent = "SpareDoor", p.CFrame, true, G.Corridor
	retire(p)
end
put("MopBucket", face(V3(-23.4, 0, 973.6), V3(1, 0, 1).Unit), G.Cleaning)
all(G.Cleaning, { Bucket = true, Water = true, Mop = true, MopHead = true })
-- Reception's board ----------------------------------------------------------
put("FrameTall", face(V3(-8.7, 3.75, 963.09), Z), G.Directory, V3(1.035, 1, 1))
all(G.Directory, { Frame = true })

-- The office, and the lobby, which is the same room elsewhere ----------------
local KEEP_ROWS = { KeyBow = true, KeyShaft = true, KeyBit = true, Fob = true, FrameLeft = true, FrameRight = true, FrameTop = true, FrameBottom = true }
for _, room in { { H.Office, V3(0, -20, 1000) }, { L, Vector3.zero } } do
	local place: any, by: Vector3 = room[1], room[2]
	local P = place.Props
	local function at(x: number, y: number, z: number): Vector3
		return V3(x, y, z) + by
	end
	put("OfficeDesk", face(at(-8.6, 0, -11.1), Z), P)
	put("OfficeCupboard", face(at(11.2, 0, -11.7), Z), P)
	put("FileCabinet", face(at(8, 0, -11.7), Z), P)
	all(P, { DeskTop = true, DeskSideLeft = true, DeskSideRight = true, CabinetA = true, CabinetB = true })
	put("FrameKeys", face(at(7, 5.48, -12.9), Z), P.KeyRack)
	for _, p in P.KeyRack:GetChildren() do
		if p.Name == "KeyShaft" then
			local lean = select(3, p.CFrame:ToOrientation())
			local bow = p.CFrame * V3(0, 0.21, 0)
			put("RackKey", CFrame.new(bow.X, bow.Y + 0.085, by.Z - 12.71) * TURN * CFrame.Angles(0, 0, -lean), P.KeyRack, Vector3.one * 0.85)
		end
	end
	for _, p in P.KeyRack:GetChildren() do
		if KEEP_ROWS[p.Name] or p.Name == "Hook" and p.Size.X < 0.1 then
			p:Destroy()
		end
	end
	put("DeskPhone", CFrame.new(at(7.7, 4.4, -11.2)) * CFrame.Angles(0, math.rad(12), 0) * TURN, P.Phone)
	for _, p in P.Phone:GetChildren() do
		if p.Name == "Dial" then
			hide(p) -- the bell's sound plays from it
		elseif p:IsA("Part") and p.Name ~= "Hitbox" then
			p:Destroy()
		end
	end
	put("ConsoleTable", face(at(-11.75, 0, -1.3), X), P.Console)
	all(P.Console, { Leg = true, Apron = true, Top = true })
	put("OpenBook", P.Register.Cover.CFrame * CFrame.new(0, -0.04, 0), P.Register)
	P.Register.Cover:Destroy()
	for _, p in named(P.Register, "Page") do
		hide(p) -- it still holds the writing
	end
	for i = 1, 6 do
		local m = place.Monitors[`Monitor{i}`]
		put("Monitor", face(m.Position + Z * 0.352, Z), place.Monitors)
	end
	local fixture, tube = place.Lights.CeilingFixture, place.Lights.CeilingTube
	local top = fixture.Position + V3(0, fixture.Size.Y / 2, 0)
	put("TubeFixture", CFrame.new(top), place.Lights, V3(4.6 / 3, 1, 1)).CastShadow = false
	fixture:Destroy()
	tube.Shape, tube.Size, tube.CFrame, tube.CastShadow = Enum.PartType.Cylinder, V3(4.2, 0.2, 0.2), CFrame.new(top - V3(0, 0.2, 0)), false
end
-- The lobby still had the first armchair and lamp.
do
	local from, to = H.Office.Props, L.Props
	local shift = CFrame.new(0, 20, -1000)
	local chair = from.Armchair.Body:Clone()
	to.Armchair:ClearAllChildren()
	chair.CFrame, chair.Parent = shift * chair.CFrame, to.Armchair
	for _, p in to.Lamp:GetChildren() do
		if p.Name == "Bulb" then
			hide(p) -- it holds the light
		else
			p:Destroy()
		end
	end
	for _, name in { "Body", "Shade" } do
		local p = from.Lamp[name]:Clone()
		local light = p:FindFirstChildOfClass("PointLight")
		if light then
			light:Destroy()
		end
		p.CFrame, p.Parent = shift * p.CFrame, to.Lamp
	end
end
-- Floor 7 --------------------------------------------------------------------
put("Radiator", face(V3(-0.02, 60, 1011.62), -Z), H.Floor7.Ends)
for _, p in named(H.Floor7.Ends, "Radiator") do
	if p:IsA("Part") then
		p:Destroy()
	end
end
-- Room 1204's bathroom -------------------------------------------------------
local B = H.Floor12.Rooms.Room1204Inside
put("Toilet", face(V3(60.9, 120, 1041.1), -Z), B)
put("Basin", face(V3(64.4, 120, 1042.1), -Z), B)
put("FrameMirror", face(V3(64.4, 124.15, 1042.98), -Z), B)
all(B, { ToiletBase = true, ToiletSeat = true, ToiletTank = true, ToiletBowl = true, BasinPost = true, BasinTap = true, BasinBowl = true, MirrorFrame = true })
for _, p in named(B, "Basin") do
	if p:IsA("Part") then
		retire(p)
	end
end
-- The hydro room -------------------------------------------------------------
local W = H.Floor12.Rooms.HydroInside
put("WaterTank", face(V3(-58.2, 120, 994.6), V3(0.5, 0, -1).Unit), W.Plumbing)
for _, p in named(W.Plumbing, "Gauge") do
	put("Gauge", face(p.Position, X), W.Plumbing).Name = "GaugeCase"
	hide(p) -- PipeService turns the needles about it
	p:SetAttribute("Solid", true)
end
all(W.Plumbing, { Tank = true, Band = true })
W.Plumbing.Bulb.Shape, W.Plumbing.Bulb.Size = Enum.PartType.Ball, Vector3.one * 0.42
put("HandWheel", face(V3(-60.8, 124.1, 988), X), W.Valve)
all(W.Valve, { Spoke = true, Rim = true, Hub = true })

local text = {}
for n, c in count do
	table.insert(text, n .. " " .. c)
end
table.sort(text)
return table.concat(text, ", ")
