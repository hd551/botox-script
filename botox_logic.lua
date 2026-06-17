-- botox_logic.lua
-- Extracted pure logic from botox.lua for testability.

local M = {}

-- Known anti-cheat levels by PlaceId
local HIGH_ANTICHEAT_IDS = {
    [2753915549] = true,
    [4442272121] = true,
    [7465535914] = true,
}

local MEDIUM_ANTICHEAT_IDS = {
    [155615604] = true,
    [6068016518] = true,
}

function M.classifyAntiCheat(placeId)
    if HIGH_ANTICHEAT_IDS[placeId] then
        return "High"
    elseif MEDIUM_ANTICHEAT_IDS[placeId] then
        return "Medium"
    else
        return "Low"
    end
end

-- Speed computation for the heartbeat loop.
-- Returns effectiveWalkSpeed, cframeBoost (extra per-frame displacement scalar).
function M.computeSpeed(targetSpeed, customSpeedEnabled, noclipEnabled, antiCheatLevel, deltaTime, moveDirectionMag)
    if not (customSpeedEnabled or noclipEnabled) then
        return nil, 0
    end

    local walkSpeed = targetSpeed
    local cframeBoost = 0

    if antiCheatLevel == "High" and targetSpeed > 35 then
        walkSpeed = math.random(20, 28)
        if moveDirectionMag > 0 then
            cframeBoost = 8 * deltaTime
        end
    else
        walkSpeed = targetSpeed
        if moveDirectionMag > 0 and customSpeedEnabled and targetSpeed > 16 then
            local extraSpeed = targetSpeed - 16
            cframeBoost = extraSpeed * deltaTime
        end
    end

    return walkSpeed, cframeBoost
end

-- Parse a numeric textbox value with a fallback default.
function M.parseNumber(text, default)
    local num = tonumber(text)
    if num then
        return num
    end
    return default
end

-- Clamp aimbot smoothness (minimum 1).
function M.clampSmoothness(value)
    local num = tonumber(value) or 1
    return math.max(num, 1)
end

-- Compute aimbot lerp alpha from smoothness.
function M.aimbotLerpAlpha(smoothness)
    if smoothness <= 1 then
        return 1
    end
    return math.clamp(0.22 / smoothness, 0.01, 1)
end

-- Determine the speed warning tier for the AI notification system.
-- Returns: "adaptive", "safe", "warning", or nil (no notification).
function M.speedWarningTier(antiCheatLevel, speed)
    if antiCheatLevel == "High" then
        if speed > 30 then
            return "adaptive"
        else
            return "safe"
        end
    elseif antiCheatLevel == "Medium" then
        if speed > 50 then
            return "warning"
        end
    end
    return nil
end

-- Hitbox 1 warning tier based on anti-cheat level.
-- Returns true when hitbox 1 is risky.
function M.isHitbox1Risky(antiCheatLevel)
    return antiCheatLevel == "High"
end

-- Validate whether a target player is eligible.
-- Accepts a table of properties to decouple from Roblox API:
--   targetHealth, screenPos (Vector2-like {X,Y}), onScreen, mousePos ({X,Y}),
--   fov, aimBehindWalls, raycastHit (boolean)
function M.isTargetValid(opts)
    if not opts then return false end
    if not opts.targetHealth or opts.targetHealth <= 0 then return false end
    if not opts.onScreen then return false end

    local dx = opts.screenPos.X - opts.mousePos.X
    local dy = opts.screenPos.Y - opts.mousePos.Y
    local distance = math.sqrt(dx * dx + dy * dy)
    if distance > opts.fov then return false end

    if not opts.aimBehindWalls then
        if opts.raycastHit then return false end
    end

    return true
end

-- Pick the closest target from a list of candidates.
-- Each candidate: { player = <id>, position = {X,Y,Z}, valid = bool }
-- myPosition: {X,Y,Z}
-- Returns the closest valid candidate or nil.
function M.getClosestTarget(candidates, myPosition)
    local closest = nil
    local shortest = math.huge

    for _, c in ipairs(candidates) do
        if c.valid then
            local dx = c.position.X - myPosition.X
            local dy = c.position.Y - myPosition.Y
            local dz = c.position.Z - myPosition.Z
            local dist = math.sqrt(dx*dx + dy*dy + dz*dz)
            if dist < shortest then
                shortest = dist
                closest = c
            end
        end
    end

    return closest
end

-- Default configuration values.
M.DEFAULTS = {
    TargetSpeed = 16,
    TargetJump = 50,
    AimbotFOV = 150,
    AimbotSmoothness = 1,
    AimbotYOffset = 0,
    HitboxSize = 2,
    HitboxSize2 = 2,
}

-- Initialize a fresh state table (mirrors shared.PH).
function M.newState()
    return {
        TargetSpeed        = M.DEFAULTS.TargetSpeed,
        TargetJump         = M.DEFAULTS.TargetJump,
        CustomSpeedEnabled = false,
        CustomJumpEnabled  = false,
        NoclipEnabled      = false,
        AimbotEnabled      = false,
        AimbotFOV          = M.DEFAULTS.AimbotFOV,
        AimbotSmoothness   = M.DEFAULTS.AimbotSmoothness,
        AimBehindWalls     = false,
        AimbotYOffset      = M.DEFAULTS.AimbotYOffset,
        CurrentTarget      = nil,
        MapAntiCheatLevel  = "Low",
        HitboxSize         = M.DEFAULTS.HitboxSize,
        HitboxEnabled      = false,
        HitboxSize2        = M.DEFAULTS.HitboxSize2,
        HitboxEnabled2     = false,
    }
end

-- Apply a speed textbox value to state, returning the warning tier (or nil).
function M.applySpeed(state, text)
    local num = tonumber(text)
    if num then
        state.TargetSpeed = num
        state.CustomSpeedEnabled = true
        return M.speedWarningTier(state.MapAntiCheatLevel, num)
    else
        state.CustomSpeedEnabled = false
        return nil
    end
end

-- Apply a jump textbox value to state.
function M.applyJump(state, text)
    local num = tonumber(text)
    if num then
        state.TargetJump = num
        state.CustomJumpEnabled = true
    else
        state.CustomJumpEnabled = false
    end
end

-- Apply hitbox size values.
function M.applyHitboxSize(state, text)
    state.HitboxSize = tonumber(text) or M.DEFAULTS.HitboxSize
end

function M.applyHitboxSize2(state, text)
    state.HitboxSize2 = tonumber(text) or M.DEFAULTS.HitboxSize2
end

-- Apply aimbot FOV.
function M.applyAimbotFOV(state, text)
    state.AimbotFOV = tonumber(text) or M.DEFAULTS.AimbotFOV
end

-- Apply aimbot smoothness.
function M.applyAimbotSmoothness(state, text)
    state.AimbotSmoothness = M.clampSmoothness(text)
end

-- Apply Y-offset.
function M.applyAimbotYOffset(state, text)
    state.AimbotYOffset = tonumber(text) or M.DEFAULTS.AimbotYOffset
end

return M
