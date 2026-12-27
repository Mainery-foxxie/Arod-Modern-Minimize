-- Run with Lune from the project root. Use real Roblox instances and value types.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local roblox = require('@lune/roblox')
local function loadIcons()
    assert(fs.isFile('Icons.luau'), 'Missing standalone Icons.luau')
    return luau.load(fs.readFile('Icons.luau'), {environment = roblox, debugName = 'Icons.luau'})()
end

local icons = loadIcons()
assert(icons.GetIcon('house') == 'rbxassetid://98755624629571')
assert(icons.GetIcon('solar:star-bold') == 'rbxassetid://98157183283283')
assert(icons.GetIcon('sfsymbols:HouseFill') == 'rbxassetid://138034159942121')
assert(icons.SetIconsType('gravity'))
assert(icons.GetIcon('house') == 'rbxassetid://84017953453024')
assert(icons.GetIcon('lucide:house') == 'rbxassetid://98755624629571')
assert(not icons.SetIconsType('missing') and icons.GetIcon('house') == 'rbxassetid://84017953453024')
assert(not icons.GetIcon('missing:house') and not icons.Image({Icon = 'lucide:missing-icon'}))
assert(loadIcons().GetIcon('house') == 'rbxassetid://98755624629571', 'Pack selection leaked between modules')

local size = roblox.UDim2.fromOffset(32, 32)
local white = roblox.Color3.new(1, 1, 1)
local blue = roblox.Color3.fromHex('#315dff')
local image = icons.Image({Icon = 'house', Size = size, Colors = {blue}}).IconFrame
assert(image:IsA('ImageLabel') and image.Image == 'rbxassetid://84017953453024')
assert(image.Size == size and image.ImageColor3 == blue and image.BackgroundTransparency == 1)
local craft = icons.Image({Icon = 'craft:3d-axis-stroke'}).IconFrame
assert(craft.Image == 'rbxassetid://70631241282259')
assert(craft.ImageRectSize == roblox.Vector2.new(96, 96) and craft.ImageRectOffset == roblox.Vector2.new(96, 0))
local layered = icons.Image({Icon = 'geist:accessibility-unread', Colors = {white, blue}}).IconFrame
local dot = assert(layered:FindFirstChildOfClass('ImageLabel'), 'Missing unread dot')
assert(layered.Image == 'rbxassetid://133454478968909' and dot.Image == layered.Image)
assert(layered.ImageRectOffset == roblox.Vector2.new(128, 0) and layered.ImageColor3 == white)
assert(dot.ImageRectSize == roblox.Vector2.new(128, 128) and dot.ImageRectOffset == roblox.Vector2.new(256, 0))
assert(dot.Size == roblox.UDim2.fromScale(1, 1) and dot.ImageColor3 == blue)

assert(icons.Icon and icons.Icon2 and icons.Init and icons.AddIcons, 'Missing V2 icon functions')
local zero = roblox.Vector2.zero
assert(icons.Icon('house', 'lucide', false) == 'rbxassetid://98755624629571')
assert(icons.Icon2('house')[2].ImageRectSize == zero and icons.Icon('house')[2].ImageRectPosition == zero)
assert(icons.Icons.lucide.house == 'rbxassetid://98755624629571')
assert(icons.Icons.geist.Icons['accessibility-unread'].Parts[1] == 'accessibility-unread2')
icons.AddIcons('localPack', {
    mark = 98755624629571,
    accent = 'rbxassetid://84017953453024',
    tile = {Image = 70631241282259, ImageRectSize = roblox.Vector2.new(16, 24),
        ImageRectPosition = roblox.Vector2.new(4, 8), Parts = {'accent'}},
})
assert(icons.GetIcon('localPack:mark')[1] == 'rbxassetid://98755624629571')
assert(icons.GetIcon('localPack:mark')[2].ImageRectSize == zero)
local tile = icons.Image({Icon = 'localPack:tile', Type = 'lucide', Colors = {blue, white}, Size = size})
assert(tile.Icon == 'localPack:tile' and tile.Type == 'lucide' and tile.Size == size and tile.Colors[1] == blue)
assert(tile.IconFrame.ImageRectSize == roblox.Vector2.new(16, 24))
assert(tile.IconFrame.ImageRectOffset == roblox.Vector2.new(4, 8))
assert(tile.IconFrame:FindFirstChildOfClass('ImageLabel').Image == 'rbxassetid://84017953453024')
icons.AddIcons('lucide', {extra = 123})
assert(icons.GetIcon('lucide:extra')[1] == 'rbxassetid://123' and icons.GetIcon('lucide:house') == 'rbxassetid://98755624629571')
assert(not pcall(icons.AddIcons, 'broken', {bad = {Image = 'https://invalid.example/file'}}))
assert(not icons.GetIcon('broken:bad'))

local function create(class, props)
    local instance = roblox.Instance.new(class)
    for key, value in props do
        if key == 'ThemeTag' then instance:SetAttribute('Theme', value.ImageColor3)
        else instance[key] = value end
    end
    return instance
end
assert(icons.Init(create, 'Icon') == icons)
local themed = icons.Image({Icon = 'house'}).IconFrame
assert(themed:GetAttribute('Theme') == 'Icon' and themed.Size == roblox.UDim2.fromOffset(24, 24))
local two = icons.Image({Icon = 'geist:accessibility-unread', Colors = {'Accent', blue}}).IconFrame
assert(two:GetAttribute('Theme') == 'Accent' and two:FindFirstChildOfClass('ImageLabel').ImageColor3 == blue)
icons.Init(nil)
assert(icons.Image({Icon = 'house'}).IconFrame.ImageColor3 == white)
print('PASS: six packs, overrides, sprite layers, custom icons and themed ImageLabels')
