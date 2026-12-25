# Arod as a reusable library

Loading the published `Arod.luau` returns the library. A developer can then create a Modern window with `{Title = 'Arod', Icon = 'orbit', Settings = true}`, add their own content and call `Library:Start()`. Omitting Settings or passing false leaves the window free of demo controls. Keep the existing positional API, including Minimize, and the full editor with its launcher.

## Approaches

The selected approach makes appearance controls optional. An automatic panel would occupy space in every window; a folder-only split would leave developers wiring up settings by hand. Use existing library controls for the small panel. Keep the full appearance editor separate so opening an ordinary window never starts the demo, prompts for a key, reads profiles or requests demo artwork.

## Asset layout

Use `assets/images` for the four published pictures and animations, and `assets/settings` for the editor's appearance and launcher settings modules. Build the demo from these sources. Keep existing image URLs usable for saved links, verify the image bytes, and preserve offline Studio support. The public module remains self-contained. Keep the existing icon fixes, including the badge over animated launchers.
