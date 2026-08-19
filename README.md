# Nothing Bar

Nothing OS-style desktop theme: a Quickshell bar, Hyprland window borders, wallpaper, and Firefox theming.

## Contents

- `quickshell/shell.qml` — Quickshell top bar with Nothing OS aesthetics:
  - Workspace pills that light up directly on switch (no orb morph animation)
  - Clock (with scrollable month calendar), WiFi, Bluetooth, and power popups
  - JetBrainsMono Nerd Font, dot-grid background, red `#ff3b30` accents

- `hyprland/hyprland.lua` — Hyprland config with the red/white gradient active border, rounded corners, and border pop animation
- `hyprland/overrides.conf` — Hyprland keyword overrides for the Nothing OS border theme

- `dolphin/dolphinrc` — Dolphin file manager with the NothingOS color scheme, split view, and hidden menu bar
- `fish/config.fish` — Terminal custom prompt: time + shortened path + git branch, green/red `●` dot for exit status

- `wallpaper/nothing.jpg` — Nothing OS-style wallpaper (used by nord-theme-sync when the `nothing` theme is active)

- `firefox/userChrome.css` — Firefox UI theming (tabs, toolbar, color accents)
- `firefox/userContent.css` — Firefox new-tab / web content theming

- `rofi/config.rasi` — Rofi launcher styled with the Nothing OS dot-grid background and palette
- `rofi/dots.png` — Dot-grid background image used by the rofi theme

- `kitty/kitty.conf` — Kitty terminal with the Nothing OS palette and red beam cursor

## Install

Symlink or copy the files into place:

```sh
ln -sf $(pwd)/quickshell/shell.qml       ~/.config/quickshell/shell.qml
ln -sf $(pwd)/hyprland/hyprland.lua      ~/.dotfiles/config/hypr/hyprland.lua
ln -sf $(pwd)/hyprland/overrides.conf    ~/.config/hypr/overrides.conf
ln -sf $(pwd)/dolphin/dolphinrc          ~/.config/dolphinrc
ln -sf $(pwd)/fish/config.fish           ~/.config/fish/config.fish
ln -sf $(pwd)/wallpaper/nothing.jpg      ~/Pictures/NordWallpapers/nothing.jpg
ln -sf $(pwd)/firefox/userChrome.css     ~/.config/mozilla/firefox/<profile>/chrome/userChrome.css
ln -sf $(pwd)/firefox/userContent.css    ~/.config/mozilla/firefox/<profile>/chrome/userContent.css
ln -sf $(pwd)/rofi/config.rasi           ~/.config/rofi/config.rasi
ln -sf $(pwd)/rofi/dots.png              ~/.config/rofi/dots.png
ln -sf $(pwd)/kitty/kitty.conf           ~/.config/kitty/kitty.conf
```

## Dependencies

- [quickshell](https://quickshell.outfoxxed.de) (with Hyprland, Networking, Bluetooth modules)
- Hyprland
- Firefox (for the chrome files)

## Colors

| Name | Value |
|------|-------|
| Background | `#000000` |
| Panel | `#050507` |
| Panel 2 | `#0a0a0d` |
| Hover | `#14141a` |
| Line | `#16161a` |
| Line 2 | `#22222a` |
| Text | `#ffffff` |
| Muted | `#7e7e86` |
| Red | `#ff3b30` |
| Green | `#30d158` |