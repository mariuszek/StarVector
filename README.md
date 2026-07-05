# Neon Reach // Tactical 2D Space Flight Simulator

A retro-modern vector graphic 2D spaceship shooter and navigation flight simulator written natively in the **Godot 4 Engine**.

It mimics a retro space console screen, complete with glowing neon vector graphics, simulated multiplayer network telemetry (with artificial ping nodes: Europe, North America, Asia-Pacific), and an active comms link chat system.

## Features

- **Vector Aesthetics**: Custom drawn entities (`_draw()` function) recreating retro vector line graphics.
- **Autoritative Server Simulation**: An autoloaded `MockServer` that processes entity positions, collision detection (ship-obstacle, laser-ship, loot shard collection), and runs active Bot AI pilots.
- **Client Networking Simulation**: An autoloaded `Global` script acting as the client network proxy, adding packet latency based on chosen server nodes.
- **Console HUD**: Interactive vessel telemetry showing real-time speed, sector coordinates, reactor energy, and deflector shield bars, with visual critical low shield alerts.
- **CRT Phosphor Screen Overlay**: Custom CanvasItem shader rendering horizontal scanlines, screen curvature, phosphor refresh line sweep, and vignette shadows.
- **Comms Link Chat**: Integrated textual messaging supporting pilot messaging and automated server notifications.

## Project Structure

- `project.godot`: Godot 4 configuration bootloader.
- `global.gd`: Autoloaded client state manager and packet emulator.
- `mock_server.gd`: Autoloaded simulation engine running physics, bots, and collisions.
- `main_menu.tscn` / `main_menu.gd`: Registration ID calling inputs, core transponder frequency picker, and region select buttons.
- `game.tscn` / `game.gd`: Play scene hosting the SubViewport, camera lerping, telemetry displays, warning alerts, and chat box panels.
- `starfield.gd`: Three-tier parallax background star generator.
- `grid.gd`: Coordinate reference grid and boundary lines drawer.
- `click_marker.gd`: Steering pointer overlay.
- `crt_overlay.tscn` / `crt_overlay.gdshader`: Fullscreen CRT aesthetic filter.
- **Entity draw scripts**: `player_ship.gd`, `bot_ship.gd`, `obstacle.gd`, `projectile.gd`, `loot.gd`, `particle.gd`.

## Getting Started

### Prerequisites

- [Godot Engine 4.x](https://godotengine.org/) (Compatible with 4.0, 4.1, 4.2, 4.3+)

### Running the Game

1. Launch the **Godot Project Manager**.
2. Click **Import** and select this directory (`/Users/Mariusz_Rog/Development/TheGame`).
3. Open the project and click the **Run Project** button (F5) in the top-right corner.

Alternatively, from the command line:

```bash
godot --path .
```

### Controls

- **Left Mouse Click**: Set navigation destination (the ship rotates and accelerates automatically, showing a tactical path line).
- **Spacebar**: Fire transponder laser beams.
- **Enter**: Focus Comms Link input to type / press Enter again to broadcast message.
- **Escape**: Return to Main Menu or exit.
