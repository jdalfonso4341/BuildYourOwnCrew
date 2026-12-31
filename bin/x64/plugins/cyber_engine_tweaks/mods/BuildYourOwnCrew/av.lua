-- Use AV System's existing recon-call listener without importing its Lua modules
-- or altering its files. Its normal team, readiness and busy checks still apply.
local AV = { pending = false, accepted = false, supported = false }

function AV.Install()
  AV.supported = GetSingleton("BuildYourOwnCrew.CrewAVSignal"):HasAudioBridge()
  if not AV.supported then return end
  ObserveAfter("AudioXL.AudioXLLua", "Play", function(_, name)
    -- AV System emits this event synchronously only after accepting a request.
    if AV.pending and name == "nca_av_out" then AV.accepted = true end
  end)
end

function AV.TryRequest()
  if not AV.supported or not Game.GetPlayer() then return false end
  local signal = NewObject("BuildYourOwnCrew.CrewAVSignal")
  if not signal then return false end
  AV.accepted, AV.pending = false, true
  local ok, err = pcall(function() signal:Detonate(Vector4.new(0, 0, 1, 0)) end)
  AV.pending = false
  if not ok then error(err) end
  return AV.accepted
end

return AV
