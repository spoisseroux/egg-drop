-- Slice H5 (artifacts/audit-2026-12-13/SLICE-H-PLAN.md, "Switch truth"): one server-start log line with the count of
-- switches on and off by group, so a live server's console says what live runs (the live ConfigService values are not
-- in the repo). Logged once, Delay seconds after the server starts, so the ConfigService publishers have loaded; a
-- check that throws counts as "err" (shown only when there is one). Read-only: never changes a switch.
local Shared = game:GetService("ReplicatedStorage").Shared
local Snapshot = { Delay = 30 }

-- Pure: one group's counts from a list of feature names and a check (true = on). {name, on, off, err}.
function Snapshot.count(name, features, check)
	local row = { name = name, on = 0, off = 0, err = 0 }
	for _, feature in ipairs(features) do
		local ok, on = pcall(check, feature)
		if not ok then row.err += 1 elseif on == true then row.on += 1 else row.off += 1 end
	end
	return row
end

-- Pure: the log line for a list of rows ("Flags 86 on/6 off, Alive 28/1, ...").
function Snapshot.line(rows)
	local parts = {}
	for _, row in ipairs(rows) do
		local text = row.name .. " " .. row.on .. " on/" .. row.off .. " off"
		if row.err > 0 then text ..= "/" .. row.err .. " err" end
		table.insert(parts, text)
	end
	return "[Egg Drop] switches: " .. table.concat(parts, ", ")
end

-- The running game's groups (each module required on its own: a missing one is skipped).
function Snapshot.rows()
	local rows = {}
	local function group(name, moduleName, read)
		local ok, module = pcall(require, Shared:FindFirstChild(moduleName))
		if not ok or type(module) ~= "table" then return end
		local features, check = read(module)
		table.insert(rows, Snapshot.count(name, features, check))
	end
	group("Flags", "FeatureFlags", function(Flags)
		local names = {}
		for key, value in pairs(Flags) do if type(value) == "boolean" then table.insert(names, key) end end
		table.sort(names)
		return names, function(key) return Flags[key] end
	end)
	group("Alive", "Alive", function(Alive) return Alive.Features, Alive.on end)
	group("Onboard", "Onboard", function(Onboard) return Onboard.Features, Onboard.on end)
	group("Rack", "DailyRack", function(Rack) return Rack.Features, Rack.on end)
	group("Feel", "WorldFeel", function(Feel) return Feel.Features, Feel.on end)
	group("Dash", "Dash", function(Dash) return Dash.Features, function(feature) return Dash.ceiling() and Dash.switch(feature) end end)
	group("Things", "Things", function(Things) return Things.Features, function(feature) return Things.ceiling() and Things.switch(feature) end end)
	group("Levels", "Levels", function(Levels) return Levels.Parts, Levels.on end)
	return rows
end

function Snapshot.start()
	task.delay(Snapshot.Delay, function()
		local ok, line = pcall(function() return Snapshot.line(Snapshot.rows()) end)
		print(if ok then line else "[Egg Drop] switches: snapshot failed: " .. tostring(line))
	end)
end

return Snapshot
