--!strict
-- Starts every ModuleScript in a folder in two passes:
--   1. Init()  runs one module at a time. Set up state here.
--   2. Start() runs after every Init has finished, so it may use other modules.
-- Both are optional. A module that fails is reported and skipped, so one bug
-- does not stop the rest of the game from starting.

local ModuleLoader = {}

export type Result = {
	loaded: number,
	failed: number,
}

type LoadedModule = {
	name: string,
	value: any,
}

local function report(moduleName: string, stage: string, message: any)
	warn(`[ModuleLoader] {moduleName} failed during {stage}: {message}`)
end

function ModuleLoader.run(container: Instance?): Result
	local result: Result = { loaded = 0, failed = 0 }
	if container == nil then
		return result
	end

	local moduleScripts: { ModuleScript } = {}
	for _, child in container:GetChildren() do
		if child:IsA("ModuleScript") then
			table.insert(moduleScripts, child)
		end
	end
	-- A fixed order makes startup problems repeatable.
	table.sort(moduleScripts, function(a, b)
		return a.Name < b.Name
	end)

	local ready: { LoadedModule } = {}
	for _, moduleScript in moduleScripts do
		local required, value = xpcall(function()
			return (require :: any)(moduleScript)
		end, debug.traceback)
		if not required then
			result.failed += 1
			report(moduleScript.Name, "require", value)
			continue
		end

		if type(value) == "table" and type(value.Init) == "function" then
			local initialised, message = xpcall(value.Init, debug.traceback)
			if not initialised then
				result.failed += 1
				report(moduleScript.Name, "Init", message)
				continue
			end
		end

		table.insert(ready, { name = moduleScript.Name, value = value })
	end

	for _, module in ready do
		result.loaded += 1
		if type(module.value) == "table" and type(module.value.Start) == "function" then
			task.spawn(function()
				local started, message = xpcall(module.value.Start, debug.traceback)
				if not started then
					report(module.name, "Start", message)
				end
			end)
		end
	end

	return result
end

return ModuleLoader
