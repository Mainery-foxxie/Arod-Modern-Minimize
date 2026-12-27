-- Pass a freshly loaded Arod module; this test owns its windows.
return function(library)
    local gui = library.Gui
    local function current(): any
        for _, child in gui:GetChildren() do
            if child:FindFirstChild('TitleBar') then return child end
        end
        return nil
    end
    assert(not current() and not gui:FindFirstChild('KeyPrompt'), 'Import opened the demo')
    assert(library.Icons and library.Icons.GetIcon('house') == 'rbxassetid://98755624629571', 'Missing Arod icons')

    local plain = library:CreateWindow({})
    library:Start()
    local frame = current()
    assert(frame.Visible and frame.TitleBar.TextLabel.Text == 'Arod', 'Expected the default Modern window')
    assert(plain.Settings and frame.Sidebar.Footer.Settings.Visible, 'Missing default Settings gear')
    assert(frame.Sidebar.Footer.Settings.Symbol:GetAttribute('Icon') == 'gear')
    plain:Close()

    assert(not pcall(function() library:CreateWindow({Title = false}) end), 'Invalid title accepted')
    assert(not pcall(function() library:CreateWindow({Icon = 1}) end), 'Invalid icon accepted')
    assert(not current(), 'Invalid options left a partial window')

    local window = library:CreateWindow({Title = 'Example', Icon = 'prism'})
    local main = window:CreateFolder('Main', 'house')
    main:Button('Test', function() end)
    local title = current().TitleBar
    assert(title.TextLabel.Text == 'Example' and title.Symbol:GetAttribute('Icon') == 'prism')
    assert(main.Page.isOpen() and main.Page.body.Visible, 'Settings replaced the first tab')
    local settings = window.Settings
    assert(settings.Footer.Settings.Visible and not settings.Page.body.Visible)
    settings.Page.open()
    assert(settings.Page.body.Visible and not main.Page.body.Visible, 'Settings did not open')
    local previous = library:GetTheme()
    settings.Theme:Set('Ocean')
    assert(library:GetTheme() == 'Ocean', 'Theme picker did not apply the theme')
    settings.Theme:Set(previous)
    local folder = window:CreateFolder('Activity', 'geist:accessibility-unread')
    local icon = assert(folder.Page.symbol:FindFirstChildOfClass('ImageLabel'), 'Missing folder image')
    assert(icon.ImageRectOffset.X == 128 and icon:FindFirstChildOfClass('ImageLabel').ImageRectOffset.X == 256)
    local second = library:CreateWindow({Title = 'Second'})
    library:SetMotion(false, 1.5)
    for _, panel in {settings, second.Settings} do
        local field = panel.Page.body:FindFirstChildWhichIsA('TextBox', true)
        assert(field.Text == '150', 'Animation speed is stale in Settings')
        local track = panel.Page.body:FindFirstChild('SwitchTrack', true)
        assert(track.Thumb.Position.X.Scale == 0, 'Animation switch is stale in Settings')
    end
    second:Close()
    library:SetMotion(true, 1)
    assert(settings.Page.body:FindFirstChildWhichIsA('TextBox', true).Text == '100')
    main.Page.open()
    assert(main.Page.body.Visible and not settings.Page.body.Visible)
    window:Close()

    local named = library:CreateWindow({Icon = 'solar:star-bold'})
    assert(current().TitleBar.Symbol:FindFirstChildOfClass('ImageLabel').Image == 'rbxassetid://98157183283283')
    local tools = named:CreateFolder('Tools', 'lucide:house')
    assert(tools.Page.symbol:FindFirstChildOfClass('ImageLabel').Image == 'rbxassetid://98755624629571')
    tools:Button('Axis', function() end, 'craft:3d-axis-stroke')
    local axis = tools.Page.body:FindFirstChildWhichIsA('ImageLabel', true)
    assert(axis.ImageRectSize.X == 96 and axis.ImageRectOffset.X == 96, 'Button lost sprite crop')
    named:Close()

    for _, style in {'Modern', 'Minimize'} do
        local old = library:CreateWindow('Legacy', style, 'orbit')
        assert((current():FindFirstChild('Sidebar') ~= nil) == (style == 'Modern') and not old.Settings)
        old:Close()
    end
    assert(not current() and not gui:FindFirstChild('KeyPrompt'))
    return true
end
