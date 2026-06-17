#!/usr/bin/env lua5.3
-- Unit tests for botox_logic.lua
-- Run: lua5.3 tests/test_botox_logic.lua

-- Lua 5.3 does not include math.clamp; polyfill for test environment.
if not math.clamp then
    function math.clamp(v, lo, hi)
        if v < lo then return lo end
        if v > hi then return hi end
        return v
    end
end

package.path = package.path .. ";./?.lua"
local lu = require("luaunit")
local BL = require("botox_logic")

---------------------------------------------------------------------------
-- 1. AIScanMap / classifyAntiCheat
---------------------------------------------------------------------------
TestClassifyAntiCheat = {}

function TestClassifyAntiCheat:test_high_anticheat_ids()
    lu.assertEquals(BL.classifyAntiCheat(2753915549), "High")
    lu.assertEquals(BL.classifyAntiCheat(4442272121), "High")
    lu.assertEquals(BL.classifyAntiCheat(7465535914), "High")
end

function TestClassifyAntiCheat:test_medium_anticheat_ids()
    lu.assertEquals(BL.classifyAntiCheat(155615604), "Medium")
    lu.assertEquals(BL.classifyAntiCheat(6068016518), "Medium")
end

function TestClassifyAntiCheat:test_unknown_id_returns_low()
    lu.assertEquals(BL.classifyAntiCheat(0), "Low")
    lu.assertEquals(BL.classifyAntiCheat(999999999), "Low")
    lu.assertEquals(BL.classifyAntiCheat(12345), "Low")
end

function TestClassifyAntiCheat:test_boundary_ids_not_matching()
    lu.assertEquals(BL.classifyAntiCheat(2753915548), "Low")
    lu.assertEquals(BL.classifyAntiCheat(2753915550), "Low")
end

---------------------------------------------------------------------------
-- 2. Speed / Movement Logic
---------------------------------------------------------------------------
TestComputeSpeed = {}

function TestComputeSpeed:test_disabled_returns_nil()
    local ws, boost = BL.computeSpeed(50, false, false, "Low", 0.016, 1)
    lu.assertIsNil(ws)
    lu.assertEquals(boost, 0)
end

function TestComputeSpeed:test_noclip_only_enables()
    local ws, _ = BL.computeSpeed(16, false, true, "Low", 0.016, 0)
    lu.assertNotIsNil(ws)
    lu.assertEquals(ws, 16)
end

function TestComputeSpeed:test_custom_speed_low_anticheat()
    local ws, boost = BL.computeSpeed(30, true, false, "Low", 0.016, 1)
    lu.assertEquals(ws, 30)
    local expected = (30 - 16) * 0.016
    lu.assertAlmostEquals(boost, expected, 0.001)
end

function TestComputeSpeed:test_custom_speed_at_16_no_boost()
    local ws, boost = BL.computeSpeed(16, true, false, "Low", 0.016, 1)
    lu.assertEquals(ws, 16)
    lu.assertEquals(boost, 0)
end

function TestComputeSpeed:test_custom_speed_below_16_no_boost()
    local ws, boost = BL.computeSpeed(10, true, false, "Low", 0.016, 1)
    lu.assertEquals(ws, 10)
    lu.assertEquals(boost, 0)
end

function TestComputeSpeed:test_high_anticheat_over_35_adaptive()
    local ws, boost = BL.computeSpeed(50, true, false, "High", 0.016, 1)
    lu.assertTrue(ws >= 20 and ws <= 28, "Walk speed should be randomized 20-28")
    lu.assertAlmostEquals(boost, 8 * 0.016, 0.001)
end

function TestComputeSpeed:test_high_anticheat_over_35_no_move()
    local ws, boost = BL.computeSpeed(50, true, false, "High", 0.016, 0)
    lu.assertTrue(ws >= 20 and ws <= 28)
    lu.assertEquals(boost, 0)
end

function TestComputeSpeed:test_high_anticheat_under_35_normal()
    local ws, boost = BL.computeSpeed(30, true, false, "High", 0.016, 1)
    lu.assertEquals(ws, 30)
    local expected = (30 - 16) * 0.016
    lu.assertAlmostEquals(boost, expected, 0.001)
end

function TestComputeSpeed:test_medium_anticheat_normal_speed()
    local ws, boost = BL.computeSpeed(40, true, false, "Medium", 0.016, 1)
    lu.assertEquals(ws, 40)
    local expected = (40 - 16) * 0.016
    lu.assertAlmostEquals(boost, expected, 0.001)
end

function TestComputeSpeed:test_zero_delta_time()
    local ws, boost = BL.computeSpeed(30, true, false, "Low", 0, 1)
    lu.assertEquals(ws, 30)
    lu.assertEquals(boost, 0)
end

---------------------------------------------------------------------------
-- 3. parseNumber
---------------------------------------------------------------------------
TestParseNumber = {}

function TestParseNumber:test_valid_integer()
    lu.assertEquals(BL.parseNumber("42", 0), 42)
end

function TestParseNumber:test_valid_float()
    lu.assertAlmostEquals(BL.parseNumber("3.14", 0), 3.14, 0.001)
end

function TestParseNumber:test_invalid_returns_default()
    lu.assertEquals(BL.parseNumber("abc", 7), 7)
    lu.assertEquals(BL.parseNumber("", 5), 5)
end

function TestParseNumber:test_nil_returns_default()
    lu.assertEquals(BL.parseNumber(nil, 10), 10)
end

function TestParseNumber:test_negative_number()
    lu.assertEquals(BL.parseNumber("-5", 0), -5)
end

function TestParseNumber:test_zero()
    lu.assertEquals(BL.parseNumber("0", 99), 0)
end

---------------------------------------------------------------------------
-- 4. Aimbot Smoothness
---------------------------------------------------------------------------
TestClampSmoothness = {}

function TestClampSmoothness:test_normal_value()
    lu.assertEquals(BL.clampSmoothness("5"), 5)
end

function TestClampSmoothness:test_below_one_clamped()
    lu.assertEquals(BL.clampSmoothness("0.5"), 1)
    lu.assertEquals(BL.clampSmoothness("-3"), 1)
    lu.assertEquals(BL.clampSmoothness("0"), 1)
end

function TestClampSmoothness:test_exactly_one()
    lu.assertEquals(BL.clampSmoothness("1"), 1)
end

function TestClampSmoothness:test_invalid_defaults_to_one()
    lu.assertEquals(BL.clampSmoothness("abc"), 1)
    lu.assertEquals(BL.clampSmoothness(nil), 1)
end

function TestClampSmoothness:test_large_value()
    lu.assertEquals(BL.clampSmoothness("100"), 100)
end

---------------------------------------------------------------------------
-- 5. Aimbot Lerp Alpha
---------------------------------------------------------------------------
TestAimbotLerpAlpha = {}

function TestAimbotLerpAlpha:test_smoothness_one_snap()
    lu.assertEquals(BL.aimbotLerpAlpha(1), 1)
end

function TestAimbotLerpAlpha:test_smoothness_below_one_snap()
    lu.assertEquals(BL.aimbotLerpAlpha(0.5), 1)
end

function TestAimbotLerpAlpha:test_smoothness_two()
    lu.assertAlmostEquals(BL.aimbotLerpAlpha(2), 0.11, 0.001)
end

function TestAimbotLerpAlpha:test_smoothness_very_high_clamped()
    lu.assertEquals(BL.aimbotLerpAlpha(1000), 0.01)
end

function TestAimbotLerpAlpha:test_smoothness_22()
    lu.assertAlmostEquals(BL.aimbotLerpAlpha(22), 0.01, 0.001)
end

function TestAimbotLerpAlpha:test_smoothness_ten()
    lu.assertAlmostEquals(BL.aimbotLerpAlpha(10), 0.022, 0.001)
end

---------------------------------------------------------------------------
-- 6. Speed Warning Tier
---------------------------------------------------------------------------
TestSpeedWarningTier = {}

function TestSpeedWarningTier:test_high_over_30()
    lu.assertEquals(BL.speedWarningTier("High", 31), "adaptive")
    lu.assertEquals(BL.speedWarningTier("High", 100), "adaptive")
end

function TestSpeedWarningTier:test_high_at_30()
    lu.assertEquals(BL.speedWarningTier("High", 30), "safe")
end

function TestSpeedWarningTier:test_high_under_30()
    lu.assertEquals(BL.speedWarningTier("High", 10), "safe")
end

function TestSpeedWarningTier:test_medium_over_50()
    lu.assertEquals(BL.speedWarningTier("Medium", 51), "warning")
    lu.assertEquals(BL.speedWarningTier("Medium", 100), "warning")
end

function TestSpeedWarningTier:test_medium_at_50()
    lu.assertIsNil(BL.speedWarningTier("Medium", 50))
end

function TestSpeedWarningTier:test_medium_under_50()
    lu.assertIsNil(BL.speedWarningTier("Medium", 20))
end

function TestSpeedWarningTier:test_low_always_nil()
    lu.assertIsNil(BL.speedWarningTier("Low", 100))
    lu.assertIsNil(BL.speedWarningTier("Low", 0))
end

---------------------------------------------------------------------------
-- 7. Hitbox Risk
---------------------------------------------------------------------------
TestHitbox1Risky = {}

function TestHitbox1Risky:test_high_is_risky()
    lu.assertTrue(BL.isHitbox1Risky("High"))
end

function TestHitbox1Risky:test_medium_not_risky()
    lu.assertFalse(BL.isHitbox1Risky("Medium"))
end

function TestHitbox1Risky:test_low_not_risky()
    lu.assertFalse(BL.isHitbox1Risky("Low"))
end

---------------------------------------------------------------------------
-- 8. Target Validation (isTargetValid)
---------------------------------------------------------------------------
TestIsTargetValid = {}

function TestIsTargetValid:test_nil_opts()
    lu.assertFalse(BL.isTargetValid(nil))
end

function TestIsTargetValid:test_dead_target()
    lu.assertFalse(BL.isTargetValid({
        targetHealth = 0,
        onScreen = true,
        screenPos = {X=100, Y=100},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = false,
    }))
end

function TestIsTargetValid:test_negative_health()
    lu.assertFalse(BL.isTargetValid({
        targetHealth = -10,
        onScreen = true,
        screenPos = {X=100, Y=100},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = false,
    }))
end

function TestIsTargetValid:test_off_screen()
    lu.assertFalse(BL.isTargetValid({
        targetHealth = 100,
        onScreen = false,
        screenPos = {X=100, Y=100},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = false,
    }))
end

function TestIsTargetValid:test_out_of_fov()
    lu.assertFalse(BL.isTargetValid({
        targetHealth = 100,
        onScreen = true,
        screenPos = {X=500, Y=500},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = false,
    }))
end

function TestIsTargetValid:test_within_fov_valid()
    lu.assertTrue(BL.isTargetValid({
        targetHealth = 100,
        onScreen = true,
        screenPos = {X=110, Y=110},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = false,
    }))
end

function TestIsTargetValid:test_wall_blocks_no_aim_behind()
    lu.assertFalse(BL.isTargetValid({
        targetHealth = 100,
        onScreen = true,
        screenPos = {X=100, Y=100},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = false,
        raycastHit = true,
    }))
end

function TestIsTargetValid:test_wall_blocks_aim_behind_enabled()
    lu.assertTrue(BL.isTargetValid({
        targetHealth = 100,
        onScreen = true,
        screenPos = {X=100, Y=100},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = true,
    }))
end

function TestIsTargetValid:test_exact_fov_boundary()
    -- Distance = sqrt(90^2 + 120^2) = 150 exactly; > 150 is false so target is valid
    lu.assertTrue(BL.isTargetValid({
        targetHealth = 100,
        onScreen = true,
        screenPos = {X=190, Y=220},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = false,
    }))
end

function TestIsTargetValid:test_just_inside_fov()
    lu.assertTrue(BL.isTargetValid({
        targetHealth = 100,
        onScreen = true,
        screenPos = {X=190, Y=219},
        mousePos = {X=100, Y=100},
        fov = 150,
        aimBehindWalls = true,
        raycastHit = false,
    }))
end

---------------------------------------------------------------------------
-- 9. Get Closest Target
---------------------------------------------------------------------------
TestGetClosestTarget = {}

function TestGetClosestTarget:test_empty_candidates()
    lu.assertIsNil(BL.getClosestTarget({}, {X=0, Y=0, Z=0}))
end

function TestGetClosestTarget:test_single_valid()
    local candidates = {
        {player = "A", position = {X=10, Y=0, Z=0}, valid = true},
    }
    local result = BL.getClosestTarget(candidates, {X=0, Y=0, Z=0})
    lu.assertNotIsNil(result)
    lu.assertEquals(result.player, "A")
end

function TestGetClosestTarget:test_single_invalid()
    local candidates = {
        {player = "A", position = {X=10, Y=0, Z=0}, valid = false},
    }
    lu.assertIsNil(BL.getClosestTarget(candidates, {X=0, Y=0, Z=0}))
end

function TestGetClosestTarget:test_picks_closest()
    local candidates = {
        {player = "Far",  position = {X=100, Y=0, Z=0}, valid = true},
        {player = "Near", position = {X=5,   Y=0, Z=0}, valid = true},
        {player = "Mid",  position = {X=50,  Y=0, Z=0}, valid = true},
    }
    local result = BL.getClosestTarget(candidates, {X=0, Y=0, Z=0})
    lu.assertEquals(result.player, "Near")
end

function TestGetClosestTarget:test_skips_invalid()
    local candidates = {
        {player = "Close_Invalid", position = {X=1,  Y=0, Z=0}, valid = false},
        {player = "Far_Valid",     position = {X=50, Y=0, Z=0}, valid = true},
    }
    local result = BL.getClosestTarget(candidates, {X=0, Y=0, Z=0})
    lu.assertEquals(result.player, "Far_Valid")
end

function TestGetClosestTarget:test_3d_distance()
    local candidates = {
        {player = "A", position = {X=3, Y=4, Z=0}, valid = true},   -- dist = 5
        {player = "B", position = {X=0, Y=0, Z=6}, valid = true},   -- dist = 6
    }
    local result = BL.getClosestTarget(candidates, {X=0, Y=0, Z=0})
    lu.assertEquals(result.player, "A")
end

function TestGetClosestTarget:test_all_invalid()
    local candidates = {
        {player = "A", position = {X=1, Y=0, Z=0}, valid = false},
        {player = "B", position = {X=2, Y=0, Z=0}, valid = false},
    }
    lu.assertIsNil(BL.getClosestTarget(candidates, {X=0, Y=0, Z=0}))
end

---------------------------------------------------------------------------
-- 10. State Initialization
---------------------------------------------------------------------------
TestNewState = {}

function TestNewState:test_defaults()
    local s = BL.newState()
    lu.assertEquals(s.TargetSpeed, 16)
    lu.assertEquals(s.TargetJump, 50)
    lu.assertFalse(s.CustomSpeedEnabled)
    lu.assertFalse(s.CustomJumpEnabled)
    lu.assertFalse(s.NoclipEnabled)
    lu.assertFalse(s.AimbotEnabled)
    lu.assertEquals(s.AimbotFOV, 150)
    lu.assertEquals(s.AimbotSmoothness, 1)
    lu.assertFalse(s.AimBehindWalls)
    lu.assertEquals(s.AimbotYOffset, 0)
    lu.assertIsNil(s.CurrentTarget)
    lu.assertEquals(s.MapAntiCheatLevel, "Low")
    lu.assertEquals(s.HitboxSize, 2)
    lu.assertFalse(s.HitboxEnabled)
    lu.assertEquals(s.HitboxSize2, 2)
    lu.assertFalse(s.HitboxEnabled2)
end

function TestNewState:test_independent_instances()
    local a = BL.newState()
    local b = BL.newState()
    a.TargetSpeed = 99
    lu.assertEquals(b.TargetSpeed, 16)
end

---------------------------------------------------------------------------
-- 11. State Mutation: applySpeed
---------------------------------------------------------------------------
TestApplySpeed = {}

function TestApplySpeed:test_valid_speed()
    local s = BL.newState()
    local tier = BL.applySpeed(s, "30")
    lu.assertEquals(s.TargetSpeed, 30)
    lu.assertTrue(s.CustomSpeedEnabled)
    lu.assertIsNil(tier)  -- Low map, no warning
end

function TestApplySpeed:test_invalid_speed_disables()
    local s = BL.newState()
    s.CustomSpeedEnabled = true
    local tier = BL.applySpeed(s, "abc")
    lu.assertFalse(s.CustomSpeedEnabled)
    lu.assertIsNil(tier)
end

function TestApplySpeed:test_high_map_over_30()
    local s = BL.newState()
    s.MapAntiCheatLevel = "High"
    local tier = BL.applySpeed(s, "40")
    lu.assertEquals(tier, "adaptive")
    lu.assertEquals(s.TargetSpeed, 40)
end

function TestApplySpeed:test_high_map_at_30()
    local s = BL.newState()
    s.MapAntiCheatLevel = "High"
    local tier = BL.applySpeed(s, "30")
    lu.assertEquals(tier, "safe")
end

function TestApplySpeed:test_medium_map_over_50()
    local s = BL.newState()
    s.MapAntiCheatLevel = "Medium"
    local tier = BL.applySpeed(s, "60")
    lu.assertEquals(tier, "warning")
end

function TestApplySpeed:test_medium_map_under_50()
    local s = BL.newState()
    s.MapAntiCheatLevel = "Medium"
    local tier = BL.applySpeed(s, "30")
    lu.assertIsNil(tier)
end

---------------------------------------------------------------------------
-- 12. State Mutation: applyJump
---------------------------------------------------------------------------
TestApplyJump = {}

function TestApplyJump:test_valid_jump()
    local s = BL.newState()
    BL.applyJump(s, "100")
    lu.assertEquals(s.TargetJump, 100)
    lu.assertTrue(s.CustomJumpEnabled)
end

function TestApplyJump:test_invalid_jump_disables()
    local s = BL.newState()
    s.CustomJumpEnabled = true
    BL.applyJump(s, "xyz")
    lu.assertFalse(s.CustomJumpEnabled)
end

function TestApplyJump:test_zero_jump()
    local s = BL.newState()
    BL.applyJump(s, "0")
    lu.assertEquals(s.TargetJump, 0)
    lu.assertTrue(s.CustomJumpEnabled)
end

---------------------------------------------------------------------------
-- 13. State Mutation: Hitbox sizes
---------------------------------------------------------------------------
TestApplyHitbox = {}

function TestApplyHitbox:test_hitbox1_valid()
    local s = BL.newState()
    BL.applyHitboxSize(s, "5")
    lu.assertEquals(s.HitboxSize, 5)
end

function TestApplyHitbox:test_hitbox1_invalid_defaults()
    local s = BL.newState()
    BL.applyHitboxSize(s, "bad")
    lu.assertEquals(s.HitboxSize, 2)
end

function TestApplyHitbox:test_hitbox2_valid()
    local s = BL.newState()
    BL.applyHitboxSize2(s, "8")
    lu.assertEquals(s.HitboxSize2, 8)
end

function TestApplyHitbox:test_hitbox2_invalid_defaults()
    local s = BL.newState()
    BL.applyHitboxSize2(s, "")
    lu.assertEquals(s.HitboxSize2, 2)
end

---------------------------------------------------------------------------
-- 14. State Mutation: Aimbot FOV
---------------------------------------------------------------------------
TestApplyAimbotFOV = {}

function TestApplyAimbotFOV:test_valid_fov()
    local s = BL.newState()
    BL.applyAimbotFOV(s, "200")
    lu.assertEquals(s.AimbotFOV, 200)
end

function TestApplyAimbotFOV:test_invalid_fov_defaults()
    local s = BL.newState()
    BL.applyAimbotFOV(s, "nope")
    lu.assertEquals(s.AimbotFOV, 150)
end

---------------------------------------------------------------------------
-- 15. State Mutation: Aimbot Smoothness
---------------------------------------------------------------------------
TestApplyAimbotSmoothness = {}

function TestApplyAimbotSmoothness:test_valid()
    local s = BL.newState()
    BL.applyAimbotSmoothness(s, "5")
    lu.assertEquals(s.AimbotSmoothness, 5)
end

function TestApplyAimbotSmoothness:test_below_one_clamped()
    local s = BL.newState()
    BL.applyAimbotSmoothness(s, "0.1")
    lu.assertEquals(s.AimbotSmoothness, 1)
end

function TestApplyAimbotSmoothness:test_invalid_defaults_to_one()
    local s = BL.newState()
    BL.applyAimbotSmoothness(s, "bad")
    lu.assertEquals(s.AimbotSmoothness, 1)
end

---------------------------------------------------------------------------
-- 16. State Mutation: Aimbot Y-Offset
---------------------------------------------------------------------------
TestApplyAimbotYOffset = {}

function TestApplyAimbotYOffset:test_valid()
    local s = BL.newState()
    BL.applyAimbotYOffset(s, "3")
    lu.assertEquals(s.AimbotYOffset, 3)
end

function TestApplyAimbotYOffset:test_negative()
    local s = BL.newState()
    BL.applyAimbotYOffset(s, "-2")
    lu.assertEquals(s.AimbotYOffset, -2)
end

function TestApplyAimbotYOffset:test_invalid_defaults()
    local s = BL.newState()
    BL.applyAimbotYOffset(s, "xyz")
    lu.assertEquals(s.AimbotYOffset, 0)
end

---------------------------------------------------------------------------
-- 17. DEFAULTS table completeness
---------------------------------------------------------------------------
TestDefaults = {}

function TestDefaults:test_all_keys_present()
    local expected = {"TargetSpeed", "TargetJump", "AimbotFOV", "AimbotSmoothness", "AimbotYOffset", "HitboxSize", "HitboxSize2"}
    for _, key in ipairs(expected) do
        lu.assertNotIsNil(BL.DEFAULTS[key], "Missing DEFAULTS key: " .. key)
    end
end

function TestDefaults:test_values()
    lu.assertEquals(BL.DEFAULTS.TargetSpeed, 16)
    lu.assertEquals(BL.DEFAULTS.TargetJump, 50)
    lu.assertEquals(BL.DEFAULTS.AimbotFOV, 150)
    lu.assertEquals(BL.DEFAULTS.AimbotSmoothness, 1)
    lu.assertEquals(BL.DEFAULTS.AimbotYOffset, 0)
    lu.assertEquals(BL.DEFAULTS.HitboxSize, 2)
    lu.assertEquals(BL.DEFAULTS.HitboxSize2, 2)
end

---------------------------------------------------------------------------
-- Run
---------------------------------------------------------------------------
os.exit(lu.LuaUnit.run())
