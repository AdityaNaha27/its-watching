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
	local p = at(-50.4, 0, 1072.2, 0)
	local piano = model("Piano")
	part(piano, "Body", V3(6.4, 4.6, 1.8), p * CFrame.new(0, 2.3, 0.3), DARK, M.Wood)
	part(piano, "Shelf", V3(6.2, 0.4, 1.4), p * CFrame.new(0, 2.5, -1.1), DARK, M.Wood)
	part(piano, "Keys", V3(5.6, 0.1, 0.9), p * CFrame.new(0, 2.74, -1.1), rgb(112, 104, 84), M.SmoothPlastic, false)
	for _, s in { -1, 1 } do
		part(piano, "Leg", V3(0.35, 2.4, 0.35), p * CFrame.new(s * 2.8, 1.2, -1.5), DARK, M.Wood)
	end
	toppled(at(-52, 0, 1067.4, 40))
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
	sofa(at(-146, 0, 1089.4, 270), 5, false)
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

-- The other rooms ------------------------------------------------------------

-- Every hiding place belongs to a part of the floor, and the batteries are
-- spread over those parts.
for _, place in hidden:GetChildren() do
	place:SetAttribute("Zone", "SouthWest")
end
local function zone(id: string, name: string)
	(hidden:FindFirstChild(id) :: Instance):SetAttribute("Zone", name)
end
local function pipe(parent: Instance, base: CFrame, long: number, thick: number, color: Color3, isSolid: boolean?): Part
	-- Lies along its own X.
	local p = part(parent, "Pipe", V3(long, thick, thick), base, color, M.CorrodedMetal, isSolid)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local UP = CFrame.Angles(0, 0, math.pi / 2)
local function papers(base: CFrame, high: number)
	-- A leaning pile of old newspapers.
	local m = model("Newspapers")
	local y = 0
	while y < high do
		local thick = random:NextNumber(0.5, 0.9)
		part(m, "Pile", V3(1.5, thick, 1.1), base * CFrame.new(random:NextNumber(-0.09, 0.09), y + thick / 2, random:NextNumber(-0.09, 0.09)) * CFrame.Angles(0, random:NextNumber(-0.14, 0.14), 0), PAPER:Lerp(DARK, random:NextNumber(0.15, 0.5)), M.Fabric)
		y += thick
	end
end
local function crate(base: CFrame, size: number)
	local m = model("Crate")
	part(m, "Box", V3(size, size * 0.8, size), base * CFrame.new(0, size * 0.4, 0), WOOD, M.WoodPlanks)
	for _, y in { 0.1, size * 0.8 - 0.1 } do
		part(m, "Slat", V3(size + 0.08, 0.2, size + 0.08), base * CFrame.new(0, y, 0), DARK, M.Wood, false)
	end
end
local function shelves(base: CFrame, w: number, high: number)
	local m = model("Shelves")
	for _, s in { -1, 1 } do
		part(m, "Side", V3(0.2, high, 1.4), base * CFrame.new(s * w / 2, high / 2, 0), DARK, M.Wood)
	end
	for y = 0.4, high, 1.7 do
		part(m, "Shelf", V3(w, 0.15, 1.4), base * CFrame.new(0, y, 0), WOOD, M.Wood)
		for _ = 1, math.floor(w / 1.6) do
			if random:NextNumber() < 0.6 then
				local tall = random:NextNumber(0.4, 1.1)
				part(m, "Thing", V3(random:NextNumber(0.4, 1), tall, 0.8), base * CFrame.new(random:NextNumber(-w / 2 + 0.6, w / 2 - 0.6), y + 0.08 + tall / 2, 0), ENAMEL:Lerp(WOOD, random:NextNumber()), M.CorrodedMetal, false)
			end
		end
	end
end
local function frame(base: CFrame, w: number, high: number, tilt: number)
	local m = model("Picture")
	local c = base * CFrame.Angles(0, 0, rad(tilt))
	part(m, "Frame", V3(w, high, 0.14), c, DARK, M.Wood, false)
	part(m, "Canvas", V3(w - 0.3, high - 0.3, 0.05), c * CFrame.new(0, 0, -0.07), rgb(40, 36, 30), M.Fabric, false)
end
local function bath(base: CFrame)
	local m = model("Bath")
	part(m, "Bottom", V3(2.4, 0.4, 5.2), base * CFrame.new(0, 0.6, 0), ENAMEL, M.CorrodedMetal)
	for _, s in { -1, 1 } do
		part(m, "Side", V3(0.25, 1.7, 5.2), base * CFrame.new(s * 1.2, 1.4, 0), ENAMEL, M.CorrodedMetal)
		part(m, "End", V3(2.4, 1.7, 0.25), base * CFrame.new(0, 1.4, s * 2.5), ENAMEL, M.CorrodedMetal)
	end
	part(m, "Scum", V3(2.2, 0.05, 4.8), base * CFrame.new(0, 1.3, 0), rgb(24, 26, 18), M.Slate, false)
end
local function basin(base: CFrame)
	local m = model("Basin")
	part(m, "Bowl", V3(1.9, 0.7, 1.4), base * CFrame.new(0, 2.6, 0), ENAMEL, M.CorrodedMetal)
	part(m, "Leg", V3(0.5, 2.3, 0.5), base * CFrame.new(0, 1.15, 0.2), ENAMEL, M.CorrodedMetal)
	part(m, "Mirror", V3(1.7, 2.2, 0.08), base * CFrame.new(0, 5, 0.62), rgb(26, 28, 26), M.Slate, false)
end
local function lamp(base: CFrame, color: Color3)
	-- A bulb on a wire that still tries.
	part(lights, "Wire", V3(0.06, 2, 0.06), base * CFrame.new(0, H - 1, 0), DARK, M.Fabric, false)
	local bulb = part(lights, "Bulb", V3(0.5, 0.6, 0.5), base * CFrame.new(0, H - 2.2, 0), color, M.Neon, false)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = color, 0.5, 14, false
	light.Parent = bulb
	CollectionService:AddTag(bulb, "FailingLight")
end
-- A box with a lid, and something in it. `raise` is how far off its bottom.
local function chest(id: string, prompt: string, label: string, kind: string, base: CFrame, size: Vector3, raise: number, color: Color3, material: Enum.Material)
	local w, h, d = size.X, size.Y, size.Z
	local m = model(id)
	part(m, "Bottom", V3(w, 0.2, d), base * CFrame.new(0, 0.1, 0), color, material)
	part(m, "Filling", V3(w - 0.4, raise, d - 0.4), base * CFrame.new(0, raise / 2, 0), CLOTH, M.Fabric)
	for _, s in { -1, 1 } do
		part(m, "Side", V3(0.2, h, d), base * CFrame.new(s * (w / 2 - 0.1), h / 2, 0), color, material)
		part(m, "Long", V3(w, h, 0.2), base * CFrame.new(0, h / 2, s * (d / 2 - 0.1)), color, material)
	end
	hide(id, prompt, label, box("Lid", { { V3(w + 0.1, 0.2, d + 0.1), base * CFrame.new(0, h + 0.1, 0), color, material }, { V3(0.5, 0.3, 0.12), base * CFrame.new(0, h - 0.05, -d / 2 - 0.08), BRASS, M.CorrodedMetal } }), CFrame.new(0, d / 2, d / 2) * CFrame.Angles(rad(80), 0, 0), base * CFrame.new(0, raise, 0), kind)
end

-- Flat C: someone who never threw a newspaper away.
do
	for _, p in { { -147.5, 1121, 5 }, { -147.4, 1116, 6.4 }, { -145.4, 1121.4, 3.4 }, { -138, 1121.4, 6 }, { -136.2, 1121.5, 4 }, { -119, 1106, 6.6 }, { -119, 1108.2, 5 }, { -121, 1106, 3.6 }, { -118, 1118, 4.4 }, { -118.2, 1120.4, 7 }, { -130, 1113, 2 }, { -146, 1106, 5 } } do
		papers(at(p[1], 0, p[2], random:NextNumber(60, 120)), p[3])
	end
	sofa(at(-129, 0, 1119.6, 0), 5, false)
	tableAt(at(-137, 0, 1112, 20), 3.4, 2.4, 1.5)
	toppled(at(-140, 0, 1109, 130))
	bed(at(-146, 0, 1133.6, 270), 4)
	papers(at(-134, 0, 1136, 0), 5)
	papers(at(-134, 0, 1134.6, 0), 3)
	counter(at(-125, 0, 1136.4, 0), 9, true)
	tableAt(at(-128, 0, 1127.6, 8), 2.6, 2.4, 2.7)
	local n = at(-147.4, 0, 1118.6, 270)
	hide("Newspapers", "Drag the pile aside", "alarm clock", box("Pile", { { V3(1.7, 1.1, 1), n * CFrame.new(0, 0.55, -1), PAPER:Lerp(DARK, 0.3), M.Fabric }, { V3(1.6, 0.8, 1), n * CFrame.new(0.08, 1.5, -1), PAPER:Lerp(DARK, 0.45), M.Fabric } }), CFrame.new(1.1, 0, -1.6) * CFrame.Angles(0, rad(38), 0), n * CFrame.new(0, 0.05, 0.1), "clock")
	zone("Newspapers", "NorthWest")
end

-- Flat E: one chair, one plate, one bird.
do
	tableAt(at(-92, 0, 1113, 0), 3, 2.6, 2.7)
	chair(at(-92, 0, 1111, 180))
	part(furniture, "Plate", V3(0.95, 0.06, 0.95), at(-92, 2.84, 1112.6, 6), ENAMEL, M.SmoothPlastic, false)
	sofa(at(-112.6, 0, 1113, 270), 3.4, true)
	part(furniture, "Rug", V3(9, 0.05, 7), at(-104, 0.04, 1114, 6), rgb(48, 40, 30), M.Carpet, false)
	for i = 1, 3 do
		frame(at(-105.4 + i * 3, 5.6, 1122.4, 0) * CFrame.new(0, i % 2 * 0.3, 0), 1.6, 2, i * 7 - 16)
	end
	bed(at(-101.6, 0, 1127, 90), 3)
	wardrobe(at(-113, 0, 1125, 180))
	counter(at(-86, 0, 1136.4, 0), 6, true)
	-- The cage stands under its cloth.
	local b = at(-114, 0, 1120, 0)
	tableAt(b, 2.2, 2.2, 2.4)
	local cage = model("Birdcage")
	part(cage, "Tray", V3(1.7, 0.12, 1.7), b * CFrame.new(0, 2.56, 0), BRASS, M.CorrodedMetal, false)
	part(cage, "Roof", V3(1.7, 0.12, 1.7), b * CFrame.new(0, 4.7, 0), BRASS, M.CorrodedMetal, false)
	for i = 0, 5 do
		for _, s in { -1, 1 } do
			local x = -0.8 + i * 0.32
			local one = part(cage, "Bar", V3(0.05, 2.1, 0.05), b * CFrame.new(x, 3.62, s * 0.8), BRASS, M.CorrodedMetal, false)
			local two = part(cage, "Bar", V3(0.05, 2.1, 0.05), b * CFrame.new(s * 0.8, 3.62, x), BRASS, M.CorrodedMetal, false)
			one.CanQuery, two.CanQuery = false, false
		end
	end
	hide("Birdcage", "Pull off the cloth", "lantern", box("Cloth", { { V3(1.95, 2.4, 1.95), b * CFrame.new(0, 3.75, 0), SHEET, M.Fabric } }), CFrame.new(-2.5, -2.7, -0.4) * CFrame.Angles(0, 0.5, rad(86)), b * CFrame.new(0, 2.62, 0), "lantern")
	zone("Birdcage", "NorthWest")
end

-- Flat D: a painter. Every canvas has been turned to face the wall.
do
	for i, p in { { -147, 1141.4, 200 }, { -139, 1141, 170 }, { -122, 1153, 310 } } do
		local e = at(p[1], 0, p[2], p[3])
		local m = model("Easel")
		for _, s in { -1, 1 } do
			part(m, "Leg", V3(0.16, 6, 0.16), e * CFrame.new(s * 0.9, 2.9, 0) * CFrame.Angles(rad(-9), 0, rad(s * 8)), WOOD, M.Wood, false)
		end
		part(m, "Leg", V3(0.16, 5.6, 0.16), e * CFrame.new(0, 2.7, 1.1) * CFrame.Angles(rad(16), 0, 0), WOOD, M.Wood, false)
		part(m, "Ledge", V3(2.6, 0.14, 0.5), e * CFrame.new(0, 2.3, -0.2), WOOD, M.Wood, false)
		if i ~= 2 then
			part(m, "Canvas", V3(2.8, 3.2, 0.14), e * CFrame.new(0, 4, -0.1) * CFrame.Angles(rad(-9), 0, 0), SHEET, M.Fabric)
		end
	end
	for i = 0, 6 do
		local big = random:NextNumber(2.2, 3.8)
		part(furniture, "Canvas", V3(big, big * 1.1, 0.14), at(-133 + i * 1.3, big * 0.53, 1139.4 + (i % 3) * 0.3, 0) * CFrame.Angles(rad(9), 0, 0), WOOD:Lerp(SHEET, 0.5), M.Fabric)
	end
	for _ = 1, 16 do
		part(furniture, "Splash", V3(random:NextNumber(0.2, 0.9), 0.03, random:NextNumber(0.2, 0.7)), at(random:NextNumber(-148, -119), 0.05, random:NextNumber(1140, 1155), random:NextNumber(0, 360)), rgb(random:NextInteger(16, 60), random:NextInteger(16, 34), 20), M.SmoothPlastic, false)
	end
	tableAt(at(-131, 0, 1149, 15), 4, 2.6, 2.7)
	bed(at(-146, 0, 1166, 270), 4)
	counter(at(-124, 0, 1170.4, 0), 8, true)
	toppled(at(-127, 0, 1163, 60))
end

-- Flat F: only crawling gets anyone in here. Somebody lived in it.
do
	for i = 0, 6 do
		part(furniture, "Tin", V3(0.4, 0.55, 0.4), at(-103 + random:NextNumber(-2, 3), 0.28, 1146 + random:NextNumber(-2, 2), i * 40), ENAMEL, M.CorrodedMetal, false)
	end
	crate(at(-88, 0, 1141, 12), 2.6)
	crate(at(-91, 0, 1140.4, -6), 2)
	crate(at(-88.2, 2.08, 1141, 30), 1.7)
	part(furniture, "Blanket", V3(4, 0.1, 6), at(-95, 0.06, 1149, 24), CLOTH, M.Fabric, false)
	-- Tally marks, scratched into the wall.
	for i = 0, 33 do
		part(furniture, "Scratch", V3(0.05, 0.75, 0.03), at(-99 + (i % 17) * 0.36, 4.6 + math.floor(i / 17) * 1.1, 1156.46, 0) * CFrame.Angles(0, 0, if i % 5 == 4 then rad(62) else random:NextNumber(-0.08, 0.08)), rgb(150, 142, 122), M.SmoothPlastic, false)
	end
	bath(at(-85, 0, 1166, 0))
	basin(at(-94, 0, 1170.8, 0))
	shelves(at(-107, 0, 1170.7, 0), 6, 6)
	local b = at(-111, 0, 1152.2, 270)
	local m = model("Pallet")
	for _, s in { -1, 1 } do
		part(m, "Side", V3(0.2, 1.1, 5.8), b * CFrame.new(s * 1.45, 0.55, 0), WOOD, M.Wood)
		part(m, "End", V3(3, 1.1, 0.2), b * CFrame.new(0, 0.55, s * 2.9), WOOD, M.Wood)
	end
	hide("Mattress", "Lift the mattress", "toy train", box("Mattress", { { V3(3.1, 0.6, 6), b * CFrame.new(0, 1.42, 0), rgb(96, 88, 70), M.Fabric } }), CFrame.new(-1.9, 1.2, 0) * CFrame.Angles(0, 0, rad(-74)), b * CFrame.new(0.2, 0.05, -0.6), "toy train")
	zone("Mattress", "NorthWest")
end

-- The children's playroom.
do
	part(furniture, "Rug", V3(17, 0.05, 14), at(-64, 0.04, 1134, -5), rgb(74, 40, 34), M.Carpet, false)
	-- Small chairs in a ring, all turned inwards. One lies on its back.
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		local c = CFrame.lookAt(V3(64 + math.cos(a) * 5, Y, 1134 + math.sin(a) * 5), V3(64, Y, 1134))
		if i == 4 then
			c = c * CFrame.new(0, 0.5, 0.6) * CFrame.Angles(rad(84), 0, 0)
		end
		local m = model("SmallChair")
		part(m, "Seat", V3(1.1, 0.14, 1.1), c * CFrame.new(0, 1, 0), rgb(84, 40, 30), M.Wood, false)
		legs(m, c, 0.45, 0.45, 1, 0.12, DARK)
		part(m, "Back", V3(1.1, 1.1, 0.12), c * CFrame.new(0, 1.7, 0.5), rgb(84, 40, 30), M.Wood, false)
	end
	for _ = 1, 26 do
		local s = random:NextNumber(0.35, 0.6)
		part(furniture, "Block", V3(s, s, s), at(random:NextNumber(-78, -50), s / 2, random:NextNumber(1110, 1168), random:NextNumber(0, 360)), ({ rgb(92, 40, 30), rgb(44, 58, 70), rgb(98, 80, 38), rgb(48, 66, 44) })[random:NextInteger(1, 4)], M.Wood, false)
	end
	-- A rocking horse.
	local h = at(-54, 0, 1150, 60)
	local m = model("RockingHorse")
	for _, s in { -1, 1 } do
		part(m, "Rocker", V3(0.16, 0.3, 4), h * CFrame.new(s * 0.6, 0.2, 0), DARK, M.Wood, false)
		for _, z in { -1, 1 } do
			part(m, "Leg", V3(0.2, 1.6, 0.25), h * CFrame.new(s * 0.5, 1.1, z) * CFrame.Angles(rad(z * 12), 0, 0), WOOD, M.Wood, false)
		end
	end
	part(m, "Body", V3(0.9, 0.9, 2.6), h * CFrame.new(0, 2.2, 0), rgb(104, 94, 76), M.Wood)
	part(m, "Neck", V3(0.5, 1.5, 0.7), h * CFrame.new(0, 3, -1.3) * CFrame.Angles(rad(-24), 0, 0), rgb(104, 94, 76), M.Wood, false)
	part(m, "Head", V3(0.5, 0.6, 1.2), h * CFrame.new(0, 3.7, -1.9) * CFrame.Angles(rad(-18), 0, 0), rgb(104, 94, 76), M.Wood, false)
	shelves(at(-64, 0, 1170.7, 0), 9, 4)
	shelves(at(-75, 0, 1170.7, 0), 7, 4)
	for i, x in { -78, -73, -68.6 } do
		frame(at(x, 5, 1105, 180), 1.6, 1.3, i * 9 - 15)
	end
	chest("ToyChest", "Open the toy chest", "toy train", "toy train", at(-79.8, 0, 1163, 270), V3(3.4, 1.8, 2), 0.9, rgb(70, 44, 32), M.Wood)
	zone("ToyChest", "NorthWest")
end

-- The post room: a wall of letterboxes, and parcels nobody collected.
do
	local w = at(-25, 0, 1059.2, 0)
	local m = model("Letterboxes")
	part(m, "Back", V3(24, 6, 0.5), w * CFrame.new(0, 4, 0), DARK, M.Wood)
	for row = 0, 3 do
		for i = 0, 11 do
			local isOpen = random:NextNumber() < 0.18
			part(m, "Hole", V3(1.7, 1.2, 0.06), w * CFrame.new(-11 + i * 2, 1.8 + row * 1.45, -0.27), rgb(9, 8, 7), M.SmoothPlastic, false)
			part(m, "Flap", V3(1.7, 1.2, 0.08), w * CFrame.new(-11 + i * 2, 1.8 + row * 1.45, -0.32) * (if isOpen then CFrame.new(-0.85, 0, -0.8) * CFrame.Angles(0, rad(82), 0) else CFrame.identity), BRASS, M.CorrodedMetal, false)
		end
	end
	for _ = 1, 40 do
		part(furniture, "Letter", V3(0.7, 0.02, 0.45), at(random:NextNumber(-38, -12), 0.07, random:NextNumber(1050, 1058), random:NextNumber(0, 360)), PAPER, M.SmoothPlastic, false)
	end
	tableAt(at(-34, 0, 1044, 90), 8, 2.8, 2.9)
	for i = 1, 9 do
		crate(at(-9 - (i % 3) * 2.6, 0, 1038 + math.floor(i / 3) * 2.8, i * 13), random:NextNumber(1.4, 2.3))
	end
	-- The rubbish chute.
	pipe(furniture, at(-43, 5, 1055, 0) * UP, 8, 2.4, IRON)
	part(furniture, "Hatch", V3(0.2, 1.6, 1.6), at(-41.7, 3.4, 1055, 0), ENAMEL, M.CorrodedMetal, false)
	lamp(at(-24, 0, 1046, 0), rgb(196, 150, 92))
end

-- The stairs, bricked up. Only a crawl under the laundry wall leads here.
do
	local m = model("Stairs")
	for i = 1, 12 do
		local high, x = i * 0.72, 33.2 - i * 1.4
		if x > 23 then
			part(m, "Step", V3(1.4, high, 8), at(x, high / 2, 1044), WOOD, M.WoodPlanks)
		else
			part(m, "Step", V3(1.4, 0.3, 8), at(x, high - 0.15, 1044), WOOD, M.WoodPlanks)
		end
		part(m, "Baluster", V3(0.14, 3, 0.14), at(x, high + 1.5, 1047.8), DARK, M.Wood, false)
	end
	part(m, "Bricks", V3(1, H, 9), at(15.4, H / 2, 1044), rgb(74, 58, 50), M.Brick)
	part(m, "Beneath", V3(0.3, 4.6, 8), at(22.6, 2.3, 1044), DARK, M.Wood)
	-- The cupboard below them.
	local u = at(19.4, 0, 1048, 180)
	part(m, "Panel", V3(2.5, 6.2, 0.2), u * CFrame.new(-2.5, 3.1, 0), DARK, M.Wood)
	part(m, "Panel", V3(2.6, 6.2, 0.2), u * CFrame.new(2.6, 3.1, 0), DARK, M.Wood)
	part(m, "Panel", V3(2.7, 2.2, 0.2), u * CFrame.new(0, 5.1, 0), DARK, M.Wood)
	hide("UnderStairs", "Open the cupboard", "lantern", box("Door", { { V3(2.6, 3.9, 0.18), u * CFrame.new(0, 2, -0.05), WOOD, M.Wood }, { V3(0.2, 0.2, 0.2), u * CFrame.new(1, 2, -0.22), BRASS, M.CorrodedMetal } }), CFrame.new(-1.3, 0, -1.3) * CFrame.Angles(0, rad(95), 0), u * CFrame.new(0.3, 0.05, 1.3), "lantern")
	zone("UnderStairs", "SouthEast")
	crate(at(39, 0, 1037, 20), 2.4)
	crate(at(9, 0, 1055, 8), 2.8)
	toppled(at(36, 0, 1055, 100))
	for i = 0, 3 do
		part(wreck, "Slab", V3(2.6, 0.3, 1.8), at(10 + i * 2, 0.2 + i * 0.12, 1040 + i, i * 50) * CFrame.Angles(0.1, 0, 0.08), PLASTER, M.Concrete, false)
	end
end

-- The pram store.
do
	for i, p in { { -40, 1144, 30 }, { -34, 1145, 350 }, { -29, 1143.6, 80 }, { -12, 1146, 200 }, { -9, 1153, 140 }, { -38, 1156, 260 }, { -22, 1152, 180 } } do
		local b = at(p[1], 0, p[2], p[3])
		local m = model("Pram")
		part(m, "Body", V3(1.7, 1.1, 3), b * CFrame.new(0, 2, 0), if i % 2 == 0 then rgb(30, 34, 38) else rgb(50, 36, 30), M.Fabric)
		part(m, "Hood", V3(1.8, 1.4, 1.2), b * CFrame.new(0, 3, 0.9) * CFrame.Angles(rad(-14), 0, 0), rgb(24, 24, 26), M.Fabric, false)
		part(m, "Handle", V3(1.6, 0.12, 0.12), b * CFrame.new(0, 3.3, -2.2), BRASS, M.CorrodedMetal, false)
		for _, s in { -1, 1 } do
			part(m, "Rod", V3(0.08, 0.08, 1.6), b * CFrame.new(s * 0.75, 2.9, -1.6) * CFrame.Angles(rad(30), 0, 0), BRASS, M.CorrodedMetal, false)
			for _, z in { -1, 1 } do
				pipe(m, b * CFrame.new(s * 0.9, 0.75, z), 0.12, 1.5, IRON, false)
			end
		end
	end
	shelves(at(-6, 0, 1164, 90), 10, 7)
end

-- The shared bathrooms.
do
	for i = 0, 3 do
		bath(at(10 + i * 7.4, 0, 1144.4, 0))
		if i > 0 then
			part(furniture, "Screen", V3(0.2, 6.4, 7.4), at(6.3 + i * 7.4, 3.6, 1144.4, 0), ENAMEL, M.CorrodedMetal)
		end
	end
	for i = 0, 4 do
		basin(at(43.7, 0, 1152 + i * 4, 90))
	end
	for i, x in { 17.4, 32.2 } do
		-- Curtains, half off their rail.
		part(furniture, "Curtain", V3(4.6, 5.4, 0.1), at(x, 4.2, 1148.6, 0) * CFrame.Angles(0, 0, rad(i * 6 - 4)), SHEET, M.Fabric, false)
	end
	pipe(furniture, at(25, 8.2, 1141, 0), 39, 0.5, IRON, false)
	toppled(at(14, 0, 1163, 30))
end

-- The laundry, with its machines, and the drying room beyond.
do
	for i = 0, 5 do
		local b = at(52 + i * 3.2, 0, 1094, 0)
		if i ~= 3 then
			local m = model("Washer")
			part(m, "Body", V3(2.8, 3.3, 2.6), b * CFrame.new(0, 1.65, 0), ENAMEL, M.CorrodedMetal)
			part(m, "Door", V3(2, 2, 0.2), b * CFrame.new(0, 1.7, -1.4), IRON, M.CorrodedMetal, false)
			part(m, "Knob", V3(0.2, 0.6, 0.2), b * CFrame.new(0.8, 1.7, -1.56), BRASS, M.CorrodedMetal, false)
			part(m, "Dials", V3(1.6, 0.3, 0.08), b * CFrame.new(0, 2.95, -1.33), BRASS, M.CorrodedMetal, false)
		else
			local m = model("Washer")
			part(m, "Back", V3(2.8, 3.3, 0.2), b * CFrame.new(0, 1.65, 1.2), ENAMEL, M.CorrodedMetal)
			part(m, "Top", V3(2.8, 0.6, 2.6), b * CFrame.new(0, 3, 0), ENAMEL, M.CorrodedMetal)
			part(m, "Bottom", V3(2.8, 0.7, 2.6), b * CFrame.new(0, 0.35, 0), ENAMEL, M.CorrodedMetal)
			for _, s in { -1, 1 } do
				part(m, "Side", V3(0.4, 2, 2.6), b * CFrame.new(s * 1.2, 1.7, 0), ENAMEL, M.CorrodedMetal)
			end
			hide("Washer", "Open the washing machine", "radio", box("Door", { { V3(2, 2, 0.2), b * CFrame.new(0, 1.7, -1.4), IRON, M.CorrodedMetal }, { V3(0.2, 0.6, 0.2), b * CFrame.new(0.8, 1.7, -1.56), BRASS, M.CorrodedMetal } }), CFrame.new(-1.1, 0, -1.1) * CFrame.Angles(0, rad(98), 0), b * CFrame.new(0, 0.72, -0.5), "radio")
			zone("Washer", "SouthEast")
		end
	end
	tableAt(at(74, 0, 1056, 0), 14, 4, 2.9)
	for i = 0, 5 do
		part(furniture, "Folded", V3(1.6, random:NextNumber(0.3, 1.1), 1.4), at(68.6 + i * 2.1, 3.3, 1056 + random:NextNumber(-0.8, 0.8), random:NextNumber(-12, 12)), SHEET:Lerp(DARK, random:NextNumber(0, 0.4)), M.Fabric, false)
	end
	for i = 0, 2 do
		-- Coppers for boiling the sheets.
		pipe(furniture, at(96.6, 1.6, 1058 + i * 5, 0) * UP, 3.2, 3.4, BRASS)
	end
	for _, z in { 1068, 1080 } do
		part(furniture, "Line", V3(40, 0.05, 0.05), at(72, 7.6, z, 0), DARK, M.Fabric, false)
	end
	for i, p in { { 56, 1068 }, { 63, 1068 }, { 88, 1068 }, { 59, 1080 }, { 82, 1080 } } do
		part(furniture, "Hanging", V3(4.6, 5.6 - i % 3, 0.08), at(p[1], 4.8 + i % 3 / 2, p[2], 0) * CFrame.Angles(0, 0, rad(i % 2 * 3)), SHEET:Lerp(DARK, 0.2), M.Fabric, false)
	end
	lamp(at(72, 0, 1074, 0), rgb(150, 176, 150))
	-- Rows of sheets to walk between. Nothing can be seen past them.
	for row = 0, 4 do
		local z = 1039 + row * 5
		part(furniture, "Line", V3(46, 0.05, 0.05), at(125, 7.6, z, 0), DARK, M.Fabric, false)
		for i = 0, 7 do
			if random:NextNumber() < 0.78 and math.abs(104 + i * 6 - 125) > 3 then
				part(furniture, "Hanging", V3(5.2, 6.4, 0.08), at(104 + i * 6, 4.4, z, 0) * CFrame.Angles(random:NextNumber(-0.04, 0.04), 0, 0), SHEET:Lerp(DARK, random:NextNumber(0, 0.35)), M.Fabric, false)
			end
		end
	end
end

-- The boiler room.
do
	local b = at(140, 0, 1080, 90)
	local m = model("Boiler")
	pipe(m, b * CFrame.new(0, 4, 0), 14, 7, IRON)
	for _, x in { -5, 0, 5 } do
		pipe(m, b * CFrame.new(x, 4, 0), 0.5, 7.4, BRASS, false)
	end
	part(m, "Bed", V3(13, 0.8, 6), b * CFrame.new(0, 0.4, 0), rgb(58, 50, 44), M.Brick)
	part(m, "Mouth", V3(2.6, 2, 0.4), b * CFrame.new(0, 2.6, -3.4), rgb(20, 18, 16), M.CorrodedMetal, false)
	pipe(m, b * CFrame.new(-4, 7.9, 0) * UP, 2.4, 1.6, IRON, false)
	for i, x in { 104, 108, 112 } do
		pipe(furniture, at(x, 8 - i * 0.6, 1080, 90), 29, 0.5, IRON, false)
	end
	pipe(furniture, at(118, 7.4, 1094.6, 0), 34, 0.8, IRON, false)
	for _ = 1, 22 do
		part(furniture, "Coal", V3(random:NextNumber(0.3, 0.9), random:NextNumber(0.3, 0.7), random:NextNumber(0.3, 0.9)), at(random:NextNumber(128, 134), 0.3, random:NextNumber(1068, 1075), random:NextNumber(0, 360)), rgb(16, 15, 15), M.Slate, false)
	end
	crate(at(104, 0, 1068, 14), 2.4)
end

-- The generator room. The generator is only a dead machine for now.
do
	local g = at(64, 0, 1138, 0)
	local m = model("Generator")
	part(m, "Bed", V3(16, 0.7, 8), g * CFrame.new(0, 0.35, 0), PLASTER, M.Concrete)
	part(m, "Engine", V3(7, 4.2, 4.6), g * CFrame.new(-3.6, 2.8, 0), rgb(40, 50, 44), M.CorrodedMetal)
	for i = 0, 3 do
		pipe(m, g * CFrame.new(-6 + i * 1.6, 5.6, 0) * UP, 1.6, 1.1, IRON, false)
	end
	pipe(m, g * CFrame.new(3.4, 3.2, 0), 6, 4.6, rgb(52, 42, 34))
	pipe(m, g * CFrame.new(0.2, 3.2, 0), 0.8, 5.6, IRON)
	pipe(m, g * CFrame.new(-6.4, 7.6, 0) * UP, 3, 0.8, IRON, false)
	-- Switchboards along the wall.
	for i = 0, 3 do
		local s = at(82.8, 0, 1126 + i * 4.2, 90)
		part(m, "Cabinet", V3(3.8, 6.4, 1.2), s * CFrame.new(0, 3.2, 0), rgb(44, 48, 44), M.CorrodedMetal)
		for k = 0, 2 do
			pipe(m, s * CFrame.new(-1.1 + k * 1.1, 4.8, -0.62) * CFrame.Angles(0, math.pi / 2, 0), 0.08, 0.8, PAPER, false)
		end
		part(m, "Lever", V3(0.2, 1.1, 0.3), s * CFrame.new(0, 2.6, -0.8), rgb(80, 30, 24), M.CorrodedMetal, false)
	end
	for i = 0, 3 do
		pipe(furniture, at(48.4, 1.4, 1140 + i * 3, 0) * UP, 2.8, 2, rgb(56, 38, 30))
	end
end

-- The caretaker's flat, behind the generator room.
do
	local d = at(94, 0, 1134.6, 0)
	tableAt(d, 6, 2.8, 2.8)
	chair(at(94, 0, 1132, 180))
	-- A key for every door on the floor. Most hooks are empty.
	local k = at(104, 5, 1137.3, 0)
	part(furniture, "KeyBoard", V3(7, 3, 0.2), k, DARK, M.Wood, false)
	for i = 0, 20 do
		if random:NextNumber() < 0.3 then
			part(furniture, "Key", V3(0.12, 0.6, 0.06), k * CFrame.new(-3 + (i % 7), 1 - math.floor(i / 7) * 0.95, -0.14), BRASS, M.CorrodedMetal, false)
		end
	end
	shelves(at(92, 0, 1105.3, 180), 8, 7)
	sofa(at(117.6, 0, 1121, 90), 4, false)
	bed(at(145.6, 0, 1134, 90), 3)
	wardrobe(at(134, 0, 1136.4, 0))
	counter(at(134, 0, 1121.4, 0), 8, true)
	bath(at(147, 0, 1118.6, 0))
	crate(at(87, 0, 1126, 0), 2.6)
end

-- Storage cages, one for every flat.
do
	local function mesh(base: CFrame, w: number)
		local wall = part(furniture, "Mesh", V3(w, H, 0.3), base * CFrame.new(0, H / 2, 0), IRON, M.CorrodedMetal)
		wall.Transparency = 1
		wall.CastShadow = false
		for i = 0, math.floor(w / 0.8) do
			part(furniture, "Wire", V3(0.07, H, 0.07), base * CFrame.new(-w / 2 + i * 0.8, H / 2, 0), IRON, M.CorrodedMetal, false).CastShadow = false
		end
		for _, y in { 0.2, 3, 6, 8.8 } do
			part(furniture, "Rail", V3(w, 0.14, 0.14), base * CFrame.new(0, y, 0), IRON, M.CorrodedMetal, false)
		end
	end
	for i = 0, 4 do
		local x = 90 + i * 11
		mesh(at(x + 5.5, 0, 1166, 90), 11.4)
		if i ~= 2 then
			mesh(at(x, 0, 1160.4, 0), 11)
			crate(at(x - 2, 0, 1168, i * 20), 2.8)
			crate(at(x + 2.4, 0, 1169, i * 31), 2.2)
			crate(at(x - 1.8, 2.24, 1168, i * 47), 1.8)
			if i % 2 == 1 then
				chair(at(x + 1.4, 0, 1164, i * 50))
			end
		else
			-- This gate is jammed halfway up.
			mesh(at(x - 3.7, 0, 1160.4, 0), 3.6)
			mesh(at(x + 3.7, 0, 1160.4, 0), 3.6)
			local gate = part(furniture, "Gate", V3(3.8, H - 3.6, 0.4), at(x, 3.6 + (H - 3.6) / 2, 1160.4, 0), IRON, M.CorrodedMetal)
			gate.Color = rgb(44, 40, 36)
			local duck = part(furniture, "Duck", V3(3.8, 0.65, 0.8), at(x, 3.275, 1160.4, 0), DARK, M.Wood)
			duck.Transparency = 1
			crate(at(x + 3.4, 0, 1169.4, 10), 2.4)
			chest("Trunk", "Open the trunk", "radio", "radio", at(x - 1.6, 0, 1169.8, 0), V3(3.4, 1.7, 2), 0.7, rgb(58, 46, 34), M.Leather)
			zone("Trunk", "East")
		end
	end
	mesh(at(87.2, 0, 1160.4, 0), 5.4)
	for i = 0, 4 do
		crate(at(100 + i * 9, 0, 1141 + i % 2 * 1.4, i * 17), random:NextNumber(1.8, 3))
	end
	shelves(at(122, 0, 1139.4, 180), 10, 7)
	lamp(at(134, 0, 1151, 0), rgb(196, 150, 92))
end

-- Flat G: music.
do
	local p = at(52.2, 0, 1194, 270)
	local piano = model("GrandPiano")
	part(piano, "Body", V3(6, 1.3, 7), at(60, 3.2, 1198, 25), DARK, M.Wood)
	for _, s in { -1, 1 } do
		part(piano, "Leg", V3(0.5, 2.6, 0.5), at(60, 1.3, 1198, 25) * CFrame.new(s * 2.4, 0, -2.6), DARK, M.Wood)
	end
	part(piano, "Leg", V3(0.5, 2.6, 0.5), at(60, 1.3, 1198, 25) * CFrame.new(0, 0, 2.8), DARK, M.Wood)
	part(piano, "Keys", V3(5.2, 0.12, 1), at(60, 3.1, 1198, 25) * CFrame.new(0, 0, -3.9), PAPER, M.SmoothPlastic, false)
	part(piano, "Lid", V3(6, 0.15, 7), at(60, 3.2, 1198, 25) * CFrame.new(1.6, 2.9, 0) * CFrame.Angles(0, 0, rad(-46)), DARK, M.Wood, false)
	shelves(p, 8, 7)
	sofa(at(73, 0, 1203.6, 0), 5, true)
	for _ = 1, 22 do
		part(furniture, "Music", V3(0.8, 0.02, 1.1), at(random:NextNumber(54, 76), 0.07, random:NextNumber(1188, 1204), random:NextNumber(0, 360)), PAPER, M.SmoothPlastic, false)
	end
	counter(at(90, 0, 1181.8, 180), 9, true)
	tableAt(at(90, 0, 1197, 10), 3.6, 3, 2.7)
	chair(at(90, 0, 1194.6, 190))
	bed(at(57, 0, 1226, 270), 4)
	wardrobe(at(70, 0, 1230.4, 0))
	bed(at(82, 0, 1226, 270), 3)
	toppled(at(92, 0, 1212, 70))
end

-- Flat H: packed to leave, all of it still by the door.
do
	for i, p in { { 106, 1184 }, { 108.6, 1183.4 }, { 111, 1184.2 }, { 107.4, 1186.6 }, { 114, 1183.6 } } do
		part(furniture, "Case", V3(2.6, random:NextNumber(1.5, 2.1), 0.9), at(p[1], 1, p[2], i * 19), ({ rgb(70, 48, 32), rgb(46, 36, 30), rgb(58, 50, 38) })[i % 3 + 1], M.Leather)
	end
	sofa(at(120.6, 0, 1203.6, 0), 6, true)
	sofa(at(104, 0, 1199.6, 300), 3.4, true)
	for i, p in { { 121, 1195 }, { 125, 1190 } } do
		local b = at(p[1], 0, p[2], i * 40)
		sheeted("SheetedChair", b, 2, 3.2, 2)
	end
	for i = 0, 3 do
		-- Pale squares where pictures used to hang.
		part(furniture, "Ghost", V3(1.7, 2.2, 0.03), at(104 + i * 6.4, 5.4, 1205.48, 0), rgb(112, 104, 78), M.Fabric, false)
	end
	counter(at(145, 0, 1204.4, 0), 6.6, true)
	tableAt(at(140, 0, 1191, 0), 4.4, 3, 2.7)
	toppled(at(137, 0, 1187, 140))
	bed(at(119.4, 0, 1227, 90), 4)
	bed(at(146, 0, 1227, 90), 3)
	wardrobe(at(130, 0, 1230.4, 0))
	chest("PackedCase", "Open the suitcase", "alarm clock", "clock", at(133, 0, 1210.6, 200), V3(3.2, 1.1, 1.8), 0.24, rgb(70, 48, 32), M.Leather)
	zone("PackedCase", "East")
end

-- Fallen ceilings: only a crouching person fits under -------------------------
--
-- Two lie in the corridors, both in the south west. The others lie in doorways,
-- so that whatever hunts in the corridors can always walk round in a loop.

for _, d in { { -154, 1074, 0 }, { -23, 1030, 90 }, { -64, 1104, 0 }, { 125, 1065, 0 }, { -116, 1146, 90 } } do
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
