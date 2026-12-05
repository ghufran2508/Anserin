-- Reads a Hyprland Lua config the way Hyprland would, but with a stand-in `hl` that only records the binds, and prints
-- them as JSON (used by src/scripts/user-keybinds.py for Control -> Keybind).
--   lua hypr-binds-read.lua <hyprland.lua> [skip-dir ...]
-- Files under a skip dir (Anserin's own) are not run; binds made after the first of them are marked `late`, since an
-- override loaded from there could not move them. Each action is written back as Lua (`hl.dsp.window.close()`), so it
-- can be bound again on another key; a Lua function as the action cannot be, and is left out (`action` empty).
-- Nothing is executed: exec/os calls are stand-ins, files are opened read-only, and a runaway loop is stopped.

local config = arg[1]
if not config then io.stderr:write("usage: hypr-binds-read.lua <hyprland.lua> [skip-dir ...]\n"); os.exit(2) end
local confdir = config:match("^(.*)/[^/]*$") or "."
local skips = {}
for i = 2, #arg do skips[#skips + 1] = (arg[i]:gsub("/+$", "")) .. "/" end

local real_open, real_loadfile, real_getenv = io.open, loadfile, os.getenv

---------------------------------------------------------------- Lua values back to Lua source
local DSP = {}   -- dispatcher stand-ins -> their source text

local function is_ident(s) return type(s) == "string" and s:match("^[%a_][%w_]*$") ~= nil end

local function lua_text(v, depth)
    depth = depth or 0
    if depth > 8 then error("too deep") end
    local t = type(v)
    if t == "string" then return (string.format("%q", v):gsub("\\\n", "\\n")) end
    if t == "number" then
        if math.type and math.type(v) == "integer" then return tostring(v) end
        return string.format("%.17g", v)
    end
    if t == "boolean" or t == "nil" then return tostring(v) end
    if t == "table" then
        if DSP[v] then return DSP[v] end
        local n, parts = #v, {}
        for i = 1, n do parts[#parts + 1] = lua_text(v[i], depth + 1) end
        local keys = {}
        for k in pairs(v) do
            if not (math.type and math.type(k) == "integer" and k >= 1 and k <= n) then keys[#keys + 1] = k end
        end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        for _, k in ipairs(keys) do
            local key = is_ident(k) and k or ("[" .. lua_text(k, depth + 1) .. "]")
            parts[#parts + 1] = key .. " = " .. lua_text(v[k], depth + 1)
        end
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    error("cannot write a " .. t)
end

---------------------------------------------------------------- JSON out
local function json(v)
    local t = type(v)
    if t == "nil" then return "null" end
    if t == "boolean" then return tostring(v) end
    if t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "null" or tostring(v) end
    if t == "string" then
        return '"' .. v:gsub('[%c"\\]', function(c)
            local map = { ['"'] = '\\"', ['\\'] = '\\\\', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
            return map[c] or string.format("\\u%04x", c:byte())
        end) .. '"'
    end
    if t == "table" then
        if v[1] ~= nil or next(v) == nil and getmetatable(v) == "array" then
            local parts = {}
            for _, x in ipairs(v) do parts[#parts + 1] = json(x) end
            return "[" .. table.concat(parts, ",") .. "]"
        end
        local keys, parts = {}, {}
        for k in pairs(v) do keys[#keys + 1] = tostring(k) end
        table.sort(keys)
        for _, k in ipairs(keys) do parts[#parts + 1] = json(k) .. ":" .. json(v[k]) end
        return "{" .. table.concat(parts, ",") .. "}"
    end
    return "null"
end
local function array(t) return setmetatable(t, { __metatable = "array" }) end

---------------------------------------------------------------- the stand-in hl
local binds, notes = array({}), array({})
local late, submap = false, ""

-- hl.dsp.<path>(...) -> a dispatcher whose text is that call
local function dsp_ns(path)
    return setmetatable({}, {
        __index = function(_, k) return dsp_ns(path .. "." .. k) end,
        __call = function(_, ...)
            local args, parts = table.pack(...), {}
            local ok, err = pcall(function()
                for i = 1, args.n do parts[i] = lua_text(args[i]) end
            end)
            local d = {}
            DSP[d] = ok and (path .. "(" .. table.concat(parts, ", ") .. ")") or false
            return d
        end,
    })
end

-- anything else on hl: callable (does nothing) and indexable; get_* calls give an empty table
local function anything(name)
    return setmetatable({}, {
        __index = function(_, k) return anything(k) end,
        __call = function() if tostring(name):match("^get_") then return {} end return nil end,
    })
end

local function bind_object(rec)
    local o = {}
    function o.set_enabled(_, on) rec.enabled = on and true or false end
    function o.is_enabled() return rec.enabled end
    function o.unbind() rec.removed = true end
    function o.remove() rec.removed = true end
    return setmetatable(o, { __index = function(_, k) return rec[k] end })
end

local function norm(keys) return (tostring(keys):gsub("%s+", ""):upper()) end

local hl = setmetatable({}, { __index = function(_, k) return anything(k) end })
hl.dsp = dsp_ns("hl.dsp")
hl.bind = function(keys, action, opts)
    local info = debug.getinfo(2, "Sl") or {}
    local rec = { keys = tostring(keys), enabled = true, removed = false, late = late, submap = submap,
                  file = info.short_src or "", line = info.currentline or 0, action = "", opts = "",
                  description = "", order = #binds + 1 }
    if type(action) == "table" and DSP[action] then rec.action = DSP[action] end
    if type(action) == "function" then rec.kind = "function" end
    if type(opts) == "table" then
        rec.description = tostring(opts.description or opts.desc or "")
        local ok, text = pcall(lua_text, opts)
        rec.opts = ok and text or ""
        if not ok then rec.action = "" end
    end
    binds[#binds + 1] = rec
    return bind_object(rec)
end
hl.unbind = function(keys)
    local k = norm(keys)
    for _, rec in ipairs(binds) do if norm(rec.keys) == k and rec.submap == submap then rec.removed = true end end
end
hl.define_submap = function(name, reset_or_fn, fn)
    local body = type(reset_or_fn) == "function" and reset_or_fn or fn
    if type(body) ~= "function" then return end
    local before = submap
    submap = tostring(name)
    local ok, err = pcall(body)
    submap = before
    if not ok then notes[#notes + 1] = "submap " .. tostring(name) .. ": " .. tostring(err) end
end

---------------------------------------------------------------- a quiet environment to run the config in
local env = {}
local function skipped(path)
    for _, s in ipairs(skips) do if path:sub(1, #s) == s then return true end end
    return false
end
local function resolve(path)
    path = tostring(path)
    if path:sub(1, 1) == "~" then path = (real_getenv("HOME") or "") .. path:sub(2) end
    if path:sub(1, 1) ~= "/" then path = confdir .. "/" .. path end
    return path
end
local function run_file(path, ...)
    path = resolve(path)
    if skipped(path) then late = true; return nil end
    local chunk, err = real_loadfile(path, "t", env)
    if not chunk then error(err, 0) end
    return chunk(...)
end

for _, name in ipairs({ "assert", "error", "ipairs", "next", "pairs", "pcall", "rawequal", "rawget", "rawlen", "rawset",
                        "select", "setmetatable", "getmetatable", "tonumber", "tostring", "type", "xpcall" }) do
    env[name] = _G[name]
end
env.string, env.table, env.math, env.utf8 = string, table, math, utf8
env.unpack = table.unpack
env.print = function() end
env.hl = hl
env.os = { getenv = real_getenv, time = os.time, date = os.date, clock = os.clock,
           execute = function() return nil end, remove = function() return nil end, rename = function() return nil end,
           exit = function() error("os.exit", 0) end }
env.io = {
    open = function(path, mode)
        if mode and not tostring(mode):match("^r") then return nil, "read-only" end
        return real_open(resolve(path), "r")
    end,
    lines = function(path) return io.lines(resolve(path)) end,
    write = function() end,
    popen = function() return nil end,
}
env.dofile = function(path) return run_file(path) end
env.loadfile = function(path, mode, e)
    path = resolve(path)
    if skipped(path) then late = true; return function() end end
    return real_loadfile(path, "t", e or env)
end
env.load = function(chunk, name, mode, e) return load(chunk, name, "t", e or env) end
local loaded = {}
env.package = { loaded = loaded, path = confdir .. "/?.lua;" .. confdir .. "/?/init.lua" }
env.require = function(name)
    if loaded[name] ~= nil then return loaded[name] end
    local rel = tostring(name):gsub("%.", "/")
    for _, cand in ipairs({ confdir .. "/" .. rel .. ".lua", confdir .. "/" .. rel .. "/init.lua" }) do
        local f = real_open(cand, "r")
        if f then
            f:close()
            local result = run_file(cand, name)
            loaded[name] = result == nil and true or result
            return loaded[name]
        end
    end
    error("module '" .. tostring(name) .. "' not found", 2)
end
env._G = env

-- a config that loops forever is stopped (about a second of work)
debug.sethook(function() error("the config took too long to read", 0) end, "", 200000000)
local ok, err = pcall(run_file, config)
debug.sethook()
if not ok then notes[#notes + 1] = tostring(err) end

local out = array({})
for _, rec in ipairs(binds) do
    if not rec.removed then out[#out + 1] = rec end
end
io.write(json({ binds = out, notes = notes, complete = ok }), "\n")
