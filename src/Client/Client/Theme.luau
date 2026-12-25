--!strict
-- The look of the interface: old paper, typewriter ink and red stamps.

local Theme = {
	Font = Enum.Font.SpecialElite,

	Paper = Color3.fromRGB(190, 180, 154),
	PaperWorn = Color3.fromRGB(150, 139, 113),
	Ink = Color3.fromRGB(36, 32, 28),
	InkFaded = Color3.fromRGB(92, 83, 68),
	Stamp = Color3.fromRGB(128, 32, 27),
	Bone = Color3.fromRGB(214, 208, 196),
	Black = Color3.fromRGB(6, 6, 7),

	-- Sizes are designed for this screen and scaled from there.
	DesignSize = Vector2.new(1920, 1080),
	MinScale = 0.53,
	-- For windows that are mostly buttons.
	WindowMinScale = 0.76,
	MaxScale = 1.6,
}

return table.freeze(Theme)
