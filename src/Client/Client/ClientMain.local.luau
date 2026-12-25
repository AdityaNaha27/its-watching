--!strict
-- The only client entry point. Each system is a ModuleScript in Controllers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModuleLoader = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModuleLoader"))

local result = ModuleLoader.run(script.Parent:FindFirstChild("Controllers"))
print(`[Client] Ready. Controllers loaded: {result.loaded}, failed: {result.failed}`)
