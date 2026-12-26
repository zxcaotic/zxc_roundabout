-- Where they stand: the ones from config.lua and the ones admins put up in the game, which are kept in the server's own store.
Places = { list = {}, subs = {} } -- subs: id -> players who are near enough to see it
local NAME = 'zxc_roundabout'
local extra = json.decode(GetResourceKvpString('places') or '[]') or {}
local editing, asked = {}, {}

local function add(id, x, y, z, h, fixed)
    Places.list[id] = { id = id, pos = vector3(x + 0.0, y + 0.0, z + 0.0), h = (h or 0.0) + 0.0, fixed = fixed }
    Places.subs[id] = Places.subs[id] or {}
end
for i, p in ipairs(Config.Places) do add(p.id or ('config_' .. i), p.pos.x, p.pos.y, p.pos.z, p.heading, true) end
for _, p in ipairs(extra) do add(p.id, p.x, p.y, p.z, p.h) end

local function wire()
    local out = {}
    for id, p in pairs(Places.list) do out[#out + 1] = { id = id, x = p.pos.x, y = p.pos.y, z = p.pos.z, h = p.h } end
    return out
end
local joined, left = function() end, function() end
function Places.on(join, leave) joined, left = join, leave end
local function save() SetResourceKvp('places', json.encode(extra)) end

-- true when it is more than so many milliseconds since this player last did that
local stamps = {}
function Places.pace(src, what, ms)
    local mine = stamps[src] or {}; stamps[src] = mine
    local now = GetGameTimer()
    if mine[what] and now - mine[what] < ms then return false end
    mine[what] = now
    return true
end

-- the place, if this player is really standing there
function Places.at(src, id, reach)
    local p = type(id) == 'string' and Places.list[id]
    local ped = p and GetPlayerPed(src)
    if not ped or ped == 0 then return nil end
    return #(GetEntityCoords(ped) - p.pos) <= reach and p or nil
end

function Places.tell(id, event, ...)
    for src in pairs(Places.subs[id] or {}) do TriggerClientEvent(NAME .. ':' .. event, src, id, ...) end
end

RegisterNetEvent(NAME .. ':hello', function()
    if not Places.pace(source, 'hello', 2000) then return end
    TriggerClientEvent(NAME .. ':places', source, wire())
end)

RegisterNetEvent(NAME .. ':near', function(id, on)
    local src = source
    local subs = type(id) == 'string' and Places.subs[id]
    if not subs then return end
    if on == true and not subs[src] and Places.at(src, id, Config.Place.view + 30.0) then
        subs[src] = true; joined(src, Places.list[id])
    elseif on ~= true and subs[src] then subs[src] = nil; left(src, Places.list[id]) end
end)
AddEventHandler('playerDropped', function()
    local src = source
    for id, subs in pairs(Places.subs) do if subs[src] then subs[src] = nil; if Places.list[id] then left(src, Places.list[id]) end end end
    stamps[src], editing[src] = nil, nil
end)

-- admin command: add, remove, list ---------------------------------------------------------------------------------------
if Config.Place.command then
    RegisterCommand(Config.Place.command, function(src, args)
        if src == 0 then
            for id, p in pairs(Places.list) do print(('%s  %.2f %.2f %.2f  %s'):format(id, p.pos.x, p.pos.y, p.pos.z, p.fixed and 'config.lua' or 'placed in the game')) end
            return
        end
        if not Bridge.isAdmin(src) then return TriggerClientEvent(NAME .. ':say', src, 'admin_denied') end
        if args[1] == 'remove' then
            local best, how = nil, 15.0
            for _, p in pairs(Places.list) do local d = #(GetEntityCoords(GetPlayerPed(src)) - p.pos); if d < how then best, how = p, d end end
            if not best then return TriggerClientEvent(NAME .. ':say', src, 'admin_none') end
            if best.fixed then return TriggerClientEvent(NAME .. ':say', src, 'admin_fixed') end
            for i, p in ipairs(extra) do if p.id == best.id then table.remove(extra, i); break end end
            for rider in pairs(Places.subs[best.id]) do left(rider, best) end
            Places.list[best.id], Places.subs[best.id] = nil, nil
            save(); TriggerClientEvent(NAME .. ':places', -1, wire()); TriggerClientEvent(NAME .. ':say', src, 'admin_removed')
        else
            editing[src] = true
            TriggerClientEvent(NAME .. ':edit', src)
        end
    end, false)
end

local function number(v, limit) return type(v) == 'number' and v == v and math.abs(v) < limit end
RegisterNetEvent(NAME .. ':place', function(at)
    local src = source
    if not editing[src] then return end
    editing[src] = nil
    if type(at) ~= 'table' or not (number(at.x, 2e4) and number(at.y, 2e4) and number(at.z, 5e3) and number(at.h, 1e3)) or not Bridge.isAdmin(src) then return end
    local id = ('p%d_%d'):format(os.time(), #extra + 1)
    extra[#extra + 1] = { id = id, x = at.x, y = at.y, z = at.z, h = at.h }
    add(id, at.x, at.y, at.z, at.h)
    save(); TriggerClientEvent(NAME .. ':places', -1, wire()); TriggerClientEvent(NAME .. ':say', src, 'admin_added')
end)
