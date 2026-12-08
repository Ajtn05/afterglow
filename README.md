# Afterglow

A local SwiftUI app that turns your Mac display into a light, with a floating toolbar over an edge-to-edge color window.

- Hold a static color with an attached RGB picker.
- Adjust white light temperature and tint.
- Cycle through Multicolor presets, with speed and playback controls.
- Create, edit, and save custom color cycles.
- Adjust brightness, toggle blackout, and enter full screen when you choose.

## Build and run

Requires macOS 14 or later and a Swift 5.10-compatible toolchain or later. Install Xcode or its command line tools before building.

```sh
make run
```

To build the app bundle without launching it, use `make bundle`. The bundle is created as `Afterglow.app` in the repository directory.

## Controls

Use the bottom toolbar to select a mode and change its settings. In full screen, click the color area to show or hide the toolbar.

| Shortcut | Action |
| --- | --- |
| Space | Play or pause a color cycle |
| B | Toggle blackout |
| Control–Command–F | Toggle full screen |
| Escape | Exit full screen |

Lighting settings and custom cycles are saved locally between launches.
