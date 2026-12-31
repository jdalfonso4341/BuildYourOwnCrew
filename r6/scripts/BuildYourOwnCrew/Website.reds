module BuildYourOwnCrew

import NightCityAllies.UI.*
import NightCityAllies.Persistence.*
import InkGUI.*

// A normal derived view: NCA and Garage Bridge retain all their own menus.
public class CrewWebsite extends NCAGBWebsite {
  public let byocDraft: String;
  public let byocRenameDraft: String;
  public let byocRenameRecord: TweakDBID;

  public func OnTextInput(id: CName, text: String) -> Void {
    if Equals(id, n"byoc_name") { this.byocDraft = text; }
    else if Equals(id, n"byoc_merc_name") { this.byocRenameDraft = text; }
  }

  public func BuildCrewIdentity(ui: ref<InkGUIPanel>) -> Void {
    if StrLen(this.byocDraft) == 0 { this.byocDraft = CrewState.Get().Name(); }
    ui.BeginRow();
    ui.Text("Crew name");
    ui.TextInput(n"byoc_name", this.byocDraft, 480.0, 40);
    if CrewVehicleUI.Button(ui, n"byoc_save", "Save crew name") {
      CrewState.Get().SetName(this.byocDraft);
      ui.Refresh();
    }
    ui.EndRow();
  }

  public func BuildCrewMercName(ui: ref<InkGUIPanel>, companion: CompanionModData) -> Void {
    if !NCAWebsite.IsHired(companion.spawnState) || !CrewState.IsRecruitType(companion.type, companion.recordID) { return; }
    if NotEquals(this.byocRenameRecord, companion.recordID) {
      this.byocRenameRecord = companion.recordID;
      this.byocRenameDraft = companion.name;
    }
    ui.Text("Mercenary name");
    ui.TextInput(n"byoc_merc_name", this.byocRenameDraft, 480.0, 40);
    if CrewVehicleUI.Button(ui, n"byoc_rename", "Rename") {
      if CrewNames.Get().Rename(companion.recordID, this.byocRenameDraft) { ui.Refresh(); }
    }
  }
}
