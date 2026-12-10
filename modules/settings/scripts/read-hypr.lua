#!/usr/bin/env lua
-- Read the user's Hyprland Lua configuration with a stub API and emit the
-- captured settings as JSON. Nothing is applied and no Hyprland calls run.
--
-- Usage: read-hypr.lua [config-dir]

local confDir = arg[1] or (((os.getenv("HOME") or "")) .. "/.config/hypr")
local mainFile = confDir .. "/hyprland.lua"

local configs = {}
local binds = {}
local monitors = {}
local workspaceRules = {}
local windowRules = {}
local curves = {}
local animations = {}
local envVars = {}
local startHandlers = {}
local startExecs = {}
local collectingExecs = false

-- ── Helpers ────────────────────────────────────────────────────────────────

local function sortedKeys(t)
	local keys = {}
	for k in pairs(t) do
		keys[#keys + 1] = k
	end
	table.sort(keys, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return keys
end

local labels = {
	kb_layout = "Keyboard layout",
	kb_variant = "Keyboard variant",
	kb_model = "Keyboard model",
	kb_options = "Keyboard options",
	kb_rules = "Keyboard rules",
	accel_profile = "Acceleration profile",
	follow_mouse = "Follow mouse",
	gaps_in = "Inner gaps",
	gaps_out = "Outer gaps",
	border_size = "Border size",
	resize_on_border = "Resize on border",
	allow_tearing = "Allow tearing",
	active_opacity = "Active opacity",
	inactive_opacity = "Inactive opacity",
	rounding = "Rounding",
	rounding_power = "Rounding power",
	preserve_split = "Preserve split",
	precise_mouse_move = "Precise mouse move",
	drag_center_window = "Drag center window",
	middle_click_paste = "Middle click paste",
	new_status = "New window status",
}

local function pretty(s)
	s = tostring(s)
	if labels[s] then
		return labels[s]
	end
	s = s:gsub("_", " ")
	return (s:gsub("^%l", function(c)
		return c:upper()
	end))
end

local fmt

local function isSpecial(t)
	return t.top ~= nil or t.colors ~= nil or t.points ~= nil
end

local function isArrayTab(t)
	local n = 0
	for k in pairs(t) do
		if type(k) ~= "number" then
			return false
		end
		n = n + 1
	end
	return n == #t
end

fmt = function(v)
	local t = type(v)
	if t == "boolean" then
		return v and "enabled" or "disabled"
	elseif t == "number" then
		if math.type and math.type(v) == "integer" and v > 0xFFFFFF and v <= 0xFFFFFFFF then
			return string.format("0x%x", v)
		end
		return tostring(v)
	elseif t ~= "table" then
		return tostring(v)
	end

	if v.top ~= nil or v.right ~= nil or v.bottom ~= nil or v.left ~= nil then
		return string.format("%s %s %s %s", tostring(v.top or 0), tostring(v.right or 0), tostring(v.bottom or 0), tostring(v.left or 0))
	end
	if v.colors ~= nil then
		local s = table.concat(v.colors, ", ")
		if v.angle ~= nil then
			s = s .. " · " .. tostring(v.angle) .. "°"
		end
		return s
	end
	if v.points ~= nil then
		return fmt(v.points)
	end
	if isArrayTab(v) and #v > 0 then
		local pts = {}
		for _, item in ipairs(v) do
			if type(item) == "table" then
				pts[#pts + 1] = table.concat(item, ",")
			else
				pts[#pts + 1] = tostring(item)
			end
		end
		return table.concat(pts, " → ")
	end

	local parts = {}
	for _, k in ipairs(sortedKeys(v)) do
		parts[#parts + 1] = tostring(k) .. "=" .. fmt(v[k])
	end
	return table.concat(parts, ", ")
end

local function actionString(a)
	if type(a) ~= "table" then
		return tostring(a)
	end
	local name = (a.__action or "?"):gsub("%.", " ")
	local args = a.args or {}
	if name == "exec_cmd" then
		return args[1] or ""
	end
	if #args == 0 then
		return name
	end
	return name .. " " .. table.concat(args, " ")
end

local function makeAction(path)
	return setmetatable({}, {
		__index = function(_, key)
			return makeAction(path == "" and key or (path .. "." .. key))
		end,
		__call = function(_, ...)
			local args = {}
			for i = 1, select("#", ...) do
				args[#args + 1] = fmt((select(i, ...)))
			end
			return { __action = path, args = args }
		end,
	})
end

local function flattenInto(tbl, prefix, rows)
	for _, k in ipairs(sortedKeys(tbl)) do
		local v = tbl[k]
		local label = (prefix and prefix ~= "") and (prefix .. " " .. pretty(k)) or pretty(k)
		if type(v) == "table" and not isSpecial(v) and next(v) ~= nil then
			-- `col` is only a grouping table for border colours, so don't
			-- prefix its children with the (meaningless) group name.
			flattenInto(v, tostring(k) == "col" and prefix or label, rows)
		else
			rows[#rows + 1] = { label = label, value = fmt(v) }
		end
	end
	return rows
end

local function dummyRule()
	local dummy = {}
	return setmetatable(dummy, {
		__index = function()
			return dummyRule()
		end,
		__call = function()
			return dummyRule()
		end,
	})
end

-- ── Hyprland API stub ──────────────────────────────────────────────────────

hl = {}

function hl.config(t)
	table.insert(configs, t)
end

function hl.env(k, v)
	table.insert(envVars, { key = tostring(k), value = tostring(v) })
end

function hl.bind(keys, action, opts)
	local value = actionString(action)
	if type(opts) == "table" and next(opts) ~= nil then
		value = value .. " · " .. fmt(opts)
	end
	table.insert(binds, { keys = tostring(keys), value = value })
end

function hl.monitor(t)
	table.insert(monitors, t)
end

function hl.workspace_rule(t)
	table.insert(workspaceRules, t)
	return dummyRule()
end

function hl.window_rule(t)
	table.insert(windowRules, t)
	return dummyRule()
end

function hl.curve(name, t)
	table.insert(curves, { name = tostring(name), data = t })
end

function hl.animation(t)
	table.insert(animations, t)
end

function hl.on(event, fn)
	if event == "hyprland.start" and type(fn) == "function" then
		table.insert(startHandlers, fn)
	end
end

function hl.exec_cmd(cmd)
	if collectingExecs then
		table.insert(startExecs, tostring(cmd))
	end
end

function hl.dispatch()
end

hl.dsp = makeAction("")

-- Unknown API additions should not break the whole settings page.
setmetatable(hl, {
	__index = function()
		return dummyRule()
	end,
})

-- ── Load configuration ─────────────────────────────────────────────────────

local knownGlobals = {}
for k in pairs(_G) do
	knownGlobals[k] = true
end

local ok, err = true, nil
local chunk, loadErr = loadfile(mainFile)
if not chunk then
	ok, err = false, loadErr
else
	package.path = confDir .. "/?.lua;" .. confDir .. "/?/init.lua;" .. package.path
	ok, err = pcall(chunk)
end

if ok and #startHandlers > 0 then
	collectingExecs = true
	for _, fn in ipairs(startHandlers) do
		pcall(fn)
	end
	collectingExecs = false
end

-- ── Shape the captured data into settings sections ─────────────────────────

local globals = {}
for k, v in pairs(_G) do
	local vt = type(v)
	if not knownGlobals[k] and type(k) == "string" and k:match("^[A-Z][A-Z0-9_]*$") and (vt == "string" or vt == "number" or vt == "boolean") then
		globals[k] = v
	end
end

local merged = {}
local function deepMerge(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" and type(dst[k]) == "table" then
			deepMerge(dst[k], v)
		else
			dst[k] = v
		end
	end
end
for _, c in ipairs(configs) do
	deepMerge(merged, c)
end

local function group(title, rows)
	if rows and #rows > 0 then
		return { title = title, rows = rows }
	end
	return nil
end

local function push(list, g)
	if g then
		list[#list + 1] = g
	end
end

local sections = {}
local function addSection(id, title, icon, groups)
	if #groups == 0 then
		return
	end
	sections[#sections + 1] = { id = id, title = title, icon = icon, groups = groups }
end

-- General
local generalGroups = {}
local appLabels = {
	TERMINAL = "Terminal",
	FILE_MANAGER = "File manager",
	BROWSER = "Browser",
	EDITOR = "Editor",
	CALCULATOR = "Calculator",
}
local appRows = {}
for _, k in ipairs({ "TERMINAL", "FILE_MANAGER", "BROWSER", "EDITOR", "CALCULATOR" }) do
	if globals[k] ~= nil then
		appRows[#appRows + 1] = { label = appLabels[k], value = fmt(globals[k]) }
	end
end
push(generalGroups, group("Default apps", appRows))

local variableRows = {}
for _, k in ipairs(sortedKeys(globals)) do
	if appLabels[k] == nil then
		variableRows[#variableRows + 1] = { label = k, value = fmt(globals[k]) }
	end
end
push(generalGroups, group("Variables", variableRows))

if merged.general then
	push(generalGroups, group("Windows", flattenInto(merged.general, "", {})))
end
local layoutRows = {}
if merged.dwindle then
	flattenInto(merged.dwindle, "Dwindle", layoutRows)
end
if merged.master then
	flattenInto(merged.master, "Master", layoutRows)
end
if merged.binds then
	flattenInto(merged.binds, "Binds", layoutRows)
end
push(generalGroups, group("Layout", layoutRows))
addSection("general", "General", "󰒓", generalGroups)

-- Input
local inputGroups = {}
if merged.input then
	push(inputGroups, group("Input", flattenInto(merged.input, "", {})))
end
if merged.misc then
	push(inputGroups, group("Misc", flattenInto(merged.misc, "", {})))
end
addSection("input", "Input", "󰌌", inputGroups)

-- Decorations
local decorationGroups = {}
if merged.decoration then
	push(decorationGroups, group("Decorations", flattenInto(merged.decoration, "", {})))
end
addSection("decorations", "Decorations", "󰏘", decorationGroups)

-- Animations
local animationGroups = {}
if merged.animations then
	push(animationGroups, group("Animation settings", flattenInto(merged.animations, "", {})))
end
local curveRows = {}
for _, c in ipairs(curves) do
	local bits = {}
	if c.data and c.data.type then
		bits[#bits + 1] = tostring(c.data.type)
	end
	if c.data and c.data.points then
		bits[#bits + 1] = fmt(c.data.points)
	end
	curveRows[#curveRows + 1] = { label = c.name, value = table.concat(bits, " · ") }
end
push(animationGroups, group("Bezier curves", curveRows))
local animationRows = {}
for _, a in ipairs(animations) do
	local bits = {}
	bits[#bits + 1] = a.enabled == false and "disabled" or "enabled"
	if a.speed then
		bits[#bits + 1] = "speed " .. fmt(a.speed)
	end
	if a.bezier then
		bits[#bits + 1] = tostring(a.bezier)
	end
	if a.style then
		bits[#bits + 1] = tostring(a.style)
	end
	animationRows[#animationRows + 1] = { label = tostring(a.leaf or "animation"), value = table.concat(bits, " · ") }
end
push(animationGroups, group("Transitions", animationRows))
addSection("animations", "Animations", "󰘮", animationGroups)

-- Monitors
local monitorRows = {}
for _, m in ipairs(monitors) do
	local bits = {}
	if m.mode then
		bits[#bits + 1] = tostring(m.mode)
	end
	if m.position then
		bits[#bits + 1] = tostring(m.position)
	end
	if m.scale then
		bits[#bits + 1] = "scale " .. fmt(m.scale)
	end
	monitorRows[#monitorRows + 1] = { label = tostring(m.output or "Monitor"), value = table.concat(bits, " · ") }
end
addSection("monitors", "Monitors", "󰍹", { group("Outputs", monitorRows) })

-- Keybinds
local bindRows = {}
for _, b in ipairs(binds) do
	bindRows[#bindRows + 1] = { label = b.keys, value = b.value }
end
addSection("keybinds", "Keybinds", "󰌓", { group("Bindings", bindRows) })

-- Rules
local ruleGroups = {}
local workspaceRows = {}
for _, r in ipairs(workspaceRules) do
	local bits = {}
	if r.monitor then
		bits[#bits + 1] = tostring(r.monitor)
	end
	if r.default then
		bits[#bits + 1] = "default"
	end
	workspaceRows[#workspaceRows + 1] = { label = "Workspace " .. tostring(r.workspace or "?"), value = table.concat(bits, " · ") }
end
push(ruleGroups, group("Workspace rules", workspaceRows))

local function matchSummary(match)
	if type(match) ~= "table" then
		return ""
	end
	local parts = {}
	for _, k in ipairs(sortedKeys(match)) do
		parts[#parts + 1] = tostring(k) .. " " .. tostring(match[k])
	end
	return table.concat(parts, " · ")
end

local function ruleSummary(rule)
	local parts = {}
	for _, k in ipairs(sortedKeys(rule)) do
		local v = rule[k]
		if type(k) == "number" then
			parts[#parts + 1] = "workspace " .. tostring(v)
		elseif k ~= "match" and k ~= "name" then
			if type(v) == "boolean" then
				parts[#parts + 1] = v and tostring(k) or (tostring(k) .. "=false")
			else
				parts[#parts + 1] = tostring(k) .. " " .. fmt(v)
			end
		end
	end
	return table.concat(parts, " · ")
end

local windowRows = {}
for _, r in ipairs(windowRules) do
	local label = matchSummary(r.match)
	if label == "" then
		label = r.name or "Window rule"
	end
	windowRows[#windowRows + 1] = { label = label, value = ruleSummary(r) }
end
push(ruleGroups, group("Window rules", windowRows))
addSection("rules", "Rules", "󰈙", ruleGroups)

-- Environment
local function isSecret(key)
	local up = key:upper()
	return up:find("KEY", 1, true) or up:find("TOKEN", 1, true) or up:find("SECRET", 1, true) or up:find("PASSWORD", 1, true) or up:find("CREDENTIAL", 1, true)
end

local envRows = {}
local orderedEnv = {}
for _, e in ipairs(envVars) do
	orderedEnv[#orderedEnv + 1] = e
end
table.sort(orderedEnv, function(a, b)
	return a.key < b.key
end)
for _, e in ipairs(orderedEnv) do
	envRows[#envRows + 1] = { label = e.key, value = isSecret(e.key) and "••••••••" or e.value }
end
addSection("environment", "Environment", "󰇧", { group("Variables", envRows) })

-- Autostart
local startRows = {}
for _, cmd in ipairs(startExecs) do
	startRows[#startRows + 1] = { label = cmd, value = "" }
end
addSection("autostart", "Autostart", "󰐊", { group("Startup commands", startRows) })

-- ── JSON output ────────────────────────────────────────────────────────────

local function jsonEscape(s)
	s = s:gsub("\\", "\\\\")
	s = s:gsub('"', '\\"')
	s = s:gsub("\n", "\\n")
	s = s:gsub("\r", "\\r")
	s = s:gsub("\t", "\\t")
	s = s:gsub("[%z\1-\31]", function(c)
		return string.format("\\u%04x", c:byte())
	end)
	return s
end

local function isArray(t)
	local n = 0
	for k in pairs(t) do
		if type(k) ~= "number" then
			return false
		end
		n = n + 1
	end
	return n == #t
end

local function encode(v)
	local t = type(v)
	if t == "nil" then
		return "null"
	elseif t == "boolean" or t == "number" then
		return tostring(v)
	elseif t == "string" then
		return '"' .. jsonEscape(v) .. '"'
	elseif t == "table" then
		if isArray(v) then
			local parts = {}
			for i = 1, #v do
				parts[#parts + 1] = encode(v[i])
			end
			return "[" .. table.concat(parts, ",") .. "]"
		end
		local parts = {}
		for _, k in ipairs(sortedKeys(v)) do
			parts[#parts + 1] = '"' .. jsonEscape(tostring(k)) .. '":' .. encode(v[k])
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return '"' .. jsonEscape(tostring(v)) .. '"'
end

io.write(encode({
	configDir = confDir,
	mainFile = mainFile,
	error = err,
	sections = sections,
}))
