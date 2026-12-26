-- Prompts, keys and the clean end.
local function reach(p, d) return p and p.spin and d < 3.1 end

Places.watch(function(p, d)
    local busy = Rider.riding()
    if not busy then
        if reach(p, d) and Kit.free(PlayerPedId()) then
            Kit.hints(Pusher.busy() and { { 'push', 'hint_push' } } or { p.speed > Config.Ride.boardBelow and { plain = true, text = L('hint_fast') } or { 'use', 'hint_ride' }, { 'push', 'hint_push' } })
        else Kit.hints(nil) end
    end
    return d < 12.0 and 200 or 1000
end)

Kit.bind('use', function()
    if Rider.riding() then return Rider.off() end
    if reach(Places.near, Places.distance) and not Pusher.busy() then Rider.ask(Places.near) end
end)
Kit.bind('push', function()
    if Rider.riding() then return Rider.kick() end
    if reach(Places.near, Places.distance) then CreateThread(function() Pusher.start(Places.near) end) end
end)
Kit.bind('cling')
Kit.bind('style', Rider.style)
Kit.bind('camera', function() if Rider.riding() then Camera.cycle() end end)
Kit.bind('hud', function() if Rider.riding() or Places.distance < 6.0 then Kit.toggleHud() end end)

exports('isRiding', Rider.riding)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    Pusher.stop(); Rider.stop(); Platform.stop(); Places.stop(); Dizzy.stop()
end)
