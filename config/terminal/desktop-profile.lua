local home = os.getenv("HOME") or ""

-- Load a file Anserin writes (it may not exist yet, e.g. on the very first boot) without stopping the rest.
local function load_if_present(path)
    local f = io.open(path, "r")
    if not f then return end
    f:close()
    local ok, err = pcall(dofile, path)
    if not ok then print("Anserin: " .. path .. ": " .. tostring(err)) end
end

load_if_present(home .. "/.config/anserin/terminal/hyprland.lua")
-- Anserin's shortcuts, made from your own binds: only keys you do not use are taken (src/scripts/hypr-keybinds.py).
load_if_present(home .. "/.config/anserin/hyprland/keybinds.lua")
-- Your own binds moved to other keys in Control -> Keybind (src/scripts/user-keybinds.py); your hyprland.lua is unchanged.
load_if_present(home .. "/.config/anserin/hyprland/user-keybinds.lua")

-- Your close-window keys close the Claude Code panel instead while the pointer is over it (it floats over the windows,
-- so it is closed like a program of its own). The keys come from your own hl.dsp.window.close() binds, written to
-- close-keys by src/scripts/hypr-keybinds.py; the panel writes where it is to panel-rect ("x y w h", layout pixels).
-- Closing a window also quits its app (src/scripts/close_window.sh). A window close alone leaves tray and background
-- apps (Discord, Brave with background apps) running with no window. Only windows closed here are remembered, and the
-- quit check starts when Hyprland reports that the window really went away: an app that still shows a window (a "save
-- changes?" question) is never killed, and a question answered slowly is handled too. Reloading the config cannot lose
-- the check, because it runs as a normal process, not as a timer.
if not _G._anserinCloseAndQuit then
    local pending = {}
    _G._anserinCloseAndQuit = function(win)
        local addr = (win and win.address) and tostring(win.address):lower() or ""
        local pid = win and tonumber(win.pid) or nil
        if addr == "" or not pid then return false end
        pending[addr] = pid
        hl.dispatch(hl.dsp.window.close({ window = "address:" .. addr }))
        return true
    end
    hl.on("window.close", function(w)
        local addr = (w and w.address) and tostring(w.address):lower() or ""
        local pid = addr ~= "" and pending[addr] or nil
        if not pid then return end
        pending[addr] = nil
        hl.dispatch(hl.dsp.exec_cmd("anserin close_window " .. tostring(pid)))
    end)
end
local function pointer_over_claude_panel()
    local run = (os.getenv("XDG_RUNTIME_DIR") or "") .. "/anserin"
    -- a panel-rect left behind by a shell that crashed must not stop the key from closing windows
    local pf = io.open(run .. "/quickshell.pid", "r")
    local pid = pf and pf:read("n")
    if pf then pf:close() end
    local alive = pid and math.tointeger(pid) and io.open("/proc/" .. math.tointeger(pid) .. "/cmdline", "r")
    if not alive then return false end
    alive:close()
    local f = io.open(run .. "/claude/panel-rect", "r")
    if not f then return false end
    local x, y, w, h = f:read("n", "n", "n", "n")
    f:close()
    local c = hl.get_cursor_pos()
    return x ~= nil and h ~= nil and c ~= nil and c.x >= x and c.x < x + w and c.y >= y and c.y < y + h
end
local close_keys = io.open(home .. "/.config/anserin/hyprland/close-keys", "r")
if close_keys then
    for keys in close_keys:lines() do
        if keys:match("%S") then
            pcall(hl.unbind, keys)
            -- the description must not start with "Anserin": Control -> Keybind would then hide your Close window bind
            local ok, err = pcall(hl.bind, keys, function()
                if pointer_over_claude_panel() then
                    hl.dispatch(hl.dsp.exec_cmd("anserin ipc call claude close"))
                else
                    -- Remember the window, close it; its close event starts the app quit check.
                    local win = hl.get_active_window and hl.get_active_window() or nil
                    if not (_G._anserinCloseAndQuit and _G._anserinCloseAndQuit(win)) then
                        hl.dispatch(hl.dsp.window.close())
                    end
                end
            end, { description = "Close window and quit the app (or the Claude Code panel under the pointer)" })
            if not ok then print("Anserin: close key " .. keys .. ": " .. tostring(err)) end
        end
    end
    close_keys:close()
end
-- A submap with no working binds: Control -> Keybind turns it on while it records new keys, so the keys reach it and
-- run nothing. Hyprland only knows a submap that has a bind, so it holds one that is turned off.
pcall(hl.define_submap, "anserin-keybind", "reset", function()
    local held = hl.bind("SUPER + CTRL + ALT + SHIFT + F24", hl.dsp.submap("reset"), { description = "Anserin keybind recorder" })
    if held then held:set_enabled(false) end
end)

-- The theme circle's still picture of the screen (ui/display/DesktopReveal.qml) must appear at once, not fade in.
pcall(hl.layer_rule, { name = "anserin-theme-reveal", match = { namespace = "^anserin-theme-reveal$" }, no_anim = true })

-- SDDM's "Hyprland (Anserin)" session (the New theme's star chip) starts the shell at login.
-- Hyprland's own background stays black until the startup fade covers it, so it never flashes.
if os.getenv("ANSERIN_SESSION") == "1" then
    hl.config({ misc = { disable_hyprland_logo = true, background_color = 0xff000000 } })
    hl.on("hyprland.start", function()
        hl.exec_cmd('mkdir -p "$XDG_RUNTIME_DIR/anserin" && exec anserin login >>"$XDG_RUNTIME_DIR/anserin/fork.log" 2>&1')
    end)
end

-- Clipboard history for Anserin's clipboard (cliphist), unless something already records it (the "^" makes pgrep
-- look only at real wl-paste processes, not at this shell line, which contains the same words).
hl.on("hyprland.start", function()
    hl.exec_cmd('pgrep -u "$USER" -f "^wl-paste --type text --watch cliphist" >/dev/null || exec wl-paste --type text --watch cliphist store')
    hl.exec_cmd('pgrep -u "$USER" -f "^wl-paste --type image --watch cliphist" >/dev/null || exec wl-paste --type image --watch cliphist store')
end)
