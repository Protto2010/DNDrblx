# DM-Controlled Binary D&D Session System

A session-based, Dungeon Master-controlled D&D-style game for Roblox with binary spell casting, turn-based combat, and full DM authority.

## Overview

This is a **digital tabletop engine** and **live DM campaign system**. The game cannot function without a live DM - if the DM leaves, the session ends.

## Features

- **DM Authority**: Complete control over turn order, combat flow, status effects, dice rolls, loot, and area reveals
- **Binary Spell System**: Cast spells by entering binary combinations (e.g., `101001` = Firebolt)
- **Turn-Based Combat**: Players are anchored during combat; only the active player may act
- **20+ Status Effects**: Physical and psychological states (Stunned, Poisoned, Depression, Fear, etc.)
- **Weight-Based Inventory**: Dynamic item system with DM-created items
- **Persistent Characters**: DataStore-saved characters with multiclassing support (Level cap: 20)

## Project Structure

```
src/
├── ServerScriptService/        # Server-side game logic
│   ├── Main.server.lua         # Entry point
│   ├── SessionManager.lua      # DM session control
│   ├── CombatManager.lua       # Turn-based combat
│   ├── SpellManager.lua        # Binary spell system
│   ├── StatusManager.lua       # Status effects
│   ├── InventoryManager.lua    # Inventory system
│   ├── DataManager.lua         # DataStore persistence
│   ├── DiceManager.lua         # Physical d20 dice
│   ├── AreaManager.lua         # Exploration control
│   └── ItemCreator.lua         # Dynamic item creation
├── ReplicatedStorage/
│   ├── Modules/                # Shared data modules
│   │   ├── GameConfig.lua      # Game constants & states
│   │   ├── ClassData.lua       # Class definitions
│   │   ├── SpellBook.lua       # Binary spell codes
│   │   └── StatusEffects.lua   # Status definitions
│   └── Remotes/                # RemoteEvents setup
├── StarterGui/                 # UI components
│   ├── PlayerHUD/              # HP, Mana, Status display
│   ├── DMGUI/                  # DM control panel
│   ├── SpellInput/             # Binary spell input
│   ├── InventoryUI/            # Inventory management
│   └── DiceUI/                 # Dice roll display
└── StarterPlayerScripts/       # Client-side scripts
```

## Installation

1. Open Roblox Studio
2. Create the folder structure matching `src/`
3. Copy each `.lua` file to its corresponding location
4. Configure DM UserIds in `GameConfig.lua`

## Game States

- `WAITING_FOR_DM` - No active session
- `SESSION_ACTIVE` - DM present, session running
- `EXPLORATION` - Free movement (DM-revealed areas only)
- `COMBAT` - Turn-based combat mode
- `CUTSCENE` - Narrative moments
- `PAUSED` - Session paused

## Core Mechanics

### Combat Formula
```
FinalDamage = (BaseDamage + d20Roll) - TargetDefense
```

### Mana Regeneration
```
BaseRegen = 2 + (Level * 0.5) + ItemManaRegenBonus
```

### Carry Weight
```
MaxWeight = 40 + (Defense * 3)
```

## Security

All impactful actions are validated server-side. Only the DM can:
- Change turns
- Apply status effects
- Spawn/modify items
- Reveal areas
- Modify HP/Mana
- Anchor players
- Override dice rolls

## License

Created for Roblox game development.
