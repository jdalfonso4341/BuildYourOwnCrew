-- Runtime extension points only. No NCA or Garage Bridge source is replaced.
local H = {}
local widgets, selectedVehicle = {}, nil
local function system(name)
  return Game.GetScriptableSystemsContainer():Get("BuildYourOwnCrew." .. name)
end
local function refreshName(record)
  local nca = GetSingleton("NightCityAllies.NCA")
  local npc = nca:NPC():FindHandle(record)
  local widget = widgets[TDBID.ToStringDEBUG(record)]
  local label = widget and widget:GetChildWidgetByPath("Name")
  if npc and label then label:SetText(npc:GetName()) end
end

function H.Install()
  local persistence = "NightCityAllies.Persistence.PersistenceSystem"
  local npc = "NightCityAllies.Npc.NpcHandle"
  local manager = "NightCityAllies.Npc.NpcManager"
  local vehicles = "NightCityAllies.Vehicle.NCAVehicleSystem"
  local bus = "NightCityAllies.Event.EventBus"
  ObserveAfter(npc, "SetSquadWidgetController", function(self, widget)
    widgets[TDBID.ToStringDEBUG(self:GetRecordID())] = widget
  end)
  ObserveBefore("InkGUI.InkGUIPanel", "Click", function(self, id)
    local key = NameToString(id)
    if key:sub(1, 8) == "vehicle#" then selectedVehicle = CName.new(key:sub(9)) end
  end)

  Override(persistence, "RegisterCharacter", function(self, record, name, locked, appearance, kind, wrapped)
    local alias = system("CrewNames"):Alias(record)
    return wrapped(record, alias ~= "" and alias or name, locked, appearance, system("CrewState"):RegistrationType(record, kind))
  end)
  Override(persistence, "GetAssignedVehicle", function(self, record, wrapped)
    local native = wrapped(record)
    return NameToString(native) ~= "None" and NameToString(native) ~= "" and native or system("CrewVehicles"):PassengerCar(record)
  end)
  ObserveBefore(persistence, "UnassignVehicle", function(self, id) system("CrewVehicles"):Clear(id) end)
  ObserveBefore(persistence, "UnassignVehiclesOf", function(self, record) system("CrewVehicles"):RemovePassenger(record) end)

  ObserveAfter(bus, "OnSessionStart", function()
    system("CrewState"):Apply()
    system("CrewNames"):Apply()
  end)
  ObserveAfter(bus, "OnCompanionHired", function() system("CrewState"):Apply() end)
  ObserveAfter(bus, "OnCompanionJoinSquad", function(self, handle)
    system("CrewState"):Apply()
    system("CrewVehicles"):OnJoined(handle)
  end)
  ObserveAfter(bus, "OnTick", function(self, delta) system("CrewVehicles"):Tick(delta) end)
  ObserveAfter("NightCityAllies.Metadata.CompanionMetadata", "ReadRecord", function(self)
    local crew = system("CrewState")
    if crew:IsMember(self.recordID) then self.affiliationName = crew:Name() end
  end)
  ObserveAfter("BuildYourOwnCrew.CrewNames", "Rename", function(self, record) refreshName(record) end)
  ObserveAfter("BuildYourOwnCrew.CrewNames", "Apply", function()
    local nca = GetSingleton("NightCityAllies.NCA")
    for _, entry in ipairs(nca:Persistence():GetCompanions()) do
      if system("CrewNames"):Alias(entry.recordID) ~= "" then refreshName(entry.recordID) end
    end
  end)

  Override("InkGUI.InkGUIWebsiteSystem", "RegisterWebsite", function(self, site, wrapped)
    if site:Address() == "NETdir://nightcityallies.web" and not site:IsA("BuildYourOwnCrew.CrewWebsite") then
      return wrapped(NewObject("BuildYourOwnCrew.CrewWebsite"))
    end
    return wrapped(site)
  end)
  Override("NightCityAllies.UI.NCAWebsite", "BuildCompanions", function(self, ui, wrapped)
    if self:IsA("BuildYourOwnCrew.CrewWebsite") then self:BuildCrewIdentity(ui) end
    return wrapped(ui)
  end)
  Override("NightCityAllies.UI.NCAWebsite", "BuildCompanionDetails", function(self, ui, companion, wrapped)
    if self:IsA("BuildYourOwnCrew.CrewWebsite") then self:BuildCrewMercName(ui, companion) end
    return wrapped(ui, companion)
  end)
  Override("NightCityAllies.UI.NCAWebsite", "BuildVehicleAssignment", function(self, ui, wrapped)
    return GetSingleton("BuildYourOwnCrew.CrewVehicleUI"):Build(ui, selectedVehicle or CName.new(""))
  end)
  Override("NightCityAllies.UI.NCAGBWebsite", "NCAGBBuildAssignment", function(self, ui, wrapped)
    return GetSingleton("BuildYourOwnCrew.CrewVehicleUI"):Build(ui, selectedVehicle or CName.new(""))
  end)

  Override(npc, "GetOwnVehicle", function(self, wrapped)
    local s = system("CrewVehicles")
    if s:Shared(self.recordID) then
      local live = s:Live(s:Car(self.recordID))
      if live then return live end
    end
    return wrapped()
  end)
  Override(npc, "IsOwnVehicle", function(self, vehicle, wrapped)
    local s = system("CrewVehicles")
    if s:Shared(self.recordID) then
      local own = self:GetOwnVehicle()
      return own ~= nil and own.owner == self.recordID and own:GetVehicle() == vehicle
    end
    return wrapped(vehicle)
  end)
  Override(npc, "RequestVehicleArrival", function(self, wrapped)
    local s = system("CrewVehicles")
    if s:Shared(self.recordID) and s:Live(s:Car(self.recordID)) then return true end
    return wrapped()
  end)
  Override(npc, "DriveOwnVehicle", function(self, wrapped)
    local s = system("CrewVehicles")
    if s:Shared(self.recordID) then
      local live = s:Live(s:Car(self.recordID))
      if live and live:IsValid() then s:Board(s:Car(self.recordID), false);return end
    end
    return wrapped()
  end)
  Override(vehicles, "SpawnForCompanion", function(self, record, wrapped)
    local s = system("CrewVehicles")
    if s:Shared(record) then
      local live = s:Live(s:Car(record))
      if live then return live end
    end
    return wrapped(record)
  end)
  ObserveAfter(vehicles, "OnResolved", function(self, handle)
    local s = system("CrewVehicles")
    if s:Shared(handle.owner) and (handle.isDelivery or GetSingleton("NightCityAllies.NCA"):Context().isInCar) then
      s:Board(handle:GetId(), handle.isDelivery)
    end
  end)
  Override(manager, "EnterVehicle", function(self, vehicle, wrapped)
    local s = system("CrewVehicles")
    s:PrepareEnterVehicle(vehicle)
    wrapped(vehicle)
    s:CompleteEnterVehicle()
  end)
  ObserveBefore(manager, "ExitVehicle", function() system("CrewVehicles"):LeaveCars() end)
  ObserveAfter(npc, "OnUnmounted", function(self, seat)
    local record = self:GetRecordID()
    local s = system("CrewVehicles")
    if NameToString(seat) == "seat_front_left" and not GetSingleton("NightCityAllies.NCA"):Context().isInCar and s:Shared(record) then
      s:LeaveCars(s:Car(record))
    end
  end)
end
return H
