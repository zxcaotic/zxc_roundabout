-- How it turns, as a formula instead of a simulation: everybody computes the same angle from one small message per push.
-- state: a = angle at t, w = speed at t, v = speed when the push is over, t = server time in milliseconds,
-- n = how many pushes so far. Degrees and seconds.
Spin = {}
local C = Config.Spin
local air, bearing, ramp = math.max(C.air, 1e-4), math.max(C.bearing, 0.01), math.max(C.ramp, 1) / 1000.0

function Spin.at(s, now)
    local x = math.max(0.0, (now - s.t) / 1000.0)
    if x < ramp then return s.a + s.w * x + (s.v - s.w) * x * x / (2.0 * ramp), s.w + (s.v - s.w) * x / ramp end
    local a = s.a + (s.w + s.v) * 0.5 * ramp
    if s.v <= 0.0 then return a, 0.0 end
    x = math.min(x - ramp, math.log(1.0 + s.v * air / bearing) / air) -- after this many seconds it stands
    local k, e = s.v + bearing / air, math.exp(-air * x)
    return a + k * (1.0 - e) / air - bearing * x / air, math.max(0.0, k * e - bearing / air)
end

-- the state after one more push
function Spin.push(s, now, gain)
    local a, w = Spin.at(s, now)
    local base = (now - s.t) / 1000.0 < ramp and math.max(w, s.v) or w -- two people at once: neither push is lost
    local v = math.max(base, math.min(C.max, base + gain * math.max(0.0, 1.0 - (base / C.max) ^ 2)))
    return { a = a % 360.0, w = w, v = v, t = now, n = s.n + 1 }
end

-- outward pull on a rider, metres per second squared
Spin.RADIUS = 0.935
function Spin.pull(speed) local w = math.rad(speed); return w * w * Spin.RADIUS end
