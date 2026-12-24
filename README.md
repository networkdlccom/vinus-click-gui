# NetworkDLC

Standalone Roblox client interface inspired by the provided reference: dark panels, pink accent, sidebar categories, and an empty content area. No modules are included.

## Launch

In a client environment that provides `game:HttpGet` and `loadstring`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/networkdlccom/vinus-click-gui/main/NetworkDLC.lua"))()
```

In Roblox Studio, use the contents of `NetworkDLC.lua` as a LocalScript in `StarterPlayerScripts`. The loader above depends on APIs that are not available in a standard client LocalScript. The legacy `VinusClickGui.lua` URL remains available with the same interface.

## Controls

- The menu opens on startup.
- **RightShift** opens or hides the menu.
- The close button, clicking outside, or Escape hides it.
- Drag the header to move the window.
- Categories switch the empty page. No gameplay features are implemented.
- Rerunning the script removes its previous interface and event handlers.

## Validation

Lua syntax parsed successfully. Mock API checks passed for startup, RightShift, category selection, closing/reopening, rerun cleanup, and handler disconnection. Visual appearance and behavior in a real Roblox client have not been verified. No external UI libraries, assets, or packages are required by the script.
