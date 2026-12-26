-- The world keeps turning for a while.
Dizzy = {}
local C = Config.Dizzy
local left, on = 0.0, false

function Dizzy.add(seconds) if C.enabled then left = math.min(C.max, left + seconds * C.share) end end
function Dizzy.stop()
    left = 0.0
    if not on then return end
    on = false
    StopGameplayCamShaking(true)
    if C.walk then ResetPedMovementClipset(PlayerPedId(), 0.6); Bridge.walkRestored() end
end
-- called when the feet are on the ground again
function Dizzy.start()
    if on or left < 0.8 then left = on and left or 0.0; return end
    on = true
    CreateThread(function()
        while on and IsPedRagdoll(PlayerPedId()) do Wait(150) end
        if not on then return end
        if C.walk then
            RequestAnimSet(C.walk)
            local stop = GetGameTimer() + 3000
            while not HasAnimSetLoaded(C.walk) and GetGameTimer() < stop do Wait(50) end
            if on and HasAnimSetLoaded(C.walk) then SetPedMovementClipset(PlayerPedId(), C.walk, 0.4); RemoveAnimSet(C.walk) end
        end
        if on and C.shake > 0.0 then ShakeGameplayCam('DRUNK_SHAKE', C.shake * Kit.clamp(left / C.max, 0.35, 1.0)) end
        while on and left > 0.0 do
            if C.shake > 0.0 then SetGameplayCamShakeAmplitude(C.shake * Kit.clamp(left / C.max, 0.0, 1.0)) end
            Wait(200); left = left - 0.2
        end
        Dizzy.stop()
    end)
end
