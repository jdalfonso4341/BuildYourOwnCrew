-- Add an AV call to Backup's existing tablet. Its ten teams, HQ page and files
-- stay owned by Backup. Zero is a display-only selection, never a ground team.
local Menu = {}

local function drawRow(backup)
  local w, h = GetDisplayResolution()
  if type(w) ~= "number" then w, h = w.x, w.y end
  local scale = math.min(math.max(0.45, math.min(3, h / 1080 * (backup.Store.setting("uiScale") or 1))),
    (h - 12) / 1010, w * 0.9 / 620)
  local x = math.floor(w - 642 * scale + 0.5) + 59 * scale
  local y = math.floor((h - 1010 * scale) / 2 + 0.5) + 145 * scale
  local selected = backup.Menu.sel == 0
  local flags = ImGuiWindowFlags.NoTitleBar + ImGuiWindowFlags.NoResize + ImGuiWindowFlags.NoMove
    + ImGuiWindowFlags.NoScrollbar + ImGuiWindowFlags.NoBackground + ImGuiWindowFlags.NoInputs
    + ImGuiWindowFlags.NoSavedSettings + ImGuiWindowFlags.NoFocusOnAppearing
  ImGui.SetNextWindowPos(0, 0, ImGuiCond.Always)
  ImGui.SetNextWindowSize(w, h, ImGuiCond.Always)
  ImGui.PushStyleVar(ImGuiStyleVar.WindowPadding, 0, 0)
  ImGui.PushStyleVar(ImGuiStyleVar.WindowBorderSize, 0)
  ImGui.Begin("Build Your Own Crew###byoc_av_row", flags)
  local ok, err = pcall(function()
    local dl = ImGui.GetWindowDrawList()
    local edge = selected and ImGui.GetColorU32(0, 0.94, 1, 1) or ImGui.GetColorU32(0.20, 0.27, 0.30, 1)
    -- Use the original call-page title space above Alpha; leave all team rows
    -- and the HQ page in their original positions.
    ImGui.ImDrawListAddRectFilled(dl, x, y - 10 * scale, x + 502 * scale, y + 48 * scale,
      ImGui.GetColorU32(0.012, 0.024, 0.039, 1), 0)
    ImGui.ImDrawListAddRectFilled(dl, x, y, x + 502 * scale, y + 40 * scale,
      ImGui.GetColorU32(0.03, selected and 0.12 or 0.07, 0.10, 1), 5 * scale)
    ImGui.ImDrawListAddRect(dl, x, y, x + 502 * scale, y + 40 * scale, edge, 5 * scale, 0, 1.4 * scale)
    ImGui.ImDrawListAddText(dl, 16 * scale, x + 12 * scale, y + 9 * scale,
      selected and ImGui.GetColorU32(1, 1, 1, 1) or ImGui.GetColorU32(0.82, 0.88, 0.90, 1), "AV TEAM")
    ImGui.ImDrawListAddText(dl, 11 * scale, x + 170 * scale, y + 13 * scale,
      selected and ImGui.GetColorU32(0, 1, 0.61, 1) or ImGui.GetColorU32(0.49, 0.56, 0.59, 1),
      selected and "LEFT CLICK - POP SMOKE & CALL" or "POP SMOKE & CALL AIR SUPPORT")
    ImGui.SetCursorScreenPos(0, 0)
    ImGui.Dummy(1, 1)
  end)
  ImGui.End()
  ImGui.PopStyleVar(2)
  if not ok then error(err, 0) end
end

function Menu.Install(backup, callAV)
  if Menu.installed or not backup or not backup.Menu or not backup.Input then return false end
  -- This adapter uses the layout and public table API of Backup 1.3.x.
  if backup.Teams.COUNT ~= 10 or backup.Menu.ROWS ~= 11 then
    print("[Build Your Own Crew] AV menu: unsupported Backup layout.")
    return false
  end
  local tablet, handlers = backup.Menu, backup.Input.handlers
  local show, step, select, draw = tablet.show, tablet.step, tablet.select, tablet.draw
  local extra = tablet.ROWS + 1
  tablet.show = function()
    local opened = show()
    if opened then tablet.sel = 0 end
    return opened
  end
  tablet.step = function(direction)
    if tablet.state ~= "open" or tablet.mode ~= "call" then return step(direction) end
    local position = tablet.sel == 0 and extra or tablet.sel
    local nextRow = ((position - 1 + direction) % extra) + 1
    -- Reuse Backup's activity timer, selection sound and input handling.
    step(direction)
    tablet.sel = nextRow == extra and 0 or nextRow
  end
  tablet.select = function()
    if tablet.state ~= "open" or tablet.mode ~= "call" or tablet.sel ~= 0 then return select() end
    -- Release Backup's weapon/camera/time locks before the flare and AV run.
    tablet.hide()
    return callAV()
  end
  tablet.draw = function()
    draw()
    if tablet.state == "open" and tablet.mode == "call" and not tablet.lastError then
      local ok, err = pcall(drawRow, backup)
      if not ok then
        tablet.forceClose()
        print("[Build Your Own Crew] AV menu: " .. tostring(err))
      end
    end
  end
  handlers.select = tablet.select
  Menu.installed = true
  return true
end

return Menu
