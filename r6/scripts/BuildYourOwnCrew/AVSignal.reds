module BuildYourOwnCrew

// Adapter for AV System's existing recon-grenade call-in listener. This object
// stays in memory: no entity, grenade, inventory item or explosion is created.
public class CrewAVSignal extends BaseGrenade {
  public func GetItemID() -> ItemID {
    return ItemID.FromTDBID(t"Items.GrenadeReconRegular");
  }

  public func GetWorldPosition() -> Vector4 {
    let player = GetPlayer(GetGameInstance());
    let position = player.GetWorldPosition();
    let forward = player.GetWorldForward();
    forward.Z = 0.0;
    forward.W = 0.0;
    // Match AV System's normal call-in distance; do not target V's occupied spot.
    return position + Vector4.Normalize(forward) * 11.0;
  }

  public static func HasAudioBridge() -> Bool {
    return IsDefined(Reflection.GetClass(n"AudioXL.AudioXLLua"));
  }
}

@wrapMethod(BaseGrenade)
private func Detonate(opt hitNormal: Vector4) -> Void {
  if IsDefined(this as CrewAVSignal) { return; }
  wrappedMethod(hitNormal);
}
