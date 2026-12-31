module BuildYourOwnCrew

import NightCityAllies.*
import NightCityAllies.Persistence.*
import NightCityAllies.Npc.*
import NightCityAllies.Equipment.*
import NightCityAllies.UI.*
import InkGUI.*

public struct CrewAlias {
  public persistent let record: TweakDBID;
  public persistent let name: CName;
}

public class CrewNames extends ScriptableSystem {
  private persistent let m_aliases: array<CrewAlias>;

  public static func Get() -> ref<CrewNames> {
    return GameInstance.GetScriptableSystemsContainer(GetGameInstance()).Get(NameOf<CrewNames>()) as CrewNames;
  }

  public func Alias(record: TweakDBID) -> String {
    let i = 0;
    while i < ArraySize(this.m_aliases) {
      if Equals(record, this.m_aliases[i].record) || Equals(record, NCA.Equipment().GetCloneRecordID(this.m_aliases[i].record)) {
        return NameToString(this.m_aliases[i].name);
      }
      i += 1;
    }
    return "";
  }

  public func Rename(record: TweakDBID, text: String) -> Bool {
    let p = NCA.Persistence();
    let index = p.GetIndex(record);
    if index < 0 || !NCAWebsite.IsHired(p.m_companionRegistry[index].spawnState)
      || !CrewState.IsRecruitType(p.m_companionRegistry[index].type, record) { return false; }
    let clean = StrReplaceAll(StrReplaceAll(StrReplaceAll(text, "\n", " "), "\r", " "), "\t", " ");
    let check = clean;
    if StrLen(StrReplaceAll(check, " ", "")) == 0 || StrLen(clean) > 40 { return false; }
    let i = 0;
    while i < ArraySize(this.m_aliases) && NotEquals(this.m_aliases[i].record, record) { i += 1; }
    if i == ArraySize(this.m_aliases) {
      let entry: CrewAlias;
      entry.record = record;
      entry.name = StringToName(clean);
      ArrayPush(this.m_aliases, entry);
    } else {
      this.m_aliases[i].name = StringToName(clean);
    }
    p.m_companionRegistry[index].name = clean;
    NCA.InteractionMenu().HideHub();
    NCA.InteractionMenu().UpdateHub();
    return true;
  }

  public func Apply() -> Void {
    let p = NCA.Persistence();
    let i = 0;
    while i < ArraySize(this.m_aliases) {
      let index = p.GetIndex(this.m_aliases[i].record);
      if index >= 0 {
        p.m_companionRegistry[index].name = NameToString(this.m_aliases[i].name);
      }
      i += 1;
    }
  }
}
