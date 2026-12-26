-- This client's own ride: getting on, leaning, losing the grip, flying off.
Rider = {}
local NAME, DICT = 'zxc_roundabout', Platform.DICT
local G, T = Config.Grip, Config.Throw
local me -- { place, slot, style, grip, points, time, from, t, shown, kick }
local joining = false
local sent = 0
local styleOf = {}
for i, s in ipairs(Config.Ride.styles) do styleOf[s.id] = s; s.index = i end

function Rider.riding() return me ~= nil end
function Rider.view() return me end

function Rider.ask(p)
    if me or not Kit.free(PlayerPedId()) then return end
    if p.speed > Config.Ride.boardBelow then return Kit.toast(L('hint_fast')) end
    -- the place this player stands next to
    local v = GetEntityCoords(PlayerPedId()) - p.pos
    local n = math.floor((math.deg(math.atan(v.y, v.x)) - p.h - p.angle) / 60.0 + 0.5) % 6
    TriggerServerEvent(NAME .. ':ride', p.id, n)
end

local function gauge(on)
    SendNUIMessage({ a = 'ride', on = on, best = GetResourceKvpInt('best'), grip = G.enabled, words = on and { rpm = L('hud_rpm'), points = L('hud_points') } or nil })
end

-- the server gave this player a place, or told about a changed position
function Rider.confirm(p, slot, style)
    if me then me.style = style; return end
    if joining then return end
    joining = true
    local loaded = Kit.dict(DICT)
    joining = false
    local ped = PlayerPedId()
    if not loaded or not p.prop or not Kit.free(ped) then TriggerServerEvent(NAME .. ':off'); return end
    Pusher.stop()
    local from = GetOffsetFromEntityGivenWorldCoords(p.prop, GetEntityCoords(ped))
    local at, h = Platform.seat(slot)
    me = { place = p, slot = slot, style = style, grip = 100.0, points = 0.0, time = 0.0, dizzy = 0.0, top = 0.0, from = from, turn = Kit.wrap(GetEntityHeading(ped) - GetEntityHeading(p.prop) - h), t = 0.0, seed = 0.7 }
    Rider.place = p
    SetCurrentPedWeapon(ped, joaat('WEAPON_UNARMED'), true)
    SetPedCanRagdoll(ped, false); SetPedLegIkMode(ped, 0)
    Camera.start(); gauge(true)
    Kit.hit('grab', 0.5)
    if p.record then Kit.toast(L('record', p.record.rpm, p.record.names)) end
    Platform.wake()
end

local function letGo(ped)
    local ride = me; if not ride then return end
    me, Rider.place = nil, nil
    DetachEntity(ped, true, false)
    StopAnimTask(ped, DICT, ride.shown or ride.style, 3.0)
    SetPedCanRagdoll(ped, true); SetPedLegIkMode(ped, 2)
    Camera.stop(); gauge(false); Kit.hints(nil); Kit.loop('wind', 0.0)
    return ride
end
local function result(ride, key)
    local points = math.floor(ride.points + 0.5)
    if ride.time < 4.0 or points < 1 then return end
    local best = points > GetResourceKvpInt('best')
    if best then SetResourceKvpInt('best', points) end
    local text = L(key, math.floor(ride.time + 0.5), points)
    if best then text = text .. ' · ' .. L('toast_best') end
    if ride.record then text = text .. '\n' .. L('toast_record', ride.record) end
    Kit.toast(text, (best or ride.record) and 'good' or nil, 6.0)
end

-- off the edge, along the way it turns
local function fly(ped, how, down)
    local p, slot, speed = me.place, me.slot, me.place.speed
    local a = math.rad(p.h + p.angle + slot * 60.0)
    local out, along = vector3(math.cos(a), math.sin(a), 0.0), vector3(-math.sin(a), math.cos(a), 0.0)
    local ride = letGo(ped)
    TriggerServerEvent(NAME .. ':off', how)
    local v = math.min(T.max, math.rad(speed) * Spin.RADIUS * T.speed)
    SetPedToRagdoll(ped, down, down + 700, 0, false, false, false)
    local go = along * v + out * (0.25 * v + 0.6)
    SetEntityVelocity(ped, go.x, go.y, T.up * (how == 'thrown' and 1.0 or 0.6))
    Dizzy.add(ride.dizzy); Dizzy.start()
    result(ride, how == 'thrown' and 'toast_thrown' or 'toast_off')
end

-- down to the grass beside it, on the first side that is free: a short step along the way it turns
local DOWN = 0.55 -- seconds, the length of the clip
local function step(ped)
    local p, slot = me.place, me.slot
    local spot, heading
    for i = 0, 5 do
        local deg = p.h + p.angle + (slot + i) * 60.0
        local a = math.rad(deg)
        local out = vector3(math.cos(a), math.sin(a), 0.0)
        local high = p.pos + out * 1.75 + vector3(0.0, 0.0, 1.4)
        local ground = Kit.ray(high, high - vector3(0.0, 0.0, 3.2), 1 + 16, p.prop)
        if ground and not Kit.ray(p.pos + vector3(0.0, 0.0, 1.3), high, 1 + 2 + 16, p.prop) then spot, heading = ground + vector3(0.0, 0.0, 1.0), deg; break end
    end
    TriggerServerEvent(NAME .. ':off')
    if not spot then local ride = letGo(ped); Dizzy.add(ride.dizzy); Dizzy.start(); return result(ride, 'toast_off') end
    Rider.place = nil -- the server has given the place away already
    me.down = { t = 0.0, spot = spot, heading = heading % 360.0, from = GetOffsetFromEntityGivenWorldCoords(p.prop, GetEntityCoords(ped)), turn = Kit.wrap(GetEntityHeading(ped) - heading) }
    Camera.stop(); gauge(false); Kit.hints(nil); Kit.loop('wind', 0.0)
end
local function stepping(ped, p, dt)
    local d = me.down
    if d.t == 0.0 then Kit.pose(ped, DICT, 'down', 0.0, 0.10) end
    d.t = math.min(1.0, d.t + dt / DOWN)
    local k, to = Kit.smooth((d.t - 0.08) / 0.68), GetOffsetFromEntityGivenWorldCoords(p.prop, d.spot)
    local x = d.from + (to - d.from) * k -- the place in the grass stays where it is while the floor turns away
    AttachEntityToEntity(ped, p.prop, 0, x.x, x.y, x.z + math.sin(math.pi * k) * 0.10, 0.0, 0.0, d.heading + d.turn * (1.0 - k) - GetEntityHeading(p.prop), false, false, false, false, 2, true)
    Kit.phase(ped, DICT, 'down', d.t)
    if d.t < 1.0 then return end
    me.shown = 'down'
    local ride = letGo(ped)
    SetEntityCoordsNoOffset(ped, d.spot.x, d.spot.y, d.spot.z, false, false, false); SetEntityHeading(ped, d.heading)
    Dizzy.add(ride.dizzy); Dizzy.start()
    result(ride, 'toast_off')
end

function Rider.off()
    if not me or me.t < 1.0 or me.down then return end
    local ped = PlayerPedId()
    if me.place.speed > Config.Ride.stepBelow then fly(ped, 'jump', 900) else step(ped) end
end
-- the place is gone or the script stops: no show, just let go
function Rider.stop()
    if not me then return end
    local ped = PlayerPedId()
    letGo(ped); ClearPedTasks(ped)
end

function Rider.style()
    if not me or me.down then return end
    local list = Config.Ride.styles
    local next = list[styleOf[me.style].index % #list + 1]
    if next.id ~= me.style then TriggerServerEvent(NAME .. ':style', next.id) end
end
function Rider.kick()
    if not me or me.down or me.kick or me.style ~= 'stand' or me.place.speed > Config.Spin.kickBelow or GetGameTimer() - (me.kicked or -9999) < Config.Spin.every then return end
    me.kick, me.kicked, me.pushed = 0.0, GetGameTimer(), false
end

Platform.add(function(dt, now)
    if not me then return false end
    local ped, p = PlayerPedId(), me.place
    if not p.prop or IsEntityDead(ped) then
        letGo(ped); TriggerServerEvent(NAME .. ':off'); return false
    end
    if me.down then stepping(ped, p, dt); return true end
    -- the seat: getting on is a small hop from wherever one stood
    if me.t < 1.0 then
        me.t = math.min(1.0, me.t + dt / 0.42)
        local k, at, h = Kit.smooth(me.t), Platform.seat(me.slot)
        local x = me.from + (at - me.from) * k
        AttachEntityToEntity(ped, p.prop, 0, x.x, x.y, x.z + math.sin(math.pi * me.t) * 0.14, 0.0, 0.0, h + me.turn * (1.0 - k), false, false, false, false, 2, true)
    end
    local pull = Spin.pull(p.speed)
    local lean = Platform.lean(me, pull, dt, now)
    local style, cling = styleOf[me.style], Kit.held.cling and pull > 1.0

    if me.t >= 1.0 then
        me.time = me.time + dt
        me.points = me.points + pull * style.points * (cling and 0.5 or 1.0) * dt
        if pull > Config.Dizzy.above then me.dizzy = me.dizzy + dt end
        local loss = pull - G.free
        if not G.enabled then me.grip = 100.0
        elseif loss > 0.0 then me.grip = me.grip - loss * G.drain * (cling and G.cling or 1.0) / style.grip * dt
        else me.grip = math.min(100.0, me.grip + G.rest * dt) end
        if me.grip <= 0.0 then
            Kit.hit('thud', 0.8)
            fly(ped, 'thrown', T.ragdoll); return true
        end
    end

    -- which pose shows it
    if me.kick then
        me.kick = me.kick + dt / 0.8
        if me.kick > 0.33 and not me.pushed then me.pushed = true; Kit.hit('scuff', 0.5); TriggerServerEvent(NAME .. ':kick') end
        if me.kick >= 1.0 then me.kick = nil end
    end
    local slipping = me.style == 'stand' and me.grip < 16.0 and lean > 0.6
    local clip = me.kick and 'kick' or slipping and 'slip' or me.style
    local phase = me.kick or slipping and 0.5 + 0.45 * math.sin(now * 0.012) or lean
    if clip ~= me.shown or now > (me.check or 0) then
        me.check = now + 500
        if clip ~= me.shown or not IsEntityPlayingAnim(ped, DICT, clip, 3) then Kit.pose(ped, DICT, clip, phase, me.shown and 0.3 or 0.22); me.shown = clip end
    end
    Kit.phase(ped, DICT, clip, phase)

    Camera.low(me.style == 'sit', dt); Camera.update(p, me.slot, pull, dt, now)
    for _, c in ipairs({ 21, 22, 23, 24, 25, 37, 44, 45, 47, 58, 75, 140, 141, 142, 143, 257, 263, 264 }) do DisableControlAction(0, c, true) end
    if now > sent then
        sent = now + 100
        SendNUIMessage({ a = 'gauge', rpm = math.floor(p.speed / 6.0 + 0.5), turn = p.speed, grip = math.floor(me.grip + 0.5), points = math.floor(me.points), cling = cling or false, count = p.count or 1 })
        Kit.loop('wind', Kit.clamp((pull - 2.0) / 28.0, 0.0, 1.0) * 0.8, 0.8 + 0.4 * Kit.clamp(pull / 30.0, 0.0, 1.0))
        Kit.hints({
            { 'use', p.speed > Config.Ride.stepBelow and 'hint_jump' or 'hint_off' }, { 'cling', 'hint_cling' },
            me.style == 'stand' and p.speed < Config.Spin.kickBelow and { 'push', 'hint_kick' } or { '', '' },
            #Config.Ride.styles > 1 and { 'style', 'hint_style' } or { '', '' }, { 'camera', 'hint_camera' }, { 'hud', 'hint_hide' },
        })
    end
    return true
end)
