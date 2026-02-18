--[[
    SessionManager.lua
    Handles DM session control and game state machine
    Place in: ServerScriptService/
    
    The DM is the engine - game cannot function without a live DM.
    If DM leaves, session ends.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage.Modules.GameConfig)
local RemoteSetup = require(ReplicatedStorage.Remotes.RemoteSetup)

local SessionManager = {}
SessionManager.__index = SessionManager

-- ============================================================================
-- STATE
-- ============================================================================

local currentState = GameConfig.GameState.WAITING_FOR_DM
local currentDM = nil
local sessionStartTime = nil
local stateChangeCallbacks = {}

-- ============================================================================
-- INITIALIZATION
-- ============================================================================

function SessionManager.Initialize()
    -- Initialize remotes
    RemoteSetup.Initialize()
    
    -- Set up DM control remotes
    SessionManager.SetupDMRemotes()
    
    -- Set up remote functions
    SessionManager.SetupRemoteFunctions()
    
    -- Monitor player joins/leaves
    Players.PlayerAdded:Connect(SessionManager.OnPlayerJoined)
    Players.PlayerRemoving:Connect(SessionManager.OnPlayerLeaving)
    
    -- Check existing players
    for _, player in ipairs(Players:GetPlayers()) do
        SessionManager.OnPlayerJoined(player)
    end
    
    print("SessionManager: Initialized")
end

-- ============================================================================
-- DM DETECTION
-- ============================================================================

function SessionManager.OnPlayerJoined(player)
    -- Check if this player is a DM
    if GameConfig.IsDM(player) then
        if not currentDM then
            SessionManager.SetDM(player)
        end
    end
    
    -- Send current state to new player
    RemoteSetup.FireClient("SessionStateChanged", player, currentState)
    
    if currentDM then
        RemoteSetup.FireClient("DMJoined", player, currentDM.Name)
    end
end

function SessionManager.OnPlayerLeaving(player)
    -- If DM is leaving, end session
    if player == currentDM then
        SessionManager.EndSession("DM has left the game")
    end
end

-- ============================================================================
-- DM MANAGEMENT
-- ============================================================================

function SessionManager.SetDM(player)
    if not GameConfig.IsDM(player) then
        warn("SessionManager: Attempted to set non-DM as DM")
        return false
    end
    
    currentDM = player
    sessionStartTime = os.time()
    
    -- Notify all clients
    RemoteSetup.FireAllClients("DMJoined", player.Name)
    
    -- Change state to SESSION_ACTIVE
    SessionManager.SetState(GameConfig.GameState.SESSION_ACTIVE)
    
    print("SessionManager: DM set to " .. player.Name)
    return true
end

function SessionManager.GetDM()
    return currentDM
end

function SessionManager.IsDM(player)
    return player == currentDM
end

-- ============================================================================
-- STATE MANAGEMENT
-- ============================================================================

function SessionManager.SetState(newState, dmPlayer)
    -- Validate DM authority for state changes
    if dmPlayer and not SessionManager.IsDM(dmPlayer) then
        warn("SessionManager: Non-DM attempted state change")
        return false
    end
    
    -- Validate state transition
    if not SessionManager.IsValidTransition(currentState, newState) then
        warn("SessionManager: Invalid state transition from " .. currentState .. " to " .. newState)
        return false
    end
    
    local oldState = currentState
    currentState = newState
    
    -- Notify all clients
    RemoteSetup.FireAllClients("SessionStateChanged", newState)
    
    -- Fire callbacks
    for _, callback in ipairs(stateChangeCallbacks) do
        callback(oldState, newState)
    end
    
    print("SessionManager: State changed from " .. oldState .. " to " .. newState)
    return true
end

function SessionManager.GetState()
    return currentState
end

function SessionManager.IsValidTransition(fromState, toState)
    -- Define valid transitions
    local validTransitions = {
        [GameConfig.GameState.WAITING_FOR_DM] = {
            GameConfig.GameState.SESSION_ACTIVE,
        },
        [GameConfig.GameState.SESSION_ACTIVE] = {
            GameConfig.GameState.EXPLORATION,
            GameConfig.GameState.COMBAT,
            GameConfig.GameState.CUTSCENE,
            GameConfig.GameState.PAUSED,
            GameConfig.GameState.WAITING_FOR_DM,
        },
        [GameConfig.GameState.EXPLORATION] = {
            GameConfig.GameState.COMBAT,
            GameConfig.GameState.CUTSCENE,
            GameConfig.GameState.PAUSED,
            GameConfig.GameState.SESSION_ACTIVE,
            GameConfig.GameState.WAITING_FOR_DM,
        },
        [GameConfig.GameState.COMBAT] = {
            GameConfig.GameState.EXPLORATION,
            GameConfig.GameState.CUTSCENE,
            GameConfig.GameState.PAUSED,
            GameConfig.GameState.SESSION_ACTIVE,
            GameConfig.GameState.WAITING_FOR_DM,
        },
        [GameConfig.GameState.CUTSCENE] = {
            GameConfig.GameState.EXPLORATION,
            GameConfig.GameState.COMBAT,
            GameConfig.GameState.PAUSED,
            GameConfig.GameState.SESSION_ACTIVE,
            GameConfig.GameState.WAITING_FOR_DM,
        },
        [GameConfig.GameState.PAUSED] = {
            GameConfig.GameState.EXPLORATION,
            GameConfig.GameState.COMBAT,
            GameConfig.GameState.CUTSCENE,
            GameConfig.GameState.SESSION_ACTIVE,
            GameConfig.GameState.WAITING_FOR_DM,
        },
    }
    
    local allowed = validTransitions[fromState]
    if allowed then
        return table.find(allowed, toState) ~= nil
    end
    
    return false
end

function SessionManager.OnStateChange(callback)
    table.insert(stateChangeCallbacks, callback)
end

-- ============================================================================
-- SESSION CONTROL
-- ============================================================================

function SessionManager.EndSession(reason)
    reason = reason or "Session ended"
    
    -- Notify all clients
    RemoteSetup.FireAllClients("SessionEnded", reason)
    
    -- Reset state
    currentDM = nil
    sessionStartTime = nil
    currentState = GameConfig.GameState.WAITING_FOR_DM
    
    -- Notify state change
    RemoteSetup.FireAllClients("SessionStateChanged", currentState)
    
    print("SessionManager: Session ended - " .. reason)
end

function SessionManager.GetSessionDuration()
    if sessionStartTime then
        return os.time() - sessionStartTime
    end
    return 0
end

-- ============================================================================
-- DM AUTHORITY VALIDATION
-- ============================================================================

function SessionManager.ValidateDMAction(player, actionName)
    if not player then
        return false, "No player specified"
    end
    
    if not SessionManager.IsDM(player) then
        return false, "Only the DM can perform this action"
    end
    
    if currentState == GameConfig.GameState.WAITING_FOR_DM then
        return false, "Session not active"
    end
    
    return true
end

-- ============================================================================
-- DM REMOTE HANDLERS
-- ============================================================================

function SessionManager.SetupDMRemotes()
    -- State change
    RemoteSetup.OnServerEvent("DMSetGameState", function(player, newState)
        local valid, reason = SessionManager.ValidateDMAction(player, "SetGameState")
        if not valid then
            warn("SessionManager: " .. reason)
            return
        end
        
        SessionManager.SetState(newState, player)
    end)
end

-- ============================================================================
-- REMOTE FUNCTIONS
-- ============================================================================

function SessionManager.SetupRemoteFunctions()
    RemoteSetup.OnServerInvoke("GetSessionState", function(player)
        return {
            State = currentState,
            DM = currentDM and currentDM.Name or nil,
            Duration = SessionManager.GetSessionDuration(),
            IsDM = SessionManager.IsDM(player),
        }
    end)
end

-- ============================================================================
-- HELPER QUERIES
-- ============================================================================

function SessionManager.IsSessionActive()
    return currentState ~= GameConfig.GameState.WAITING_FOR_DM
end

function SessionManager.IsInCombat()
    return currentState == GameConfig.GameState.COMBAT
end

function SessionManager.IsExploring()
    return currentState == GameConfig.GameState.EXPLORATION
end

function SessionManager.IsPaused()
    return currentState == GameConfig.GameState.PAUSED
end

return SessionManager
