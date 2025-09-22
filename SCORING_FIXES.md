# Tennis Game Scoring Fixes

## Issues Identified

Based on the game log analysis, two critical scoring bugs were found:

### Bug 1: Incorrect Double Bounce Point Attribution
**Problem**: When a double bounce occurred, the point was awarded to the wrong player.
**Root Cause**: In `ballc.gd`, the `_end_point_double_bounce()` function awarded the point to the opponent of the last player who hit the ball.
**Correct Logic**: The player who hit the ball last should WIN the point because their opponent failed to return it before it bounced twice.

### Bug 2: Broken Deuce & Advantage Logic
**Problem**: The deuce/advantage system was not working correctly, causing scores to get stuck.
**Root Cause**: Multiple issues in `GameManager.gd`:
- Complex advantage tracking with `is_advantage` flags
- Incorrect deuce handling logic
- Display logic not properly showing advantage states

## Fixes Applied

### Fix 1: Double Bounce Logic (ballc.gd)
```gdscript
# BEFORE (incorrect):
var point_winner: GameManager.Player
if last_hit_player == GameManager.Player.HUMAN:
    point_winner = GameManager.Player.AI  # Wrong!
else:
    point_winner = GameManager.Player.HUMAN  # Wrong!

# AFTER (correct):
var point_winner: GameManager.Player = last_hit_player  # Correct!
```

### Fix 2: Deuce Logic Simplification (GameManager.gd)
1. **Removed complex advantage tracking**: Eliminated `is_advantage` boolean flags
2. **Simplified deuce detection**: Use direct point comparison instead of separate deuce state
3. **Fixed display logic**: Proper advantage display based on point difference
4. **Streamlined scoring flow**: Removed unnecessary `_handle_deuce_scoring()` function

#### Key Changes:
- Removed `is_advantage` field from `TennisScore` class
- Simplified `get_display_score()` to handle deuce/advantage directly
- Fixed game win detection to work with point differences

### New Deuce Logic:
```gdscript
if player_points >= 3 and ai_points >= 3:
    if player_points == ai_points:
        return "Deuce"
    elif player_points > ai_points:
        return "Ad" (for the leading player)
    else:
        return "40" (for the trailing player)
```

## Expected Behavior After Fixes

### Double Bounce Scenarios:
- Player serves → AI fails to return → Double bounce on AI side → **Player wins point** ✅
- AI hits ball → Player fails to return → Double bounce on Player side → **AI wins point** ✅

### Deuce Scenarios:
- 40-40 (Deuce) → Player wins → "Ad-40" → Player wins again → **Player wins game** ✅
- 40-40 (Deuce) → Player wins → "Ad-40" → AI wins → "Deuce" → Continue play ✅
- Proper advantage tracking without getting stuck ✅

## Testing

Run the game and verify:
1. Double bounces award points to the correct player
2. Deuce situations display correctly ("Deuce", "Ad", "40")
3. Games end properly when a player wins from advantage
4. No more stuck deuce states

The fixes maintain the existing game flow while correcting the core scoring logic issues.