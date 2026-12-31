-- One native key listener: fresh installs work without a CET binding.
local Input = { key = "IK_F6", shift = true, overlay = false, held = false }

local function save()
  local file = io.open("hotkey.json", "w")
  if not file then print("[Build Your Own Crew] Could not save hotkey settings."); return end
  file:write(json.encode({key = Input.key, shift = Input.shift}))
  file:close()
end

local function gameplay()
  local player = Game.GetPlayer()
  if not player or player:IsDead() or Input.overlay then return false end
  local defs = Game.GetAllBlackboardDefs()
  local boards = Game.GetBlackboardSystem()
  local ui, photo = boards:Get(defs.UI_System), boards:Get(defs.PhotoMode)
  return not (ui and ui:GetBool(defs.UI_System.IsInMenu))
    and not (photo and photo:GetBool(defs.PhotoMode.IsActive))
end

function Input.Handle(event)
  if event:GetKey().value ~= Input.key then return end
  local action = event:GetAction().value
  if action == "IACT_Release" then Input.held = false; return end
  if action ~= "IACT_Press" or Input.held then return end
  Input.held = true
  if event:IsShiftDown() ~= Input.shift or event:IsControlDown() or event:IsAltDown() then return end
  if not gameplay() then return end
  local ok, err = pcall(Input.call)
  if not ok then print("[Build Your Own Crew] Crew call failed: " .. tostring(err)) end
end

function Input.Install(call)
  Input.call = call
  local file = io.open("hotkey.json", "r")
  if file then
    local ok, config = pcall(json.decode, file:read("*a")); file:close()
    if ok and type(config) == "table" then
      if type(config.key) == "string" and config.key:match("^IK_%w+$") then Input.key = config.key end
      if type(config.shift) == "boolean" then Input.shift = config.shift end
    end
  end
  Input.listener = NewProxy({OnKeyInput = {args = {"handle:KeyInputEvent"}, callback = Input.Handle}})
  Game.GetCallbackSystem():RegisterCallback("Input/Key", Input.listener:Target(), Input.listener:Function("OnKeyInput"), true)
  local settings = GetMod("nativeSettings")
  if not settings then print("[Build Your Own Crew] Install Native Settings UI to change Shift+F6."); return end
  settings.addTab("/byoc", "Build Your Own Crew")
  settings.addKeyBinding("/byoc", "Call reinforcements", "Call a random available ground or AV team. Default: Shift+F6.",
    Input.key, "IK_F6", false, function(key) Input.key = key; Input.held = false; save() end)
  settings.addSwitch("/byoc", "Require Shift", "Hold either Shift key while pressing the reinforcement key. Enabled by default.",
    Input.shift, true, function(enabled) Input.shift = enabled; Input.held = false; save() end)
end

function Input.Shutdown()
  if Input.listener then
    Game.GetCallbackSystem():UnregisterCallback("Input/Key", Input.listener:Target(), Input.listener:Function("OnKeyInput"))
    Input.listener = nil
  end
  Input.held = false
end

return Input
