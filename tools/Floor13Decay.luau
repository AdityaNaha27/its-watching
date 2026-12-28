--!strict
-- Furniture, wreckage, cobwebs, stains and hiding places for floor 13. Run in
-- Edit mode after Floor13Shell. Places are given as on the map: x runs to the
-- right as seen when leaving the lift, so it is turned round here.

local Y, H = 180, 9
local floor = workspace.Hotel.Floor13
local CollectionService = game:GetService("CollectionService")
local V3, rad = Vector3.new, math.rad
local M = Enum.Material
local random = Random.new(1313)

local function group(name: string): Model
	local old = floor:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = floor
	return model
end

local furniture, wreck, webs, stains, litter, hidden, lights = group("Furniture"), group("Wreckage"), group("Cobwebs"), group("Stains"), group("Litter"), group("Hidden"), group("OldLights")

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WOOD, DARK, CLOTH, SHEET, IRON, ENAMEL, PLASTER, BRASS, PAPER = rgb(62, 44, 32), rgb(38, 28, 21), rgb(58, 50, 38), rgb(108, 102, 88), rgb(34, 32, 30), rgb(66, 64, 58), rgb(98, 92, 80), rgb(96, 76, 42), rgb(120, 110, 86)

-- Where something stands: map x, height, map z, and turned by `yaw`. Its front
-- looks towards -z at 0, -x at 90, +z at 180 and +x at 270 on the map.
local function at(x: number, y: number, z: number, yaw: number?): CFrame
	return CFrame.new(-x, Y + y, z) * CFrame.Angles(0, rad(-(yaw or 0)), 0)
end

local function part(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material, isSolid: boolean?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.CanCollide = isSolid ~= false
	p.CastShadow = size.Magnitude > 1
	p.Parent = parent
	return p
end

local function model(name: string, parent: Instance?): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent or furniture
	return m
end

-- Furniture. Each is built around `base`, which sits on the floor and looks
-- along its own -Z.
local function legs(m: Instance, base: CFrame, x: number, z: number, high: number, thick: number, color: Color3)
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			part(m, "Leg", V3(thick, high, thick), base * CFrame.new(sx * x, high / 2, sz * z), color, M.Wood)
		end
	end
end
local function tableAt(base: CFrame, w: number, d: number, high: number): Model
	local m = model("Table")
	part(m, "Top", V3(w, 0.2, d), base * CFrame.new(0, high, 0), WOOD, M.Wood)
	legs(m, base, w / 2 - 0.25, d / 2 - 0.25, high, 0.25, DARK)
	return m
end
local function chair(base: CFrame): Model
	local m = model("Chair")
	part(m, "Seat", V3(1.6, 0.18, 1.6), base * CFrame.new(0, 1.55, 0), WOOD, M.Wood)
	legs(m, base, 0.68, 0.68, 1.5, 0.14, DARK)
	part(m, "Post", V3(0.14, 2.1, 0.14), base * CFrame.new(-0.7, 2.6, 0.7), DARK, M.Wood)
	part(m, "Post", V3(0.14, 2.1, 0.14), base * CFrame.new(0.7, 2.6, 0.7), DARK, M.Wood)
	part(m, "Rail", V3(1.5, 0.4, 0.1), base * CFrame.new(0, 3.35, 0.7), WOOD, M.Wood)
	part(m, "Rail", V3(1.5, 0.25, 0.1), base * CFrame.new(0, 2.6, 0.7), WOOD, M.Wood)
	return m
end
local function toppled(base: CFrame): Model
	return chair(base * CFrame.new(0, 0.85, 0) * CFrame.Angles(rad(96), 0, rad(8)))
end
local function sheeted(name: string, base: CFrame, w: number, high: number, d: number): Model
	-- A dust sheet: a lumpy top and hems that hang unevenly.
	local m = model(name)
	part(m, "Sheet", V3(w, high, d), base * CFrame.new(0, high / 2 + 0.12, 0), SHEET, M.Fabric)
	for i = 1, 6 do
		local x = -w / 2 + (i - 0.5) * w / 6
		local drop = random:NextNumber(0.1, 0.4)
		part(m, "Fold", V3(w / 6 + 0.06, high - drop + 0.12, 0.16), base * CFrame.new(x, (high - drop) / 2 + drop, -d / 2 - 0.03) * CFrame.Angles(rad(random:NextNumber(-3, 5)), rad(random:NextNumber(-10, 10)), 0), SHEET, M.Fabric, false)
	end
	return m
end
local function sofa(base: CFrame, w: number, isSheeted: boolean)
	local color = if isSheeted then SHEET else CLOTH
	local m = model(if isSheeted then "SofaUnderSheet" else "Sofa")
	part(m, "Seat", V3(w, 1.5, 3), base * CFrame.new(0, 0.85, 0), color, M.Fabric)
	part(m, "Back", V3(w, 2.2, 0.9), base * CFrame.new(0, 2.5, 1.15) * CFrame.Angles(rad(-8), 0, 0), color, M.Fabric)
	for _, s in { -1, 1 } do
		part(m, "Arm", V3(0.7, 2.4, 3), base * CFrame.new(s * (w / 2), 1.25, 0), color, M.Fabric)
	end
	-- Slumped cushions, or the sheet sagging over them.
	local count = math.max(1, math.round((w - 0.7) / 2.6))
	local each = (w - 0.7) / count
	for i = 1, count do
		local x = -(w - 0.7) / 2 + (i - 0.5) * each
		local shade = color:Lerp(Color3.new(), random:NextNumber(0.08, 0.32))
		part(m, "Cushion", V3(each - 0.1, 0.55, 2.3), base * CFrame.new(x, 1.72, -0.35) * CFrame.Angles(rad(random:NextNumber(-3, 5)), rad(random:NextNumber(-4, 4)), rad(random:NextNumber(-5, 5))), shade, M.Fabric, false)
		part(m, "Cushion", V3(each - 0.15, 1.7, 0.6), base * CFrame.new(x, 2.75, 0.55) * CFrame.Angles(rad(random:NextNumber(-20, -8)), 0, rad(random:NextNumber(-7, 7))), shade, M.Fabric, false)
	end
	for _, s in { -1, 1 } do
		local roll = part(m, "Roll", V3(3.05, 0.95, 0.95), base * CFrame.new(s * (w / 2), 2.45, 0) * CFrame.Angles(0, rad(90), 0), color, M.Fabric, false)
		roll.Shape = Enum.PartType.Cylinder
	end
	part(m, "Shadow", V3(w + 0.4, 0.14, 2.8), base * CFrame.new(0, 0.07, 0), rgb(10, 8, 6), M.Fabric, false)
	if not isSheeted then
		part(m, "Tear", V3(1.2, 0.06, 0.8), base * CFrame.new(w * 0.15, 2.03, -0.5) * CFrame.Angles(0, 0.5, 0), PAPER, M.Fabric, false)
	end
end
local function bed(base: CFrame, w: number): Model
	-- High enough off the floor to look under.
	local m = model("Bed")
	part(m, "Frame", V3(w, 0.35, 6.8), base * CFrame.new(0, 1.55, 0), DARK, M.Metal)
	part(m, "Mattress", V3(w - 0.2, 0.7, 6.5), base * CFrame.new(0, 2.05, 0) * CFrame.Angles(0, 0, rad(1.5)), rgb(96, 88, 70), M.Fabric)
	part(m, "Stain", V3(w * 0.4, 0.04, 1.9), base * CFrame.new(-0.3, 2.43, 0.6), rgb(52, 40, 27), M.Fabric, false)
	for _, z in { -3.4, 3.4 } do
		local high = if z > 0 then 4.4 else 3
		for _, s in { -1, 1 } do
			part(m, "Post", V3(0.2, high, 0.2), base * CFrame.new(s * w / 2, high / 2, z), IRON, M.CorrodedMetal)
		end
		for i = 1, 5 do
			part(m, "Bar", V3(0.1, high - 1.9, 0.1), base * CFrame.new(-w / 2 + i * w / 6, 1.7 + (high - 1.9) / 2, z), IRON, M.CorrodedMetal, false)
		end
		part(m, "Rail", V3(w, 0.16, 0.16), base * CFrame.new(0, high - 0.1, z), IRON, M.CorrodedMetal)
	end
	part(m, "Blanket", V3(w + 0.1, 0.12, 2.6), base * CFrame.new(0.15, 2.46, -1.9) * CFrame.Angles(0, rad(7), rad(-1)), CLOTH, M.Fabric, false)
	part(m, "Hem", V3(0.1, 1.1, 2.4), base * CFrame.new(w / 2 + 0.12, 1.95, -1.8) * CFrame.Angles(0, rad(6), rad(4)), CLOTH, M.Fabric, false)
	return m
end
local function wardrobe(base: CFrame): Model
	local m = model("Wardrobe")
	part(m, "Body", V3(4.2, 6.2, 2.1), base * CFrame.new(0, 3.2, 0), WOOD, M.Wood)
	part(m, "Gap", V3(0.07, 5.8, 0.05), base * CFrame.new(0, 3.3, -1.06), rgb(8, 7, 6), M.SmoothPlastic, false)
	part(m, "DoorOpen", V3(2, 5.8, 0.14), base * CFrame.new(2.1, 3.3, -1.95) * CFrame.Angles(0, rad(68), 0), WOOD, M.Wood, false)
	part(m, "Dark", V3(1.95, 5.8, 0.04), base * CFrame.new(1.05, 3.3, -1.06), rgb(9, 8, 7), M.SmoothPlastic, false)
	-- Its edge must not be in the way of something on top.
	part(m, "Crown", V3(4.6, 0.3, 2.4), base * CFrame.new(0, 6.6, 0), DARK, M.Wood, false).CanQuery = false
	return m
end
local function counter(base: CFrame, w: number, hasSink: boolean): Model
	local m = model("Counter")
	part(m, "Body", V3(w, 2.8, 2), base * CFrame.new(0, 1.4, 0), WOOD, M.Wood)
	part(m, "Top", V3(w + 0.1, 0.18, 2.2), base * CFrame.new(0, 2.88, 0), PLASTER, M.Marble)
	local count = math.floor(w / 2)
	for i = 1, count do
		local x = -w / 2 + (i - 0.5) * w / count
		local isHanging = random:NextNumber() < 0.25
		part(m, "Front", V3(w / count - 0.16, 2.2, 0.1), base * CFrame.new(x, 1.35, -1.04) * CFrame.Angles(0, 0, if isHanging then rad(9) else 0), rgb(76, 62, 44), M.Wood, false)
		part(m, "Knob", V3(0.12, 0.12, 0.12), base * CFrame.new(x + w / count * 0.32, 1.9, -1.14), BRASS, M.CorrodedMetal, false)
	end
	if hasSink then
		part(m, "Sink", V3(2.2, 0.1, 1.5), base * CFrame.new(0, 2.94, 0), rgb(40, 36, 30), M.CorrodedMetal, false)
		part(m, "Tap", V3(0.14, 0.9, 0.14), base * CFrame.new(0, 3.4, 0.7), IRON, M.CorrodedMetal, false)
		part(m, "Spout", V3(0.12, 0.12, 0.8), base * CFrame.new(0, 3.8, 0.35), IRON, M.CorrodedMetal, false)
	end
	return m
end

-- Hiding places --------------------------------------------------------------

-- A cover that moves out of the way, and something old that still has power.
local function hide(id: string, prompt: string?, label: string, cover: Model?, opened: CFrame?, place: CFrame, kind: string)
	local m = model(id, hidden)
	if cover then
		cover.Name = "Cover"
		cover.Parent = m
		cover:SetAttribute("Kind", "Cover")
		cover:SetAttribute("Prompt", prompt)
		cover:SetAttribute("Opened", opened)
		CollectionService:AddTag(cover, "Interactable")
	end
	local a = model("Appliance", m)
	a:SetAttribute("Label", label)
	a:SetAttribute("Kind", "Appliance")
	a:SetAttribute("Prompt", `Take the battery from the {label}`)
	local function p(name: string, size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
		local made = part(a, name, size, place * offset, color, material, false)
		a.PrimaryPart = a.PrimaryPart or made
	end
	if kind == "radio" then
		p("Case", V3(1.5, 1, 0.6), CFrame.new(0, 0.5, 0), rgb(70, 40, 26), M.Wood)
		p("Grille", V3(0.8, 0.7, 0.04), CFrame.new(-0.25, 0.5, -0.31), rgb(92, 78, 52), M.Fabric)
		p("Dial", V3(0.35, 0.35, 0.05), CFrame.new(0.45, 0.6, -0.31), BRASS, M.Metal)
	elseif kind == "clock" then
		p("Case", V3(0.8, 0.8, 0.35), CFrame.new(0, 0.42, 0), rgb(48, 62, 52), M.CorrodedMetal)
		p("Face", V3(0.6, 0.6, 0.03), CFrame.new(0, 0.42, -0.18), PAPER, M.SmoothPlastic)
		p("Hand", V3(0.04, 0.26, 0.03), CFrame.new(0, 0.52, -0.2), rgb(12, 10, 9), M.SmoothPlastic)
	elseif kind == "lantern" then
		p("Base", V3(0.8, 0.5, 0.8), CFrame.new(0, 0.25, 0), rgb(82, 36, 26), M.CorrodedMetal)
		p("Glass", V3(0.55, 0.6, 0.55), CFrame.new(0, 0.8, 0), rgb(80, 84, 72), M.Glass)
		p("Cap", V3(0.7, 0.18, 0.7), CFrame.new(0, 1.18, 0), rgb(82, 36, 26), M.CorrodedMetal)
	else
		p("Engine", V3(0.5, 0.45, 1.1), CFrame.new(0, 0.32, 0), rgb(40, 58, 44), M.CorrodedMetal)
		p("Cab", V3(0.52, 0.45, 0.4), CFrame.new(0, 0.7, 0.32), rgb(86, 34, 26), M.CorrodedMetal)
		p("Funnel", V3(0.16, 0.34, 0.16), CFrame.new(0, 0.7, -0.34), rgb(22, 20, 18), M.CorrodedMetal)
	end
	p("Light", V3(0.09, 0.09, 0.06), CFrame.new(0.2, 0.28, if kind == "toy train" then -0.58 else -0.35), rgb(60, 14, 10), M.SmoothPlastic)
	CollectionService:AddTag(a, "HiddenAppliance")
end

local function box(name: string, list: { { any } }): Model
	local m = Instance.new("Model")
	m.Name = name
	for i, d in list do
		local made = part(m, "Piece", d[1], d[2], d[3], d[4])
		if i == 1 then
			m.PrimaryPart = made
		end
	end
	return m
end

-- The residents' lounge ------------------------------------------------------

do
	-- Fireplace on the far wall.
	local f = at(-94.6, 0, 1053, 90) * CFrame.Angles(0, math.pi, 0)
	local m = model("Fireplace")
	part(m, "Breast", V3(9, 9, 1.4), f * CFrame.new(0, 4.5, 0.2), rgb(74, 62, 54), M.Brick)
	part(m, "Mouth", V3(4, 3.2, 0.1), f * CFrame.new(0, 1.7, -0.52), rgb(8, 7, 6), M.Slate, false)
	part(m, "Mantel", V3(7.4, 0.35, 1.5), f * CFrame.new(0, 4, -0.9), DARK, M.Wood)
	for _, s in { -1, 1 } do
		part(m, "Pillar", V3(0.8, 3.8, 0.7), f * CFrame.new(s * 2.8, 1.9, -0.75), DARK, M.Wood)
	end
	part(m, "Soot", V3(3.6, 2.4, 0.04), f * CFrame.new(0.2, 5.6, -0.52), rgb(24, 21, 18), M.Slate, false)
	part(m, "Ash", V3(4.4, 0.16, 2), f * CFrame.new(0.3, 0.08, -1.4) * CFrame.Angles(0, 0.2, 0), rgb(52, 50, 47), M.Sand, false)
	part(m, "Frame", V3(3, 2.2, 0.14), f * CFrame.new(-0.6, 6, -0.6) * CFrame.Angles(0, 0, rad(11)), BRASS, M.Wood, false)
	part(m, "Picture", V3(2.6, 1.8, 0.05), f * CFrame.new(-0.6, 6, -0.68) * CFrame.Angles(0, 0, rad(11)), rgb(30, 28, 24), M.Fabric, false)

	part(furniture, "Rug", V3(16, 0.05, 11), at(-80, 0.04, 1053, 4), rgb(58, 34, 28), M.Carpet, false)
	sofa(at(-82, 0, 1060, 0), 8, true)
	sofa(at(-83, 0, 1045, 176), 7, false)
	sofa(at(-73, 0, 1052, 82), 3.4, false)
	sofa(at(-52, 0, 1040, 200), 3.4, true)
	tableAt(at(-81, 0, 1052.6, 12), 4.4, 2.6, 1.5)
	-- A bookcase that fell against the sheeted sofa. Crouch to pass under it.
	local b = model("FallenBookcase")
	local lean = at(-66, 0, 1062, 90) * CFrame.new(0, 4.35, 0) * CFrame.Angles(rad(58), 0, 0)
	part(b, "Back", V3(7, 8.4, 0.2), lean * CFrame.new(0, 0, 0.7), DARK, M.Wood)
	for _, s in { -1, 1 } do
		part(b, "Side", V3(0.2, 8.4, 1.5), lean * CFrame.new(s * 3.5, 0, 0), WOOD, M.Wood)
	end
	for i = 0, 5 do
		part(b, "Shelf", V3(6.8, 0.18, 1.5), lean * CFrame.new(0, -4.1 + i * 1.64, 0), WOOD, M.Wood)
	end
	for _ = 1, 26 do
		part(b, "Book", V3(random:NextNumber(0.2, 0.35), 0.95, 0.7), at(-66 + random:NextNumber(-4, 6), 0.16, 1062 + random:NextNumber(-5, 5), random:NextNumber(0, 360)) * CFrame.Angles(0, 0, rad(random:NextNumber(82, 96))), rgb(random:NextInteger(36, 80), random:NextInteger(30, 48), random:NextInteger(24, 40)), M.Fabric, false)
	end
	-- Piano, with the lid shut on something.
	local p = at(-57, 0, 1072.2, 0)
	local piano = model("Piano")
	part(piano, "Body", V3(6.4, 4.6, 1.8), p * CFrame.new(0, 2.3, 0.3), DARK, M.Wood)
	part(piano, "Shelf", V3(6.2, 0.4, 1.4), p * CFrame.new(0, 2.5, -1.1), DARK, M.Wood)
	part(piano, "Keys", V3(5.6, 0.1, 0.9), p * CFrame.new(0, 2.74, -1.1), rgb(112, 104, 84), M.SmoothPlastic, false)
	for _, s in { -1, 1 } do
		part(piano, "Leg", V3(0.35, 2.4, 0.35), p * CFrame.new(s * 2.8, 1.2, -1.5), DARK, M.Wood)
	end
	toppled(at(-58, 0, 1067.4, 40))
	hide("Piano", "Lift the piano lid", "alarm clock", box("Lid", { { V3(6.4, 0.2, 1.9), p * CFrame.new(0, 4.72, 0.3), WOOD, M.Wood } }), CFrame.new(0, 0.95, 0.75) * CFrame.Angles(rad(68), 0, 0), p * CFrame.new(1.4, 4.62, 0.35), "clock")
	-- Grandfather clock.
	local c = at(-93.4, 0, 1071.2, 315)
	local clock = model("GrandfatherClock")
	part(clock, "Foot", V3(2.2, 1.2, 1.4), c * CFrame.new(0, 0.6, 0), DARK, M.Wood)
	part(clock, "Back", V3(1.7, 4, 0.15), c * CFrame.new(0, 3.2, 0.55), DARK, M.Wood)
	for _, s in { -1, 1 } do
		part(clock, "Side", V3(0.15, 4, 1.2), c * CFrame.new(s * 0.85, 3.2, 0), DARK, M.Wood)
	end
	part(clock, "Head", V3(2.2, 2.2, 1.5), c * CFrame.new(0, 6.3, 0), DARK, M.Wood)
	part(clock, "Face", V3(1.6, 1.6, 0.05), c * CFrame.new(0, 6.3, -0.77), PAPER, M.SmoothPlastic, false)
	part(clock, "Hand", V3(0.07, 0.62, 0.04), c * CFrame.new(0.1, 6.55, -0.81) * CFrame.Angles(0, 0, rad(-32)), rgb(14, 12, 10), M.SmoothPlastic, false)
	part(clock, "Hand", V3(0.07, 0.48, 0.04), c * CFrame.new(0.18, 6.3, -0.81) * CFrame.Angles(0, 0, rad(-78)), rgb(14, 12, 10), M.SmoothPlastic, false)
	hide("Clock", "Open the clock", "lantern", box("Door", { { V3(1.6, 3.9, 0.14), c * CFrame.new(0, 3.2, -0.6), WOOD, M.Wood } }), CFrame.new(-0.75, 0, -0.75) * CFrame.Angles(0, rad(105), 0), c * CFrame.new(0, 1.22, 0), "lantern")
	-- One lamp that still tries.
	local l = at(-91, 0, 1044, 0)
	part(lights, "Pole", V3(0.18, 5, 0.18), l * CFrame.new(0, 2.5, 0), BRASS, M.CorrodedMetal)
	part(lights, "Foot", V3(1.3, 0.2, 1.3), l * CFrame.new(0, 0.1, 0), BRASS, M.CorrodedMetal)
	local shade = part(lights, "Shade", V3(1.8, 1.3, 1.8), l * CFrame.new(0, 5.4, 0) * CFrame.Angles(0, 0, rad(9)), rgb(150, 104, 58), M.Neon, false)
	local glow = Instance.new("PointLight")
	glow.Color, glow.Brightness, glow.Range, glow.Shadows = rgb(255, 176, 98), 0.55, 15, true
	glow.Parent = shade
	CollectionService:AddTag(shade, "FailingLight")
end

-- The shared kitchen ---------------------------------------------------------

do
	counter(at(-79, 0, 1075.7, 180), 14, true)
	tableAt(at(-70, 0, 1086, 3), 12, 3.4, 2.7)
	for i, x in { -74.5, -71, -67, -64.8 } do
		if i % 2 == 1 then
			chair(at(x, 0, 1083.6, 180 + i * 9))
		else
			toppled(at(x, 0, 1090, i * 40))
		end
	end
	for i = 1, 6 do
		part(furniture, "Plate", V3(0.9, 0.06, 0.9), at(-75.5 + i * 1.7, 2.84, 1086 + (i % 2 - 0.5) * 1.8, i * 30), ENAMEL, M.SmoothPlastic, false)
	end
	-- Stove, and an icebox in the corner.
	local s = at(-48, 0, 1080, 90)
	local stove = model("Stove")
	part(stove, "Body", V3(4, 3, 2.4), s * CFrame.new(0, 1.7, 0), IRON, M.CorrodedMetal)
	part(stove, "Pipe", V3(0.7, 6, 0.7), s * CFrame.new(1.2, 6, 0.7), IRON, M.CorrodedMetal)
	part(stove, "Pot", V3(1.2, 0.9, 1.2), s * CFrame.new(-0.9, 3.65, 0), rgb(58, 54, 50), M.CorrodedMetal)
	local i = at(-48.2, 0, 1092.8, 90)
	local ice = model("Icebox")
	part(ice, "Back", V3(3, 5.4, 0.2), i * CFrame.new(0, 2.8, 1.1), ENAMEL, M.CorrodedMetal)
	part(ice, "Top", V3(3, 0.2, 2.2), i * CFrame.new(0, 5.4, 0), ENAMEL, M.CorrodedMetal)
	part(ice, "Bottom", V3(3, 0.4, 2.2), i * CFrame.new(0, 0.2, 0), ENAMEL, M.CorrodedMetal)
	part(ice, "Shelf", V3(2.8, 0.1, 1.9), i * CFrame.new(0, 2.9, 0.1), IRON, M.CorrodedMetal)
	for _, side in { -1, 1 } do
		part(ice, "Side", V3(0.2, 5.2, 2.2), i * CFrame.new(side * 1.45, 2.8, 0), ENAMEL, M.CorrodedMetal)
	end
	hide("Icebox", "Open the icebox", "radio", box("Door", { { V3(3, 5.1, 0.22), i * CFrame.new(0, 2.85, -1.15), ENAMEL, M.CorrodedMetal }, { V3(0.16, 0.9, 0.16), i * CFrame.new(1.1, 3, -1.35), BRASS, M.CorrodedMetal } }), CFrame.new(-1.5, 0, -1.4) * CFrame.Angles(0, rad(100), 0), i * CFrame.new(0.2, 2.96, 0.15), "radio")
	-- A cupboard with no back stands over the hole into flat B.
	local k = at(-94.4, 0, 1088, 90) * CFrame.Angles(0, math.pi, 0)
	local cup = model("CupboardOverHole")
	for _, side in { -1, 1 } do
		part(cup, "Side", V3(0.2, 7, 1.8), k * CFrame.new(side * 2.1, 3.5, 0), WOOD, M.Wood)
	end
	part(cup, "Top", V3(4.4, 0.2, 1.9), k * CFrame.new(0, 7, 0), WOOD, M.Wood)
	part(cup, "Shelf", V3(4.2, 0.18, 1.7), k * CFrame.new(0, 4.15, 0), WOOD, M.Wood)
	part(cup, "Shelf", V3(4.2, 0.18, 1.7), k * CFrame.new(0, 5.6, 0), WOOD, M.Wood)
	part(cup, "Back", V3(4.2, 2.8, 0.1), k * CFrame.new(0, 5.6, 0.8), DARK, M.Wood)
	part(cup, "DoorHanging", V3(2, 3.6, 0.12), k * CFrame.new(2.9, 1.9, -1.5) * CFrame.Angles(0, rad(-62), rad(6)), WOOD, M.Wood, false)
	for n = 1, 7 do
		part(cup, "Jar", V3(0.45, 0.7, 0.45), k * CFrame.new(-1.8 + n * 0.5, if n % 2 == 0 then 4.6 else 6.05, 0.1), rgb(62, 66, 54), M.Glass, false)
	end
end

-- Flat A ---------------------------------------------------------------------

do
	-- Dinner was on the table.
	tableAt(at(-137, 0, 1044, 6), 6, 3.6, 2.7)
	chair(at(-139, 0, 1041, 186))
	chair(at(-135, 0, 1041.3, 170))
	chair(at(-138.6, 0, 1047, 8))
	toppled(at(-133.4, 0, 1049, 70))
	for i, x in { -139, -135.4, -138.6, -135 } do
		local z = if i < 3 then 1042.9 else 1045.2
		part(furniture, "Plate", V3(0.95, 0.06, 0.95), at(x, 2.84, z, 6), ENAMEL, M.SmoothPlastic, false)
		part(furniture, "Food", V3(0.4, 0.12, 0.36), at(x + 0.05, 2.9, z, 40), rgb(26, 30, 20), M.Grass, false)
	end
	sofa(at(-128, 0, 1061, 0), 6, false)
	-- A shape under a sheet.
	local tv = at(-145.6, 0, 1060.6, 310)
	local sheet = sheeted("Sheet", tv, 3.2, 3.4, 2.4)
	sheet.PrimaryPart = sheet:FindFirstChild("Sheet") :: BasePart
	local stand = model("Stand")
	part(stand, "Stand", V3(2.6, 1.7, 1.8), tv * CFrame.new(0, 0.85, 0), WOOD, M.Wood)
	hide("Sheet", "Pull off the dust sheet", "radio", sheet, CFrame.new(2.9, -1.62, -1.1) * CFrame.Angles(0, 0.6, rad(88)), tv * CFrame.new(0, 1.72, 0), "radio")
	-- Kitchen, with an oven.
	counter(at(-109.5, 0, 1035.6, 180), 9, true)
	local o = at(-98, 0, 1042, 90)
	local oven = model("Oven")
	part(oven, "Back", V3(3.2, 3, 0.2), o * CFrame.new(0, 1.6, 1.1), ENAMEL, M.CorrodedMetal)
	part(oven, "Top", V3(3.2, 0.3, 2.4), o * CFrame.new(0, 3.1, 0), IRON, M.CorrodedMetal)
	part(oven, "Bottom", V3(3.2, 1, 2.4), o * CFrame.new(0, 0.5, 0), ENAMEL, M.CorrodedMetal)
	for _, side in { -1, 1 } do
		part(oven, "Side", V3(0.3, 2.2, 2.4), o * CFrame.new(side * 1.45, 2, 0), ENAMEL, M.CorrodedMetal)
	end
	part(oven, "Inside", V3(2.6, 0.1, 2.1), o * CFrame.new(0, 1.06, 0.1), rgb(20, 18, 16), M.CorrodedMetal)
	hide("Oven", "Open the oven", "alarm clock", box("Door", { { V3(2.6, 1.9, 0.18), o * CFrame.new(0, 1.98, -1.18), IRON, M.CorrodedMetal }, { V3(2, 0.14, 0.14), o * CFrame.new(0, 2.65, -1.36), BRASS, M.CorrodedMetal } }), CFrame.new(0, -0.95, -0.9) * CFrame.Angles(rad(-88), 0, 0), o * CFrame.new(-0.5, 1.12, 0.4), "clock")
	tableAt(at(-110, 0, 1045, 20), 3.4, 2.6, 2.7)
	-- Bedroom. Something is pushed far under the bed.
	bed(at(-103, 0, 1059.4, 90), 5)
	wardrobe(at(-114, 0, 1063.2, 0))
	tableAt(at(-98, 0, 1053.4, 0), 1.8, 1.8, 1.8)
	hide("UnderBed", nil, "toy train", nil, nil, at(-102.4, 0.05, 1057.9, 60), "toy train")
end

-- Flat B ---------------------------------------------------------------------

do
	sofa(at(-146, 0, 1084, 270), 5, false)
	sofa(at(-134, 0, 1093.4, 0), 3.4, true)
	tableAt(at(-139, 0, 1082, 35), 3.6, 2.4, 1.5)
	-- The ceiling came down across the room.
	for i = 1, 5 do
		part(wreck, "Beam", V3(0.9, 0.9, 17), at(-138 + i * 2.6, 4.6 + (i % 2) * 0.3, 1074 + i * 0.4, 20 + i * 7) * CFrame.Angles(rad(-24 + i * 2), 0, rad(i * 11)), DARK, M.Wood, i ~= 3)
	end
	part(wreck, "Slab", V3(6, 0.4, 5), at(-132, 4.9, 1073, 14) * CFrame.Angles(rad(14), 0, rad(-9)), PLASTER, M.Concrete)
	-- Kitchen, with a loose board.
	counter(at(-108, 0, 1066.6, 180), 9, true)
	toppled(at(-116, 0, 1078, 200))
	local h = at(-103, 0, 1075, 12)
	part(furniture, "Pit", V3(2.4, 0.05, 1.5), h * CFrame.new(0, 0.08, 0), rgb(7, 6, 5), M.Slate, false)
	for _, side in { -1, 1 } do
		part(furniture, "Edge", V3(2.6, 0.2, 0.16), h * CFrame.new(0, 0.1, side * 0.8), DARK, M.Wood, false)
	end
	hide("Floorboard", "Lift the loose boards", "lantern", box("Boards", { { V3(2.8, 0.16, 0.8), h * CFrame.new(0, 0.2, -0.42) * CFrame.Angles(0, 0.04, 0.02), WOOD, M.Wood }, { V3(2.7, 0.16, 0.8), h * CFrame.new(0.1, 0.2, 0.44) * CFrame.Angles(0, -0.05, -0.02), WOOD, M.Wood } }), CFrame.new(0.4, 0.9, 2.1) * CFrame.Angles(rad(52), 0.2, 0), h * CFrame.new(-0.3, 0.1, 0) * CFrame.Angles(0, 0, rad(84)), "lantern")
	-- Children's bedroom. The hole in the wall comes out beside the far bed.
	bed(at(-111, 0, 1092, 270), 3)
	bed(at(-103, 0, 1084.8, 90), 3)
	local w = at(-117.6, 0, 1084.4, 270)
	wardrobe(w)
	hide("Wardrobe", "Move the suitcase", "toy train", box("Case", { { V3(2.4, 1.6, 0.8), w * CFrame.new(-0.2, 7.55, -1.1), rgb(70, 48, 32), M.Leather }, { V3(0.7, 0.14, 0.2), w * CFrame.new(-0.2, 8.4, -1.1), DARK, M.Leather } }), CFrame.new(-1.9, 0, 0.3) * CFrame.Angles(0, rad(74), 0), w * CFrame.new(-0.1, 6.76, -0.35), "toy train")
end

-- Fallen ceilings in the corridors: only a crouching person fits under -------

for _, d in { { -154, 1074, 0 }, { -108, 1100, 90 }, { 154, 1086, 0 }, { 28, 1176, 90 }, { -23, 1030, 90 } } do
	local base = at(d[1], 0, d[2], d[3])
	local block = part(wreck, "Blocker", V3(7, H - 3.6, 1.6), base * CFrame.new(0, 3.6 + (H - 3.6) / 2, 0), rgb(30, 26, 22), M.Concrete)
	block.Transparency = 1
	-- Without this, someone standing is squeezed down and through.
	local duck = part(wreck, "Duck", V3(7, 0.65, 1), base * CFrame.new(0, 3.275, 0), DARK, M.Wood)
	duck.Transparency = 1
	part(wreck, "Beam", V3(8.6, 1, 1), base * CFrame.new(0, 4.2, -0.5) * CFrame.Angles(0, rad(6), rad(3)), DARK, M.Wood, false)
	part(wreck, "Beam", V3(9, 0.8, 0.9), base * CFrame.new(0, 6.1, 0.5) * CFrame.Angles(0, rad(-9), rad(-17)), DARK, M.Wood, false)
	part(wreck, "Beam", V3(8.4, 0.8, 0.8), base * CFrame.new(0, 7.4, -0.3) * CFrame.Angles(0, rad(4), rad(13)), DARK, M.Wood, false)
	for i = 1, 9 do
		part(wreck, "Slab", V3(random:NextNumber(1.6, 3.2), random:NextNumber(1.2, 2.6), 0.3), base * CFrame.new(random:NextNumber(-2.8, 2.8), random:NextNumber(5.2, 8.6), random:NextNumber(-0.9, 0.9)) * CFrame.Angles(random:NextNumber(-0.7, 0.7), random:NextNumber(-0.4, 0.4), random:NextNumber(-1, 1)), PLASTER, M.Concrete, false)
	end
	for i = 1, 10 do
		part(wreck, "Lath", V3(0.18, random:NextNumber(0.7, 1.7), 0.07), base * CFrame.new(-3.3 + i * 0.6, 3.95 - random:NextNumber(0, 0.4), random:NextNumber(-0.8, 0.8)) * CFrame.Angles(random:NextNumber(-0.3, 0.3), 0, random:NextNumber(-0.4, 0.4)), WOOD, M.Wood, false)
	end
	for _, s in { -1, 1 } do
		for _ = 1, 5 do
			part(wreck, "Rubble", V3(random:NextNumber(0.5, 1.3), random:NextNumber(0.3, 0.9), random:NextNumber(0.5, 1.2)), base * CFrame.new(s * random:NextNumber(2.4, 3.2), 0.25, random:NextNumber(-2.4, 2.4)) * CFrame.Angles(random:NextNumber(-0.4, 0.4), random:NextNumber(0, 3), random:NextNumber(-0.4, 0.4)), PLASTER, M.Concrete, false)
		end
	end
end

-- Cobwebs, stains and litter everywhere --------------------------------------

local function picture(parent: Instance, art: string, size: Vector3, cframe: CFrame, faces: { Enum.NormalId }, tint: number)
	local p = part(parent, art, size, cframe, PLASTER, M.SmoothPlastic, false)
	p.Transparency = 1
	p.CastShadow = false
	p.CanQuery = false
	p.CanTouch = false
	for _, face in faces do
		local decal = Instance.new("Decal")
		decal.Name = art
		decal.Face = face
		decal.Transparency = tint
		decal:SetAttribute("Art", art)
		decal.Parent = p
	end
end
local BOTH = { Enum.NormalId.Front, Enum.NormalId.Back }

-- Doorways: a web in one upper corner of most of them.
for _, casing in floor.Frames:GetChildren() do
	if casing.Name == "Casing" and casing.Size.Y > 5 and random:NextNumber() < 0.42 then
		local size = random:NextNumber(1.8, 3.2)
		local inward = casing.CFrame * CFrame.new(0, casing.Size.Y / 2 - 0.3 - size / 2, random:NextNumber(-0.4, 0.4))
		-- Towards the middle of the opening, whichever side this casing is on.
		for _, s in { -1, 1 } do
			local point = inward * CFrame.new(s * (size / 2 + 0.1), 0, 0)
			local hits = workspace:GetPartBoundsInBox(point, V3(0.2, 0.2, 0.2))
			local isClear = true
			for _, hit in hits do
				if hit.Name == "Wall" then
					isClear = false
				end
			end
			if isClear then
				-- The picture hangs from its top left corner, seen from the front.
				picture(webs, if random:NextNumber() < 0.5 then "cobweb" else "cobweb2", V3(size, size, 0.03), point * (if s > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity), { Enum.NormalId.Front }, 0.1)
				picture(webs, if random:NextNumber() < 0.5 then "cobweb" else "cobweb2", V3(size, size, 0.03), point * (if s > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity) * CFrame.Angles(0, 0, -math.pi / 2), { Enum.NormalId.Back }, 0.1)
				break
			end
		end
	end
end
-- Walls: webs where they meet the ceiling, damp from above, mould below.
for _, wall in floor.Walls:GetChildren() do
	local long = wall.Size.X
	if wall.Size.Y < 8.5 or long < 3 then
		continue
	end
	for _, side in { -1, 1 } do
		local face = wall.CFrame * CFrame.new(0, 0, side * 0.52) * (if side > 0 then CFrame.Angles(0, math.pi, 0) else CFrame.identity)
		for _ = 1, math.max(1, math.floor(long / 13)) do
			local x = random:NextNumber(-long / 2 + 1.5, long / 2 - 1.5)
			local kind = random:NextNumber()
			if kind < 0.4 then
				local w = math.min(random:NextNumber(3, 6), long - 1)
				picture(stains, "damp", V3(w, 5, 0.02), face * CFrame.new(math.clamp(x, -long / 2 + w / 2, long / 2 - w / 2), 2, 0), { Enum.NormalId.Front }, random:NextNumber(0, 0.25))
			elseif kind < 0.75 then
				local w = math.min(random:NextNumber(3, 6), long - 1)
				picture(stains, "mould", V3(w, w, 0.02), face * CFrame.new(math.clamp(x, -long / 2 + w / 2, long / 2 - w / 2), random:NextNumber(-2.2, 1), 0), { Enum.NormalId.Front }, random:NextNumber(0, 0.2))
			end
		end
		if random:NextNumber() < 0.55 then
			-- Standing out from the wall at one end, from the wall across to it.
			local size = random:NextNumber(1.8, 3.4)
			local s = if random:NextNumber() < 0.5 then -1 else 1
			picture(webs, "cobweb", V3(size, size, 0.03), face * CFrame.new(s * (long / 2 - 0.55 - size / 2), H / 2 - size / 2, -random:NextNumber(0.4, 1.2)) * CFrame.Angles(0, rad(s * 12), 0) * (if s < 0 then CFrame.Angles(0, 0, math.pi / 2) else CFrame.identity), { Enum.NormalId.Front }, 0.05)
		end
	end
end
-- Litter on every floor.
local AREAS = { { -157, 1027, 157, 1033, 46 }, { -157, 1035, -151, 1179, 22 }, { 151, 1035, 157, 1179, 22 }, { -149, 1097, -46, 1103, 18 }, { 46, 1097, 149, 1103, 18 }, { -149, 1173, 149, 1179, 40 }, { -44, 1061, 44, 1069, 16 }, { -44, 1131, 44, 1139, 16 }, { -44, 1061, -36, 1139, 12 }, { 36, 1061, 44, 1139, 12 }, { -95, 1035, -46, 1095, 46 }, { -149, 1035, -97, 1095, 50 }, { -149, 1105, -46, 1171, 40 }, { 46, 1035, 149, 1171, 60 }, { 51, 1181, 149, 1231, 26 }, { -44, 1035, 44, 1059, 10 } }
for _, a in AREAS do
	for _ = 1, a[5] do
		local x, z = random:NextNumber(a[1], a[3]), random:NextNumber(a[2], a[4])
		local spin = random:NextNumber(0, 360)
		local kind = random:NextNumber()
		if kind < 0.35 then
			part(litter, "Paper", V3(0.75, 0.02, 1.05), at(x, 0.08, z, spin) * CFrame.Angles(0, 0, random:NextNumber(-0.04, 0.04)), PAPER:Lerp(DARK, random:NextNumber(0, 0.4)), M.SmoothPlastic, false)
		elseif kind < 0.65 then
			part(litter, "Plaster", V3(random:NextNumber(0.3, 1.1), random:NextNumber(0.1, 0.3), random:NextNumber(0.3, 0.9)), at(x, 0.1, z, spin) * CFrame.Angles(random:NextNumber(-0.2, 0.2), 0, random:NextNumber(-0.2, 0.2)), PLASTER, M.Concrete, false)
		elseif kind < 0.9 then
			part(litter, "Plank", V3(random:NextNumber(1.4, 3.6), 0.12, 0.45), at(x, 0.1, z, spin) * CFrame.Angles(0, 0, random:NextNumber(-0.05, 0.05)), WOOD:Lerp(DARK, random:NextNumber()), M.Wood, false)
		else
			part(litter, "Glass", V3(0.4, 0.03, 0.25), at(x, 0.08, z, spin), rgb(96, 104, 98), M.Glass, false)
		end
	end
end
-- A cold light far up in the courtyard, and two corridor lamps that still try.
local sky = part(lights, "SkyGlow", V3(1, 1, 1), at(0, 26, 1100), PLASTER, M.SmoothPlastic, false)
sky.Transparency = 1
local cold = Instance.new("PointLight")
cold.Color, cold.Brightness, cold.Range, cold.Shadows = rgb(150, 176, 168), 0.8, 52, true
cold.Parent = sky

return function()
	return "built"
end
