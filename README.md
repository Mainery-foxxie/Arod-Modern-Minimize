# Arod · Modern and Minimize

One client-side Luau library with two window layouts. **Modern** uses a resizable window with sidebar navigation. **Minimize** uses a compact window that sizes itself to the controls.

- [Raw library](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/Arod.luau)
- [Modern example](examples/Modern.client.luau) · [Minimize example](examples/Minimize.client.luau)
- [Image and icon manifest](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/assets/manifest.json)

## Use in Studio

1. Add a ModuleScript named `Arod` to `ReplicatedStorage`. Paste in [Arod.luau](Arod.luau).
2. Copy either example into a LocalScript in `StarterPlayerScripts` and press Play.

```luau
local Arod = require(game:GetService('ReplicatedStorage'):WaitForChild('Arod'))
local window = Arod:CreateWindow('Arod', 'Modern', 'orbit') -- or 'Minimize'
window:Label('Hello from Arod')
window:Button('Notify', function()
    Arod:Notify({Title='Arod', Content='Ready', Icon='check'})
end)
Arod:Start()
```

Create your windows before `Start()`. The module uses its containing ScreenGui or creates `ArodUI` in the local player's PlayerGui. `Arod.Gui` gives you that ScreenGui. Profile storage lasts for the current session; export JSON to keep a copy. The raw source link is a download for a client ModuleScript. To freeze a version, replace `main` in raw links with a commit SHA.

## Artwork

| File | Used for |
| --- | --- |
| [Ember.png](assets/Ember.png) | 384×264 key prompt and still background |
| [Lanterns-Wallpaper.gif](assets/Lanterns-Wallpaper.gif) | 400×248 wallpaper, 50 frames |
| [Lanterns.gif](assets/Lanterns.gif) | 96×60 launcher, 50 frames |
| [ThemeBanners.png](assets/ThemeBanners.png) | 19 theme banners, each 180×60 |

The manifest includes direct download URLs, file sizes and SHA-256 checksums. Platform icons and cursors keep their Roblox asset IDs. Other icons are drawn in Luau. Theme names and logos belong to their respective owners.
