module BuildYourOwnCrew

import NightCityAllies.*
import NightCityAllies.Persistence.*
import NightCityAllies.Npc.*
import NightCityAllies.Npc.Behavior.*
import NightCityAllies.Vehicle.*
import NightCityAllies.Event.*
import NightCityAllies.UI.*
import NightCityAllies.Localization.*
import InkGUI.*

public struct CrewPassenger {
  public persistent let vehicle: CName;
  public persistent let member: TweakDBID;
}

public class CrewBoarding {
  public let vehicle: CName;
  public let elapsed: Float;
}

// The native assignee remains the driver. Only additional assigned occupants are stored here.
public class CrewVehicles extends ScriptableSystem {
  private persistent let m_passengers: array<CrewPassenger>;
  private let m_boarding: array<ref<CrewBoarding>>;

  public static func Get() -> ref<CrewVehicles> {
    return GameInstance.GetScriptableSystemsContainer(GetGameInstance()).Get(NameOf<CrewVehicles>()) as CrewVehicles;
  }

  public func PassengerCar(member: TweakDBID) -> CName {
    let i = 0;
    while i < ArraySize(this.m_passengers) {
      if Equals(this.m_passengers[i].member, member) && NCA.Persistence().OwnsVehicle(this.m_passengers[i].vehicle) {
        return this.m_passengers[i].vehicle;
      }
      i += 1;
    }
    return n"";
  }

  public func Car(member: TweakDBID) -> CName { return NCA.Persistence().GetAssignedVehicle(member); }

  public func Members(id: CName) -> array<TweakDBID> {
    let result: array<TweakDBID>;
    let driver = NCA.Persistence().GetVehicleAssignee(id);
    if TDBID.IsValid(driver) { ArrayPush(result, driver); }
    let i = 0;
    while i < ArraySize(this.m_passengers) {
      if Equals(this.m_passengers[i].vehicle, id) && !ArrayContains(result, this.m_passengers[i].member) {
        ArrayPush(result, this.m_passengers[i].member);
      }
      i += 1;
    }
    return result;
  }

  public func RemovePassenger(member: TweakDBID) -> Void {
    let i = ArraySize(this.m_passengers) - 1;
    while i >= 0 {
      if Equals(this.m_passengers[i].member, member) { ArrayErase(this.m_passengers, i); }
      i -= 1;
    }
  }

  public func Clear(id: CName) -> Void {
    let i = ArraySize(this.m_passengers) - 1;
    while i >= 0 {
      if Equals(this.m_passengers[i].vehicle, id) { ArrayErase(this.m_passengers, i); }
      i -= 1;
    }
  }

  // Read the vehicle's real seat records rather than guessing from its model or door count.
  public func Seats(id: CName) -> array<CName> {
    let names: array<CName>;
    let vehicle = NCA.Vehicle().Get(id);
    if !IsDefined(vehicle) { return names; }
    let record = TweakDBInterface.GetVehicleRecord(vehicle.recordID);
    if !IsDefined(record) { return names; }
    let package = record.VehDataPackage();
    if !IsDefined(package) { return names; }
    let seatSet = package.VehSeatSet();
    if !IsDefined(seatSet) { return names; }
    let seats: array<wref<VehicleSeat_Record>>;
    seatSet.VehSeats(seats);
    let i = 0;
    while i < ArraySize(seats) {
      if IsDefined(seats[i]) && Equals(seats[i].SeatName(), NCAConstants.DriverSeat()) {
        ArrayPush(names, NCAConstants.DriverSeat());
      }
      i += 1;
    }
    if ArraySize(names) == 0 { return names; }
    i = 0;
    while i < ArraySize(seats) {
      if IsDefined(seats[i]) {
        let name = seats[i].SeatName();
        if IsNameValid(name) && !ArrayContains(names, name) { ArrayPush(names, name); }
      }
      i += 1;
    }
    return names;
  }

  public func Capacity(id: CName) -> Int32 {
    let seats = this.Seats(id);
    return ArraySize(seats);
  }

  public func Assign(id: CName, member: TweakDBID) -> Bool {
    let p = NCA.Persistence();
    let index = p.GetIndex(member);
    let members = this.Members(id);
    if !p.OwnsVehicle(id) || index < 0 || !NCAWebsite.IsHired(p.m_companionRegistry[index].spawnState) { return false; }
    if ArrayContains(members, member) { return true; }
    if ArraySize(members) >= this.Capacity(id) { NCA.Notify("No free seats in this vehicle."); return false; }
    let npc = NCA.NPC().GetHandle(member);
    if npc.IsMech() || npc.IsDrone() { NCA.Notify("This ally cannot use a vehicle seat."); return false; }
    p.UnassignVehiclesOf(member);
    if ArraySize(members) == 0 {
      p.AssignVehicle(id, member);
      this.Live(id); // synchronize an already spawned car with its new driver
    }
    else {
      let passenger: CrewPassenger;
      passenger.vehicle = id;
      passenger.member = member;
      ArrayPush(this.m_passengers, passenger);
    }
    return true;
  }

  public func Toggle(id: CName, member: TweakDBID) -> Void {
    let members = this.Members(id);
    if !ArrayContains(members, member) { this.Assign(id, member); return; }
    if !Equals(NCA.Persistence().GetVehicleAssignee(id), member) { this.RemovePassenger(member); return; }
    // Removing the driver promotes the next assigned occupant, preserving everyone else.
    this.LeaveCars(id);
    NCA.Persistence().UnassignVehicle(id);
    let i = 0;
    while i < ArraySize(members) {
      if NotEquals(members[i], member) { this.Assign(id, members[i]); }
      i += 1;
    }
  }

  public func Live(id: CName) -> ref<NCAVehicleHandle> {
    let handles = NCA.Vehicle().GetHandles();
    let i = 0;
    while i < ArraySize(handles) {
      if Equals(handles[i].GetId(), id) {
        let driver = NCA.Persistence().GetVehicleAssignee(id);
        if TDBID.IsValid(driver) { handles[i].owner = driver; }
        return handles[i];
      }
      i += 1;
    }
    return null;
  }

  public func Shared(member: TweakDBID) -> Bool {
    let id = this.Car(member);
    let members = this.Members(id);
    return IsNameValid(id) && ArraySize(members) > 1;
  }

  public func SeatFor(id: CName, member: TweakDBID) -> CName {
    let live = this.Live(id);
    if !IsDefined(live) { return n""; }
    let members = this.Members(id);
    let seats = this.Seats(id);
    if Equals(member, live.owner) { return NCAConstants.DriverSeat(); }
    let next = 1;
    let i = 0;
    while i < ArraySize(members) {
      if NotEquals(members[i], live.owner) {
        if Equals(member, members[i]) { return next < ArraySize(seats) ? seats[next] : n""; }
        next += 1;
      }
      i += 1;
    }
    return n"";
  }

  public func OnJoined(npc: ref<NpcHandle>) -> Void {
    if !this.Shared(npc.GetRecordID()) { return; }
    let live = this.Live(this.Car(npc.GetRecordID()));
    if IsDefined(live) && live.IsValid() && live.isDelivery {
      this.Board(this.Car(npc.GetRecordID()), true);
    }
  }

  public func LeaveCars(opt id: CName) -> Void {
    ArrayClear(this.m_boarding);
    let squad = NCA.NPC().GetSquad();
    let i = 0;
    while i < ArraySize(squad) {
      let npc = squad[i];
      if this.Shared(npc.GetRecordID()) && npc.IsMountedToVehicle()
        && (!IsNameValid(id) || Equals(this.Car(npc.GetRecordID()), id)) {
        let live = this.Live(this.Car(npc.GetRecordID()));
        if IsDefined(live) && VehicleComponent.IsMountedToProvidedVehicle(GetGameInstance(), npc.entityID, live.GetVehicle()) {
          let command = new AIUnmountCommand();
          let data = new MountEventData();
          data.mountParentEntityId = live.entityID;
          data.slotName = npc.GetMountedSeat();
          data.isInstant = false;
          command.mountData = data;
          npc.DetachBehavior();
          npc.GetEntity().GetAIControllerComponent().SendCommand(command);
          npc.SetFollowPlayerBehavior();
        }
      }
      i += 1;
    }
  }

  public func Board(id: CName, instant: Bool) -> Void {
    let live = this.Live(id);
    if !IsDefined(live) || !live.IsValid() { return; }
    let members = this.Members(id);
    let car = live.GetVehicle();
    let driver = NCA.NPC().FindHandle(live.owner);
    if !IsDefined(driver) || !driver.IsSquad() { return; }
    let i = 0;
    while i < ArraySize(members) {
      let npc = NCA.NPC().FindHandle(members[i]);
      if IsDefined(npc) && npc.IsSquad() && npc.IsSpawned() && NotEquals(members[i], live.owner) {
        let seat = this.SeatFor(id, members[i]);
        if IsNameValid(seat) && VehicleComponent.IsSlotAvailable(GetGameInstance(), car, seat) {
          npc.SetPassengerBehavior(car, seat, instant);
        }
      }
      i += 1;
    }
    if instant { driver.SetDriverBehavior(car, true); return; }
    driver.SetFollowPlayerBehavior();
    i = 0;
    while i < ArraySize(this.m_boarding) {
      if Equals(this.m_boarding[i].vehicle, id) { return; }
      i += 1;
    }
    let boarding = new CrewBoarding();
    boarding.vehicle = id;
    ArrayPush(this.m_boarding, boarding);
  }

  public func Tick(delta: Float) -> Void {
    let i = ArraySize(this.m_boarding) - 1;
    while i >= 0 {
      let pending = this.m_boarding[i];
      let live = this.Live(pending.vehicle);
      if !NCA.Context().isInCar || !IsDefined(live) || !live.IsValid() {
        ArrayErase(this.m_boarding, i);
      } else {
        pending.elapsed += delta;
        let members = this.Members(pending.vehicle);
        let ready = true;
        let j = 0;
        while j < ArraySize(members) {
          let npc = NCA.NPC().FindHandle(members[j]);
          if IsDefined(npc) && npc.IsSquad() && npc.IsSpawned() && NotEquals(members[j], live.owner)
            && !VehicleComponent.IsMountedToProvidedVehicle(GetGameInstance(), npc.entityID, live.GetVehicle()) {
            ready = false;
          }
          j += 1;
        }
        if ready || pending.elapsed > 20.0 {
          let driver = NCA.NPC().FindHandle(live.owner);
          if IsDefined(driver) && driver.IsSquad() { driver.SetDriverBehavior(live.GetVehicle()); }
          ArrayErase(this.m_boarding, i);
        }
      }
      i -= 1;
    }
  }
  private let m_enterHeld: array<TweakDBID>;
  private let m_enterCars: array<CName>;

  public func PrepareEnterVehicle(vehicle: ref<VehicleObject>) -> Void {
    ArrayClear(this.m_enterHeld);
    ArrayClear(this.m_enterCars);
    let squad = NCA.NPC().GetSquad();
    let i = 0;
    while i < ArraySize(squad) {
      let record = squad[i].GetRecordID();
      if this.Shared(record) {
        let id = this.Car(record);
        let live = this.Live(id);
        if !IsDefined(live) { live = NCA.Vehicle().SpawnForCompanion(record); }
        if IsDefined(live) && live.GetVehicle() != vehicle {
          ArrayPush(this.m_enterHeld, record);
          if !ArrayContains(this.m_enterCars, id) { ArrayPush(this.m_enterCars, id); }
          NCA.Persistence().SetState(record, CompanionSpawnState.Standby);
        }
      }
      i += 1;
    }
  }

  public func CompleteEnterVehicle() -> Void {
    let i = 0;
    while i < ArraySize(this.m_enterHeld) {
      NCA.Persistence().SetState(this.m_enterHeld[i], CompanionSpawnState.Squad);
      i += 1;
    }
    i = 0;
    while i < ArraySize(this.m_enterCars) { this.Board(this.m_enterCars[i], false); i += 1; }
    ArrayClear(this.m_enterHeld);
    ArrayClear(this.m_enterCars);
  }
}

public abstract class CrewVehicleUI {
  public static func Button(ui: ref<InkGUIPanel>, id: CName, text: String) -> Bool {
    let noIcon: ResRef;
    let color: HDRColor;
    let clicked = ui.BeginCard(id, new Vector2(320.0, 72.0), color, noIcon, n"", InkGUIStyle.ButtonName());
    ui.Text(text).EndCard();
    return clicked;
  }

  public static func Build(ui: ref<InkGUIPanel>, id: CName) -> Void {
    if ui.BeginPopup(n"vehicle_assignment") {
      let state = CrewVehicles.Get();
      let members = state.Members(id);
      ui.Space(NCAWebsite.ContractDetailsWidth(), 0.0);
      ui.Header(NCA.Vehicle().GetDisplayName(id), NCAWebsite.ContractTitleSize());
      ui.Text(IntToString(ArraySize(members)) + " / " + IntToString(state.Capacity(id)) + " seats assigned (driver included)");
      ui.Text("Select allies to assign or remove. The first assigned ally drives.");
      let all = NCA.Persistence().GetCompanions();
      let shown = 0;
      let i = 0;
      let noColor: HDRColor;
      let noIcon: ResRef;
      while i < ArraySize(all) {
        if NCAWebsite.IsHired(all[i].spawnState) && NotEquals(all[i].type, CompanionType.Robot) {
          let selected = ArrayContains(members, all[i].recordID);
          NCAWebsite.BeginGridCell(ui, shown, 4);
          if ui.BeginCard(StringToName("byoc_member_" + IntToString(i)), new Vector2(320.0, 0.0), selected ? NCAWebsite.PayColor() : noColor, noIcon, n"", InkGUIStyle.ButtonName()) {
            state.Toggle(id, all[i].recordID);
            ui.Refresh();
          }
          let role = selected ? (Equals(all[i].recordID, NCA.Persistence().GetVehicleAssignee(id)) ? "Driver: " : "Passenger: ") : "";
          ui.Text(role + all[i].name).EndCard();
          shown += 1;
          if shown % 4 == 0 { ui.EndRow(); }
        }
        i += 1;
      }
      if shown % 4 != 0 { ui.EndRow(); }
      ui.BeginRow();
      if CrewVehicleUI.Button(ui, n"byoc_vehicle_done", NCA.Labels().Confirm()) { ui.ClosePopup(n"vehicle_assignment"); }
      if CrewVehicleUI.Button(ui, n"byoc_vehicle_clear", NCA.Labels().Unassign()) { NCA.Persistence().UnassignVehicle(id); ui.Refresh(); }
      ui.EndRow();
    }
    ui.EndPopup();
  }
}
