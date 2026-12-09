#!/usr/bin/env lua
-- Evaluate keybinds.lua with stubbed Hyprland Lua APIs and print a JSON
-- array of keybinds for the launcher panel.

local home = os.getenv("HOME") or ""
local path = arg[1] or (home .. "/.config/hypr/config/keybinds.lua")

local binds = {}

-- Recursive callable table: hl.dsp.window.close(), hl.dsp.focus({...}), etc.
local function make_node(path)
    local node = {}
    return setmetatable(node, {
        __index = function(_, key)
            return make_node(path .. "." .. key)
        end,
        __call = function(_, arg)
            return { __dispatcher = path, arg = arg }
        end,
    })
end

local dsp = make_node("dsp")

local function exec_description(cmd)
    cmd = tostring(cmd or "")
    local descriptions = {
        kitty = "Open terminal",
        code = "Open editor",
        ["brave-origin"] = "Open browser",
        dolphin = "Open file manager",
        spotify = "Open Spotify",
    }
    if descriptions[cmd] then
        return descriptions[cmd]
    end

    if cmd:find("toggleLauncher", 1, true) then return "Open application launcher" end
    if cmd:find("activateLockscreen", 1, true) then return "Lock screen" end
    if cmd:find("wallpaperPicker", 1, true) then return "Open wallpaper picker" end
    if cmd:find("hyprshot", 1, true) and cmd:find("tesseract", 1, true) then
        return "Screenshot region to clipboard (OCR)"
    end
    if cmd:find("hyprshot", 1, true) then return "Screenshot region" end
    if cmd:find("hyprpicker", 1, true) then return "Pick color" end
    if cmd:find("hyprshutdown", 1, true) then return "Exit Hyprland" end
    if cmd:find("playerctl", 1, true) then
        if cmd:find("next", 1, true) then return "Next track" end
        if cmd:find("play-pause", 1, true) then return "Play/pause" end
        if cmd:find("previous", 1, true) then return "Previous track" end
    end

    return cmd
end

local function workspace_description(value)
    if type(value) == "number" then
        return "workspace " .. value
    end
    if value == "e+1" then return "next workspace" end
    if value == "e-1" then return "previous workspace" end
    return "workspace " .. tostring(value)
end

local function dispatcher_description(dispatcher)
    if type(dispatcher) == "string" then
        return dispatcher
    end
    if type(dispatcher) ~= "table" then
        return tostring(dispatcher)
    end

    local name = dispatcher.__dispatcher or "dispatcher"
    local arg = dispatcher.arg

    if name == "dsp.exec_cmd" then
        return exec_description(arg)
    elseif name == "dsp.window.close" then
        return "Close window"
    elseif name == "dsp.window.float" then
        return "Toggle floating"
    elseif name == "dsp.window.pseudo" then
        return "Toggle pseudo-tiling"
    elseif name == "dsp.window.fullscreen" then
        return "Toggle fullscreen"
    elseif name == "dsp.window.drag" then
        return "Drag window"
    elseif name == "dsp.window.resize" then
        return "Resize window"
    elseif name == "dsp.window.move" then
        local workspace = type(arg) == "table" and arg.workspace or nil
        if workspace ~= nil then
            return "Move window to " .. workspace_description(workspace)
        end
        return "Move window"
    elseif name == "dsp.focus" then
        if type(arg) == "table" then
            if arg.direction then
                return "Focus " .. tostring(arg.direction)
            end
            if arg.workspace ~= nil then
                return "Focus " .. workspace_description(arg.workspace)
            end
        end
        return "Focus window"
    elseif name == "dsp.exit" then
        return "Exit Hyprland"
    end

    local pretty = name:gsub("^dsp%.", ""):gsub("%.", " "):gsub("_", " ")
    return (pretty:gsub("^%l", string.upper))
end

local hl = {
    bind = function(keys, dispatcher, options)
        local info = debug.getinfo(2, "l")
        binds[#binds + 1] = {
            keys = tostring(keys),
            description = (options and options.description) or dispatcher_description(dispatcher),
            line = info and info.currentline or 0,
            locked = options and options.locked and true or false,
            mouse = options and options.mouse and true or false,
        }
    end,
    dsp = dsp,
}

-- Ignore any unknown top-level hl.* calls instead of failing the whole panel.
setmetatable(hl, {
    __index = function()
        return function() end
    end,
})

_G.hl = hl

local chunk, load_error = loadfile(path)
if not chunk then
    io.stderr:write(load_error or ("Could not load " .. path))
    os.exit(1)
end

local ok, run_error = pcall(chunk)
if not ok then
    io.stderr:write(tostring(run_error))
    os.exit(1)
end

-- Find standalone comment lines that introduce a bind or a loop of binds.
local lines = {}
local file = io.open(path, "r")
if file then
    for line in file:lines() do
        lines[#lines + 1] = line
    end
    file:close()
end

local sections = {}
for i, line in ipairs(lines) do
    local comment = line:match("^%s*%-%-%s*(.-)%s*$")
    if comment and comment ~= "" and not comment:match("^[-]+$")
        and not comment:match("^hl%.") and not comment:match("^local%s")
        and not comment:match("^for%s") then
        local j = i + 1
        while j <= #lines and lines[j]:match("^%s*$") do
            j = j + 1
        end
        if j <= #lines then
            local next_line = lines[j]:match("^%s*(.-)%s*$")
            if next_line:match("^hl%.bind%s*%(") or next_line:match("^hl%.bind%s*$") or next_line:match("^for%s") then
                sections[#sections + 1] = { line = i, title = comment }
            end
        end
    end
end

local function category_for(line)
    local title = "Keybinds"
    for _, section in ipairs(sections) do
        if section.line <= line then
            title = section.title
        else
            break
        end
    end
    return title
end

local function json_string(value)
    local text = tostring(value or "")
    text = text:gsub("\\", "\\\\")
    text = text:gsub('"', '\\"')
    text = text:gsub("\n", "\\n")
    text = text:gsub("\r", "\\r")
    text = text:gsub("\t", "\\t")
    text = text:gsub("[%z\1-\31]", function(char)
        return string.format("\\u%04x", string.byte(char))
    end)
    return '"' .. text .. '"'
end

local output = {}
for _, bind in ipairs(binds) do
    output[#output + 1] = table.concat({
        '{"category":' .. json_string(category_for(bind.line)),
        '"keys":' .. json_string(bind.keys),
        '"description":' .. json_string(bind.description),
        '"locked":' .. tostring(bind.locked and true or false),
        '"mouse":' .. tostring(bind.mouse and true or false) .. "}",
    }, ",")
end

io.write("[", table.concat(output, ","), "]\n")
