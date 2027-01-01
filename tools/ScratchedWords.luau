-- SHE KNOWS IF YOU STAY, scratched inside the door of some wardrobes on floor 13:
-- one word on each of the four boards in front of whoever hides there. The
-- picture is made by art/floor13/scratched_words.py. Run in Edit mode with its
-- number. Running it again replaces them.
return function(image: number): number
	local PLACES = { "HidingSpot1", "HidingSpot5", "HidingSpot7", "HidingSpot9", "HidingSpot10" }
	local ACROSS = { -0.67, -0.22, 0.22, 0.67 }
	local count = 0
	for _, old in workspace.Hotel.Floor13.HidingSpots:GetDescendants() do
		if old.Name == "ScratchedWord" then
			old:Destroy()
		end
	end
	for _, name in PLACES do
		local spot = workspace.Hotel.Floor13.HidingSpots[name]
		local eye = spot:GetAttribute("Eye")
		for index, across in ACROSS do
			for _, board in spot.Door:GetChildren() do
				local at = eye:PointToObjectSpace(board.Position)
				if board.Name == "Board" and math.abs(at.X - across) < 0.08 and math.abs(at.Y) < 0.1 and board.Size.Y > 2.5 then
					local face, most = nil, 0.5
					for _, side in Enum.NormalId:GetEnumItems() do
						local toEye = -board.CFrame:VectorToWorldSpace(Vector3.fromNormalId(side)):Dot(eye.LookVector)
						if toEye > most then
							face, most = side, toEye
						end
					end
					local gui = Instance.new("SurfaceGui")
					gui.Name = "ScratchedWord"
					gui.Face = face
					gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
					gui.PixelsPerStud = 300
					gui.LightInfluence = 1
					gui.ZOffset = 0
					gui.ResetOnSpawn = false
					local word = Instance.new("ImageLabel")
					word.Name = "Word"
					word.BackgroundTransparency = 1
					word.Image = `rbxassetid://{image}`
					word.ImageRectSize = Vector2.new(128, 512)
					word.ImageRectOffset = Vector2.new((index - 1) * 128, 0)
					word.ImageColor3 = Color3.fromRGB(176, 156, 128)
					word.ImageTransparency = 0.15
					word.AnchorPoint = Vector2.new(0.5, 0.5)
					word.Position = UDim2.fromScale(0.5, 0.5)
					word.Size = UDim2.fromOffset(72, 288)
					word.Parent = gui
					gui.Parent = board
					count += 1
				end
			end
		end
	end
	return count
end
