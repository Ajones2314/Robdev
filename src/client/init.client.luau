--!strict
-- Robdev client entry point. Same two-phase bootstrap as the server.

local Controllers = script:WaitForChild("Controllers")

local loaded: { [string]: any } = {}
for _, child in Controllers:GetChildren() do
	if child:IsA("ModuleScript") then
		local ok, result = pcall(require, child)
		if ok then
			loaded[child.Name] = result
		else
			warn(`[Robdev] {child.Name} failed to load: {result}`)
		end
	end
end

for name, controller in loaded do
	if typeof(controller.init) == "function" then
		local ok, err = pcall(controller.init)
		if not ok then
			warn(`[Robdev] {name}.init failed: {err}`)
		end
	end
end

for name, controller in loaded do
	if typeof(controller.start) == "function" then
		task.spawn(function()
			local ok, err = pcall(controller.start)
			if not ok then
				warn(`[Robdev] {name}.start failed: {err}`)
			end
		end)
	end
end

print("[Robdev] client started")
