.pragma library

function luaStr(s) {
    return "'" + String(s || "").replace(/\\/g, "\\\\").replace(/'/g, "\\'") + "'";
}

function normalizeAddr(addr) {
    const s = String(addr || "").trim().toLowerCase();
    if (s === "") return "";
    return s.startsWith("0x") ? s : ("0x" + s);
}

// Safe pcall-guarded Lua wrapper: prevents Hyprland cursor warps AND guarantees zero `runtime error in lua` banners.
function wrapNoWarp(innerLua) {
    return "function() "
        + "local cp = hl and hl.get_cursor_pos and hl.get_cursor_pos() or nil; "
        + "local ok_nw, prev_nw = pcall(hl.get_config, 'cursor:no_warps'); "
        + "local was_nw = ok_nw and (prev_nw == true or prev_nw == 1); "
        + "if not was_nw then pcall(hl.config, { cursor = { no_warps = true } }) end; "
        + "pcall(function() " + innerLua + " end); "
        + "if not was_nw then pcall(hl.config, { cursor = { no_warps = false } }) end; "
        + "if cp then "
        + "  local np = hl.get_cursor_pos(); "
        + "  if not np or math.abs(np.x - cp.x) > 1 or math.abs(np.y - cp.y) > 1 then "
        + "    pcall(function() hl.dispatch(hl.dsp.cursor.move({ x = cp.x, y = cp.y })) end) "
        + "  end "
        + "end "
        + "end";
}

function buildClearNoAnimTagLua(addrs) {
    let tbl = "{";
    for (let i = 0; i < addrs.length; i++) tbl += "[" + luaStr(addrs[i]) + "]=true,";
    tbl += "}";
    return "function() "
        + "local wants = " + tbl + "; "
        + "for _, c in ipairs(hl.get_windows() or {}) do "
        + "  if c and c.address then "
        + "    local a = tostring(c.address):lower(); "
        + "    if wants[a] or wants['0x' .. a] then "
        + "      pcall(function() hl.dispatch(hl.dsp.window.tag({ window = c, tag = '-anserin-stage-noanim' })) end); "
        + "    end "
        + "  end "
        + "end "
        + "end";
}

function buildRestoreWindowLua(addr, focusWin, isSwap, floatRect, unfloatOnRestore, targetRect) {
    const preAlignRect = unfloatOnRestore ? targetRect : floatRect;
    const alignLua = (preAlignRect && preAlignRect.w > 40 && preAlignRect.h > 40)
        ? ("if c.floating and c.address then "
           + "local wref = 'address:' .. tostring(c.address); "
           + "pcall(function() hl.dispatch(hl.dsp.window.resize({ window = wref, x = " + Math.round(preAlignRect.w) + ", y = " + Math.round(preAlignRect.h) + ", relative = false })) end); "
           + "pcall(function() hl.dispatch(hl.dsp.window.move({ window = wref, x = " + Math.round(preAlignRect.x) + ", y = " + Math.round(preAlignRect.y) + ", relative = false })) end); "
           + "end; ")
        : "";
    const hasTiledTagHelper = "local function hasTiledTag(w) if not w or type(w.tags) ~= 'table' then return false end; for _, tg in ipairs(w.tags) do if tg == 'anserin-stage-tiled' then return true end end; return false end; ";
    const unfloatLua = ""
        + "local shouldUnfloat = " + (unfloatOnRestore ? "true" : "hasTiledTag(c)") + "; "
        + "if shouldUnfloat and c.floating then pcall(function() hl.dispatch(hl.dsp.window.float({ window = c, action = 'toggle' })) end) end; "
        + "pcall(function() hl.dispatch(hl.dsp.window.tag({ window = c, tag = '-anserin-stage-tiled' })) end); ";
    const layoutHook = isSwap
        ? "if _G.AnserinScrollable and _G.AnserinScrollable.stage_swap_end and c.stable_id then pcall(_G.AnserinScrollable.stage_swap_end, c.stable_id) end; "
        : "if _G.AnserinScrollable and _G.AnserinScrollable.stage_return and c.stable_id then pcall(_G.AnserinScrollable.stage_return, c.stable_id, anchorId) end; ";
    const inner = focusWin
        ? (""
            + hasTiledTagHelper
            + "local mon = hl.get_active_monitor(); "
            + "local ws = (mon and mon.active_workspace and type(mon.active_workspace.id) == 'number' and mon.active_workspace.id >= 1) and mon.active_workspace.id or 1; "
            + "local prev = hl.get_active_window(); "
            + "local anchorId = (prev and prev.mapped and not prev.floating and prev.workspace and prev.workspace.id == ws) and prev.stable_id or nil; "
            + "local want = " + luaStr(addr) + "; "
            + "local function same(w) if not w or not w.address then return false end; local a = tostring(w.address):lower(); return a == want or ('0x' .. a) == want end; "
            + "for _, c in ipairs(hl.get_windows() or {}) do "
            + "  if same(c) then "
            + (isSwap ? "" : layoutHook)
            + alignLua
            + "    hl.dispatch(hl.dsp.window.move({ window = c, workspace = ws, follow = false })); "
            + unfloatLua
            + (isSwap ? layoutHook : "")
            + "    hl.dispatch(hl.dsp.focus({ window = c })); "
            + "    break; "
            + "  end "
            + "end; ")
        : (""
            + hasTiledTagHelper
            + "local mon = hl.get_active_monitor(); "
            + "local ws = (mon and mon.active_workspace and type(mon.active_workspace.id) == 'number' and mon.active_workspace.id >= 1) and mon.active_workspace.id or 1; "
            + "local prev = hl.get_active_window(); "
            + "local anchorId = (prev and prev.mapped and not prev.floating and prev.workspace and prev.workspace.id == ws) and prev.stable_id or nil; "
            + "local want = " + luaStr(addr) + "; "
            + "local function same(w) if not w or not w.address then return false end; local a = tostring(w.address):lower(); return a == want or ('0x' .. a) == want end; "
            + "for _, c in ipairs(hl.get_windows() or {}) do "
            + "  if same(c) then "
            + layoutHook
            + alignLua
            + "    hl.dispatch(hl.dsp.window.move({ window = c, workspace = ws, follow = false })); "
            + unfloatLua
            + "    break; "
            + "  end "
            + "end; "
            + "if prev and prev.mapped and not same(prev) then "
            + "  hl.dispatch(hl.dsp.focus({ window = prev })); "
            + "end; ");
    return wrapNoWarp(inner);
}

function buildShortcutLua(prevShortcut, wantPark, qsDir) {
    const safeQsDir = String(qsDir || "").replace(/'/g, "'\\''");
    const qsCmd = "quickshell -p '" + safeQsDir + "/Shell.qml' ipc call stage park";
    let code = "";
    if (prevShortcut !== "" && prevShortcut !== wantPark) {
        code += "pcall(hl.unbind, " + luaStr(prevShortcut) + "); ";
    }
    if (wantPark !== "") {
        code += "pcall(hl.unbind, " + luaStr(wantPark) + "); "
              + "pcall(hl.bind, " + luaStr(wantPark) + ", hl.dsp.exec_cmd(" + luaStr(qsCmd) + "), "
              + "{ description = 'Anserin: Stage Dock park' }); ";
    }
    return code !== "" ? ("function() " + code + " end") : "";
}

function buildLayerRulesLua() {
    return "function() "
        + "if not _G._anserinStageLayerRule and hl and hl.layer_rule then "
        + "  local ok, r = pcall(hl.layer_rule, { name = 'anserin-stage-no-anim', match = { namespace = '^anserin-stage-(dock|flight)$' }, no_anim = true }); "
        + "  if ok then _G._anserinStageLayerRule = r end "
        + "end; "
        + "if not _G._anserinStageWinNoAnimRule and hl and hl.window_rule then "
        + "  local ok2, r2 = pcall(hl.window_rule, { name = 'anserin-stage-win-noanim', match = { tag = 'anserin-stage-noanim' }, no_anim = true }); "
        + "  if ok2 then _G._anserinStageWinNoAnimRule = r2 end "
        + "end "
        + "end";
}

function buildParkLua(targetAddr, specialName) {
    const inner = ""
        + "local w = nil; "
        + (targetAddr !== ""
            ? ("local want = " + luaStr(targetAddr) + "; "
               + "for _, c in ipairs(hl.get_windows() or {}) do "
               + "  if c and c.address then local a = tostring(c.address):lower(); if a == want or ('0x' .. a) == want then w = c; break end end "
               + "end; ")
            : "w = hl.get_active_window(); ")
        + "if w and w.mapped and (not w.workspace or w.workspace.name ~= " + luaStr(specialName) + ") and (w.fullscreen ~= true and (type(w.fullscreen) ~= 'number' or w.fullscreen < 2)) and not w.pinned then "
        + "  pcall(function() hl.dispatch(hl.dsp.window.tag({ window = w, tag = '+anserin-stage-noanim' })) end); "
        + "  if not w.floating then "
        + "    pcall(function() hl.dispatch(hl.dsp.window.tag({ window = w, tag = '+anserin-stage-tiled' })) end); "
        + "    hl.dispatch(hl.dsp.window.float({ window = w, action = 'toggle' })); "
        + "  end; "
        + "  hl.dispatch(hl.dsp.window.move({ window = w, workspace = " + luaStr(specialName) + ", follow = false })); "
        + "end; ";
    return wrapNoWarp(inner);
}

function buildSwapParkOutLua(outNorm, inAddr, specialName, isTiledSwap) {
    const parkOutLua = ""
        + "local outWant = " + luaStr(outNorm) + "; "
        + "local inWant = " + luaStr(inAddr) + "; "
        + "local function same(w, hex) if not w or not w.address or hex == '' then return false end; local a = tostring(w.address):lower(); return a == hex or ('0x' .. a) == hex end; "
        + "local outW, inW = nil, nil; "
        + "for _, c in ipairs(hl.get_windows() or {}) do "
        + "  if same(c, outWant) then outW = c end; "
        + "  if same(c, inWant) then inW = c end; "
        + "end; "
        + "if outW and outW.mapped and (not outW.workspace or outW.workspace.name ~= " + luaStr(specialName) + ") and (outW.fullscreen ~= true and (type(outW.fullscreen) ~= 'number' or outW.fullscreen < 2)) and not outW.pinned then "
        + "  pcall(function() hl.dispatch(hl.dsp.window.tag({ window = outW, tag = '+anserin-stage-noanim' })) end); "
        + (isTiledSwap
            ? ("  if inW and not outW.floating and outW.workspace and type(outW.workspace.id) == 'number' and outW.workspace.id > 0 and _G.AnserinScrollable and _G.AnserinScrollable.stage_swap_begin and outW.stable_id and inW.stable_id then "
               + "    pcall(_G.AnserinScrollable.stage_swap_begin, outW.workspace.id, outW.stable_id, inW.stable_id); "
               + "  end; ")
            : "")
        + "  if not outW.floating then "
        + "    pcall(function() hl.dispatch(hl.dsp.window.tag({ window = outW, tag = '+anserin-stage-tiled' })) end); "
        + "    hl.dispatch(hl.dsp.window.float({ window = outW, action = 'toggle' })); "
        + "  end; "
        + "  hl.dispatch(hl.dsp.window.move({ window = outW, workspace = " + luaStr(specialName) + ", follow = false })); "
        + "end; ";
    return wrapNoWarp(parkOutLua);
}

function buildCloseWindowLua(addr) {
    // Close the window and quit its app: the window-close hook in config/terminal/desktop-profile.lua starts
    // src/scripts/close_window.sh once the window is really gone (a plain close leaves tray apps running).
    const inner = ""
        + "local want = " + luaStr(addr) + "; "
        + "local function same(w) if not w or not w.address then return false end; local a = tostring(w.address):lower(); return a == want or ('0x' .. a) == want end; "
        + "for _, c in ipairs(hl.get_windows() or {}) do "
        + "  if same(c) then "
        + "    if not (_G._anserinCloseAndQuit and _G._anserinCloseAndQuit(c)) then "
        + "      hl.dispatch(hl.dsp.window.close({ window = 'address:' .. tostring(c.address) })); "
        + "    end "
        + "    break "
        + "  end "
        + "end; ";
    return wrapNoWarp(inner);
}

function buildRestoreAllLua(specialName, floatedKeys) {
    let floatedTbl = "{";
    for (let i = 0; i < floatedKeys.length; i++) {
        floatedTbl += "[" + luaStr(floatedKeys[i]) + "]=true,";
    }
    floatedTbl += "}";
    const inner = ""
        + "if _G.AnserinScrollable and _G.AnserinScrollable.stage_clear_all then pcall(_G.AnserinScrollable.stage_clear_all) end; "
        + "local mon = hl.get_active_monitor(); "
        + "local ws = (mon and mon.active_workspace and type(mon.active_workspace.id) == 'number' and mon.active_workspace.id >= 1) and mon.active_workspace.id or 1; "
        + "local hasTiledTag = function(w) if not w or type(w.tags) ~= 'table' then return false end; for _, tg in ipairs(w.tags) do if tg == 'anserin-stage-tiled' then return true end end; return false end; "
        + "local prev = hl.get_active_window(); "
        + "local anchorId = (prev and prev.mapped and not prev.floating and prev.workspace and prev.workspace.id == ws) and prev.stable_id or nil; "
        + "local unfloatMap = " + floatedTbl + "; "
        + "for _, c in ipairs(hl.get_windows() or {}) do "
        + "  if c and c.workspace and c.workspace.name == " + luaStr(specialName) + " then "
        + "    if _G.AnserinScrollable and _G.AnserinScrollable.stage_return and c.stable_id then pcall(_G.AnserinScrollable.stage_return, c.stable_id, anchorId) end; "
        + "    hl.dispatch(hl.dsp.window.move({ window = c, workspace = ws, follow = false })); "
        + "    local a = c.address and tostring(c.address):lower() or ''; "
        + "    if c.floating and (unfloatMap[a] or unfloatMap['0x' .. a] or hasTiledTag(c)) then "
        + "      hl.dispatch(hl.dsp.window.float({ window = c, action = 'toggle' })); "
        + "    end; "
        + "    pcall(function() hl.dispatch(hl.dsp.window.tag({ window = c, tag = '-anserin-stage-tiled' })) end); "
        + "    pcall(function() hl.dispatch(hl.dsp.window.tag({ window = c, tag = '-anserin-stage-noanim' })) end); "
        + "  end "
        + "end; "
        + "if prev and prev.mapped then "
        + "  hl.dispatch(hl.dsp.focus({ window = prev })); "
        + "end; ";
    return wrapNoWarp(inner);
}

function computeSlotZeroRect(mon, inset, cardH, cardGap, minAnchorY) {
    const mn = (mon && mon.name) ? String(mon.name) : "";
    const mx = mon ? mon.x : 0;
    const my = mon ? mon.y : 0;
    const mh = (mon && mon.h > 0) ? mon.h : 900;
    const panelH = cardH * 4 + cardGap * 3;
    const cardW = Math.round(cardH * 1.72);
    const usableH = mh - inset * 2;
    const anchorY = Math.max(
        minAnchorY,
        Math.min(Math.round((usableH - panelH) * 0.5), Math.round(usableH * 0.34) - cardH)
    );
    return {
        x: mx + inset + 10,
        y: my + inset + anchorY,
        w: cardW,
        h: cardH,
        monName: mn,
        planeCenterY: my + inset + anchorY + panelH * 0.5
    };
}

function computeFallbackExpandRect(mon, inset) {
    const mx = mon ? mon.x : 0;
    const my = mon ? mon.y : 0;
    const mw = (mon && mon.w > 0) ? mon.w : 1600;
    const mh = (mon && mon.h > 0) ? mon.h : 900;
    return {
        x: mx + inset + 10,
        y: my + inset + 10,
        w: Math.max(320, mw - inset * 2 - 20),
        h: Math.max(220, mh - inset * 2 - 20)
    };
}
