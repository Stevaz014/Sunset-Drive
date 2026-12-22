# Sunset Drive (Godot 4.8)

A modern 3D coastal arcade racer inspired by *Out Run*, built in **Godot 4.8** (`GL Compatibility` renderer) for seamless **Web / GitHub Pages** export.

## Controls
- **Accelerate:** `W` or `↑`
- **Brake / Reverse:** `S` or `↓`
- **Steer:** `A` / `D` or `←` / `→`
- **Turbo Boost:** `Space` or `Shift`

## Run Locally
Open the project in **Godot 4.8** and press **F5** (Play), or run from terminal:
```bash
godot --path .
```

## Export for Web (GitHub Pages)
1. Install export templates in Godot (*Editor → Manage Export Templates*).
2. Run:
   ```bash
   mkdir -p build/web
   godot --headless --export-release "Web" build/web/index.html
   ```
