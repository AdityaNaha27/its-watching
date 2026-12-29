-- Lets the older tests work with one team. Gathers everyone into the first
-- player's team, and wraps SessionService so calls need no team.
local Players = game:GetService("Players")
local Real = require(script.Parent.Services.SessionService)

-- Every shift would start 40 seconds later.
require(script.Parent.Services.OpeningService).setSkipped(true)

local Test = { team = nil }
local order = Players:GetPlayers()
-- A new player can have a lobby before any other script hears they arrived.
local function note() for _, p in Players:GetPlayers() do if not table.find(order, p) then table.insert(order, p) end end end
Players.PlayerAdded:Connect(note)

local pulling = false
local function pull()
	-- Each move reports a change, which would start this again halfway through.
	if pulling then return end
	pulling = true
	note()
	for _, p in order do
		local own = Real.getTeam(p)
		if Test.team and own and own ~= Test.team then Real.admit(p, Test.team) end
	end
	pulling = false
end
Real.onChanged(pull)

function Test.gather(count)
	local limit = os.clock() + 60
	repeat
		task.wait(0.1)
		local ready = 0
		for _, p in order do if p.Parent and Real.getTeam(p) then ready += 1 end end
	until ready >= count or os.clock() > limit
	Test.team = Real.getTeam(order[1])
	pull()
end
function Test.getPlayers() return if Test.team then Real.getPlayers(Test.team) else {} end
function Test.getSnapshot() return Real.getSnapshot(Test.team) end
function Test.isHost(p) return Real.isHost(p) end
return Test
