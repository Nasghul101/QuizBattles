# uid://dhq6572fcck36
extends Node
## EffectsSettings
##
## Owns the device-local visual effects level (Full / Reduced / Off) and tells every
## effect component when it changes. Components should read the predicates below
## instead of the raw level so the semantics stay in one place.
##
## Full:    glows, looping pulses, animated backgrounds, particles, decorative transitions.
## Reduced: static glows only; no looping motion and no particles; short fades.
## Off:     flat rendering; no glow, decorative motion or particles.
##
## Functional feedback (answer colors, timer progress) must stay visible at every level.
## Must be registered after LocalCache in project.godot.

## Emitted whenever the effects level changes.
signal level_changed(level: Level)

enum Level { FULL, REDUCED, OFF }

## LocalCache settings key that stores the level.
const SETTING_KEY: String = "effects_level"

## Current effects level.
var level: Level = Level.FULL


func _ready() -> void:
    level = _read_stored_level()


## True when glow shaders and static glow decoration should render (Full, Reduced).
func glow_enabled() -> bool:
    return level != Level.OFF


## True when looping or decorative motion should play (Full only).
func motion_enabled() -> bool:
    return level == Level.FULL


## True when particle bursts should play (Full only).
func particles_enabled() -> bool:
    return level == Level.FULL


## Set and persist the effects level, notifying listeners when it changed.
func set_level(new_level: Level) -> void:
    LocalCache.set_setting(SETTING_KEY, int(new_level))
    if new_level == level:
        return
    level = new_level
    level_changed.emit(level)


## Reset the level to the default (Full) and persist it.
func reset_to_default() -> void:
    set_level(Level.FULL)


## Localization key for a level's display name.
func level_label_key(for_level: Level) -> String:
    match for_level:
        Level.REDUCED:
            return "OPTIONS_EFFECTS_REDUCED"
        Level.OFF:
            return "OPTIONS_EFFECTS_OFF"
        _:
            return "OPTIONS_EFFECTS_FULL"


func _read_stored_level() -> Level:
    var stored: int = int(LocalCache.get_setting(SETTING_KEY, int(Level.FULL)))
    if stored < 0 or stored > int(Level.OFF):
        return Level.FULL
    return stored as Level
