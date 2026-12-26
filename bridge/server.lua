-- Framework bridge, server side. Open on purpose: adapt it here if your framework is customised.
Bridge = {}

local function started(name) return GetResourceState(name) == 'started' end

local function detect()
    if Config.Framework ~= 'auto' then return Config.Framework end
    if started('qbx_core') then return 'qbox' end
    if started('qb-core') then return 'qb' end
    if started('es_extended') then return 'esx' end
    return 'standalone'
end
Bridge.name = detect()

local function fullName(player)
    local info = player and player.PlayerData.charinfo
    return info and ('%s %s'):format(info.firstname or '', info.lastname or '')
end

if Bridge.name == 'qbox' then
    local core = exports.qbx_core
    function Bridge.characterName(src) return fullName(core:GetPlayer(src)) end
elseif Bridge.name == 'qb' then
    local core = exports['qb-core']:GetCoreObject()
    function Bridge.characterName(src) return fullName(core.Functions.GetPlayer(src)) end
elseif Bridge.name == 'esx' then
    local ESX = exports.es_extended:getSharedObject()
    function Bridge.characterName(src) local p = ESX.GetPlayerFromId(src); return p and p.getName() end
else
    function Bridge.characterName() end
end

-- The name other players see. Without a character name it is the player's own.
function Bridge.nameOf(src)
    local ok, name = pcall(Bridge.characterName, src)
    name = ok and type(name) == 'string' and name:match('^%s*(.-)%s*$') or ''
    return name ~= '' and name or GetPlayerName(src) or '?'
end

-- Return false to refuse a player, for example by job or area. This runs on the server, so a client cannot get around it.
function Bridge.canUse(src) return true end

-- Who may put new ones on the map. The default is everybody who may use every command (group.admin in a normal server.cfg).
function Bridge.isAdmin(src) return IsPlayerAceAllowed(src, Config.Place.ace) end
