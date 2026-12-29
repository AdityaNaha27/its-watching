--!strict
-- What blocks a line of sight. Glass and see-through things do not.
--
-- A model's solid shape can be a set of invisible parts underneath it. Those
-- carry the attribute Solid, and block the view as the model does.

local See = {}

function See.isSolid(part: BasePart): boolean
	return part.Transparency < 0.3 or part:GetAttribute("Solid") == true
end

return See
