-- zxc Roundabout: every setting lives here. Texts are in locales/, framework code is in bridge/.
Config = {}

-- 'auto' picks the running one in this order: qbx_core, qb-core, es_extended, standalone. It is only asked for the character's name.
Config.Framework = 'auto' -- 'auto' | 'qbox' | 'qb' | 'esx' | 'standalone'

-- File name in locales/ without .json. 'auto' follows setr zxc:locale / setr ox:locale, else English.
Config.Locale = 'auto'

-- Looks once after the start whether a newer version is out and says so in the server console. Nothing about your server is sent.
Config.VersionCheck = true

-- Where roundabouts stand. pos is the ground under the middle. More can be put up in the game with the command below.
Config.Places = {
    { id = 'mirror_park', pos = vector3(1144.0, -678.0, 56.08), heading = 0.0 },
}

Config.Place = {
    command = 'roundabout', -- /roundabout puts one up, /roundabout remove takes the nearest one away. false = no command
    ace = 'command',        -- who may do that: an ace permission. 'command' is what group.admin has in a normal server.cfg
    view = 90.0,            -- metres from which it is there
    radius = 1.3,           -- metres around the middle that are checked for level ground while putting it up
    uneven = 0.12,          -- metres of difference that bring up the warning
}

Config.Model = 'zxc_roundabout'

Config.Blip = { enabled = true, sprite = 1, colour = 47, scale = 0.7 }

-- Every key is a normal FiveM key binding, so players can change it in the game's settings. false = no key.
Config.Keys = {
    use = 'E',          -- get on, get off
    push = 'G',         -- beside it: hold to keep pushing. On it, standing: give a push with one foot
    cling = 'LSHIFT',   -- hold tight: the grip lasts longer, but points count half
    style = 'Q',        -- stand, sit, hang out over the edge
    camera = 'V',
    hud = 'H',          -- hides and shows everything this script draws on the screen
}

-- Speeds are degrees per second: 360 is one turn a second, or 60 rpm.
Config.Spin = {
    push = 56.0,        -- what one push from the ground adds to a standing roundabout; the faster it already is, the less
    kick = 26.0,        -- the same for the foot of a rider
    max = 330.0,        -- it never gets faster than this
    ramp = 320,         -- milliseconds over which a push works
    every = 850,        -- shortest time between two pushes of one player, milliseconds
    kickBelow = 170.0,  -- above this speed a foot cannot reach the ground any more
    air = 0.055,        -- share of the speed lost each second
    bearing = 5.0,      -- lost each second on top of that; this is what finally stops it
}

Config.Ride = {
    boardBelow = 150.0, -- too fast to get on above this
    stepBelow = 75.0,   -- getting off above this speed ends on the ground
    -- grip: how well one can hold on. points: what a second is worth. Take a line out and the position is gone.
    styles = {
        { id = 'stand', grip = 1.0, points = 1.0 },
        { id = 'sit',   grip = 1.6, points = 0.5 },
        { id = 'hang',  grip = 0.7, points = 2.0 },
    },
}

-- The faster it turns, the harder it pulls outwards. Pull is measured in metres per second squared; 9.8 is one's own weight.
Config.Grip = {
    enabled = true,     -- false = nobody is ever thrown off
    free = 5.0,         -- a pull below this costs nothing
    drain = 1.15,       -- per cent of grip lost each second for every bit of pull above that
    cling = 0.45,       -- share of the loss that is left while holding tight
    rest = 16.0,        -- per cent that comes back each second when it is slow
}

Config.Throw = {
    speed = 1.0,        -- 1.0 = as fast as the roundabout really was
    max = 7.5,          -- metres per second at most
    up = 1.8,
    ragdoll = 2400,     -- milliseconds on the ground at least
}

Config.Dizzy = {
    enabled = true,
    above = 8.0,        -- a pull above this makes dizzy
    share = 0.4,        -- seconds of dizziness for every second of that
    max = 9.0,          -- seconds at most
    shake = 0.9,        -- how much the view sways, 0 = not at all
    walk = 'move_m@drunk@slightlydrunk', -- walking style while dizzy, false = keep the own one
}

Config.Records = true   -- every roundabout remembers the fastest ride it ever had and who was on it

Config.Camera = {
    order = { 'game', 'ride', 'park' }, -- the camera key goes through these. ride: turns along and looks at you. park: stands beside it
    ride = { back = 0.45, height = 1.95, fov = 64.0 },
    park = { distance = 5.6, height = 1.7, fov = 46.0, turn = 5.0 },
}

Config.Sound = { enabled = true, volume = 0.55, range = 26.0 } -- range in metres
