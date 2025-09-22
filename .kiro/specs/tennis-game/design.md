# Tennis Game Design Document

## Overview

This design document outlines a streamlined tennis game built on your existing Godot foundation. The approach is to enhance your current components minimally while adding essential tennis gameplay mechanics.

**Core Philosophy**: Keep it simple and build on what works
- Your existing 3-shot system (NORMAL, LOB, POWER) IS the tennis shot system
- Service = ball toss + player chooses one of the 3 shots
- No complex spin mechanics - your existing ball physics are perfect
- Use your existing Court.tscn with simple boundary detection
- Enhance your existing player movement with basic tennis rules

The game will feature matches against a simple AI opponent, basic tennis scoring, and your existing smooth camera and ball physics systems.

## Architecture

### Core Game Architecture

The tennis game builds upon your existing main.tscn structure with enhanced components:

```
Node3D (Main Scene - main.tscn)
├── GameManager (New - Singleton for game logic)
├── WorldEnvironment (Existing)
├── DirectionalLight3D (Existing)
├── Stadium (Existing - tennis court environment)
├── ball (CharacterBody3D - Enhanced from ballc.gd)
├── target (Node3D - Enhanced TargetController.gd)
├── Camera3D (Enhanced CameraController.gd)
├── CharacterBody3D (Enhanced player - character_body_3d.gd)
├── AIPlayer (New - AI opponent)
├── UI Layer (New)
│   ├── ScoreDisplay
│   ├── GameHUD
│   └── MenuOverlay
├── AudioManager (New)
└── EffectsManager (New)
```

**Current Foundation Analysis**:
- **Ball System**: You have ballc.gd with CharacterBody3D implementing projectile motion, bounce physics, and different launch types (normal, lob, power)
- **Target System**: TargetController.gd handles right analog stick input for target positioning
- **Camera System**: CameraController.gd provides smooth following with player tracking
- **Player Movement**: Basic CharacterBody3D with WASD movement and jump
- **Environment**: Stadium scene provides the tennis court visual

### State Management

The game uses a state machine pattern for managing different game phases:

- **MenuState**: Main menu, settings, match setup
- **ServingState**: Player preparing to serve
- **PlayingState**: Active ball rally
- **PointEndState**: Point completed, showing result
- **GameEndState**: Game/set/match completed
- **PausedState**: Game paused by player

## Components and Interfaces

### 1. GameManager (Singleton)

**Purpose**: Central game state management and coordination

**Key Responsibilities**:
- Match configuration and setup
- Score tracking and tennis rules enforcement
- Game state transitions
- Player and AI coordination
- Point/game/set/match progression

**Interface**:
```gdscript
class_name GameManager
extends Node

# Match configuration
var match_format: MatchFormat  # Sets to win (1, 3, 5)
var ai_difficulty: AIDifficulty  # Easy, Medium, Hard
var current_server: Player
var current_receiver: Player

# Score tracking
var player_score: TennisScore
var ai_score: TennisScore
var current_game_state: GameState

# Core methods
func start_match(config: MatchConfig)
func serve_ball()
func score_point(scoring_player: Player)
func end_point(winner: Player, reason: PointEndReason)
func switch_sides()
func pause_game()
func resume_game()
```

### 2. Enhanced Player System

**Purpose**: Unified player interface for human and AI players

**Enhanced Human Player (building on character_body_3d.gd)**:
Your existing player has perfect basic movement. Simple tennis additions:

```gdscript
# Enhance existing character_body_3d.gd minimally
extends CharacterBody3D

# Add minimal tennis properties
var is_serving: bool = false
var can_hit_ball: bool = true
var player_side: String = "player"  # "player" or "opponent"

# Simple tennis methods
func hit_ball(ball: CharacterBody3D, shot_type: int)  # Use existing LaunchType enum
func serve_ball(ball: CharacterBody3D)  # Position ball for serve
func is_near_ball(ball: CharacterBody3D) -> bool  # Check if close enough to hit
```

**Simple AI Player**:
```gdscript
class_name AIPlayer
extends CharacterBody3D

# Simple AI properties
var difficulty: String = "medium"  # "easy", "medium", "hard"
var reaction_delay: float = 0.5  # Varies by difficulty
var movement_speed: float = 4.0  # Slightly slower than human player

# Simple AI behavior
func move_toward_ball(ball: CharacterBody3D)
func choose_shot_type() -> int  # Returns 0, 1, or 2 for NORMAL, LOB, POWER
func hit_ball_toward_player(ball: CharacterBody3D, player: CharacterBody3D)
```

### 3. Enhanced Ball System

**Purpose**: Tennis ball physics using your existing 3-shot system

**Building on existing ballc.gd (CharacterBody3D)**:
Your current ball system is perfect for tennis:
- Projectile motion calculations with target-based launching
- **Three shot types: NORMAL, LOB, POWER** - these ARE the tennis shots!
- Bounce physics with configurable bounce_factor and friction
- Collision handling with velocity reflection

**Simple tennis enhancements**:
```gdscript
# Extend existing ballc.gd minimally
extends CharacterBody3D

# Add only essential tennis tracking
var last_hit_player: Player  # Who hit the ball last
var bounce_count_this_side: int = 0  # Track bounces per side
var is_in_play: bool = false  # Is ball currently in a rally
var serving_player: Player  # Who is serving

# Keep existing launch types as tennis shots:
# NORMAL = Regular groundstroke
# LOB = High defensive shot  
# POWER = Aggressive power shot

# Simple tennis methods
func hit_by_player(player: Player, launch_type: LaunchType, target: Vector3)
func check_if_out_of_bounds() -> bool
func reset_for_serve(server: Player)
func count_bounce()  # Track bounces for double-bounce rule
```

**Service System**: 
- Service is simply the ball being tossed/positioned for the serving player
- Player can then use any of the 3 existing shots (NORMAL, LOB, POWER) to serve
- No complex spin system - keep it simple with your existing physics

### 4. Court System

**Purpose**: Tennis court boundaries using your existing Court.tscn

**Using existing Court.tscn**:
Your Court.tscn is perfectly set up with:
- Regulation tennis court dimensions (22x24m court surface)
- Proper baselines, sidelines, service lines, and center line
- Net with collision detection
- All court markings and boundaries

**Simple boundary detection**:
```gdscript
# Simple court manager script for Court.tscn
extends StaticBody3D

# Use the existing court dimensions from your scene
const COURT_HALF_WIDTH = 11.0   # From your court mesh
const COURT_HALF_LENGTH = 12.0  # From your court mesh
const NET_Z_POSITION = 0.0      # Net is at center

# Simple boundary checks using existing court geometry
func is_ball_in_bounds(ball_position: Vector3) -> bool
func get_court_side(ball_position: Vector3) -> String  # "player" or "opponent"
func is_ball_in_service_area(ball_position: Vector3, serving_side: String) -> bool
```

**Integration with existing TargetController**:
Your TargetController.gd already handles court bounds perfectly - we'll use its court boundary logic for the full tennis system.

### 5. Scoring System

**Purpose**: Complete tennis scoring implementation

**TennisScore Class**:
```gdscript
class_name TennisScore
extends RefCounted

# Score components
var points: int  # 0, 1, 2, 3 (displayed as 0, 15, 30, 40)
var games: int
var sets: Array[int]
var is_deuce: bool
var advantage_player: Player

# Methods
func add_point()
func get_display_score() -> String  # "30", "40", "Ad", etc.
func is_game_won() -> bool
func is_set_won() -> bool
func is_match_won() -> bool
```

### 6. Enhanced Camera System

**Purpose**: Dynamic camera that follows tennis action

**Building on existing CameraController.gd**:
Your CameraController.gd already has excellent foundation:
- Smooth player following with configurable speed and distance
- Camera bounds to keep view within court limits
- Look-ahead based on player velocity
- Multiple camera modes (close, medium, far)
- Smooth rotation with quaternion slerp

**Tennis-specific enhancements**:
```gdscript
# Extend existing CameraController.gd
extends Camera3D

# Add tennis-specific camera modes
enum TennisCameraMode { FOLLOW_PLAYER, FOLLOW_BALL, SERVE_VIEW, RALLY_VIEW, OVERVIEW }
var current_tennis_mode: TennisCameraMode
var ball_reference: CharacterBody3D  # Reference to your ball node
var serving_player: CharacterBody3D

# Enhanced methods building on existing system
func set_tennis_camera_mode(mode: TennisCameraMode)
func follow_ball_during_rally()  # Switch focus to ball during active play
func focus_on_serve_preparation()  # Position for serve view
func track_rally_action()  # Dynamic switching between ball and players
func transition_to_point_end_view()  # Show result of point
```

### 7. UI System

**Purpose**: Complete user interface for tennis game

**Building on existing UI**:
Your main.tscn already has a "lunch_button" (launch button) for ball launching. We'll expand this:

**Enhanced Game UI**:
```gdscript
# New UI nodes to add to main.tscn
├── GameUI (CanvasLayer)
│   ├── ScoreDisplay (Label) - "Player: 30 | AI: 15"
│   ├── GameStateLabel (Label) - "Serving", "Deuce", etc.
│   ├── ShotPowerMeter (ProgressBar) - Shows charging shot power
│   ├── ServeIndicator (Label) - Shows who's serving
│   └── ControlHints (VBoxContainer) - Show current controls
├── MenuOverlay (CanvasLayer)
│   ├── PauseMenu (Panel)
│   ├── MatchSetup (Panel)
│   └── GameOverScreen (Panel)
```

**Integration with existing button**:
- Keep your existing launch button for testing/debugging
- Add new tennis-specific controls (shot button, serve button)
- Enhance UI to show game state and score

### 8. Audio System

**Purpose**: Immersive audio feedback

**AudioManager**:
```gdscript
class_name AudioManager
extends Node

# Audio categories
var ball_sounds: Dictionary  # Hit, bounce, net
var ambient_sounds: AudioStreamPlayer
var ui_sounds: Dictionary
var crowd_reactions: Array[AudioStream]

# Methods
func play_ball_hit_sound(shot_type: ShotType, power: float)
func play_bounce_sound(surface_type: SurfaceType)
func play_crowd_reaction(point_quality: PointQuality)
```

## Data Models

### Match Configuration
```gdscript
class_name MatchConfig
extends Resource

@export var sets_to_win: int = 2  # Best of 3 or 5
@export var ai_difficulty: AIDifficulty = AIDifficulty.MEDIUM
@export var player_name: String = "Player"
@export var serve_first: bool = true  # Player serves first
```

### Game State
```gdscript
class_name GameState
extends Resource

var current_state: State
var current_server: Player
var points_played: int
var rally_length: int
var last_point_winner: Player
var match_start_time: float
```

### Shot Data
```gdscript
class_name ShotData
extends Resource

var shot_type: ShotType
var power: float  # 0.0 to 1.0
var direction: Vector3
var spin: Vector3
var contact_point: Vector3
var timing_quality: float  # Perfect timing = 1.0
```

## Error Handling

### Ball Out of Bounds
- Detect when ball crosses court boundaries
- Determine which player hit the ball last
- Award point to appropriate player
- Reset ball for next serve

### Net Violations
- Detect ball hitting net during play
- Handle net cord shots (ball hits net but goes over)
- Award points for net violations

### Double Bounce Detection
- Track ball bounces per court side
- End point when ball bounces twice on same side
- Handle edge cases near court boundaries

### Fault Detection
- Service faults (ball lands outside service box)
- Double faults (two consecutive service faults)
- Foot faults during serving

## Testing Strategy

### Unit Testing
- **Ball Physics**: Test trajectory calculations, bounce behavior, spin effects
- **Scoring System**: Test all scoring scenarios including deuce, advantage, tiebreaks
- **Court Boundaries**: Test ball in/out detection accuracy
- **AI Decision Making**: Test AI shot selection and movement logic

### Integration Testing
- **Player-Ball Interaction**: Test shot execution and ball response
- **Game State Transitions**: Test state changes during match progression
- **Camera Behavior**: Test camera following during different game situations
- **Audio Synchronization**: Test audio cues matching visual events

### Gameplay Testing
- **Match Flow**: Complete matches from start to finish
- **AI Difficulty Scaling**: Test different AI difficulty levels
- **Edge Cases**: Test unusual game situations (long rallies, net shots, etc.)
- **Performance**: Test frame rate during intense rally sequences

### User Experience Testing
- **Controls Responsiveness**: Test input lag and control precision
- **Visual Clarity**: Test score display and game state communication
- **Audio Balance**: Test audio levels and clarity
- **Menu Navigation**: Test all menu flows and options

## Performance Considerations

### Ball Physics Optimization
- Use simplified physics calculations for distant balls
- Implement ball pooling for multiple ball scenarios
- Optimize collision detection for court boundaries

### AI Performance
- Limit AI calculation frequency based on ball distance
- Use prediction caching to avoid redundant calculations
- Implement difficulty-based processing limits

### Rendering Optimization
- Use LOD (Level of Detail) for distant court elements
- Optimize particle effects for ball trails and court dust
- Implement frustum culling for off-screen elements

### Memory Management
- Pool audio sources for frequent sound effects
- Manage texture memory for court surfaces
- Implement garbage collection strategies for temporary objects

## Platform Considerations

### Input Handling
- Support keyboard and mouse controls
- Gamepad support for enhanced player movement
- Touch controls consideration for mobile deployment

### Display Scaling
- Support different screen resolutions
- Scalable UI elements for various display sizes
- Maintain aspect ratio for court proportions

### Performance Scaling
- Graphics quality options for different hardware
- Frame rate targeting (30/60 FPS options)
- Reduced particle effects for lower-end devices