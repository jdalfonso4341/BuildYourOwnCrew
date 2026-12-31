module BuildYourOwnCrew

import NightCityAllies.*
import NightCityAllies.Persistence.*
import NightCityAllies.Npc.*
import NightCityAllies.Metadata.*
import NightCityAllies.Equipment.*
import NightCityAllies.Event.*
import NightCityAllies.UI.*
import InkGUI.*

// Save-local identity. NCA remains the sole owner of characters and their progression.
public class CrewState extends ScriptableSystem {
  private persistent let m_name: CName;

  public static func Get() -> ref<CrewState> {
    return GameInstance.GetScriptableSystemsContainer(GetGameInstance()).Get(NameOf<CrewState>()) as CrewState;
  }

  public func Name() -> String { return this.Active() ? NameToString(this.m_name) : ""; }
  public func Active() -> Bool { return IsNameValid(this.m_name); }

  public static func IsRecruitType(kind: CompanionType, id: TweakDBID) -> Bool {
    if Equals(kind, CompanionType.Robot) { return false; }
    let record = TweakDBInterface.GetCharacterRecord(id);
    return IsDefined(record) && NotEquals(record.ArchetypeName(), n"mech") && NotEquals(record.ArchetypeName(), n"drone");
  }

  public func IsMember(record: TweakDBID) -> Bool {
    if !this.Active() { return false; }
    let all = NCA.Persistence().GetCompanions();
    let i = 0;
    while i < ArraySize(all) {
      if NCAWebsite.IsHired(all[i].spawnState)
        && CrewState.IsRecruitType(all[i].type, all[i].recordID)
        && (Equals(record, all[i].recordID) || Equals(record, NCA.Equipment().GetCloneRecordID(all[i].recordID))) {
        return true;
      }
      i += 1;
    }
    return false;
  }

  public func SetName(text: String) -> Bool {
    let clean = StrReplaceAll(StrReplaceAll(StrReplaceAll(text, "\n", " "), "\r", " "), "\t", " ");
    let noSpaces = clean;
    if StrLen(StrReplaceAll(noSpaces, " ", "")) == 0 || StrLen(clean) > 40 { return false; }
    this.m_name = StringToName(clean);
    this.Apply();
    NCA.Notify(this.Name());
    return true;
  }

  public func Apply() -> Void {
    if !this.Active() { return; }
    let p = NCA.Persistence();
    let i = 0;
    while i < ArraySize(p.m_companionRegistry) {
      let entry = p.m_companionRegistry[i];
      if NCAWebsite.IsHired(entry.spawnState)
        && CrewState.IsRecruitType(entry.type, entry.recordID) {
        p.m_companionRegistry[i].type = CompanionType.Mercenary;
        NCA.Metadata().Collect(entry.recordID);
      }
      i += 1;
    }
  }


  public func RegistrationType(recordID: TweakDBID, kind: CompanionType) -> CompanionType {
    let p = NCA.Persistence();
    let index = p.GetIndex(recordID);
    if this.Active() && index >= 0 && NCAWebsite.IsHired(p.m_companionRegistry[index].spawnState)
      && CrewState.IsRecruitType(kind, recordID) { return CompanionType.Mercenary; }
    return kind;
  }

}
