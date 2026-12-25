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

    local plain = library:CreateWindow({Title = 'Plain'})
    library:Start()
    local frame = current()
    assert(frame.Visible and frame.TitleBar.TextLabel.Text == 'Plain', 'Expected a Modern window')
    assert(not plain.Settings and not frame.Sidebar:FindFirstChild('Footer'), 'Unexpected Settings')
    plain:Close()

    local off = library:CreateWindow({Settings = false})
    assert(not off.Settings and not current().Sidebar:FindFirstChild('Settings', true))
    off:Close()
    assert(not pcall(function() library:CreateWindow({Settings = 'false'}) end), 'Invalid boolean accepted')
    assert(not current(), 'Invalid options left a partial window')

    local window = library:CreateWindow({Title = 'Example', Icon = 'prism', Settings = true})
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
    local second = library:CreateWindow({Title = 'Second', Settings = true})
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

    for _, style in {'Modern', 'Minimize'} do
        local old = library:CreateWindow('Legacy', style, 'orbit')
        assert((current():FindFirstChild('Sidebar') ~= nil) == (style == 'Modern') and not old.Settings)
        old:Close()
    end
    assert(not current() and not gui:FindFirstChild('KeyPrompt'))
    return true
end
