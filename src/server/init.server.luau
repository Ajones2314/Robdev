--!strict
-- Robdev server entry point. Two-phase bootstrap: every system's init() runs
-- first (wiring, registering actions), then every system's start() (connecting
-- events, starting loops). Systems never depend on load order this way.

local Systems = script:WaitForChild("Systems")

local loaded: { [string]: any } = {}
-- Each step is wrapped so one broken system shows a clear error in Output
-- instead of silently stopping every other system.
for _, child in Systems:GetChildren() do
	if child:IsA("ModuleScript") then
		local ok, result = pcall(require, child)
		if ok then
			loaded[child.Name] = result
		else
			warn(`[Robdev] {child.Name} failed to load: {result}`)
		end
	end
end

for name, system in loaded do
	if typeof(system.init) == "function" then
		local ok, err = pcall(system.init)
		if not ok then
			warn(`[Robdev] {name}.init failed: {err}`)
		end
	end
end

for name, system in loaded do
	if typeof(system.start) == "function" then
		task.spawn(function()
			local ok, err = pcall(system.start)
			if not ok then
				warn(`[Robdev] {name}.start failed: {err}`)
			end
		end)
	end
end

print("[Robdev] server started")
