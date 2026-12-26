-- The places on the map: brings the model in when somebody is near, takes it away again, and lets an admin put up new ones.
Places = { list = {}, near = nil, distance = 9999.0 } -- id -> place; near = the closest one that is built up
local NAME = 'zxc_roundabout'
local blips = {}
local onShow, onHide = function() end, function() end
function Places.on(show, hide) onShow, onHide = show, hide end

local function hide(p)
    if not p.prop then return end
    onHide(p)
    if DoesEntityExist(p.prop) then DeleteEntity(p.prop) end
    p.prop = nil
    TriggerServerEvent(NAME .. ':near', p.id, false)
end

local function show(p)
    if p.loading then return end
    p.loading = true
    local model = Kit.model(Config.Model)
    if model and Places.list[p.id] == p and not p.prop then
        p.prop = CreateObjectNoOffset(model, p.pos.x, p.pos.y, p.pos.z, false, false, false)
        SetEntityHeading(p.prop, p.h); FreezeEntityPosition(p.prop, true)
        SetModelAsNoLongerNeeded(model)
        onShow(p)
        TriggerServerEvent(NAME .. ':near', p.id, true)
    end
    p.loading = false
end

local function blip(p)
    local b = Config.Blip
    if not b.enabled then return end
    local it = AddBlipForCoord(p.pos.x, p.pos.y, p.pos.z)
    SetBlipSprite(it, b.sprite); SetBlipColour(it, b.colour); SetBlipScale(it, b.scale + 0.0); SetBlipAsShortRange(it, true)
    BeginTextCommandSetBlipName('STRING'); AddTextComponentSubstringPlayerName(L('blip')); EndTextCommandSetBlipName(it)
    blips[p.id] = it
end
local function forget(id)
    local p = Places.list[id]; if not p then return end
    hide(p); Places.list[id] = nil
    if blips[id] then RemoveBlip(blips[id]); blips[id] = nil end
end

RegisterNetEvent(NAME .. ':places', function(list)
    local seen = {}
    for _, row in ipairs(list) do
        seen[row.id] = true
        local old = Places.list[row.id]
        if not old or old.pos.x ~= row.x or old.pos.y ~= row.y or old.pos.z ~= row.z or old.h ~= row.h then
            forget(row.id)
            local p = { id = row.id, pos = vector3(row.x + 0.0, row.y + 0.0, row.z + 0.0), h = row.h + 0.0 }
            Places.list[row.id] = p; blip(p)
        end
    end
    for id in pairs(Places.list) do if not seen[id] then forget(id) end end
end)

-- once a second far away, more often next to one. This is all the script does while nobody uses it.
function Places.watch(tick)
    CreateThread(function()
        TriggerServerEvent(NAME .. ':hello')
        while true do
            local me = GetEntityCoords(PlayerPedId())
            Places.near, Places.distance = nil, 9999.0
            for _, p in pairs(Places.list) do
                local d = #(me - p.pos)
                if d < Config.Place.view then
                    if not p.prop then show(p) end
                    if p.prop and d < Places.distance then Places.near, Places.distance = p, d end
                elseif p.prop and d > Config.Place.view + 12.0 then hide(p) end
            end
            Wait(tick(Places.near, Places.distance) or 1000)
        end
    end)
end

-- admin: put one up ------------------------------------------------------------------------------------------------------
local editing
local function level(at) -- how uneven the ground is under it
    local worst = 0.0
    for i = 0, 7 do
        local a = math.rad(i * 45.0)
        local p = at + vector3(math.cos(a), math.sin(a), 0.0) * Config.Place.radius
        local hit = Kit.ray(p + vector3(0.0, 0.0, 1.5), p - vector3(0.0, 0.0, 2.5), 1 + 16, editing)
        worst = math.max(worst, hit and math.abs(hit.z - at.z) or 2.5)
    end
    return worst
end

RegisterNetEvent(NAME .. ':edit', function()
    if editing then return end
    local model = Kit.model(Config.Model); if not model then return end
    local ped = PlayerPedId()
    local at, h, lift, checked, note = GetOffsetFromEntityInWorldCoords(ped, 0.0, 4.0, -1.0), GetEntityHeading(ped), 0.0, 0, nil
    editing = CreateObjectNoOffset(model, at.x, at.y, at.z, false, false, false)
    SetModelAsNoLongerNeeded(model)
    SetEntityAlpha(editing, 190, false); SetEntityCollision(editing, false, false); FreezeEntityPosition(editing, true)
    local done
    while not done do
        for _, c in ipairs({ 14, 15, 16, 17, 24, 25, 38, 44, 140, 172, 173, 177, 200 }) do DisableControlAction(0, c, true) end
        local from, rot = GetGameplayCamCoord(), GetGameplayCamRot(2)
        local cp = math.cos(math.rad(rot.x))
        local look = vector3(-math.sin(math.rad(rot.z)) * cp, math.cos(math.rad(rot.z)) * cp, math.sin(math.rad(rot.x)))
        local hit = Kit.ray(from, from + look * 24.0, 1 + 16, ped)
        if hit then at = hit end
        if IsDisabledControlPressed(0, 14) or IsDisabledControlPressed(0, 16) then h = h - 5.0 elseif IsDisabledControlPressed(0, 15) or IsDisabledControlPressed(0, 17) then h = h + 5.0 end
        if IsDisabledControlPressed(0, 172) then lift = lift + 0.25 * GetFrameTime() elseif IsDisabledControlPressed(0, 173) then lift = lift - 0.25 * GetFrameTime() end
        SetEntityCoordsNoOffset(editing, at.x, at.y, at.z + lift, false, false, false); SetEntityHeading(editing, h % 360.0)
        if GetGameTimer() > checked then checked = GetGameTimer() + 250; note = level(at) > Config.Place.uneven and 'edit_uneven' or Places.warn and Places.warn(at, h) end
        Kit.hints({ { key = 'E', text = L('edit_place') }, { key = '⟳', text = L('edit_turn') }, { key = '↑↓', text = L('edit_height') }, { key = 'Back', text = L('edit_cancel') }, note and { key = '!', text = L(note), warn = true } or nil })
        if IsDisabledControlJustPressed(0, 38) then done = 'yes' elseif IsDisabledControlJustPressed(0, 177) then done = 'no' end
        Wait(0)
    end
    DeleteEntity(editing); editing = nil
    Kit.hints(nil)
    TriggerServerEvent(NAME .. ':place', done == 'yes' and { x = at.x, y = at.y, z = at.z + lift, h = h % 360.0 } or nil)
end)
RegisterNetEvent(NAME .. ':say', function(key, ...) Kit.toast(L(key, ...)) end)

function Places.stop()
    for id in pairs(Places.list) do forget(id) end
    if editing then DeleteEntity(editing); editing = nil end
end
