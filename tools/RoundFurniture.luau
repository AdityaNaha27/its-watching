-- Swaps the plain blocks for the rounded models in ServerStorage.Props, made by
-- art/props/round.py. Run once in Edit mode. The old solid parts stay unseen and
-- carry the attribute "Solid", so walking, hiding and seeing do not change.
local H = workspace.Hotel
local Props = game:GetService("ServerStorage").Props
local TURN = CFrame.Angles(0, math.pi, 0) -- the importer turns models round
local V3 = Vector3.new
local OLD = Color3.fromRGB(176, 166, 156) -- floor 13 is dirtier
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
-- What was solid stays solid and unseen. The rest goes.
local function retire(p: BasePart)
	if p.CanCollide then
		p.Transparency = 1
		p.CastShadow = false
		p:SetAttribute("Solid", true)
		for _, c in p:GetChildren() do
			if c:IsA("Decal") or c:IsA("Texture") then
				c:Destroy()
			end
		end
	else
		p:Destroy()
	end
end
local function flat(v: Vector3): Vector3
	return V3(v.X, 0, v.Z).Unit
end
local function facing(at: Vector3, way: Vector3): CFrame
	return CFrame.lookAt(at, at + flat(way))
end
local function nearest(list: { Instance }, name: string, at: Vector3): BasePart
	local best, far = nil, math.huge
	for _, p in list do
		if p.Name == name and p:IsA("BasePart") and (p.Position - at).Magnitude < far then
			best, far = p, (p.Position - at).Magnitude
		end
	end
	return best :: any
end
-- Along the thin axis of a wall hanging, on the ground.
local function snap(v: Vector3): Vector3
	return if math.abs(v.X) > math.abs(v.Z) then V3(math.sign(v.X), 0, 0) else V3(0, 0, math.sign(v.Z))
end

-- Hotel bedrooms -----------------------------------------------------------
local rooms = { H.Floor7.Room704Inside }
for _, r in H.Floor12.Rooms:GetChildren() do
	table.insert(rooms, r)
end
for _, room in rooms do
	local kids = room:GetChildren()
	for _, p in kids do
		if not p:IsA("BasePart") or p:GetAttribute("Solid") then
			continue
		end
		if p.Name == "Wardrobe" then
			local gap = nearest(kids, "WardrobeGap", p.Position)
			put("Wardrobe", facing(p.Position - V3(0, p.Size.Y / 2, 0), snap(gap.Position - p.Position)), room)
			gap:Destroy()
			retire(p)
		elseif p.Name == "Chair" then
			local back = nearest(kids, "ChairBack", p.Position)
			put("Chair", facing(p.Position - V3(0, 1.5, 0), p.Position - back.Position), room)
			for _, q in kids do
				if (q.Name == "Leg" or q.Name == "ChairBack") and q:IsA("BasePart") and (q.Position - p.Position).Magnitude < 2.5 then
					retire(q)
				end
			end
			retire(p)
		elseif p.Name == "Nightstand" then
			-- Its back is to the closest wall.
			local best, way = math.huge, V3(0, 0, 1)
			for _, q in kids do
				if q.Name == "Wall" and q:IsA("BasePart") then
					local rel = q.CFrame:PointToObjectSpace(p.Position)
					local s = q.Size
					local thin = if s.X < s.Z then "X" else "Z"
					local along = if thin == "X" then math.abs(rel.Z) - s.Z / 2 else math.abs(rel.X) - s.X / 2
					local gapTo = if thin == "X" then math.abs(rel.X) - s.X / 2 else math.abs(rel.Z) - s.Z / 2
					if along < 0 and gapTo < best then
						best = gapTo
						way = q.CFrame:VectorToWorldSpace(if thin == "X" then V3(math.sign(rel.X), 0, 0) else V3(0, 0, math.sign(rel.Z)))
					end
				end
			end
			put("Nightstand", facing(p.Position - V3(0, p.Size.Y / 2, 0), way), room)
			retire(p)
		end
	end
	-- Curtains, and one rod for each window
	for _, window in kids do
		if window.Name ~= "Window" or not window:IsA("BasePart") then
			continue
		end
		local low, high, rodAt, along = math.huge, -math.huge, nil, nil
		for _, c in kids do
			if c.Name == "Curtain" and c.Parent and c:IsA("BasePart") and (c.Position - window.Position).Magnitude < 5 then
				local s = c.CFrame:VectorToWorldSpace(c.Size)
				local isX = math.abs(s.X) < math.abs(s.Z)
				local way = if isX then V3(math.sign(c.Position.X - window.Position.X), 0, 0) else V3(0, 0, math.sign(c.Position.Z - window.Position.Z))
				local wide = if isX then math.abs(s.Z) else math.abs(s.X)
				put(if wide > 1.8 then "CurtainB" else "CurtainA", facing(c.Position, way) + way * 0.05, room, V3(1, math.abs(c.Size.Y) / 7.3, 1))
				along = if isX then Vector3.zAxis else Vector3.xAxis
				local mid = c.Position:Dot(along)
				low, high = math.min(low, mid - wide / 2), math.max(high, mid + wide / 2)
				rodAt = c.Position + way * 0.05 + V3(0, c.Size.Y / 2 + 0.07, 0)
				c:Destroy()
			end
		end
		if rodAt then
			local mid = rodAt - along * rodAt:Dot(along) + along * (low + high) / 2
			local rod = Instance.new("Part")
			rod.Name, rod.Shape = "CurtainRod", Enum.PartType.Cylinder
			rod.Size = V3(high - low + 0.7, 0.11, 0.11)
			rod.CFrame = CFrame.lookAt(mid, mid + (if along == Vector3.xAxis then Vector3.zAxis else Vector3.xAxis))
			rod.Material, rod.Color = Enum.Material.Metal, Color3.fromRGB(110, 84, 44)
			rod.Anchored, rod.CanCollide, rod.CanQuery, rod.CanTouch = true, false, false, false
			rod.Parent = room
			for _, e in { -1, 1 } do
				local ball = rod:Clone()
				ball.Name, ball.Shape, ball.Size = "CurtainRodEnd", Enum.PartType.Ball, V3(0.24, 0.24, 0.24)
				ball.Position = mid + along * e * rod.Size.X / 2
				ball.Parent = room
			end
		end
	end
end

-- Tables of any size -------------------------------------------------------
local function table_(top: BasePart, legs: { BasePart }, parent: Instance, tint: Color3?)
	local s = top.Size
	local under = top.CFrame * CFrame.new(0, -s.Y / 2, 0)
	if s.X < s.Z then
		under *= CFrame.Angles(0, math.pi / 2, 0)
		s = V3(s.Z, s.Y, s.X)
	end
	if math.max(s.X, s.Z) <= 3.7 then
		put("TableTopS", under, parent, V3(s.X / 2.8, 1, s.Z / 2.6), tint)
	else
		put("TableTopL", under, parent, V3(s.X / 8, 1, s.Z / 3.2), tint)
	end
	for _, leg in legs do
		put("TableLeg", CFrame.new(leg.Position - V3(0, leg.Size.Y / 2, 0)) * top.CFrame.Rotation, parent, V3(1, leg.Size.Y / 2.8, 1), tint)
		retire(leg)
	end
	retire(top)
end
local function named(parent: Instance, name: string): { BasePart }
	local out = {}
	for _, p in parent:GetChildren() do
		if p.Name == name and p:IsA("BasePart") then
			table.insert(out, p)
		end
	end
	return out
end

-- Floor 13 -----------------------------------------------------------------
for _, m in H.Floor13.Furniture:GetDescendants() do
	if not m:IsA("Model") then
		continue
	end
	if m.Name == "Table" and m:FindFirstChild("Top") then
		table_(m.Top, named(m, "Leg"), m, OLD)
	elseif (m.Name == "Chair" or m.Name == "SmallChair") and m:FindFirstChild("Seat") then
		local seat: BasePart = m.Seat
		local back = Vector3.zero
		for _, p in m:GetChildren() do
			if p.Name == "Post" or p.Name == "Back" then
				back += seat.CFrame:PointToObjectSpace(p.Position)
			end
		end
		local yaw = math.atan2(back.X, back.Z)
		local small = m.Name == "SmallChair"
		local floorAt = if small then 1.07 else 1.59
		put("Chair", seat.CFrame * CFrame.new(0, -floorAt * math.sign(back.Y), 0) * CFrame.Angles(0, yaw, 0), m, if small then V3(0.66, 0.60, 0.64) else V3(0.97, 0.94, 0.94), OLD)
		for _, p in m:GetChildren() do
			if p:IsA("Part") then
				retire(p)
			end
		end
	elseif m.Name == "Wardrobe" and m:FindFirstChild("Body") then
		local body: BasePart = m.Body
		put("WardrobeOpen", facing(body.Position - V3(0, body.Size.Y / 2, 0) , snap(m.Gap.Position - body.Position)), m, V3(4.2 / 4.4, 0.95, 2.1 / 2.5), OLD)
		for _, p in m:GetChildren() do
			if p:IsA("Part") then
				retire(p)
			end
		end
	end
end

-- Reception, corridor and staff room ---------------------------------------
local G = H.GroundFloor.Furniture
table_(G.Seating.TableTop, named(G.Seating, "Leg"), G.Seating)
table_(G.Staff.Top, (function()
	local out = {}
	for _, p in named(G.Staff, "Leg") do
		if p.Size.X > 0.2 then
			table.insert(out, p)
		end
	end
	return out
end)(), G.Staff)
for _, seat in named(G.Staff, "Seat") do
	local back = nearest(G.Staff:GetChildren(), "Back", seat.Position)
	local rel = seat.CFrame:PointToObjectSpace(back.Position)
	put("Chair", seat.CFrame * CFrame.new(0, -1.6, 0) * CFrame.Angles(0, math.atan2(rel.X, rel.Z), 0), G.Staff, V3(0.94, 0.93, 0.9))
	for _, p in G.Staff:GetChildren() do
		if p:IsA("BasePart") and (p == back or (p.Name == "Leg" and p.Size.X < 0.2 and (p.Position - seat.Position).Magnitude < 2.4)) then
			retire(p)
		end
	end
	retire(seat)
end
for _, l in named(G.Staff, "Locker") do
	local isAjar = math.abs(l.Position.Z - 937.71) < 0.3
	put(if isAjar then "LockerAjar" else "Locker", facing(l.Position - V3(0, l.Size.Y / 2, 0), Vector3.xAxis), G.Staff)
	retire(l)
end
for _, n in { "LockerDoor", "Vent", "Handle" } do
	for _, p in named(G.Staff, n) do
		p:Destroy()
	end
end
for i, m in named(G.Staff, "Mug") do
	local isRed = m.Color.R < 0.4
	put("Mug", CFrame.new(m.Position - V3(0, m.Size.X / 2, 0)) * CFrame.Angles(0, i * 2.1, 0), G.Staff, nil, if isRed then Color3.fromRGB(168, 82, 70) else nil)
	retire(m)
end
for _, k in named(G.Staff, "Kettle") do
	put("Kettle", CFrame.new(k.Position - V3(0, k.Size.X / 2, 0)) * CFrame.Angles(0, 0.7, 0), G.Staff)
	retire(k)
end
for i, pot in named(G.Plants, "Pot") do
	put("Plant", CFrame.new(pot.Position - V3(0, pot.Size.X / 2, 0)) * CFrame.Angles(0, i * 1.9, 0), G.Plants)
	retire(pot)
end
for _, n in { "Leaf", "Tip", "Soil" } do
	for _, p in named(G.Plants, n) do
		p:Destroy()
	end
end
local bin: BasePart = G.Corridor.Bin
put("LaundryCart", CFrame.new(bin.Position.X, 0, bin.Position.Z) * CFrame.Angles(0, math.rad(184), 0), G.Corridor)
retire(bin)
for _, n in { "Linen", "Rim", "Wheel" } do
	for _, p in named(G.Corridor, n) do
		p:Destroy()
	end
end

-- Stairs -------------------------------------------------------------------
local S = H.GroundFloor.Stairs
put("StairFlight", CFrame.new(12.5, 0, 1023), S)
put("StairFlight", CFrame.new(6.5, -10, 1043) * TURN, S)
for _, p in named(S, "Step") do
	retire(p)
end
put("StairCoping", CFrame.new(9.5, 3.2, 1031), S)
for _, r in G.StairRail:GetChildren() do
	if r:IsA("Part") then
		local side = if r.Position.X > 9.5 then 1 else -1
		local back = r.CFrame.LookVector * (if math.sign(r.CFrame.LookVector.Z) == side then 1 else -1)
		local right = V3(side, 0, 0)
		put("StairRail", CFrame.fromMatrix(r.Position + right * 0.07, right, back:Cross(right), back), G.StairRail)
		retire(r)
	end
end

-- Lights: a housing for every tube, and the caged lamp on the stairs --------
for _, f in H:GetDescendants() do
	if (f.Name == "Fixture" or f.Name == "CeilingFixture") and f:IsA("Part") and f.Size.Y < 0.2 and f.Size.X > 2 and f.Size.X < 4 then
		put("TubeFixture", f.CFrame * CFrame.new(0, f.Size.Y / 2, 0), f.Parent :: Instance, V3(f.Size.X / 3, 1, 1))
		for _, l in (f.Parent :: Instance):GetChildren() do
			if (l.Name == "Lamp" or l.Name == "CeilingTube") and l:IsA("Part") and (l.Position - f.Position).Magnitude < 0.5 then
				l.Shape = Enum.PartType.Cylinder
				l.Size = V3(l.Size.X, 0.2, 0.2)
				l.CFrame = f.CFrame * CFrame.new(0, f.Size.Y / 2 - 0.2, 0)
			end
		end
		f:Destroy()
	end
end
for _, l in named(G.Lights, "Lamp") do
	if l.Position.Z > 1047 then
		local base = CFrame.new(l.Position.X, l.Position.Y, 1048)
		put("WallLampBody", base, G.Lights)
		put("WallLampGlass", base, G.Lights).Transparency = 0.3
		l.Shape = Enum.PartType.Ball
		l.Size = V3(0.34, 0.34, 0.34)
		l.CFrame = base * CFrame.new(0, 0, -0.2)
		local pipe = Instance.new("Part")
		pipe.Name, pipe.Shape, pipe.Size = "LampPipe", Enum.PartType.Cylinder, V3(12.9, 0.09, 0.09)
		pipe.CFrame = CFrame.new(l.Position.X, l.Position.Y + 2.6 + 6.45, 1047.94) * CFrame.Angles(0, 0, math.pi / 2)
		pipe.Material, pipe.Color = Enum.Material.Metal, Color3.fromRGB(45, 49, 44)
		pipe.Anchored, pipe.CanCollide, pipe.CanQuery, pipe.CanTouch = true, false, false, false
		pipe.Parent = G.Lights
	end
end
-- Housings and tubes must not cast shadows, or they darken their own light ----
for _, l in workspace.Hotel:GetDescendants() do
	if l:IsA("BasePart") and (l.Name == "TubeFixture" or l.Name == "WallLampBody" or l.Name == "WallLampGlass") then
		l.CastShadow = false
	elseif l:IsA("Part") and l.Shape == Enum.PartType.Cylinder and (l.Name == "Lamp" or l.Name == "CeilingTube") then
		l.CastShadow = false
	end
end
for _, l in named(G.Lights, "WallLampGlass") do
	local skin = l:FindFirstChildOfClass("SurfaceAppearance")
	if skin then skin:Destroy() end
	l.Material, l.Color, l.Transparency = Enum.Material.Neon, Color3.fromRGB(214, 176, 112), 0.12
end
-- The bedside lamps were done by hand afterwards: copies of
-- GroundFloor.Furniture.FrontDesk.Lamp at 0.62 size (BedsideLamp, BedsideShade).
-- The old LampShade stays, unseen, because it holds the light itself.

local text = {}
for n, c in count do
	table.insert(text, n .. " " .. c)
end
table.sort(text)
return table.concat(text, ", ")
