--[[
    DiceManager.lua
    Physical d20 dice system with animation and DM override
    Place in: ServerScriptService/
    
    Features:
    - Comically large d20 dice visualization
    - Server-authoritative rolls
    - DM can override results
    - All players see the result
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local DiceManager = {}
DiceManager.__index = DiceManager

-- Dependencies
local SessionManager

-- ============================================================================
-- STATE
-- ============================================================================

local currentRoll = nil -- { roller, result, pending, overridden }
local diceModel = nil
local rollCallbacks = {}

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function DiceManager.Initialize(sessionMgr)
    SessionManager = sessionMgr
    
    -- Create the dice model
    DiceManager.CreateDiceModel()
    
    -- Set up remotes
    DiceManager.SetupRemotes()
    
    print("DiceManager: Initialized")
end

-- ============================================================================
-- DICE MODEL
-- ============================================================================

function DiceManager.CreateDiceModel()
    -- Create a container for the dice
    local diceFolder = workspace:FindFirstChild("DiceFolder")
    if not diceFolder then
        diceFolder = Instance.new("Folder")
        diceFolder.Name = "DiceFolder"
        diceFolder.Parent = workspace
    end
    
    -- Create a comically large d20 icosahedron (simplified as a part with decals)
    diceModel = Instance.new("Part")
    diceModel.Name = "D20Dice"
    diceModel.Size = Vector3.new(8, 8, 8) -- Comically large
    diceModel.Shape = Enum.PartType.Ball -- Simplified; real d20 would need mesh
    diceModel.BrickColor = BrickColor.new("Really red")
    diceModel.Material = Enum.Material.Neon
    diceModel.Anchored = true
    diceModel.CanCollide = false
    diceModel.Transparency = 1 -- Hidden by default
    diceModel.Position = Vector3.new(0, 50, 0) -- High in the sky initially
    diceModel.Parent = diceFolder
    
    -- Add BillboardGui for number display
    local billboardGui = Instance.new("BillboardGui")
    billboardGui.Name = "DiceDisplay"
    billboardGui.Size = UDim2.new(0, 150, 0, 150)
    billboardGui.StudsOffset = Vector3.new(0, 0, 0)
    billboardGui.AlwaysOnTop = true
    billboardGui.Parent = diceModel
    
    local numberLabel = Instance.new("TextLabel")
    numberLabel.Name = "NumberLabel"
    numberLabel.Size = UDim2.new(1, 0, 1, 0)
    numberLabel.BackgroundTransparency = 1
    numberLabel.TextColor3 = Color3.new(1, 1, 1)
    numberLabel.TextStrokeTransparency = 0
    numberLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    numberLabel.Font = Enum.Font.GothamBlack
    numberLabel.TextScaled = true
    numberLabel.Text = ""
    numberLabel.Parent = billboardGui
    
    return diceModel
end

-- ============================================================================
-- ROLLING
-- ============================================================================

function DiceManager.Roll(sides, modifier)
    sides = sides or GameConfig.DICE_SIDES
    modifier = modifier or 0
    
    local result = math.random(1, sides)
    return result + modifier, result -- Return modified and raw
end

function DiceManager.RollWithAnimation(player, sides, reason, callback)
    sides = sides or GameConfig.DICE_SIDES
    
    -- Generate the roll server-side
    local rawRoll = math.random(1, sides)
    
    currentRoll = {
        roller = player,
        rawResult = rawRoll,
        finalResult = rawRoll,
        pending = true,
        overridden = false,
        reason = reason or "Unknown",
        callback = callback,
    }
    
    -- Get a position near the roller
    local rollPosition = Vector3.new(0, 15, 0)
    if player and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
        local hrp = player.Character.HumanoidRootPart
        rollPosition = hrp.Position + Vector3.new(0, 10, 5)
    end
    
    -- Animate the dice
    DiceManager.AnimateDice(rollPosition, rawRoll, function()
        -- Animation complete, finalize the roll
        DiceManager.FinalizeRoll()
    end)
    
    -- Notify clients that dice roll started
    RemoteSetup.FireAllClients("DiceRollStarted", {
        Roller = player and player.Name or "System",
        Reason = reason,
        Sides = sides,
    })
    
    -- Store callback
    if callback then
        table.insert(rollCallbacks, callback)
    end
    
    return currentRoll
end

function DiceManager.AnimateDice(position, result, onComplete)
    if not diceModel then
        if onComplete then onComplete() end
        return
    end
    
    local numberLabel = diceModel:FindFirstChild("DiceDisplay")
    if numberLabel then
        numberLabel = numberLabel:FindFirstChild("NumberLabel")
    end
    
    -- Show and position dice
    diceModel.Transparency = 0
    diceModel.Position = position + Vector3.new(0, 20, 0)
    
    -- Random numbers animation
    local spinTime = GameConfig.DICE_ROLL_DURATION
    local startTime = tick()
    
    spawn(function()
        while tick() - startTime < spinTime do
            if numberLabel then
                numberLabel.Text = tostring(math.random(1, 20))
            end
            
            -- Spin the dice
            diceModel.CFrame = diceModel.CFrame * CFrame.Angles(
                math.random() * 0.5,
                math.random() * 0.5,
                math.random() * 0.5
            )
            
            wait(0.05)
        end
        
        -- Land the dice
        local landTween = TweenService:Create(
            diceModel,
            TweenInfo.new(0.5, Enum.EasingStyle.Bounce),
            { Position = position }
        )
        landTween:Play()
        landTween.Completed:Wait()
        
        -- Show final result
        if numberLabel then
            numberLabel.Text = tostring(result)
        end
        
        -- Keep visible for a moment
        wait(2)
        
        -- Hide dice
        local hideTween = TweenService:Create(
            diceModel,
            TweenInfo.new(0.5, Enum.EasingStyle.Quad),
            { Transparency = 1 }
        )
        hideTween:Play()
        
        if onComplete then
            onComplete()
        end
    end)
end

function DiceManager.FinalizeRoll()
    if not currentRoll or not currentRoll.pending then
        return
    end
    
    currentRoll.pending = false
    
    -- Notify clients of final result
    RemoteSetup.FireAllClients("DiceRollResult", {
        Roller = currentRoll.roller and currentRoll.roller.Name or "System",
        RawResult = currentRoll.rawResult,
        FinalResult = currentRoll.finalResult,
        Overridden = currentRoll.overridden,
        Reason = currentRoll.reason,
    })
    
    -- Execute callbacks
    if currentRoll.callback then
        currentRoll.callback(currentRoll.finalResult, currentRoll.rawResult)
    end
    
    for _, callback in ipairs(rollCallbacks) do
        callback(currentRoll.finalResult, currentRoll.rawResult)
    end
    rollCallbacks = {}
    
    local result = currentRoll.finalResult
    currentRoll = nil
    
    return result
end

-- ============================================================================
-- DM OVERRIDE
-- ============================================================================

function DiceManager.OverrideRoll(dmPlayer, newValue)
    -- Validate DM
    if not SessionManager.IsDM(dmPlayer) then
        warn("DiceManager: Non-DM attempted to override dice")
        return false
    end
    
    if not currentRoll or not currentRoll.pending then
        warn("DiceManager: No pending roll to override")
        return false
    end
    
    -- Validate value
    newValue = math.clamp(newValue, 1, GameConfig.DICE_SIDES)
    
    currentRoll.finalResult = newValue
    currentRoll.overridden = true
    
    -- Notify DM only that override was successful
    RemoteSetup.FireClient("DiceOverridden", dmPlayer, currentRoll.rawResult, newValue)
    
    print("DiceManager: DM overrode roll from " .. currentRoll.rawResult .. " to " .. newValue)
    return true
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================

function DiceManager.SetupRemotes()
    -- Request dice roll
    RemoteSetup.OnServerEvent("DiceRollRequested", function(player, sides, reason)
        -- Players can only roll during their turn in combat or with DM permission
        -- For now, allow DM to roll anytime and players when it's their turn
        if SessionManager.IsDM(player) then
            DiceManager.RollWithAnimation(player, sides, reason)
        else
            -- TODO: Add turn validation
            DiceManager.RollWithAnimation(player, sides, reason)
        end
    end)
    
    -- DM override
    RemoteSetup.OnServerEvent("DMOverrideDice", function(player, newValue)
        DiceManager.OverrideRoll(player, newValue)
    end)
end

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

-- Roll without animation (for internal calculations)
function DiceManager.QuickRoll(sides, count)
    sides = sides or GameConfig.DICE_SIDES
    count = count or 1
    
    local total = 0
    local rolls = {}
    
    for i = 1, count do
        local roll = math.random(1, sides)
        table.insert(rolls, roll)
        total = total + roll
    end
    
    return total, rolls
end

-- Roll with advantage (roll twice, take higher)
function DiceManager.RollAdvantage(sides)
    sides = sides or GameConfig.DICE_SIDES
    local roll1 = math.random(1, sides)
    local roll2 = math.random(1, sides)
    return math.max(roll1, roll2), roll1, roll2
end

-- Roll with disadvantage (roll twice, take lower)
function DiceManager.RollDisadvantage(sides)
    sides = sides or GameConfig.DICE_SIDES
    local roll1 = math.random(1, sides)
    local roll2 = math.random(1, sides)
    return math.min(roll1, roll2), roll1, roll2
end

-- Check for natural 20 (critical)
function DiceManager.IsCritical(roll)
    return roll == 20
end

-- Check for natural 1 (fumble)
function DiceManager.IsFumble(roll)
    return roll == 1
end

return DiceManager
