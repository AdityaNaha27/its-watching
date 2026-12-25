--!strict
-- The only server entry point. Each system is a ModuleScript in Services.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModuleLoader = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ModuleLoader"))

local result = ModuleLoader.run(script.Parent:FindFirstChild("Services"))
print(`[Server] Ready. Services loaded: {result.loaded}, failed: {result.failed}`)
