-- Integrates existing NCA dispatchers; no actor spawning, equipment or progression is duplicated.
local Crew = { version = "0.2.3" }
local av = require("av")
local input = require("input")
local menu = require("menu")
local backup, originalCall

local function state()
  return Game.GetScriptableSystemsContainer():Get("BuildYourOwnCrew.CrewVehicles")
end

local function say(text)
  local p = Game.GetPlayer()
  if p then p:SetWarningMessage(text) end
  print("[Build Your Own Crew] " .. text)
end

local function value(n)
  if type(n) == "string" then return n end
  if not n then return "" end
  local name = NameToString(n)
  return name ~= "None" and name or ""
end

local function add(total, part)
  if not part then return end
  for k, n in pairs(part) do
    if type(n) == "number" then total[k] = (total[k] or 0) + n end
  end
end

function Crew.CallGround(index)
  local b = backup
  if not b then return nil end
  local members = b.Teams.members(index)
  local vehicles = state()
  local groups, order, loose = {}, {}, {}
  for _, member in ipairs(members) do
    local entry = b.Nca.find(member.key)
    local id = entry and vehicles:Car(entry.recordID)
    local key = value(id)
    if key and key ~= "" then
      if not groups[key] then groups[key] = {id = id, members = {}}; order[#order + 1] = key end
      groups[key].members[#groups[key].members + 1] = member
    else loose[#loose + 1] = member end
  end
  if #order == 0 then return originalCall(index) end
  local total = {}
  if #loose > 0 then add(total, b.Nca.callMembers(loose, b.Store.setting("callMode"), b.Store.setting("commuteMinutes"), index)) end
  for _, key in ipairs(order) do
    local group = groups[key]
    local ranks = {}
    for i, record in ipairs(vehicles:Members(group.id)) do ranks[TDBID.ToStringDEBUG(record)] = i end
    table.sort(group.members, function(a,b) return (ranks[a.key] or 999) < (ranks[b.key] or 999) end)
    local definition = b.Nca.mod():Vehicle():Get(group.id)
    if definition then
      local seats = vehicles:Seats(group.id)
      local passengerSeats = {}
      for _, seat in ipairs(seats) do if value(seat) ~= "seat_front_left" then passengerSeats[#passengerSeats + 1] = value(seat) end end
      local model = { record = TDBID.ToStringDEBUG(definition.recordID), appearance = value(definition.appearance),
        name = b.Nca.mod():Vehicle():GetDisplayName(group.id), seats = #seats }
      local pick, seatOrder = b.Garage.pick, b.Garage.SEAT_ORDER
      b.Garage.pick = function() return model, "crew assignment" end
      b.Garage.SEAT_ORDER = passengerSeats
      local ok, result = pcall(b.Nca.callMembers, group.members, b.Store.setting("callMode"), b.Store.setting("commuteMinutes"), nil)
      b.Garage.pick, b.Garage.SEAT_ORDER = pick, seatOrder
      if not ok then error(result) end
      add(total, result)
    else add(total, b.Nca.callMembers(group.members, b.Store.setting("callMode"), b.Store.setting("commuteMinutes"), index)) end
  end
  b.Store.set("lastTeam", index)
  say(string.format("%s: %d called, %d arriving, %d already here", b.Teams.name(index), total.called or 0, total.arriving or 0, total.here or 0))
  return total
end

function Crew.CallAV()
  if av.TryRequest() then say("AV team inbound"); return true end
  say("AV unavailable. Check its roster, active mission and smoke/recon call-in setting.")
  return false
end

function Crew.CallRandom()
  if not Game.GetPlayer() then return false, "No loaded game." end
  local options = {}
  if backup then
    backup.Nca.invalidate()
    for i = 1, backup.Teams.COUNT do
      for _, member in ipairs(backup.Teams.members(i)) do
        local code, _, allowed = backup.Nca.status(member.key)
        if allowed and code ~= "here" then options[#options + 1] = {kind = "ground", index = i}; break end
      end
    end
  end
  -- AV System owns its private roster and readiness checks. Try its supported
  -- trigger when randomly selected; if it declines, choose a ground team.
  local count = #options + (av.supported and 1 or 0)
  if count == 0 then say("No crew team is available to call."); return false, "No available teams." end
  local pick = math.random(1, count)
  if av.supported and pick > #options then
    if av.TryRequest() then say("AV team inbound"); return true, "av" end
    if #options > 0 then pick = math.random(1, #options) end
  end
  if #options == 0 then say("No crew team is available to call."); return false, "No available teams." end
  local choice = options[pick]
  local result = Crew.CallGround(choice.index)
  return result ~= nil, "ground", choice.index
end

registerForEvent("onInit", function()
  math.randomseed(os.time())
  require("hooks").Install()
  av.Install()
  input.Install(Crew.CallRandom)
  -- The vanilla scanner localizes faction keys. A player-entered name needs raw text.
  ObserveAfter("ScannerNPCBodyGameController", "OnFactionChanged", function(controller)
    local crew = Game.GetScriptableSystemsContainer():Get("BuildYourOwnCrew.CrewState")
    if not crew or not crew:Active() then return end
    local defs = Game.GetAllBlackboardDefs().UI_Scanner
    local board = Game.GetBlackboardSystem():Get(defs)
    local actor = board and Game.FindEntityByID(board:GetEntityID(defs.ScannedObject))
    if actor and crew:IsMember(actor:GetRecordID()) then
      inkTextRef.SetText(controller.factionText, crew:Name())
    end
  end)
  backup = GetMod("NightCityAlliesBackup")
  if backup and backup.Menu and not originalCall then
    if av.supported then menu.Install(backup, Crew.CallAV) end
    originalCall = backup.Menu.callTeam
    backup.Menu.callTeam = Crew.CallGround
    local originalMembers = backup.Teams.members
    backup.Teams.members = function(index)
      local members = originalMembers(index)
      local names = Game.GetScriptableSystemsContainer():Get("BuildYourOwnCrew.CrewNames")
      if not names then return members end
      local display = {}
      for _, member in ipairs(members) do
        local entry = backup.Nca.find(member.key)
        local alias = entry and names:Alias(entry.recordID) or ""
        local copy = {}
        for key, val in pairs(member) do copy[key] = val end
        if alias ~= "" then copy.name = alias end
        display[#display + 1] = copy
      end
      return display
    end
  end
  print("[Build Your Own Crew] " .. Crew.version .. " ready")
end)

registerForEvent("onOverlayOpen", function() input.overlay = true; input.held = false end)
registerForEvent("onOverlayClose", function() input.overlay = false; input.held = false end)
registerForEvent("onShutdown", input.Shutdown)

return Crew
