-- Keeps who sits where and how fast it turns. A client only says "I pushed" or "I got on"; what comes of it is decided here.
local NAME = 'zxc_roundabout'
local SLOTS, REACH = 6, 4.2
local states = {}      -- place id -> { spin, riders = { slot -> { src, style } } }
local seat = {}        -- player -> { id, slot }
local styles = {}
for _, s in ipairs(Config.Ride.styles) do styles[s.id] = true end
local best = Config.Records and json.decode(GetResourceKvpString('records') or '{}') or {}

local function state(id)
    local s = states[id]
    if not s then s = { spin = { a = 0.0, w = 0.0, v = 0.0, t = GetGameTimer(), n = 0 }, riders = {} }; states[id] = s end
    return s
end

-- a list with a fixed order survives the trip; a table with holes would not
local function riders(id)
    local out = {}
    for slot, r in pairs(state(id).riders) do out[#out + 1] = { slot = slot, src = r.src, style = r.style } end
    table.sort(out, function(a, b) return a.slot < b.slot end)
    return out
end
local function tellRiders(id) Places.tell(id, 'riders', riders(id)) end

local function leave(src, how)
    local s = seat[src]; if not s then return end
    seat[src] = nil
    state(s.id).riders[s.slot] = nil
    if how == 'thrown' then Places.tell(s.id, 'thrown', src) end
    tellRiders(s.id)
end

local function push(id, gain)
    local s, now = state(id), GetGameTimer()
    s.spin = Spin.push(s.spin, now, gain)
    Places.tell(id, 'spin', s.spin, now)
    if not Config.Records or not next(s.riders) then return end
    local rpm = math.floor(s.spin.v / 6.0 + 0.5)
    if rpm < 15 or rpm <= (best[id] and best[id].rpm or 0) then return end
    local names = {}
    for _, r in ipairs(riders(id)) do names[#names + 1] = Bridge.nameOf(r.src):sub(1, 40) end
    best[id] = { rpm = rpm, names = table.concat(names, ', ') }
    SetResourceKvp('records', json.encode(best))
    Places.tell(id, 'record', best[id], true)
end

Places.on(function(src, p) -- somebody came near enough to see it
    local s = state(p.id)
    TriggerClientEvent(NAME .. ':spin', src, p.id, s.spin, GetGameTimer())
    TriggerClientEvent(NAME .. ':riders', src, p.id, riders(p.id))
    if best[p.id] then TriggerClientEvent(NAME .. ':record', src, p.id, best[p.id]) end
end, function(src, p) if seat[src] and seat[src].id == p.id then leave(src) end end)

RegisterNetEvent(NAME .. ':ride', function(id, slot)
    local src = source
    if not Places.pace(src, 'ride', 400) or seat[src] then return end
    local p = Places.at(src, id, REACH)
    if not p or math.type(slot) ~= 'integer' or slot < 0 or slot >= SLOTS or not Places.subs[id][src] or not Bridge.canUse(src) then return end
    local s = state(id)
    local _, speed = Spin.at(s.spin, GetGameTimer())
    if speed > Config.Ride.boardBelow then return TriggerClientEvent(NAME .. ':say', src, 'hint_fast') end
    for i = 0, SLOTS - 1 do -- the wanted place, or the next free one
        local n = (slot + i) % SLOTS
        if not s.riders[n] then
            s.riders[n] = { src = src, style = Config.Ride.styles[1].id }; seat[src] = { id = id, slot = n }
            return tellRiders(id)
        end
    end
    TriggerClientEvent(NAME .. ':say', src, 'hint_full')
end)

RegisterNetEvent(NAME .. ':off', function(how) leave(source, how == 'thrown' and how or nil) end)

RegisterNetEvent(NAME .. ':style', function(style)
    local s = seat[source]
    if not s or not styles[style] or not Places.pace(source, 'style', 200) then return end
    state(s.id).riders[s.slot].style = style
    tellRiders(s.id)
end)

RegisterNetEvent(NAME .. ':push', function(id)
    local src = source
    if seat[src] or not Places.pace(src, 'push', Config.Spin.every * 0.9) then return end
    if Places.at(src, id, REACH) and Bridge.canUse(src) then push(id, Config.Spin.push) end
end)

RegisterNetEvent(NAME .. ':kick', function()
    local s = seat[source]
    if not s or state(s.id).riders[s.slot].style ~= 'stand' or not Places.pace(source, 'push', Config.Spin.every * 0.9) then return end
    local _, speed = Spin.at(state(s.id).spin, GetGameTimer())
    if speed > Config.Spin.kickBelow then return end
    Places.tell(s.id, 'kick', source)
    push(s.id, Config.Spin.kick)
end)
