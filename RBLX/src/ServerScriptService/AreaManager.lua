--[[
    AreaManager.lua
    Handles exploration area reveal system
    Place in: ServerScriptService/
    
    Features:
    - Areas start hidden and non-interactable
    - DM manually reveals sections
    - Revealing removes collision/transparency
    - Players cannot interact with hidden areas
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local AreaManager = {}
AreaManager.__index = AreaManager

-- Dependencies
local SessionManager

-- ============================================================================
-- STATE
-- ============================================================================

local revealedAreas = {} -- AreaName -> bool
local areaDefinitions = {} -- AreaName -> { Parts = {}, Revealed = false }

-- Tags used to identify areas in the workspace
local HIDDEN_AREA_TAG = "HiddenArea"

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function AreaManager.Initialize(sessionMgr)
    SessionManager = sessionMgr
    
    -- Scan workspace for areas
    AreaManager.ScanForAreas()
    
    -- Set up remotes
    AreaManager.SetupRemotes()
    
    -- Hide all areas initially
    AreaManager.HideAllAreas()
    
    print("AreaManager: Initialized with " .. AreaManager.GetAreaCount() .. " areas")
end

-- ============================================================================
-- AREA SCANNING
-- ============================================================================

function AreaManager.ScanForAreas()
    -- Look for tagged parts/models
    local taggedItems = CollectionService:GetTagged(HIDDEN_AREA_TAG)
    
    for _, item in ipairs(taggedItems) do
        local areaName = item:GetAttribute("AreaName") or item.Name
        
        if not areaDefinitions[areaName] then
            areaDefinitions[areaName] = {
                Parts = {},
                Revealed = false,
            }
        end
        
        -- If it's a model, get all descendants
        if item:IsA("Model") then
            for _, descendant in ipairs(item:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    table.insert(areaDefinitions[areaName].Parts, descendant)
                end
            end
        elseif item:IsA("BasePart") then
            table.insert(areaDefinitions[areaName].Parts, item)
        end
    end
    
    -- Also look for folders named "Area_*"
    for _, child in ipairs(workspace:GetDescendants()) do
        if child:IsA("Folder") and child.Name:sub(1, 5) == "Area_" then
            local areaName = child.Name:sub(6)
            
            if not areaDefinitions[areaName] then
                areaDefinitions[areaName] = {
                    Parts = {},
                    Revealed = false,
                }
            end
            
            for _, descendant in ipairs(child:GetDescendants()) do
                if descendant:IsA("BasePart") then
                    table.insert(areaDefinitions[areaName].Parts, descendant)
                end
            end
        end
    end
end

function AreaManager.RegisterArea(areaName, parts)
    if type(parts) ~= "table" then
        parts = { parts }
    end
    
    areaDefinitions[areaName] = {
        Parts = parts,
        Revealed = false,
    }
    
    -- Hide the new area
    AreaManager.SetAreaVisibility(areaName, false)
end

-- ============================================================================
-- VISIBILITY CONTROL
-- ============================================================================

function AreaManager.SetAreaVisibility(areaName, visible)
    local area = areaDefinitions[areaName]
    if not area then
        warn("AreaManager: Unknown area - " .. areaName)
        return false
    end
    
    for _, part in ipairs(area.Parts) do
        if part and part:IsA("BasePart") then
            if visible then
                -- Reveal: restore original properties
                local originalTransparency = part:GetAttribute("OriginalTransparency") or 0
                local originalCanCollide = part:GetAttribute("OriginalCanCollide")
                if originalCanCollide == nil then originalCanCollide = true end
                
                part.Transparency = originalTransparency
                part.CanCollide = originalCanCollide
                part.CanQuery = true
            else
                -- Hide: store original and make invisible
                if not part:GetAttribute("OriginalTransparency") then
                    part:SetAttribute("OriginalTransparency", part.Transparency)
                    part:SetAttribute("OriginalCanCollide", part.CanCollide)
                end
                
                part.Transparency = GameConfig.HIDDEN_AREA_TRANSPARENCY
                part.CanCollide = GameConfig.HIDDEN_AREA_COLLISION
                part.CanQuery = false -- Prevents interaction
            end
        end
    end
    
    area.Revealed = visible
    revealedAreas[areaName] = visible
    
    return true
end

function AreaManager.RevealArea(areaName)
    local success = AreaManager.SetAreaVisibility(areaName, true)
    
    if success then
        -- Notify clients
        RemoteSetup.FireAllClients("AreaRevealed", areaName)
        print("AreaManager: Revealed area - " .. areaName)
    end
    
    return success
end

function AreaManager.HideArea(areaName)
    local success = AreaManager.SetAreaVisibility(areaName, false)
    
    if success then
        -- Notify clients
        RemoteSetup.FireAllClients("AreaHidden", areaName)
        print("AreaManager: Hidden area - " .. areaName)
    end
    
    return success
end

function AreaManager.HideAllAreas()
    for areaName, _ in pairs(areaDefinitions) do
        AreaManager.SetAreaVisibility(areaName, false)
    end
end

function AreaManager.RevealAllAreas()
    for areaName, _ in pairs(areaDefinitions) do
        AreaManager.RevealArea(areaName)
    end
end

-- ============================================================================
-- QUERIES
-- ============================================================================

function AreaManager.IsAreaRevealed(areaName)
    return revealedAreas[areaName] == true
end

function AreaManager.GetRevealedAreas()
    local revealed = {}
    for areaName, isRevealed in pairs(revealedAreas) do
        if isRevealed then
            table.insert(revealed, areaName)
        end
    end
    return revealed
end

function AreaManager.GetAllAreas()
    local areas = {}
    for areaName, area in pairs(areaDefinitions) do
        table.insert(areas, {
            Name = areaName,
            Revealed = area.Revealed,
            PartCount = #area.Parts,
        })
    end
    return areas
end

function AreaManager.GetAreaCount()
    local count = 0
    for _ in pairs(areaDefinitions) do
        count = count + 1
    end
    return count
end

-- ============================================================================
-- PLAYER POSITION CHECKING
-- ============================================================================

function AreaManager.IsPlayerInArea(player, areaName)
    if not player or not player.Character then
        return false
    end
    
    local hrp = player.Character:FindFirstChild("HumanoidRootPart")
    if not hrp then
        return false
    end
    
    local area = areaDefinitions[areaName]
    if not area then
        return false
    end
    
    -- Check if player is within bounds of any part in the area
    for _, part in ipairs(area.Parts) do
        if part and part:IsA("BasePart") then
            local partCFrame = part.CFrame
            local partSize = part.Size
            local relativePos = partCFrame:PointToObjectSpace(hrp.Position)
            
            if math.abs(relativePos.X) <= partSize.X / 2 and
               math.abs(relativePos.Y) <= partSize.Y / 2 and
               math.abs(relativePos.Z) <= partSize.Z / 2 then
                return true
            end
        end
    end
    
    return false
end

function AreaManager.GetPlayerArea(player)
    for areaName, _ in pairs(areaDefinitions) do
        if AreaManager.IsPlayerInArea(player, areaName) then
            return areaName
        end
    end
    return nil
end

-- ============================================================================
-- REMOTE HANDLERS
-- ============================================================================

function AreaManager.SetupRemotes()
    -- DM reveals area
    RemoteSetup.OnServerEvent("DMRevealArea", function(player, areaName, reveal)
        local valid, reason = SessionManager.ValidateDMAction(player, "RevealArea")
        if not valid then
            warn("AreaManager: " .. reason)
            return
        end
        
        if reveal then
            AreaManager.RevealArea(areaName)
        else
            AreaManager.HideArea(areaName)
        end
    end)
    
    -- Get revealed areas
    RemoteSetup.OnServerInvoke("GetRevealedAreas", function(player)
        -- Return list of revealed areas
        -- Also return all areas if player is DM
        if SessionManager.IsDM(player) then
            return {
                Revealed = AreaManager.GetRevealedAreas(),
                All = AreaManager.GetAllAreas(),
            }
        else
            return {
                Revealed = AreaManager.GetRevealedAreas(),
            }
        end
    end)
end

return AreaManager
