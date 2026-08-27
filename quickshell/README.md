# Nothing Shell Premium v5

A modular Quickshell desktop shell focused on a polished Nothing-style interface, Hyprland floating settings, and real customization rather than decorative controls.

## Included

- Separate top-level `FloatingWindow` settings application
- 11 settings categories
- 70+ distinct live settings
- Search across the settings system
- Sliders for continuous values
- Toggles and segmented choices for discrete values
- Live theme/accent/surface changes
- Persistent JSON state
- Laptop-only UPower battery detection
- Battery percentage, charging state, low-battery threshold and optional time remaining
- Standardized 24x24 SVG icon family
- Responsive bar sizing
- Workspace, clock, module, animation and typography controls

## Layout

```text
premium_quickshell_v5/
├── shell.qml
├── SettingsWindow.qml
├── README.md
└── icons/
```

## Battery

The battery module is intentionally hidden on desktop systems. It first checks UPower's `displayDevice`, then falls back to UPower's device list for an internal laptop battery. This uses `isLaptopBattery` and `percentage` rather than guessing from hardware names.

## Settings

Every exposed setting is intended to change a real shell behavior. The settings window is a separate top-level window and is not nested inside the bar's panel window.
