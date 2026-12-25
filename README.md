# Arod · Modern and Minimize

One client-side Luau library with two window layouts. **Modern** uses a resizable window with sidebar navigation. **Minimize** uses a compact window that sizes itself to the controls.

- [Raw library](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/Arod.luau)
- [Modern example](examples/Modern.client.luau) · [Minimize example](examples/Minimize.client.luau)
- [Download the full Arod editor for Roblox Studio](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/ArodEditor.rbxlx)
- [Image and icon manifest](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/assets/manifest.json)

## Open the full editor

Open `ArodEditor.rbxlx` in Roblox Studio, press **Play**, and enter `AROD-DEMO`. This key demonstrates the prompt. Keep real access checks on the server.

The full demo includes the theme gallery, animated wallpaper, JSON editor, Music panel and settings. Use the **gear → Appearance** or search for **Music**. The standalone module below contains the reusable controls for both layouts.

### Music

Select **URL**, paste a Roblox audio asset ID or a Creator Store audio link that your experience has permission to play, and choose **Add**. Switch to **File → Choose file** to select from up to eight tracks in the current profile. Play, pause and remove act on the selected entry. Export the profile to keep the library between sessions. The demo contains no songs.

Music starts at 50% volume. **Only When Focused** pauses playback when Roblox loses focus. **Titlebar Visualizer** shows four bars based on the current track. Disabling animations or enabling reduced motion turns off the moving bars.

## Use in Studio

1. Add a ModuleScript named `Arod` to `ReplicatedStorage`. Paste in [Arod.luau](Arod.luau).
2. Copy either example into a LocalScript in `StarterPlayerScripts` and press Play.

```luau
local Library = require(game:GetService('ReplicatedStorage'):WaitForChild('Arod') :: ModuleScript)
local window = Library:CreateWindow('Arod', 'Modern', 'orbit') -- or 'Minimize'
window:Label('Hello from Arod')
window:Button('Notify', function()
    Library:Notify({Title='Arod', Content='Ready', Icon='check'})
end)
Library:Start()
```

The editor download already includes `ReplicatedStorage.Arod`. Create your windows before `Start()`. The module uses its containing ScreenGui or creates `ArodUI` in the local player's PlayerGui. `Library.Gui` gives you that ScreenGui. Profile storage lasts for the current session; export JSON to keep a copy. The raw source link is a download for a client ModuleScript. To freeze a version, replace `main` in raw links with a commit SHA.

## Artwork

| File | Used for |
| --- | --- |
| [Ember.png](assets/Ember.png) | 384×264 key prompt and still background |
| [Lanterns-Wallpaper.gif](assets/Lanterns-Wallpaper.gif) | 400×248 wallpaper, 50 frames |
| [Lanterns.gif](assets/Lanterns.gif) | 96×60 launcher, 50 frames |
| [ThemeBanners.png](assets/ThemeBanners.png) | 19 theme banners, each 180×60 |

The manifest includes direct download URLs, file sizes and SHA-256 checksums. Platform icons and cursors keep their Roblox asset IDs. Other icons are drawn in Luau. Theme names and logos belong to their respective owners.

The demo embeds both GIFs and the PNGs, so it can start with HTTP disabled. Pasting either lantern URL from the manifest into **Reopen image** selects the bundled launcher. Other supported direct GIF links require HTTP requests enabled in a local Studio session.

## Build and verify

The prebuilt `.rbxlx` works without Python. To rebuild it from the [editor sources](editor/) use Python 3.14+ and Pillow:

```sh
python build_editor.py MyArod.rbxlx
python build_editor.py --from-github MyArodOnline.rbxlx
python -m unittest discover -s tests -v
```

The first command uses the checked-in images. The second downloads the four assets, checks their sizes and hashes, and uses the same local Luau source. Both commands require a new output filename. The test compares the distributed `ArodEditor.rbxlx` with the source scripts, every wallpaper frame and its timing.
