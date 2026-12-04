# scene-transition-manager Specification

## Purpose
Defines scene transition behavior and coordination for navigation between game screens.
## Requirements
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

---

### Requirement: Transition manager MUST support loading scenes with initialization parameters
The transition manager SHALL support loading scenes with initialization parameters passed to the target scene.

#### Scenario: Transition with parameter passing
**Given** the transition manager is ready  
**When** a transition is requested with scene path and parameters  
**Then** the target scene must be instantiated  
**And** the parameters must be passed to the target scene's initialization method  
**And** the scene must be added to the tree after fade-out completes

#### Scenario: Transition without parameters
**Given** the transition manager is ready  
**When** a transition is requested with only a scene path  
**Then** the target scene must be loaded without calling initialization methods  
**And** the scene transition must complete successfully

---

### Requirement: Transition manager MUST be available as autoload singleton
The transition manager SHALL be available globally as an autoload singleton for access from any scene.

#### Scenario: Access from any scene
**Given** the transition manager is registered as autoload  
**When** any scene calls `TransitionManager.change_scene()`  
**Then** the transition manager must be accessible  
**And** the transition must execute successfully

---

### Requirement: Transition manager MUST use Tween for animations
The transition manager SHALL use Godot's Tween system for smooth, performant animations.

#### Scenario: Tween creation for fade effect
**Given** a scene transition is initiated  
**When** the fade animation begins  
**Then** a Tween must be created for the ColorRect overlay  
**And** the tween must animate the modulate alpha property  
**And** the animation must use smooth easing functions

---

### Requirement: Transition manager MUST use CanvasLayer for overlay
The transition manager SHALL use a CanvasLayer to ensure the fade overlay appears above all scene content.

#### Scenario: Overlay renders above game content
**Given** a fade transition is active  
**When** the overlay is displayed  
**Then** the ColorRect must be on a CanvasLayer with high z-index  
**And** the overlay must cover all game UI and content  
**And** no scene elements must be visible during full fade

---

### Requirement: Transition manager MUST clean up old scene before loading new scene
The transition manager SHALL properly clean up the old scene before loading the new scene.

#### Scenario: Old scene removal
**Given** a scene transition fade-out completes  
**When** the new scene is ready to load  
**Then** the current scene root must be freed from memory  
**And** no dangling references to the old scene must remain

---

