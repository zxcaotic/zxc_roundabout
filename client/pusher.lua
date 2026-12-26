-- Standing beside it and heaving the handles round, one after the other.
Pusher = {}
local NAME, DICT, TIME = 'zxc_roundabout', Platform.DICT, 0.92
local REACH = 0.26 -- the part of the clip in which the hands meet the handle
local FROM, TO, LEFT, WIDE = 0.24, 0.56, -24.0, 50.0 -- in this part of the clip the hands go along with it, from 24 degrees left of the middle to 26 right of it
local me -- { place, spot, heading, from, turn, t, phase, wait, pushed }

function Pusher.busy() return me ~= nil end

-- Handles come by every 60 degrees. The hands of the clip take one 20 degrees before the middle.
local function handle(p, deg, ahead) return (deg - 20.0 - (p.h + p.angle + p.speed * ahead + 30.0)) % 60.0 end

-- how far the clip has to be for the hands to be on the real handle; nil when none is there
local function along(p, deg)
    local at = (p.h + p.angle + 30.0 - deg + 30.0) % 60.0 - 30.0
    return at > LEFT - 4.0 and FROM + (at - LEFT) / WIDE * (TO - FROM) or nil
end

function Pusher.start(p)
    local ped = PlayerPedId()
    if me or Rider.riding() or not p.spin or not Kit.free(ped) then return end
    if not Kit.dict(DICT) then return end
    local at = GetEntityCoords(ped)
    local v = at - p.pos
    local deg = math.deg(math.atan(v.y, v.x))
    -- a standing roundabout does not bring a handle, so step to the next one
    local miss = handle(p, deg, 0.2 + REACH)
    if p.speed < 70.0 then deg = deg - (miss > 30.0 and miss - 60.0 or miss) end
    local a = math.rad(deg)
    local spot = p.pos + vector3(math.cos(a), math.sin(a), 0.0) * Platform.RIM
    local ground = Kit.ray(spot + vector3(0.0, 0.0, 1.2), spot - vector3(0.0, 0.0, 1.5), 1 + 16, p.prop)
    if not ground or Kit.ray(vector3(spot.x, spot.y, ground.z + 0.9), vector3(spot.x, spot.y, ground.z + 0.9) + vector3(math.cos(a), math.sin(a), 0.0) * 0.3, 1 + 2 + 16, ped) then return Kit.toast(L('hint_blocked')) end
    me = { place = p, deg = deg, spot = vector3(spot.x, spot.y, ground.z + 1.0), from = at, h = deg + 90.0, turn = Kit.wrap(GetEntityHeading(ped) - deg - 90.0), t = 0.0, phase = 0.0, wait = 0.0 }
    SetCurrentPedWeapon(ped, joaat('WEAPON_UNARMED'), true)
    Kit.pose(ped, DICT, 'push', 0.0, 0.2)
    Platform.wake()
end

function Pusher.stop()
    if not me then return end
    me = nil
    StopAnimTask(PlayerPedId(), DICT, 'push', 3.0)
    Kit.hints(nil)
end

Platform.add(function(dt, now)
    if not me then return false end
    local ped, p = PlayerPedId(), me.place
    if not p.prop or not Kit.free(ped) then Pusher.stop(); return false end
    if me.t < 1.0 then
        me.t = math.min(1.0, me.t + dt / 0.2)
        local k = Kit.smooth(me.t)
        local x = me.from + (me.spot - me.from) * k
        SetEntityCoordsNoOffset(ped, x.x, x.y, x.z, false, false, false); SetEntityHeading(ped, (me.h + me.turn * (1.0 - k)) % 360.0)
    elseif me.wait > 0.0 then me.wait = me.wait - dt
    else
        local step = dt / TIME
        -- a heavy start is slow and a fast handle quick: the hands stay on it instead of sliding along
        local want = me.pushed and me.phase < TO - 0.02 and me.held < 0.9 and along(p, me.deg)
        if want then me.held = me.held + dt; step = Kit.clamp(want - me.phase, 0.2 * step, 2.2 * step) end
        me.phase = me.phase + step
        if me.phase >= REACH and not me.pushed then
            me.pushed, me.held = true, 0.0
            Kit.hit('grab', 0.55); TriggerServerEvent(NAME .. ':push', p.id)
        end
        if me.phase >= 1.0 then
            if not Kit.held.push then Pusher.stop(); return true end
            me.phase, me.pushed = 0.0, false
            -- wait for the next handle if that is only a moment
            local wait = p.speed > 20.0 and handle(p, me.deg, REACH * TIME) / p.speed or 0.0
            me.wait = wait < 0.55 and wait or 0.0
        end
    end
    if me.t >= 1.0 then -- something bumped into the player
        local at = GetEntityCoords(ped)
        if #(at - me.spot) > 0.9 then Pusher.stop(); return true end
        if #(vector3(at.x, at.y, 0.0) - vector3(me.spot.x, me.spot.y, 0.0)) > 0.03 then SetEntityCoordsNoOffset(ped, me.spot.x, me.spot.y, me.spot.z, false, false, false) end
        SetEntityHeading(ped, me.h % 360.0)
    end
    Kit.phase(ped, DICT, 'push', me.phase)
    for _, c in ipairs({ 21, 22, 23, 24, 25, 30, 31, 37, 44, 45, 47, 58, 140, 141, 142, 143, 257 }) do DisableControlAction(0, c, true) end
    return true
end)
