# Arod · Modern and Minimize

One client-side Luau library with two window layouts. **Modern** uses a resizable window with sidebar navigation. **Minimize** uses a compact window that sizes itself to the controls.

- [Raw library](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/Arod.luau)
- [One-URL example with optional Settings](examples/Library.luau)
- [Modern example](examples/Modern.client.luau) · [Minimize example](examples/Minimize.client.luau)
- [Download Arod for Real](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/ArodReal.luau)
- [Download the full Arod editor for Roblox Studio](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/ArodEditor.rbxlx)
- [Image and icon manifest](https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/assets/manifest.json)

## Start a window from one URL

In Real, paste this example to build your own window. The URL pins the library to a specific commit. Only run remote code you trust. In Roblox Studio, use [the ModuleScript setup](#use-the-standalone-library-in-studio) and keep the same window code.

```luau
local Library = assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/7331e957813aa2bb48f1f481c32f648fc0de21cc/Arod.luau')))()
local Window = Library:CreateWindow({Title = 'Arod', Icon = 'orbit', Settings = true})
local Main = Window:CreateFolder('Main', 'house')

Main:Button('Show notification', function()
    Library:Notify({Title = 'Arod', Content = 'Your button works.', Icon = 'check'})
end)

Library:Start()
```

`Library:CreateWindow({Title = 'My window'})` starts with an empty Modern window. Set `Settings = true` to add a gear at the bottom of the sidebar. It opens the theme picker, animation switch, speed slider and navigation position. Theme and animation controls affect all windows in the same library instance. Navigation position applies to the current window. Set `Settings = false` or omit it to hide the gear.

The library loads without a key prompt or sample tabs. Add your own controls, then call `Library:Start()`. The positional forms `Library:CreateWindow('My window', 'Modern', 'orbit')` and `Library:CreateWindow('My window', 'Minimize', 'orbit')` still work.

## Open the full editor in Real

Open `ArodReal.luau` in Real and run it. Select **Get Key** to copy `AROD-DEMO`, then enter the key. The single file contains all client code. It downloads artwork as needed, verifies the SHA-256 checksums, and caches the files in `Arod/media` in the Real workspace.

**User Info → Profile** changes the mountain scene and greeting using your device’s local time. The banner tint and avatar ring follow your theme accent. Your window wallpaper stays the same.

| Local time | Profile banner | Greeting |
| --- | --- | --- |
| 05:00–11:59 | Sunrise | Good morning |
| 12:00–16:59 | Afternoon sky | Good afternoon |
| 17:00–20:59 | Sunset | Good evening |
| 21:00–04:59 | Midnight Peaks | Good night |

The profile refreshes when you open it and at the start of each minute while it’s visible. Below your name, you can copy your username or ID and check your account age, subscription and verified badge. Real also shows an estimated join date in UTC and the executor name and version.

Scroll down to **HWID**. **Show** reveals the hardware ID until you hide it, leave the profile, close the window or switch apps. **Copy** writes it to the system clipboard without revealing it. Arod keeps it out of saved settings and network requests. Clipboard history may retain a copy.

**Copy username**, **Copy ID** and **Copy JSON** use `setclipboard`. Saved and exported files can contain media links, including query strings. Remove private links before sharing a file.

Use the arrow next to **×** to shrink the Modern window to a draggable bar. Use the arrow to restore your previous window size, or press **×** to close from either size. Tap the floating orbit logo to reopen Arod.

Open **Settings** to switch between **Config**, **Appearance**, **JSON Editor** and **User Info**. Icons sit above the labels. Below 352 pixels, the last three labels shorten to **Style**, **JSON** and **User**. **Appearance → Navigation** also offers an icon-only bar and a page switcher.

Click **General** on Main or a section heading in **Appearance** to fold its controls. Search opens the section containing the result. Hover over **Notifications** to try the tooltip.

### Controls and themes

Real saves two independent sets of JSON files in its workspace. You can give a control profile and a theme the same name.

| Where to save | Folder | Contents |
| --- | --- | --- |
| **Config** or **JSON Editor** | `Arod UI/Configs` | Notifications, volume, quality, alerts, display name, shortcut, music preferences and account visibility |
| **Appearance → Saved themes** | `Arod UI/Themes` | Palette, wallpaper, icons, fonts, layout, motion and cursor appearance |

**Auto load config** restores controls only. Under **Appearance**, click **Theme** to fold the gallery, color picker and custom accent together. Reopening it keeps your selected category and colors. Each section has a full-width header with a chevron and divider.

Open **Appearance → Saved Themes → Open folder** to load a theme. Use **Save** for a new theme and **Update** to replace an existing one. In **Custom Icon**, enter an image link or asset ID, select **Add icon**, then **Save icon** to update the named theme.

For an older combined export, paste the original JSON into **JSON Editor → Import as new** for the controls. Paste it into **Saved themes → Import → Apply theme** for the appearance, then give the theme a name and select **Save**. Either import leaves the other settings unchanged. To move to another PC, copy `Arod UI` into the new Real workspace. See below for converted video loops.

### Animated backgrounds

Arod starts with a solid black background. In **Appearance → Background**, select **+**, paste a direct link to your GIF or image, and choose **Use URL**. For a Roblox ID or Roblox asset link, pick **Image** or **Video** first. Select **None** to remove the wallpaper.

Animated previews play in the list, including when another wallpaper is selected. Offscreen previews pause. The selected GIF or converted video stays synchronized with the wallpaper. Enable **Animations** and turn off reduced motion to see movement.

Use direct HTTPS links on raw GitHub, Discord attachments, Imgur, GIPHY or Tenor. The file extension must match the content. Images support PNG, JPEG and WebP (8 MiB). GIFs up to 5 MiB work directly in Real. Audio links use MP3, OGG or WAV (24 MiB). Use media you have permission to use.

### Optional local converter for MP4 and WebM

On Windows, install Python 3 and a current FFmpeg on PATH, then run `python arod_video.py` from the repository. You can also set `AROD_FFMPEG` to the full path of your FFmpeg executable. Leave that window open while adding video links. Close it or press Ctrl+C to stop. No server, uploads or startup registration are required.

The helper converts the first **8 seconds** of an MP4 or WebM (up to 24 MiB) into a silent, looping GIF at 12 fps, up to 320×200 pixels and 5 MiB. It processes queued files in the local Real workspace. Original downloads remain in `Arod/media`. If Real uses another workspace, run `python arod_video.py --root "path/to/workspace/Arod"`.

**Another PC:** GIFs and permitted Roblox video IDs work without the helper. For a converted link, copy the `.gif` files from `Arod/loops` into the same folder on the other PC and use the identical URL or exported profile. The link, including query parameters, identifies the cached loop. New video links need a running converter. If a conversion timed out, start the helper and select **Video** again.

## Open in Studio

Open `ArodEditor.rbxlx` in Roblox Studio, press **Play**, and enter `AROD-DEMO`. This key demonstrates the prompt. Keep real access checks on the server.

The full demo includes the theme gallery, animated wallpaper, JSON editor, Music panel and settings. Use the **gear → Appearance** or search for **Music**. The standalone module below contains the reusable controls for both layouts.

### Music

The now-playing card shows playback status and elapsed and total time. Drag the progress bar to seek. Track names in `Artist - Title.mp3` format display the artist and title separately. Other names show the audio source below the title.

Use **Previous** and **Next** to move through the library. **Shuffle** picks another track once. The selected track repeats. Minimize the window to keep Previous, Play/Pause and Next in the title bar.

In **File → Choose track**, search by name or tap a star to mark a favorite. **Favorites** filters the list. Export your control profile to save your stars.

Select **URL**, paste a Roblox audio asset ID or a Creator Store audio link that your experience has permission to play, and choose **Add**. Switch to **File → Choose track** to select from up to eight tracks in the current profile. Play, pause and remove act on the selected entry. Export the profile to keep the library between sessions. The demo contains no songs.

Music starts at 50% volume. **Only When Focused** pauses playback when Roblox loses focus. **Titlebar Visualizer** shows four bars based on the current track. Disabling animations or enabling reduced motion turns off the moving bars.

## Use the standalone library in Studio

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

The editor download already includes `ReplicatedStorage.Arod`. Create your windows before `Start()`. The module uses its containing ScreenGui or creates `ArodUI` in the local player's PlayerGui. `Library.Gui` gives you that ScreenGui. In Studio, profile storage lasts for the current session; export controls and themes separately to keep a copy. The raw source link is a download for a client ModuleScript. To freeze a version, replace `main` in raw links with a commit SHA.

### Collapsible sections and toggle help

Create a section on a window or folder. Call `AddToggle` to create a switch inside it, or pass a control reference to `AddControl` to move its row into the section. Dropdown lists move with their control.

```luau
local section = window:Section('General')
local toggle = section:AddToggle('Toggle', 'On or off', false, function(state)
    print(state)
end)
local volume = section:AddControl(window:Slider('Volume', 0, 100, 50, function(value)
    print(value)
end))
```

`toggle:Get()` returns the current boolean. `toggle:Set(true)` updates the switch silently. `section:SetCollapsed(true)` folds the rows and `section:SetCollapsed(false)` opens them. Control values survive folding. Controls added directly to the window stay outside the section.

## Images and settings

The editor reads its artwork from [assets/images](assets/images/) and bundles its appearance and launcher modules from [assets/settings](assets/settings/). Files at the original `assets/<filename>` URLs remain available for saved themes. Personal configs and themes stay in your local workspace.

| File | Used for |
| --- | --- |
| [Ember.png](assets/images/Ember.png) | 384×264 key prompt and still background |
| [ProfilePeaks.png](assets/images/ProfilePeaks.png) | Four 816×166 profile scenes, from sunrise to night |
| [MidnightPeaks.png](assets/images/MidnightPeaks.png) | Original night artwork for older builds |
| [ThemeBanners.png](assets/images/ThemeBanners.png) | 19 theme banners, each 180×60 |

The manifest includes direct download URLs, file sizes and SHA-256 checksums. Platform icons and cursors keep their Roblox asset IDs. Other icons are drawn in Luau. Theme names and logos belong to their respective owners.

The Studio demo embeds all three PNGs and starts with HTTP disabled. Supported custom GIF links for **Reopen image** require HTTP requests enabled in a local Studio session.

## Build and verify

The prebuilt `.rbxlx` works without Python. To rebuild from the [editor](editor/) and [settings](assets/settings/) sources, use Python 3.14+ and Pillow:

```sh
python build_editor.py MyArod.rbxlx
python build_editor.py --from-github MyArodOnline.rbxlx
python build_real.py MyArodReal.luau
python -m unittest discover -s tests -v
lune run tests/ProfileTimeTests.luau
```

The first command uses the checked-in images. The second downloads the three PNGs and verifies their sizes and hashes. The third bundles the client modules for Real. Use a new output filename for each build. The tests compare the distributed scripts and embedded artwork to the source. Run `lune run tests/MusicTests.luau` to check playlist navigation and filtering.

Pass a fresh copy of the library to [LibraryTests.luau](tests/LibraryTests.luau) to test startup, both Settings modes, theme changes and the positional API.
