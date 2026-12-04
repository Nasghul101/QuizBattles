## ADDED Requirements

### Requirement: Transition manager MUST provide a level-aware neon transition
The transition manager SHALL provide a neon-styled transition (outgoing cover and incoming reveal) during scene changes, colored from color tokens. The transition SHALL always fully cover the outgoing scene before it is freed and fully reveal the incoming scene afterwards. Its decoration SHALL depend on the effects level: Full uses the neon cover/reveal with glow, Reduced uses a short token-colored fade, and Off performs the scene change with no visible animation.

#### Scenario: Full level transition
**Given** the transition manager is initialized and the effects level is Full  
**When** a scene transition is requested  
**Then** a neon-styled cover must hide the current scene  
**And** the new scene must be revealed afterwards  
**And** the total transition duration must not exceed 1.0 seconds

#### Scenario: Reduced level transition
**Given** the effects level is Reduced  
**When** a scene transition is requested  
**Then** the scene change uses a short fade of at most 0.4 seconds in total  
**And** no glow or particle decoration is shown

#### Scenario: Off level transition
**Given** the effects level is Off  
**When** a scene transition is requested  
**Then** the scene change completes without a visible animation

## REMOVED Requirements

### Requirement: Transition manager MUST provide fade-out and fade-in effects
**Reason**: The plain black 0.5 s fade-out/fade-in is replaced by the level-aware neon transition so scene changes match the neon visual style and respect the effects level.
**Migration**: Use the "Transition manager MUST provide a level-aware neon transition" requirement; the `change_scene` API, parameter passing, autoload availability, Tween use and CanvasLayer overlay requirements are unchanged.
