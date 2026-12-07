# Animation VERSUS - Godot 4 Prototype

A 2D fighting game prototype based on *Animator vs. Animation* by Alan Becker.

## Features Implemented (Phase 1)

### Core Architecture
- **Godot 4.3+** project with physics interpolation (60Hz fixed timestep)
- **Collision layers**: World, Player, Hitbox, Projectile, Pickup, Hazard, Grab, CameraBoundary
- **Autoloads**: GameManager, InputManager, SignalBus, SaveManager, AudioManager

### Input System (Fighting Game Grade)
- 25+ named actions (movement, attacks, specials, defense, node meter, system)
- 8-frame input buffer (game-time based, survives hit-stop)
- Keyboard + Gamepad bindings with deadzones and response curves
- Device detection for glyph display (Xbox, PlayStation, Switch, Keyboard)
- Rebinding support with conflict detection

### Character System
- **CharacterBase**: Abstract CharacterBody2D with:
  - State machine (idle, walk, run, jump, attack, hitstun, blockstun, knockdown, stunned, dead)
  - Hurtbox/Hitbox system with collision layers
  - Frame data driven moves (MoveData resource)
  - Physics interpolation
  - Coyote time, jump buffering, air dashes, wall jumps
- **MoveData Resource**: Complete frame data (startup, active, recovery, damage, knockback, hitstop, hitstun, blockstun, guard type, cancel windows, meter gain, hitbox properties)
- **FrameDataLoader**: CSV-based frame data loading for designer iteration
- **CharacterData Resource**: Base stats, movement params, archetype, move lists

### Combat System Foundation
- Hitbox/Hurtbox collision detection
- Hit stop (time_scale based)
- Knockback physics
- Block system (directional + node guard)
- Node meter (4 nodes, spend on enhanced moves)
- Stun meter (fills on damage, max = stunned)
- Danger state (≤33% HP = wall KO)
- Throw system with tech window

### TSC (The Second Coming) - Playable Character
- All-rounder archetype
- Pencil tool mechanic (draw platforms, erase projectiles)
- Complete move set loaded from CSV (normals, specials, throws, node moves)
- State machine integration with animations

### Data-Driven Design
- `data/frame_data/tsc.csv` - All frame data in editable CSV
- `data/characters/tsc.tres` - Character configuration
- Template CSV generator for new characters

### Menus
- Main Menu (VS, Training, Roguelite*, Story*, Online*, Options, Quit)
- Character Select (6 characters, 2-player selection)
- Options (Video, Audio, Gameplay, Accessibility, Controls)
- Settings persistence (JSON-based save system)

*Disabled in prototype

### Test Scene
- `scenes/test_fight.tscn` - 2-player local fight with debug drawing
- Hitbox/hurtbox visualization (F1)
- Round reset (F2)
- Test projectile spawn (F3)

## Project Structure

```
animation_versus/
├── project.godot              # Project settings, input map, autoloads
├── README.md                  # This file
├── autoloads/
│   ├── signal_bus.gd          # Global signals
│   ├── game_manager.gd        # Match state, health, meters, rounds
│   ├── input_manager.gd       # Input buffering, device detection, rebinding
│   ├── save_manager.gd        # Settings, profile, save slots
│   └── audio_manager.gd       # Audio pools, music, SFX
├── resources/
│   ├── move_data.gd           # MoveData Resource class
│   ├── frame_data_loader.gd   # CSV loader for frame data
│   └── character_data.gd      # CharacterData Resource class
├── data/
│   ├── frame_data/
│   │   └── tsc.csv            # TSC frame data (editable)
│   └── characters/
│       └── tsc.tres           # TSC character config
├── scenes/
│   ├── main_menu.tscn/.gd     # Main menu
│   ├── character_select.tscn/.gd  # Character select
│   ├── options_menu.tscn/.gd  # Options menu
│   ├── test_fight.tscn/.gd    # Test fight scene
│   └── characters/
│       ├── character_base.gd       # Base character class
│       ├── character_base.tscn     # Base character scene
│       ├── state_machine.gd        # State machine
│       ├── input_buffer.gd         # Input buffer class
│       └── tsc.tscn/.gd            # TSC implementation
└── assets/
    └── ui/
        └── icon.svg             # App icon
```

## Controls (Default)

| Action | Keyboard | Gamepad (Xbox) |
|--------|----------|----------------|
| Move | Arrow Keys | Left Stick / D-Pad |
| Light Attack | Z | A |
| Medium Attack | X | B |
| Heavy Attack | C | X |
| Special | V | Y |
| Block | A | LB |
| Grab | S | RB |
| Dash | Shift | LT |
| Jump | Space | RT |
| Node Guard | Q | L3 (LSB) |
| Node Throw | W | R3 (RSB) |
| Node Crush | E | - |
| Node Jump | R | - |
| Node Special | T | - |
| Pause | Escape | Start |
| Taunt | 1 | - |

## Running the Prototype

1. Open Godot 4.3+
2. Import `animation_versus/project.godot`
3. Run `scenes/main_menu.tscn` as main scene
4. Select VS Mode → Character Select → Fight!

## Debug Keys (In Test Fight)
- **F1**: Toggle hitbox/hurtbox drawing
- **F2**: Reset round
- **F3**: Spawn test projectile

## Next Phases (Planned)

### Phase 2: Movement Physics
- Per-character movement tuning with jump_tuner.py
- Character-specific air movement (teleport, flight, zip-line, portals)

### Phase 3: Combat System
- Combo system with cancel windows
- Juggle limits, counter hits, ground/wall bounce
- Complete node meter moves

### Phase 4: 6 Characters
- Red (Rushdown - Animal spirits)
- Yellow (Zoner - Laptop code)
- Green (Hybrid - Fishing rod)
- Blue (Zoner/Combo - Potions)
- Purple (Aerial - Wings)

### Phase 5: Stages & VS Mode
- Stage transitions (4 areas per stage)
- Fight camera with zoom/shake
- Training mode with frame data display

### Phase 6: Roguelite Mode
- Procedural encounters
- Meta-progression
- Co-op support

### Phase 7: Story Mode
- Platforming + scripted fights
- Animated cutscenes

### Phase 8: Online (Rollback Netcode)
- Deterministic simulation
- GGPO-style rollback
- Lobbies, spectator, replays

## Development Notes

### Adding a New Character
1. Create `data/characters/<id>.tres` with CharacterData
2. Create `data/frame_data/<id>.csv` using template (run `FrameDataLoader.create_template_csv()`)
3. Create character scene extending `character_base.tscn`
4. Create character script extending `CharacterBase`
5. Add sprites/animations to `assets/characters/<id>/`

### Frame Data CSV Format
See `data/frame_data/tsc.csv` for complete example. Required columns:
- move_name, startup_frames, active_frames, recovery_frames, damage
- knockback_x, knockback_y, hitstop_frames, hitstun_frames, blockstun_frames
- guard_type (0=mid, 1=high, 2=low, 3=overhead, 4=unblockable)
- cancel_window_start, cancel_window_end, special_cancelable, super_cancelable, jump_cancelable, dash_cancelable
- node_meter_gain_on_hit, node_meter_gain_on_block, stun_meter_damage
- hitbox_offset_x, hitbox_offset_y, hitbox_size_x, hitbox_size_y, hitbox_shape, hitbox_angle
- hit_spark_type, hit_sound, hit_effect, screen_shake_trauma
- is_projectile, projectile_speed, projectile_lifetime
- is_throw, throw_tech_window, is_command_grab
- armor_frames, invincible_frames, airborne_frames
- ground_bounce, wall_bounce, wall_splat, hard_knockdown
- launch_angle, hit_count, multi_hit_gap
- requires_ground, requires_air, requires_node_meter, consumes_node_meter
- animation_name, animation_speed

### Input Buffer Details
- Uses physics frames for consistent timing
- Survives hit-stop (game-time based)
- 8-frame default window (~133ms)
- Consumable per-action
- Integrates with SignalBus for UI feedback

## Credits

Based on *Animator vs. Animation* by Alan Becker
Game: Animation VERSUS by AvG Studios (Alan Becker, DJ Welch, Muno)

## License

Prototype for educational purposes. Animation VERSUS IP belongs to AvG Studios.
