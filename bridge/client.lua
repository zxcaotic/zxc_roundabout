-- Client bridge. Open on purpose.
Bridge = {}

-- Return false to refuse the player (cuffed, in a minigame...). Vehicles, water and death are looked at by the script itself.
function Bridge.canUse()
    local state = LocalPlayer.state
    return not (state.isCuffed or state.isDead or state.dead or state.isLaststand)
end

-- Messages. The default is the script's own small line; return true here if you show it yourself.
function Bridge.notify(message, kind)
    return false
end

-- The normal walking style is back after being dizzy. Set your player's own style again here if your server uses walking styles.
function Bridge.walkRestored() end
