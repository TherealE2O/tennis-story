# Tennis Game - Godot 3D

A 3D tennis game built with Godot Engine featuring AI players, realistic ball physics, and court management.

## Features

- **3D Tennis Court**: Fully modeled tennis court with proper dimensions
- **AI Players**: Intelligent AI opponents with different skill levels
- **Realistic Ball Physics**: Accurate ball bouncing and trajectory simulation
- **Score System**: Complete tennis scoring with game, set, and match tracking
- **Court Debugger**: Development tools for testing and debugging gameplay
- **Position Labels**: Visual aids for court positioning and debugging

## Game Components

### Core Scripts
- `Ball.gd` - Ball physics and collision handling
- `AIPlayer.gd` - AI player behavior and decision making
- `GameManager.gd` - Game state and flow management
- `CourtManager.gd` - Court setup and management
- `ScoreUI.gd` - User interface for scoring display

### Court System
- `CourtDebugger.gd` - Debug tools for court testing
- `CourtPositionLabels.gd` - Visual position markers
- `TargetController.gd` - Target system for AI aiming

### Testing & Development
- `bounce_test.gd` - Ball bounce mechanics testing
- `test_scoring_fixes.gd` - Scoring system validation
- `ScoreTest.gd` - Score calculation testing

## Getting Started

1. Clone this repository
2. Open the project in Godot Engine (4.x recommended)
3. Run the main scene (`main.tscn`) to start playing

## Development

This project includes comprehensive documentation in the `.kiro/specs/` directory covering:
- Tennis game requirements and design
- AI player implementation
- Court editor tools

## Recent Improvements

- Fixed bounce count tracking issues (see `BOUNCE_COUNT_FIX_SUMMARY.md`)
- Enhanced scoring system reliability (see `SCORING_FIXES.md`)
- Improved AI player decision making
- Added comprehensive testing suite

## License

This project is open source. Feel free to use and modify as needed.