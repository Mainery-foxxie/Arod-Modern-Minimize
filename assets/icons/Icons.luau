-- Arod Icons. Use build_icons.py to bundle the catalog for distribution.
local packs = require(script.Parent.Catalog)
local Icons = {IconsType = 'lucide', Icons = packs}
local white = Color3.new(1, 1, 1)

-- Expand the compact sheet data once. Only sprites need rectangle metadata.
for pack, entries in pairs(packs) do
    if pack == 'craft' or pack == 'geist' then
        local sheets = {}
        for name, entry in pairs(entries) do
            local uri = 'rbxassetid://' .. entry[1]
            sheets[entry[1]] = uri
            entries[name] = {
                Image = entry[1], Pack = pack,
                ImageRectPosition = Vector2.new(entry[2], entry[3]),
                ImageRectSize = Vector2.new(entry[4], entry[4]),
                Parts = if entry[5] then {entry[5]} else nil,
            }
        end
        packs[pack] = {Icons = entries, Spritesheets = sheets}
    else
        for name, id in pairs(entries) do entries[name] = 'rbxassetid://' .. id end
    end
end

local function asset(value)
    if type(value) == 'number' and value > 0 and value % 1 == 0 and value < 2^53 then
        return 'rbxassetid://' .. string.format('%.0f', value)
    end
    if type(value) == 'string' then return value:match('^rbxassetid://[1-9]%d*$') end
    return nil
end

function Icons.AddIcons(pack, data)
    assert(type(pack) == 'string' and pack ~= '' and not pack:find(':') and type(data) == 'table', 'Expected a pack name and icon table')
    local pending = {}
    for name, value in pairs(data) do
        assert(type(name) == 'string' and name ~= '' and not name:find(':'), 'Invalid icon name')
        local sprite = type(value) == 'table'
        local uri = assert(asset(if sprite then value.Image else value), 'Invalid Roblox asset ID for ' .. name)
        local size = if sprite then value.ImageRectSize else Vector2.zero
        local offset = if sprite then value.ImageRectPosition else Vector2.zero
        for _, point in {size, offset} do
            assert(typeof(point) == 'Vector2' and point.X >= 0 and point.Y >= 0 and point.X < math.huge and point.Y < math.huge, 'Invalid sprite rectangle')
        end
        assert(size and offset, 'Missing sprite rectangle')
        local parts = if sprite then value.Parts else nil
        if parts then
            assert(type(parts) == 'table', 'Expected a list of layer names')
            for _, part in ipairs(parts) do assert(type(part) == 'string', 'Invalid layer name') end
        end
        pending[name] = {Image = uri, Pack = pack, ImageRectSize = size, ImageRectPosition = offset, Parts = parts}
    end
    local catalog = packs[pack] or {}
    catalog.Icons = catalog.Icons or {}
    catalog.Spritesheets = catalog.Spritesheets or {}
    for name, entry in pairs(pending) do
        catalog.Icons[name] = entry
        catalog.Spritesheets[entry.Image] = entry.Image
    end
    packs[pack] = catalog
end

function Icons.SetIconsType(pack)
    if not packs[pack] then return false end
    Icons.IconsType = pack
    return true
end

function Icons.Init(new, themeTag)
    assert(new == nil or type(new) == 'function', 'Expected an image constructor')
    Icons.New, Icons.IconThemeTag = new, themeTag
    return Icons
end

function Icons.Icon(name, pack, defaultFormat)
    if type(name) ~= 'string' or name == '' then return nil end
    local uri = asset(name)
    if not uri then
        local prefix, key = name:match('^([^:]+):(.+)$')
        pack = prefix or pack or Icons.IconsType
        local catalog = packs[pack]
        if not catalog then return nil end
        key = key or name
        local sprite = catalog.Icons and catalog.Icons[key]
        if sprite then return {catalog.Spritesheets[sprite.Image], sprite} end
        uri = catalog[key]
        if not uri and pack == 'sfsymbols' then
            uri = catalog[key:sub(1, 1):lower() .. key:sub(2)]
        end
        if type(uri) ~= 'string' then return nil end
    end
    if defaultFormat == false then return uri end
    return {uri, {ImageRectSize = Vector2.zero, ImageRectPosition = Vector2.zero}}
end

function Icons.GetIcon(name, pack)
    return Icons.Icon(name, pack, false)
end

function Icons.Icon2(name, pack)
    return Icons.Icon(name, pack, true)
end

local function imageLabel(icon, size, color, parent)
    local props = {
        Size = size, BackgroundTransparency = 1, Parent = parent,
        Image = icon[1], ImageRectOffset = icon[2].ImageRectPosition, ImageRectSize = icon[2].ImageRectSize,
    }
    if Icons.New and type(color) == 'string' then
        props.ThemeTag = {ImageColor3 = color}
    else
        props.ImageColor3 = if typeof(color) == 'Color3' then color else white
    end
    if Icons.New then return Icons.New('ImageLabel', props) end
    local label = Instance.new('ImageLabel')
    for key, value in pairs(props) do label[key] = value end
    return label
end

function Icons.Image(config)
    local icon = config.Icon
    if type(icon) ~= 'table' then icon = Icons.Icon2(icon, config.Type) end
    if not icon then return nil end
    local colors = config.Colors or {Icons.IconThemeTag or white, white}
    local size = config.Size or UDim2.fromOffset(24, 24)
    local root = imageLabel(icon, size, colors[1])
    if icon[2].Parts then
        for index, name in ipairs(icon[2].Parts) do
            local part = Icons.Icon(name, icon[2].Pack)
            if part then imageLabel(part, UDim2.fromScale(1, 1), colors[index + 1] or colors[1], root) end
        end
    end
    return {Icon = config.Icon, Type = config.Type, Colors = colors, Size = size, IconFrame = root}
end

return Icons
