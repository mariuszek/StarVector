# Implementation Plan - Top-Down Neon Spaceship Simulator

Create a 2D top-down spaceship simulator in the Godot engine. The project features a point-and-click movement mechanic, a beautiful vector/neon aesthetic using Godot's built-in 2D glow system, and a modular architecture.

## User Review Required

> [!IMPORTANT]
> - **Godot Version**: We will use the installed Godot **4.7.stable** engine to run and test the project.
> - **Visual Approach**: The neon aesthetic will be achieved dynamically using `Line2D` and custom drawing (`_draw()`), combined with `WorldEnvironment` 2D HDR Glow. This yields sharp, vector-like graphics that scale perfectly without requiring high-resolution raster images.
> - **Movement Mechanic**: We will implement an "Arrive" steering behavior. When you click, a target indicator is placed. The ship rotates towards the target and accelerates. As it approaches the target, it smoothly decelerates to a stop, preventing infinite oscillation while still feeling like it has space inertia.

## Proposed Changes

We will create a modular, component-based directory structure to make it easy to extend the game later (e.g., adding enemies, weapons, asteroids, or gravity wells).

```
res://
 ├── project.godot                     # Godot project configuration
 ├── icon.svg                          # Vector neon game icon
 └── src/
      ├── autoload/                    # Global singletons
      │    └── game_signals.gd         # Global signal manager for decoupled events
      ├── components/                  # Reusable component nodes
      │    ├── velocity_component.gd   # Handles movement, acceleration, and deceleration
      │    ├── steering_component.gd   # Computes steering behaviors (seek, arrive)
      │    └── screen_wrap_component.gd# Optional wrapping or boundary logic (disabled for infinite space)
      ├── entities/                    # Main game entities
      │    ├── player/
      │    │    ├── player.tscn        # Player character scene
      │    │    └── player.gd          # Player controller script
      │    └── target_indicator/
      │         ├── target_indicator.tscn  # Spawns at click position
      │         └── target_indicator.gd    # Handles pulse and fade logic
      ├── background/                  # Infinite grid background
      │    ├── starfield.tscn          # Parallax background with neon stars
      │    ├── starfield.gd
      │    ├── infinite_grid.tscn      # Scrolling neon coordinate grid
      │    └── infinite_grid.gd
      ├── levels/                      # Game worlds / levels
      │    ├── level_base.tscn         # Base level container with WorldEnvironment
      │    ├── level_base.gd
      │    ├── space_level.tscn        # Concrete level with player and gameplay
      │    └── space_level.gd
      └── assets/                      # Shared assets, environments, and themes
           └── neon_environment.tres   # WorldEnvironment config with glow enabled
```

---

### Project Settings

#### [NEW] project.godot
Initialize the project settings, window resolution (1280x720, resizable), canvas_items stretch mode, and gl_compatibility/mobile/forward_plus renderer.

---

### Autoload / Global Systems

#### [NEW] src/autoload/game_signals.gd
A global signal bus to facilitate decoupling. For example:
- `target_selected(position: Vector2)`: Emitted when the user clicks the screen.
- `ship_arrived`: Emitted when the player reaches the target.

---

### Components (Modular Architecture)

#### [NEW] src/components/velocity_component.gd
A script extending `Node` that handles basic movement math (velocity, acceleration, friction, max speed) for its parent `CharacterBody2D` or `Node2D`.

#### [NEW] src/components/steering_component.gd
Calculates steering forces (specifically "Arrive" behavior with a slowing radius) to feed into the `VelocityComponent`.

---

### Entities

#### [NEW] src/entities/player/player.tscn & player.gd
The player controller.
- Visuals: A stylized `Line2D` triangle representing the ship, plus smaller glowing lines for wings/details.
- Particles: `CPUParticles2D` emitting a fading blue/cyan neon exhaust trail when accelerating.
- Logic: Integrates `SteeringComponent` and `VelocityComponent`. Listens to screen click signals to update target.

#### [NEW] src/entities/target_indicator/target_indicator.tscn & target_indicator.gd
Spawns at the clicked location.
- Visuals: A neon green crosshair and rotating/pulsing ring.
- Logic: Fades out and destroys itself when the player reaches it or clicks elsewhere.

---

### Environment & Background

#### [NEW] src/assets/neon_environment.tres
Configure `WorldEnvironment` properties:
- Background Mode: `Canvas`
- Glow: Enabled
- Blend Mode: Additive
- Bloom: `0.3`
- HDR Threshold: `1.0` (makes colors with modulation > 1.0 glow intensely).

#### [NEW] src/background/infinite_grid.tscn & infinite_grid.gd
A Node2D that draws a grid in screen coordinates based on camera displacement, providing a grid that scrolls infinitely.
- Visuals: Thin, dark purple neon lines.

#### [NEW] src/background/starfield.tscn & starfield.gd
A lightweight scrolling particle starfield (neon blue/white dots) to add depth.

---

### Levels

#### [NEW] src/levels/level_base.tscn & level_base.gd
A base class containing:
- `WorldEnvironment`
- Camera setup (follows player smoothly)
- Target indicator container

#### [NEW] src/levels/space_level.tscn & space_level.gd
Inherits from `level_base`. Integrates the Player, Infinite Grid, and UI/HUD elements.

---

### Visual Icons

#### [NEW] icon.svg
A simple neon spaceship icon in SVG format.

---

## Verification Plan

### Automated Tests / Compilation Checks
1. Run Godot in headless/check-only mode to verify all scripts compile without errors.
   - Command: `/Applications/Godot.app/Contents/MacOS/Godot --headless --check-only`
2. Launch the game in the Godot engine to confirm it runs.
   - Command: `/Applications/Godot.app/Contents/MacOS/Godot --path .`

### Manual Verification
1. Click around the screen to verify:
   - Target indicator spawns at click location.
   - Ship rotates smoothly toward the target.
   - Ship accelerates and decelerates using steering physics.
   - Ship leaves a glowing exhaust trail.
   - Camera follows the ship smoothly.
   - The background grid scrolls infinitely.
2. Confirm the neon glow looks beautiful and vibrant (colors glowing against a dark space background).
