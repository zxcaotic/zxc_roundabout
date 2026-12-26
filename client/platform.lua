-- The turning itself, and everybody who sits on it. The loop runs only while something near turns or somebody is on board.
Platform = { TOP = 0.26, RIM = 1.78, DICT = 'zxc_roundabout@ride' }
local NAME = 'zxc_roundabout'
local TOP, SEAT, DICT = Platform.TOP, Spin.RADIUS, Platform.DICT
local looping, offset = false, nil
local extra = {} -- what the rider and the pusher of this client add to the loop

-- the server's clock. The quickest message ever seen is the best guess at how far the two are apart.
local function hear(now)
    local gap = GetGameTimer() - now
    offset = offset and math.min(offset + 1, gap) or gap
end
function Platform.now() return GetGameTimer() - (offset or 0) end

-- place n of six, seen from the middle: where it is and which way its rider looks
function Platform.seat(n) local a = math.rad(n * 60.0); return vector3(math.cos(a) * SEAT, math.sin(a) * SEAT, TOP + 1.0), n * 60.0 + 90.0 end

-- how far a rider leans at this pull, with a little life in it
function Platform.lean(r, pull, dt, now)
    local want = Kit.clamp(pull / 24.0, 0.0, 1.0) ^ 0.75
    r.lean, r.leanV = r.lean or 0.0, r.leanV or 0.0
    local step = math.min(dt, 0.05)
    r.leanV = r.leanV + ((want - r.lean) * 60.0 - r.leanV * 9.0) * step
    r.lean = Kit.clamp(r.lean + r.leanV * step, 0.0, 1.0)
    return Kit.clamp(r.lean + math.sin(now * 0.0031 + r.seed) * 0.035 * (0.3 + r.lean) + math.sin(now * 0.0077 + r.seed * 2.0) * 0.015 * r.lean, 0.0, 1.0)
end

-- other riders: a local double does the riding, because only a local ped sits exactly where this client's own roundabout is
local function drop(p, src)
    local r = p.riders[src]; if not r then return end
    p.riders[src] = nil
    if r.ped and DoesEntityExist(r.ped) then DeleteEntity(r.ped) end
end
local function build(p, r)
    local real = GetPlayerPed(GetPlayerFromServerId(r.src))
    if real == 0 or not DoesEntityExist(real) then return end
    r.building = true
    if Kit.dict(DICT) and p.prop and p.riders[r.src] == r then
        local twin = ClonePed(real, false, false, true)
        SetEntityCollision(twin, false, false); SetEntityInvincible(twin, true); SetBlockingOfNonTemporaryEvents(twin, true)
        SetPedCanRagdoll(twin, false); SetPedLegIkMode(twin, 0); SetCurrentPedWeapon(twin, joaat('WEAPON_UNARMED'), true)
        local at, h = Platform.seat(r.slot)
        AttachEntityToEntity(twin, p.prop, 0, at.x, at.y, at.z, 0.0, 0.0, h, false, false, false, false, 2, true)
        r.real, r.ped, r.shown = real, twin, nil
    end
    r.building = false
end
local function follow(p, r, pull, now, dt)
    if not r.ped then
        if not r.building and now > (r.try or 0) then r.try = now + 600; CreateThread(function() build(p, r) end) end
        return
    end
    if not DoesEntityExist(r.real) or GetPlayerPed(GetPlayerFromServerId(r.src)) ~= r.real then DeleteEntity(r.ped); r.ped = nil; return end
    SetEntityLocallyInvisible(r.real)
    local lean = Platform.lean(r, pull, dt, now)
    if r.kick then
        r.kick = r.kick + dt / 0.8
        if r.kick >= 1.0 then r.kick = nil end
    end
    local clip = r.kick and 'kick' or r.style
    if r.shown ~= clip then r.shown = clip; Kit.pose(r.ped, DICT, clip, r.kick or lean, 0.3) end
    Kit.phase(r.ped, DICT, clip, r.kick or lean)
end

local function sounds(me, now)
    local best, ear = nil, 0.0
    for _, p in pairs(Places.list) do
        if p.prop and p.speed and p.speed > 1.0 then local e = Kit.ear(#(me - p.pos)); if e > ear then best, ear = p, e end end
    end
    if not best then Kit.loop('turn', 0.0); return end
    local fast = Kit.clamp(best.speed / Config.Spin.max, 0.0, 1.0)
    Kit.loop('turn', ear * (0.10 + 0.55 * fast), 0.65 + 0.75 * fast)
    -- the bearing complains twice a turn, always at the same spots
    local spot = math.floor(((best.angle % 360.0) + 40.0) / 170.0)
    if spot ~= best.spot then best.spot = spot; if spot < 2 then Kit.hit(spot == 0 and 'squeak1' or 'squeak2', ear * (0.5 - 0.2 * fast), 0.85 + 0.35 * fast) end end
end

function Platform.wake()
    if looping then return end
    looping = true
    CreateThread(function()
        while true do
            local now, dt, busy = GetGameTimer(), GetFrameTime(), false
            local t = Platform.now()
            for _, p in pairs(Places.list) do
                if p.prop and p.spin then
                    local a, w = Spin.at(p.spin, t)
                    if p.slip then p.slip = p.slip * (1.0 - Kit.damp(7.0, dt)); if math.abs(p.slip) < 0.05 then p.slip = nil end end
                    p.angle, p.speed = a + (p.slip or 0.0), w
                    if w > 0.0 or p.slip or not p.still then SetEntityHeading(p.prop, (p.h + p.angle) % 360.0); p.still = w <= 0.0 and not p.slip end
                    if not p.still or next(p.riders) then busy = true end
                    local pull = Spin.pull(w)
                    for _, r in pairs(p.riders) do follow(p, r, pull, now, dt) end
                end
            end
            for _, fn in ipairs(extra) do if fn(dt, now) then busy = true end end
            sounds(GetEntityCoords(PlayerPedId()), now)
            if not busy then break end
            Wait(0)
        end
        looping = false
        Kit.quiet()
        if HasAnimDictLoaded(DICT) then RemoveAnimDict(DICT) end
    end)
end
function Platform.add(fn) extra[#extra + 1] = fn end

Places.on(function(p) p.riders = {}; p.angle, p.speed = 0.0, 0.0 end, function(p)
    for src in pairs(p.riders) do drop(p, src) end
    if Rider.place == p then Rider.stop() end
    p.spin, p.speed = nil, 0.0
end)

RegisterNetEvent(NAME .. ':spin', function(id, spin, now)
    local p = Places.list[id]; if not p or not p.prop then hear(now); return end
    if p.spin and spin.n < p.spin.n then return end -- overtaken by a newer one
    local was = p.spin and (Spin.at(p.spin, Platform.now())) + (p.slip or 0.0) -- where the picture would be right now
    hear(now)
    if was then p.slip = Kit.wrap(was - (Spin.at(spin, Platform.now()))) end -- slide over instead of jumping
    p.spin, p.still = spin, false
    Platform.wake()
end)

RegisterNetEvent(NAME .. ':riders', function(id, list)
    local p = Places.list[id]; if not p or not p.riders then return end
    local me, seen = GetPlayerServerId(PlayerId()), {}
    p.count = #list
    p.taken = {}
    for _, r in ipairs(list) do
        p.taken[r.slot] = true
        if r.src == me then Rider.confirm(p, r.slot, r.style); seen[me] = true
        else
            seen[r.src] = true
            local old = p.riders[r.src]
            if old and old.slot ~= r.slot then drop(p, r.src); old = nil end
            if old then old.style = r.style else p.riders[r.src] = { src = r.src, slot = r.slot, style = r.style, seed = r.src * 1.7 } end
        end
    end
    for src in pairs(p.riders) do if not seen[src] then drop(p, src) end end
    if Rider.place == p and not seen[me] then Rider.stop() end
    if next(p.riders) then Platform.wake() end
end)
RegisterNetEvent(NAME .. ':kick', function(id, src)
    local p = Places.list[id]; local r = p and p.riders and p.riders[src]
    if r then r.kick = 0.0 end
end)
RegisterNetEvent(NAME .. ':thrown', function(id)
    local p = Places.list[id]
    if p and p.prop then Kit.hit('thud', Kit.ear(#(GetEntityCoords(PlayerPedId()) - p.pos)) * 0.7) end
end)
RegisterNetEvent(NAME .. ':record', function(id, record, new)
    local p = Places.list[id]; if not p then return end
    p.record = record
    if new and Rider.place == p then Rider.view().record = record.rpm end -- told when the ride is over
end)

function Platform.stop()
    for _, p in pairs(Places.list) do for src in pairs(p.riders or {}) do drop(p, src) end end
end
