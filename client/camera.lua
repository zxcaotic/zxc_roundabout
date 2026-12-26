-- game: the normal one. ride: bolted to the middle, so the rider stands still and the world flies past. park: somebody watching from the grass.
Camera = {}
local cam, mode, turn, share
local C = Config.Camera

function Camera.start() mode = GetResourceKvpString('camera') or C.order[1]; turn, share = nil, 0.0 end
function Camera.cycle()
    for i, name in ipairs(C.order) do if name == mode then mode = C.order[i % #C.order + 1]; break end end
    SetResourceKvp('camera', mode); turn, share = nil, 0.0
end
function Camera.stop()
    if not cam then return end
    RenderScriptCams(false, true, 500, true, true); DestroyCam(cam, false); cam = nil
end

function Camera.update(p, slot, pull, dt, now)
    if mode ~= 'ride' and mode ~= 'park' then return Camera.stop() end
    if not cam then cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true); SetCamNearClip(cam, 0.05); RenderScriptCams(true, true, 500, true, true) end
    if mode == 'ride' then
        local a = math.rad(p.h + p.angle + slot * 60.0)
        local out = vector3(math.cos(a), math.sin(a), 0.0)
        local k = pull / 25.0
        local at = p.pos - out * C.ride.back + vector3(0.0, 0.0, Platform.TOP + C.ride.height - 0.4 * share)
        local shake = vector3(math.sin(now * 0.021), math.cos(now * 0.017), math.sin(now * 0.027)) * (0.012 * k)
        local goal = p.pos + out * 1.05 + vector3(0.0, 0.0, Platform.TOP + 1.25 - 0.55 * share)
        SetCamCoord(cam, at.x + shake.x, at.y + shake.y, at.z + shake.z)
        PointCamAtCoord(cam, goal.x, goal.y, goal.z)
        SetCamFov(cam, C.ride.fov + 9.0 * Kit.clamp(k, 0.0, 1.0))
    else
        if not turn then local v = GetEntityCoords(PlayerPedId()) - p.pos; turn = math.deg(math.atan(v.y, v.x)) end
        turn = turn + C.park.turn * dt
        local a = math.rad(turn)
        local at, eye = p.pos + vector3(0.0, 0.0, 1.0), p.pos + vector3(math.cos(a) * C.park.distance, math.sin(a) * C.park.distance, C.park.height)
        local wall = Kit.ray(at, eye, 1 + 16, p.prop)
        if wall then eye = at + (wall - at) * 0.92 end
        SetCamCoord(cam, eye.x, eye.y, eye.z)
        PointCamAtCoord(cam, at.x, at.y, at.z)
        SetCamFov(cam, C.park.fov)
    end
end
-- a sitting rider is lower
function Camera.low(on, dt) share = share + ((on and 1.0 or 0.0) - share) * Kit.damp(5.0, dt) end
