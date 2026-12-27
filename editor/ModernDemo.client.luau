local Library = require(script:WaitForChild("Arod"))
local buildAppearance = require(script:WaitForChild('Appearance'))
-- Local demo only. Get Key reveals this value; keep real permissions on the server.
local KeySystem = {
    Enabled = true,
    Key = 'AROD-DEMO',
    Title = 'Unlock Arod',
    Description = 'Enter your demo key to continue.',
    Icon = 'lock',
}
local reopen = Instance.new('ImageButton')
reopen.Name, reopen.ScaleType = 'Reopen', Enum.ScaleType.Fit
reopen.Size, reopen.Position = UDim2.fromOffset(56,56), UDim2.fromOffset(12,12)
reopen.BackgroundColor3, reopen.AutoButtonColor = Color3.new(), false
reopen:SetAttribute('FixedColor','*')
reopen.Visible, reopen.Parent = false, script.Parent
Instance.new('UICorner',reopen).CornerRadius=UDim.new(0,8)
local rim=Instance.new('UIStroke',reopen)
rim.ApplyStrokeMode,rim.Thickness,rim.Transparency=Enum.ApplyStrokeMode.Border,1.5,.16
local function launcherIcon(value,colors)
    rim.Color=colors.ACCENT
    Library:SetReopenIcon(reopen,value)
    Library.UI.Tint(reopen.ReopenIcon,colors.ACCENT)
end
launcherIcon('',Library:ThemeColors('Violet'))

local serviceRef = cloneref or clonereference or function(service) return service end
local http = serviceRef(game:GetService("HttpService"))
local players = serviceRef(game:GetService("Players"))
local player = players.LocalPlayer
local textService = serviceRef(game:GetService('TextService'))
local contentProvider = serviceRef(game:GetService('ContentProvider'))
local run = serviceRef(game:GetService('RunService'))
local uis = serviceRef(game:GetService('UserInputService'))

local function accountAge(days)
    if days == nil or (days == 0 and run:IsStudio()) then return "Unavailable" end
    return days..(days == 1 and " day" or " days")
end

local function currentGame(userId)
    local ok, online = pcall(function() return player:GetFriendsOnlineAsync() end)
    if ok then
        for _,entry in ipairs(online) do
            if tonumber(entry.VisitorId) ~= userId or not entry.IsOnline then continue end
            -- Location types 1 and 4 are in-game. A last location alone can be stale.
            if (entry.LocationType == 1 or entry.LocationType == 4) and (tonumber(entry.PlaceId) or 0) > 0 then
                if type(entry.LastLocation) == "string" and entry.LastLocation:find("%S") then
                    return entry.LastLocation
                end
            end
        end
    end
    local shared, here = pcall(function() return player:GetFriendsInUniverseAsync() end)
    if shared then
        for _,entry in ipairs(here) do
            if entry.User and entry.User.Id == userId then return "Playing this experience" end
        end
    end
    return ok and "No game shared" or "Unavailable"
end

-- Rows in ProfilePeaks.png, in local clock order starting at sunrise.
local function profileScene(hour)
    if hour >= 5 and hour < 12 then return 'Good morning', 0 end
    if hour >= 12 and hour < 17 then return 'Good afternoon', 1 end
    if hour >= 17 and hour < 21 then return 'Good evening', 2 end
    return 'Good night', 3
end

local function addProfile(configs, page)
    local footer = configs.Footer
    local colors = Library:ThemeColors()
    local name = player.DisplayName ~= "" and player.DisplayName or player.Name
    local function label(parent, key, text, x, y, size, bold)
        local l = Instance.new("TextLabel", parent)
        l.Name, l.Text, l.BackgroundTransparency = key, text, 1
        l.Position, l.Size = UDim2.fromOffset(x,y), UDim2.new(1,-x-2,0,size+5)
        l.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
        l.TextSize, l.TextColor3 = size, colors.TEXT
        l.TextXAlignment, l.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
        return l
    end
    local function avatar(parent, x, size, username)
        local image = Instance.new("ImageLabel", parent)
        image.Name, image.BackgroundColor3 = "Avatar", colors.ACCENT_DIM
        image.Position, image.Size = UDim2.new(0,x,0.5,-size/2), UDim2.fromOffset(size,size)
        Instance.new("UICorner", image).CornerRadius = UDim.new(0.5,0)
        local initial = label(image, "Initial", (username or player.Name):sub(1,1):upper(), 0, 0, math.floor(size*0.45), true)
        initial.Size, initial.TextXAlignment = UDim2.fromScale(1,1), Enum.TextXAlignment.Center
        return image
    end

    local profile = footer.Profile
    local photo = avatar(profile, 10, 32)
    local lock = Library.UI.Icon(photo,'lock',7,colors.TEXT)
    lock.Name = 'PrivateIcon'
    lock:SetAttribute('KeepColor',true)
    local thumb = ''
    local hello = label(profile, "Greeting", "", 50, 25, 12, false)
    hello.TextTransparency = 0.3
    local title = label(profile, "DisplayName", "", 50, 23, 12, true)
    local function paintProfile()
        local hidden = profile:GetAttribute('HideIdentity')~=false
        title.Text,hello.Text = hidden and 'Private' or name,hidden and 'User info' or '@'..player.Name
        photo.Image = hidden and '' or thumb
        photo.Initial.Visible,lock.Visible = not hidden and thumb=='',hidden
    end
    profile:GetAttributeChangedSignal('HideIdentity'):Connect(paintProfile)
    paintProfile()
    local function fit()
        local compact = profile.AbsoluteSize.X < 96
        hello.Visible = not compact
        photo.Position = compact and UDim2.new(0.5,-16,0,0) or UDim2.fromOffset(10,8)
        title.Position = compact and UDim2.fromOffset(4,32) or UDim2.fromOffset(50,7)
        title.Size = UDim2.new(1,compact and -8 or -52,0,17)
        title.TextXAlignment = compact and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left
    end
    profile:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()

    local function shape(parent, key, x, y, w, h, color, radius)
        local part = Instance.new("Frame", parent)
        part.Name, part.Position, part.Size = key, UDim2.fromOffset(x,y), UDim2.fromOffset(w,h)
        part.BackgroundColor3, part.BorderSizePixel = color, 0
        if radius then Instance.new("UICorner", part).CornerRadius = UDim.new(0,radius) end
        return part
    end
    local function outline(object, color, width)
        local stroke = Instance.new("UIStroke", object)
        stroke.Color, stroke.Thickness = color, width
        return stroke
    end
    local function path(parent, key, points, color, width)
        local curve = Instance.new("Path2D", parent)
        curve.Name, curve.Color3, curve.Thickness = key, color, width
        local knots = {}
        for i, p in ipairs(points) do
            knots[i] = Path2DControlPoint.new(UDim2.fromOffset(p[1],p[2]),
                UDim2.fromOffset(p[3] or 0,p[4] or 0), UDim2.fromOffset(p[5] or 0,p[6] or 0))
        end
        curve:SetControlPoints(knots)
        return curve
    end

    local touch = uis.PreferredInput == Enum.PreferredInput.Touch
    local sections = configs:ButtonRow("Profile", nil, "Friends", nil)
    sections:SetIcons({'profile','friends'})
    local profileTab, friendsTab = sections.Left, sections.Right
    sections:Select(profileTab)
    local subnav = profileTab.Parent
    subnav.Name, subnav.Size = "UserInfoTabs", UDim2.new(1,0,0,touch and 48 or 44)
    profileTab.Name, friendsTab.Name = "Profile", "Friends"

    local info = Instance.new("Frame",page)
    info.Name, info.LayoutOrder, info.BackgroundTransparency = "UserInfo", subnav.LayoutOrder+1, 1
    local function bannerTint(accent)
        local m=math.max(accent.R,accent.G,accent.B)
        if m==0 then return Color3.new(1,1,1) end
        return Color3.new(accent.R/m,accent.G/m,accent.B/m):Lerp(Color3.new(1,1,1),.28)
    end
    local banner = Instance.new('ImageLabel',info)
    banner.Name, banner.Size, banner.ScaleType = 'MidnightPeaks', UDim2.new(1,0,0,83), Enum.ScaleType.Crop
    banner.ImageRectSize = Vector2.new(816,166)
    banner.BackgroundColor3, banner.BorderSizePixel, banner.ImageColor3 = colors.ACCENT_DIM, 0, bannerTint(colors.ACCENT)
    Instance.new('UICorner',banner).CornerRadius = UDim.new(0,13)
    if Library.UI.WebMedia then
        Library.UI.IconImage(banner,Library.UI.Artwork..'ProfilePeaks.png')
    else
        -- Leave the theme color behind the avatar if Studio runs out of image memory.
        local canvas
        local ok = pcall(function()
            local enc = serviceRef(game:GetService('EncodingService'))
            local assets = serviceRef(game:GetService('AssetService'))
            local packed = enc:Base64Decode(buffer.fromstring(script.Appearance.ProfilePeaks.Value))
            local pixels = enc:DecompressBuffer(packed,Enum.CompressionAlgorithm.Zstd)
            canvas = assert(assets:CreateEditableImage({Size=Vector2.new(816,664)}))
            canvas:WritePixelsBuffer(Vector2.zero,canvas.Size,pixels)
            banner.ImageContent = Content.fromObject(canvas)
        end)
        if ok then banner.Destroying:Once(function() canvas:Destroy() end)
        elseif canvas then canvas:Destroy() end
    end
    local portrait = avatar(info,0,66)
    portrait.AnchorPoint, portrait.Position, portrait.ZIndex = Vector2.new(.5,.5), UDim2.new(.5,0,0,56), 2
    outline(portrait,colors.ACCENT,2).BorderOffset = UDim.new(0,2)
    local mint = Color3.fromHex('7DE6BB')
    local presence = shape(info,'Status',0,0,72,24,Color3.fromHex('122821'),12)
    presence.Position, presence.ZIndex = UDim2.new(1,-84,0,11), 3
    outline(presence,Color3.fromHex('245040'),1)
    shape(presence,'Dot',10,9,6,6,mint,3)
    label(presence,'Caption','Online',24,3,13,true).TextColor3=mint

    local greeting = label(info,'Greeting','',0,96,13,false)
    greeting.Size, greeting.TextXAlignment = UDim2.new(1,0,0,18), Enum.TextXAlignment.Center
    greeting.TextColor3 = colors.TEXT_DIM
    local display = label(info,'DisplayName',name,4,114,22,true)
    display.Size, display.TextXAlignment = UDim2.new(1,-8,0,26), Enum.TextXAlignment.Center
    display.TextScaled = true
    local limit = Instance.new('UITextSizeConstraint',display)
    limit.MinTextSize, limit.MaxTextSize = 12, 22
    local username = label(info,'Username','@'..player.Name,0,140,14,false)
    local userId = label(info,'UserId','User ID: '..player.UserId,0,140,14,false)
    username.TextColor3, userId.TextColor3 = colors.TEXT, colors.TEXT_DIM
    username.TextXAlignment, userId.TextXAlignment = Enum.TextXAlignment.Center, Enum.TextXAlignment.Center
    local dot = shape(info,'Separator',0,0,3,3,colors.TEXT_DIM,2)

    -- Keep a selectable field for clients without clipboard access.
    local value = Instance.new("TextBox", info)
    value.Name, value.Text, value.Visible = "CopyValue", "", false
    value.ClearTextOnFocus, value.TextEditable = false, false
    value.Position, value.Size = UDim2.fromOffset(8,114), UDim2.new(1,-16,0,28)
    value.BackgroundColor3, value.TextColor3 = colors.BG, colors.TEXT
    value.Font, value.TextSize = Enum.Font.GothamMedium, 14
    Instance.new("UICorner",value).CornerRadius = UDim.new(0,6)
    local hint = label(info, 'CopyHint', '', 1, 144, 12, false)
    hint.Visible, hint.TextXAlignment = false, Enum.TextXAlignment.Center
    local function fitName()
        local width=info.AbsoluteSize.X
        local u,id=math.ceil(username.TextBounds.X),math.ceil(userId.TextBounds.X)
        local inline=u>0 and id>0 and u+id+32<=width
        local x=math.floor((width-u-id-24)/2)
        username.Size=UDim2.new(1,0,0,19)
        userId.Size=username.Size
        username.Position=UDim2.new(0,inline and x or 0,0,140)
        userId.Position=UDim2.new(0,inline and x+u+24 or 0,0,inline and 140 or 160)
        if inline then
            username.Size,userId.Size=UDim2.fromOffset(u,19),UDim2.fromOffset(id,19)
            dot.Position=UDim2.fromOffset(x+u+10,148)
        end
        dot.Visible=inline and not value.Visible
        info.Size=UDim2.new(1,0,0,inline and 164 or 184)
    end
    info:GetPropertyChangedSignal('AbsoluteSize'):Connect(fitName)
    username:GetPropertyChangedSignal('TextBounds'):Connect(fitName)
    userId:GetPropertyChangedSignal('TextBounds'):Connect(fitName)
    fitName()
    local function finishCopy()
        value.Visible, hint.Visible = false, false
        display.Visible, username.Visible, userId.Visible = true, true, true
        fitName()
    end
    value.FocusLost:Connect(finishCopy)
    local function selectValue(text)
        if Library.UI.Copy(text) then
            finishCopy()
            Library:Notify({Title='Copied',Content=text==player.Name and 'Username copied.' or 'User ID copied.',Icon='check',Duration=2})
            return
        end
        display.Visible, username.Visible, userId.Visible, dot.Visible = false, false, false, false
        hint.Text = uis.PreferredInput == Enum.PreferredInput.Touch and "Hold text, then tap Copy." or "Press Ctrl+C or Cmd+C."
        value.Text, value.Visible, hint.Visible = text, true, true
        local top = value.AbsolutePosition.Y - page.AbsolutePosition.Y - 4
        if top < 0 then page.CanvasPosition = Vector2.new(0, math.max(0, page.CanvasPosition.Y + top)) end
        value:CaptureFocus()
        value.CursorPosition, value.SelectionStart = #text+1, 1
    end
    local actions = configs:ButtonRow("Copy username", function() selectValue(player.Name) end,
        "Copy ID", function() selectValue(tostring(player.UserId)) end)
    actions.Left.Name, actions.Right.Name = "CopyUsername", "CopyUserId"
    local row = actions.Left.Parent
    row.LayoutOrder = info.LayoutOrder+1
    row.Name, row.Size = "CopyActions", UDim2.new(1,0,0,touch and 48 or 44)
    for _,button in {actions.Left, actions.Right} do
        button.Size = UDim2.new(0.5,-4,1,0)
        local text = button:FindFirstChildOfClass("TextLabel")
        text.TextScaled, text.TextSize = false, 12
        text.Size, text.Position = UDim2.new(1,-26,1,0), UDim2.fromOffset(23,0)
        local icon = shape(button,"CopyIcon",0,0,16,16,colors.SURFACE)
        icon.BackgroundTransparency = 1
        local width = textService:GetTextSize(text.Text,12,text.Font,Vector2.new(1000,40)).X
        icon.Position = UDim2.new(0.5,-math.round(width/2)-13,0.5,-8)
        path(icon,"Back",{{4,11},{2,11},{2,2},{11,2},{11,4}},colors.ACCENT,1.5)
        local sheet = shape(icon,"Front",6,6,8,9,colors.SURFACE,2)
        sheet.BackgroundTransparency = 1
        outline(sheet,colors.ACCENT,1.5)
    end
    actions.Right.Position = UDim2.new(0.5,4,0,0)

    local details = Instance.new("Frame", page)
    details.Name, details.LayoutOrder, details.BackgroundTransparency = "AccountDetails", row.LayoutOrder+1, 1
    local pills = {}
    local function detail(key, caption)
        local pill = shape(details,key.."Pill",0,0,0,0,colors.SURFACE,9)
        pill.BackgroundTransparency = 1
        local divider = shape(details,key.."Divider",0,0,1,42,colors.BORDER)
        divider.BackgroundTransparency, divider.Visible = .55, false
        local icon = shape(pill,key.."Icon",12,0,16,16,colors.SURFACE)
        icon.Position = UDim2.new(0,12,0.5,-8)
        icon.BackgroundTransparency = 1
        local title = label(pill, key.."Label", caption, 36, 8, 12, false)
        title.TextColor3 = colors.TEXT_DIM
        local result = label(pill, key, "", 36, 27, 13, true)
        table.insert(pills, {pill, title, result, icon, divider})
        return result, icon
    end
    local age, clock = detail("AccountAge", "Account age")
    local subscription, crown = detail("Subscription", "Subscription")
    local badge, shield = detail("VerifiedBadge", "Verified badge")
    local env=getfenv()
    local joined
    if type(env.identifyexecutor)=='function' then
        local ok,executor,version=pcall(env.identifyexecutor)
        local function clientDetail(key,caption,kind,text)
            local result,icon=detail(key,caption)
            Library.UI.Icon(icon,kind,-1,colors.ACCENT)
            result.Text=text or 'Unavailable'
            return result
        end
        joined=clientDetail('Joined','Joined (est.)','user')
        clientDetail('Executor','Executor','monitor',ok and executor)
        clientDetail('Version','Version','layers',ok and version)
    end
    local face = shape(clock,"Face",1,1,14,14,colors.SURFACE,7)
    face.BackgroundTransparency = 1
    outline(face,colors.ACCENT,1.5)
    path(clock,"Hands",{{8,4},{8,8},{11,10}},colors.ACCENT,1.5)
    path(crown,"Crown",{{1,4},{5,7},{8,2},{11,7},{15,4},{13,12},{3,12}},colors.ACCENT,1.5).Closed = true
    shape(crown,"Base",3,14,10,1,colors.ACCENT)
    path(shield,"Shield",{{8,1},{14,3},{14,8},{12,12},{8,15},{4,12},{2,8},{2,3}},colors.ACCENT,1.5).Closed = true
    path(shield,"Check",{{5,7},{7,9},{11,5}},colors.ACCENT,1.5)
    local function fitPills()
        local wide = details.AbsoluteSize.X >= 340
        details.Size = UDim2.new(1,0,0,wide and math.ceil(#pills/3)*66-8 or #pills*48-8)
        for i,parts in ipairs(pills) do
            local pill, title, result, icon, divider = table.unpack(parts)
            local column=(i-1)%3
            local rowY=math.floor((i-1)/3)*66
            pill.Size = wide and UDim2.new(1/3,0,0,58) or UDim2.new(1,0,0,40)
            pill.Position = wide and UDim2.new(column/3,0,0,rowY) or UDim2.fromOffset(0,(i-1)*48)
            icon.Visible = not wide
            divider.Visible = wide and column>0
            if wide then
                divider.Position = UDim2.new(column/3,0,0,rowY+8)
                title.Position = UDim2.new(0,4,0,9)
                title.Size = UDim2.new(1,-8,0,18)
                title.TextXAlignment = Enum.TextXAlignment.Center
                result.Position = UDim2.new(0,4,0,30)
                result.Size = UDim2.new(1,-8,0,18)
                result.TextXAlignment = Enum.TextXAlignment.Center
            else
                title.Position = UDim2.fromOffset(36,11)
                title.Size = UDim2.new(1,-142,0,18)
                title.TextXAlignment = Enum.TextXAlignment.Left
                result.Position = UDim2.new(1,-104,0,11)
                result.Size = UDim2.fromOffset(90,18)
                result.TextXAlignment = Enum.TextXAlignment.Right
            end
        end
    end
    details:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitPills)
    fitPills()
    local hardware
    if type(env.gethwid)=='function' then
        hardware=shape(page,'HardwareID',0,0,0,0,colors.SURFACE,9)
        hardware.LayoutOrder,hardware.Size=details.LayoutOrder+1,UDim2.new(1,0,0,56)
        outline(hardware,colors.BORDER,1).Transparency=.45
        local lockIcon=Library.UI.Icon(hardware,'lock',11,colors.ACCENT)
        lockIcon.Position=UDim2.fromOffset(11,19)
        label(hardware,'Title','HWID',36,18,13,true)
        local field=label(hardware,'Value','',12,52,13,false)
        field.Font=Enum.Font.Code
        field:SetAttribute('PreviewFont',true)
        field.TextTruncate,field.TextWrapped,field.Visible=Enum.TextTruncate.None,true,false
        local function action(key,caption,x)
            local b=Instance.new('TextButton',hardware)
            b.Name,b.Text,b.Font,b.TextSize=key,caption,Enum.Font.GothamMedium,13
            b.TextColor3,b.BackgroundColor3=colors.TEXT,colors.SURFACE2
            b.Position,b.Size=UDim2.new(1,x,0,6),UDim2.fromOffset(64,44)
            Instance.new('UICorner',b).CornerRadius=UDim.new(0,7)
            return b
        end
        local show=action('Show','Show',-142)
        local copy=action('Copy','Copy',-72)
        local function fitHardware()
            -- AutomaticSize can clip a long, unbroken ID to its first line.
            local width=math.max(80,hardware.AbsoluteSize.X-28)
            local height=field.Visible and textService:GetTextSize(field.Text,field.TextSize,field.Font,Vector2.new(width,10000)).Y+4 or 0
            field.Size=UDim2.new(1,-24,0,height)
            hardware.Size=UDim2.new(1,0,0,field.Visible and 64+height or 56)
        end
        local function hide()
            field.Text,field.Visible,show.Text='',false,'Show'
            fitHardware()
        end
        -- Read only on an explicit Show or Copy. Never include the identifier in profile data.
        local function identifier()
            local ok,id=pcall(env.gethwid)
            if ok and type(id)=='string' and id:find('%S') then return id end
            Library:Notify({Title='HWID unavailable',Content='Could not read the hardware ID.',Icon='lock'})
            return nil
        end
        show.Activated:Connect(function()
            if field.Visible then hide(); return end
            local id=identifier()
            if not id then return end
            field.Text,field.Visible,show.Text=id,true,'Hide'
            fitHardware()
            task.defer(function()
                if field.Visible and page.Parent then page.CanvasPosition=Vector2.new(0,page.AbsoluteCanvasSize.Y) end
            end)
        end)
        copy.Activated:Connect(function()
            local id=identifier()
            if not id then return end
            local copied=Library.UI.Copy(id)
            Library:Notify({Title=copied and 'Copied' or 'Clipboard unavailable',Content=copied and 'HWID copied.' or 'Could not copy the HWID.',Icon='lock',Duration=2})
        end)
        hardware:GetPropertyChangedSignal('AbsoluteSize'):Connect(fitHardware)
        for _,obj in {hardware,page,page.Parent,page.Parent.Sidebar} do
            obj:GetPropertyChangedSignal('Visible'):Connect(function() if not obj.Visible then hide() end end)
        end
        Library.Gui:GetPropertyChangedSignal('Enabled'):Connect(hide)
        local blur=uis.WindowFocusReleased:Connect(hide)
        hardware.Destroying:Once(function() blur:Disconnect() end)
    end
    local function refreshDetails()
        presence.Visible = player.Presence.Name == 'Connected'
        age.Text = accountAge(player.AccountAge)
        if joined then joined.Text=os.date('!%d %b %Y',os.time()-player.AccountAge*86400) end
        subscription.Text = player.HasRobloxSubscription and "Active" or "Inactive"
        badge.Text = player.HasVerifiedBadge and "Yes" or "No"
    end
    local clockTask
    local function profileVisible()
        return info.Parent and page.Parent and info.Visible and page.Visible and page.Parent.Visible and Library.Gui.Enabled
    end
    local function refreshScene()
        clockTask = nil
        local now = DateTime.now():ToLocalTime()
        local message, index = profileScene(now.Hour)
        greeting.Text = message
        banner.ImageRectOffset = Vector2.new(0,index*166)
        if profileVisible() then
            clockTask = task.delay(60-now.Second-now.Millisecond/1000,refreshScene)
        end
    end
    local function stopClock()
        if clockTask then task.cancel(clockTask); clockTask=nil end
    end
    local function profileVisibility()
        stopClock()
        if not profileVisible() then
            if value:IsFocused() then value:ReleaseFocus() end
            return
        end
        refreshScene()
        refreshDetails()
    end
    info:GetPropertyChangedSignal("Visible"):Connect(profileVisibility)
    page:GetPropertyChangedSignal("Visible"):Connect(profileVisibility)
    page.Parent:GetPropertyChangedSignal('Visible'):Connect(profileVisibility)
    Library.Gui:GetPropertyChangedSignal('Enabled'):Connect(profileVisibility)
    info.Destroying:Once(stopClock)
    refreshScene()
    refreshDetails()

    -- Keep one scrolling surface, including on phones where the tab rows fill most of the page.
    local friendsView = shape(page,"FriendsView",0,0,0,0,colors.SURFACE)
    friendsView.BackgroundTransparency, friendsView.Visible = 1, false
    friendsView.LayoutOrder = subnav.LayoutOrder+1
    local status = label(friendsView,"Status","",0,0,14,false)
    status.TextXAlignment, status.Visible = Enum.TextXAlignment.Center, false
    local more = Instance.new("TextButton",friendsView)
    more.Name, more.Size, more.Visible = "LoadMore", UDim2.new(1,0,0,48), false
    more.Font, more.TextSize, more.TextColor3 = Enum.Font.GothamBold, 13, colors.TEXT
    more.Text, more.BackgroundColor3 = "Load more", colors.SURFACE2
    Instance.new("UICorner",more).CornerRadius = UDim.new(0,8)

    local card = shape(page,"FriendDetails",0,0,0,0,colors.SURFACE,11)
    outline(card,colors.BORDER,1).Transparency = 0.45
    card.Size, card.LayoutOrder, card.Visible = UDim2.new(1,0,0,222), friendsView.LayoutOrder, false
    local back = more:Clone()
    back.Name, back.Text, back.Visible, back.Parent = "Back", "Back to friends", true, card
    back.BackgroundTransparency, back.TextTransparency = 1, 1
    label(back,"Caption",back.Text,36,15,13,true).TextColor3 = colors.ACCENT
    path(back,"Arrow",{{21,18},{15,24},{21,30}},colors.ACCENT,2)
    local head = avatar(card,14,60)
    head.Position = UDim2.fromOffset(14,63)
    outline(head,colors.ACCENT,1.5).BorderOffset = UDim.new(0,2)
    local friendName = label(card,"DisplayName","",88,53,18,true)
    local handle = label(card,"Username","",88,84,13,false)
    for _,field in {friendName,handle} do
        field.Size = UDim2.new(1,-96,0,30)
        field.TextScaled, field.TextWrapped, field.TextTruncate = true, true, Enum.TextTruncate.None
        local limit = Instance.new("UITextSizeConstraint",field)
        limit.MinTextSize, limit.MaxTextSize = 12, field == friendName and 18 or 13
    end
    local idLabel = label(card,"UserId","",88,116,12,false)
    handle.TextTransparency, idLabel.TextTransparency = 0.15, 0.25
    shape(card,"Divider",14,141,0,1,colors.BORDER).Size = UDim2.new(1,-28,0,1)
    local gameIcon = shape(card,"ActivityIcon",14,156,16,16,colors.ACCENT)
    gameIcon.BackgroundTransparency = 1
    path(gameIcon,"Play",{{3,1},{14,8},{3,15}},colors.ACCENT,1.7).Closed = true
    local ageIcon = shape(card,"AgeIcon",15,193,14,14,colors.ACCENT,7)
    ageIcon.BackgroundTransparency = 1
    outline(ageIcon,colors.ACCENT,1.5)
    path(ageIcon,"Hands",{{7,3},{7,7},{10,9}},colors.ACCENT,1.5)
    local playing = label(card,"ActivityLabel","Playing",40,155,13,false)
    local ageTitle = label(card,"AgeLabel","Account age",40,191,13,false)
    playing.TextColor3, ageTitle.TextColor3 = colors.TEXT_DIM, colors.TEXT_DIM
    local activity = label(card,"Activity","",134,146,13,true)
    local friendAge = label(card,"AccountAge","",134,191,13,true)
    activity.TextWrapped = true
    local function fitFriend()
        local narrow = card.AbsoluteSize.X < 340
        local x = narrow and 40 or 134
        local align = narrow and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right
        activity.TextXAlignment,friendAge.TextXAlignment = align,align
        activity.Position = UDim2.fromOffset(x,narrow and 175 or 146)
        activity.Size = UDim2.new(1,-x-14,0,36)
        local y = narrow and 218 or 191
        ageTitle.Position,ageIcon.Position = UDim2.fromOffset(40,y),UDim2.fromOffset(15,y+2)
        friendAge.Position = UDim2.fromOffset(x,narrow and 240 or y)
        friendAge.Size = UDim2.new(1,-x-14,0,18)
        card.Size = UDim2.new(1,0,0,narrow and 272 or 222)
    end
    card:GetPropertyChangedSignal('AbsoluteSize'):Connect(fitFriend)
    fitFriend()

    local selected, listPosition
    local function openFriend(item)
        if not friendsView.Visible then return end
        local id = item:GetAttribute("UserId")
        local request = {item=item}
        selected, listPosition = request, page.CanvasPosition
        friendName.Text, handle.Text = item.DisplayName.Text, item.Username.Text
        idLabel.Text = "User ID: "..id
        head.Image, head.Initial.Text, head.Initial.Visible = item.Avatar.Image, item.Avatar.Initial.Text, item.Avatar.Initial.Visible
        page.CanvasPosition = Vector2.zero
        friendsView.Visible = false
        card.Visible = true
        activity.Text, friendAge.Text = "Checking…", "Unavailable"
        local peer = players:GetPlayerByUserId(id)
        if peer and run:IsStudio() then
            friendAge.Text = "Checking…"
            task.spawn(function()
                local ok, days = pcall(function()
                    local lookup = serviceRef(game:GetService("ReplicatedStorage")):FindFirstChild('ArodFriendAge') :: RemoteFunction
                    if not lookup then return nil end
                    local ageDays, retryAfter = lookup:InvokeServer(peer)
                    if retryAfter then
                        task.wait(retryAfter)
                        if card.Parent and selected == request then return lookup:InvokeServer(peer) end
                    end
                    return ageDays
                end)
                if card.Parent and selected == request then friendAge.Text = accountAge(ok and days or nil) end
            end)
        end
        local gameName = currentGame(id)
        if card.Parent and selected == request then activity.Text = gameName end
    end
    back.Activated:Connect(function()
        selected = nil
        card.Visible, friendsView.Visible = false, true
        -- The outer list recalculates its canvas after the visible rows change.
        if listPosition.Y == 0 then
            page.CanvasPosition = Vector2.zero
        else
            run.RenderStepped:Wait()
            task.wait()
            if friendsView.Parent and friendsView.Visible then page.CanvasPosition = listPosition end
        end
    end)

    local pages, loading, started = nil, false, false
    local seen, count = {}, 0
    local function listState(message, action)
        local y = count * 60
        status.Position, status.Size = UDim2.fromOffset(0,y), UDim2.new(1,0,0,48)
        status.Text, status.Visible = message or "", message ~= nil
        if message then y += 48 end
        more.Position = UDim2.fromOffset(0,y)
        more.Text, more.Visible = action or "Load more", action ~= nil
        friendsView.Size = UDim2.new(1,0,0,y + (action and 48 or 0))
    end
    local function renderFriends(items, finished)
        colors = Library:ThemeColors()
        local urls, images = {}, {}
        for _,friend in ipairs(items) do
            if seen[friend.Id] then continue end
            seen[friend.Id] = true
            local item = Instance.new("TextButton")
            item.Name, item.Text, item.BackgroundColor3 = "Friend", "", colors.SURFACE
            item.Position, item.Size = UDim2.fromOffset(0,count*60), UDim2.new(1,0,0,54)
            Instance.new("UICorner",item).CornerRadius = UDim.new(0,9)
            outline(item,colors.BORDER,1).Transparency = 0.5
            item:SetAttribute("UserId",friend.Id)
            local title = friend.DisplayName ~= "" and friend.DisplayName or friend.Username
            local titleLabel = label(item,"DisplayName",title,60,7,14,true)
            local userLabel = label(item,"Username","@"..friend.Username,60,29,13,false)
            titleLabel.Size, userLabel.Size = UDim2.new(1,-88,0,19), UDim2.new(1,-88,0,17)
            userLabel.TextColor3 = colors.TEXT_DIM
            local arrow = shape(item,"Arrow",0,0,16,16,colors.SURFACE)
            arrow.BackgroundTransparency, arrow.Position = 1, UDim2.new(1,-26,0.5,-8)
            path(arrow,"Chevron",{{5,3},{10,8},{5,13}},colors.ACCENT,1.5)
            item.Activated:Connect(function() openFriend(item) end)
            local image = avatar(item,10,40,friend.Username)
            local url = "rbxthumb://type=AvatarHeadShot&id="..friend.Id.."&w=100&h=100"
            images[url] = image
            table.insert(urls,url)
            count += 1
        end
        friendsTab.TextLabel.Text = 'Friends  ·  '..count..(finished and '' or '+')
        listState(count == 0 and finished and "No friends found" or nil, not finished and "Load more" or nil)
        -- Attach the top row last: Studio otherwise misses its first click after Retry.
        for i = #urls, 1, -1 do images[urls[i]].Parent.Parent = friendsView end
        if #urls == 0 then return end
        task.spawn(function()
            contentProvider:PreloadAsync(urls,function(url, result)
                local image = images[url]
                if image and image.Parent and result == Enum.AssetFetchStatus.Success then
                    image.Initial.Visible, image.Image = false, url
                    if selected and selected.item == image.Parent then head.Initial.Visible, head.Image = false, url end
                end
            end)
        end)
    end
    local function loadFriends()
        if loading or (pages and pages.IsFinished) then return end
        started, loading = true, true
        listState("Loading friends…")
        local ok, items = pcall(function()
            if pages then
                pages:AdvanceToNextPageAsync()
            else
                pages = players:GetFriendsAsync(player.UserId)
            end
            return pages:GetCurrentPage()
        end)
        loading = false
        if not friendsView.Parent then return end
        if ok then
            renderFriends(items, pages.IsFinished)
        else
            listState(count > 0 and "Couldn’t load more friends." or "Couldn’t load friends.", "Retry")
        end
    end
    more.Activated:Connect(loadFriends)
    local function showUser(section)
        local onProfile = section == "Profile"
        selected, card.Visible = nil, false
        subnav.Visible = section ~= nil
        info.Visible, row.Visible, details.Visible = onProfile, onProfile, onProfile
        if hardware then hardware.Visible=onProfile end
        friendsView.Visible = section == "Friends"
        if not section then return end
        page.CanvasPosition = Vector2.zero
        sections:Select(onProfile and profileTab or friendsTab)
        if friendsView.Visible and not started then task.spawn(loadFriends) end
    end
    profileTab.Activated:Connect(function() showUser("Profile") end)
    friendsTab.Activated:Connect(function() showUser("Friends") end)

    -- A cached thumbnail can load without firing an IsLoaded change signal.
    if player.UserId > 0 then
        local url = "rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=150&h=150"
        task.spawn(function()
            contentProvider:PreloadAsync({url}, function(_, status)
                if status ~= Enum.AssetFetchStatus.Success or not footer.Parent then return end
                thumb = url
                portrait.Initial.Visible,portrait.Image = false,url
                paintProfile()
            end)
        end)
    end
    return showUser
end

local function formatted(text)
    local data = http:JSONDecode(text)
    local lines = {}
    local keys={"name","notifications","volume","quality","alerts","shortcut","preferences","theme","icon","savedIcons","appearance"}
    for key in pairs(data) do if not table.find(keys,key) then table.insert(keys,key) end end
    for _,key in ipairs(keys) do
        if data[key] ~= nil then
            local value=data[key]
            local encoded=http:JSONEncode(value)
            if (key=='appearance' or key=='preferences') and type(value)=='table' and next(value) then
                local fields={}
                for field,setting in value do
                    table.insert(fields,'    '..http:JSONEncode(field)..': '..http:JSONEncode(setting))
                end
                table.sort(fields)
                encoded='{\n'..table.concat(fields,',\n')..'\n  }'
            end
            table.insert(lines, '  '..http:JSONEncode(key)..': '..encoded)
        end
    end
    local result="{\n"..table.concat(lines,",\n").."\n}"
    return #result>4096 and text or result
end

local function hslToHsv(h,s,l)
    local v=l+s*math.min(l,1-l)
    return h,if v==0 then 0 else 2*(1-l/v),v
end

local function hsvToHsl(h,s,v)
    local l=v*(1-s/2)
    local range=math.min(l,1-l)
    return h,if range==0 then 0 else (v-l)/range,l
end

local function colorPicker(page,onPick,touch,popup)
    local colors=Library:ThemeColors()
    local panel=popup or Instance.new('Frame',page.ThemeSection.Rows)
    if not popup then
        panel.Name,panel.LayoutOrder,panel.BackgroundColor3='ColorPicker',2,colors.SURFACE
        Instance.new('UICorner',panel).CornerRadius=UDim.new(0,9)
    end
    local white,black=Color3.new(1,1,1),Color3.new()
    local function part(parent,name,color,radius)
        local f=Instance.new('Frame',parent)
        f.Name,f.BackgroundColor3,f.BorderSizePixel=name,color,0
        f.Size=UDim2.fromScale(1,1)
        Instance.new('UICorner',f).CornerRadius=UDim.new(0,radius or 6)
        return f
    end
    local square=part(panel,'Saturation',white)
    local wash=part(square,'White',white)
    local shade=part(square,'Black',black)
    for _,layer in {square,wash,shade} do layer:SetAttribute('FixedColor','BackgroundColor3') end
    Instance.new('UIGradient',wash).Transparency=NumberSequence.new(0,1)
    local dark=Instance.new('UIGradient',shade)
    dark.Rotation,dark.Transparency=90,NumberSequence.new(1,0)
    local hue=part(panel,'Hue',white)
    hue:SetAttribute('FixedColor','BackgroundColor3')
    local rainbow=Instance.new('UIGradient',hue)
    local stops={}
    for i=0,6 do table.insert(stops,ColorSequenceKeypoint.new(i/6,Color3.fromHSV(1-i/6,1,1))) end
    rainbow.Rotation,rainbow.Color=popup and 0 or 90,ColorSequence.new(stops)
    local point=part(square,'Point',white,8)
    point.Size,point.BackgroundTransparency=UDim2.fromOffset(12,12),1
    local tick=part(hue,'Tick',white,popup and 8 or 2)
    tick.Size=popup and UDim2.fromOffset(14,14) or UDim2.new(1,6,0,4)
    tick:SetAttribute('FixedColor','BackgroundColor3')
    local hueHit=hue
    if popup then
        hueHit=part(hue,'Hit',white)
        hueHit.Size,hueHit.Position=UDim2.new(1,10,0,40),UDim2.new(0,-5,.5,-20)
        hueHit.BackgroundTransparency=1
    end
    for _,marker in {point,tick} do
        marker.AnchorPoint,marker.ZIndex=Vector2.new(.5,.5),3
        local stroke=Instance.new('UIStroke',marker)
        stroke.Color,stroke.Thickness=(marker==point or popup) and white or black,(marker==point or popup) and 2 or 1
    end
    local fields={}
    local hex=Instance.new('TextBox',panel)
    hex.Name,hex.Visible,hex.ClearTextOnFocus='Hex',false,false
    hex.BackgroundColor3,hex.TextColor3,hex.Font,hex.TextSize=colors.BG,colors.TEXT,Enum.Font.Code,15
    Instance.new('UICorner',hex).CornerRadius=UDim.new(0,5)
    local hexBorder=Instance.new('UIStroke',hex)
    hexBorder.Color,hexBorder.ApplyStrokeMode=colors.BORDER,Enum.ApplyStrokeMode.Border
    local format=Instance.new('TextButton',panel)
    format.Name,format.Text,format.BackgroundTransparency='Format','HSL',1
    format.BackgroundColor3=colors.BG
    Instance.new('UICorner',format).CornerRadius=UDim.new(0,5)
    if popup then format.TextTransparency=1 end
    format.TextColor3,format.TextSize,format.Font=colors.TEXT,12,Enum.Font.GothamBold
    local chevron=Library.UI.Icon(format,'chevron',0,colors.TEXT_DIM)
    chevron.Position=UDim2.new(1,-24,.5,-9)
    chevron:SetAttribute('KeepColor',true)
    Instance.new('UIScale',chevron).Scale=.8
    local h,s,v=.75,1,1
    -- Black and white have no recoverable saturation in HSV.
    local edgeSaturation
    local function channels()
        local hue,sat,light=hsvToHsl(h,s,v)
        return hue,edgeSaturation or sat,light
    end
    local function draw()
        square.BackgroundColor3=Color3.fromHSV(h,1,1)
        point.Position=UDim2.fromScale(s,1-v)
        tick.Position=popup and UDim2.fromScale(1-h,.5) or UDim2.fromScale(.5,1-h)
        if popup then tick.BackgroundColor3=square.BackgroundColor3 end
        point.UIStroke.Color=v>.65 and s<.55 and black or white
        local color=Color3.fromHSV(h,s,v)
        hex.Text='#'..color:ToHex():upper()
        if format.Text=='HSL' then
            local hue,sat,light=channels()
            fields[1].Text=tostring(math.round(hue*360))
            fields[2].Text=math.round(sat*100)..'%'
            fields[3].Text=math.round(light*100)..'%'
        elseif format.Text=='RGB' then
            for i,value in {color.R,color.G,color.B} do fields[i].Text=tostring(math.round(value*255)) end
        end
        if popup then popup.Preview.BackgroundColor3=color end
        return color
    end
    local function sync(color)
        edgeSaturation=nil
        local nextHue,nextSat,nextValue=color:ToHSV()
        if nextSat>0 and nextValue>0 then h=nextHue end
        if nextValue>0 then s=nextSat end
        v=nextValue
        draw()
    end
    hex.Focused:Connect(function()
        hex.CursorPosition,hex.SelectionStart=#hex.Text+1,1
    end)
    hex.FocusLost:Connect(function()
        local value=hex.Text:match('^%s*#?(%x%x%x%x%x%x)%s*$')
        if not value or value:upper()==Color3.fromHSV(h,s,v):ToHex():upper() then draw(); return end
        local color=Color3.fromHex(value)
        sync(color)
        onPick(color)
    end)
    for i,name in {'R','G','B'} do
        local field=part(panel,name,colors.BG)
        local label=Instance.new('TextLabel',field)
        label.Text,label.TextColor3,label.BackgroundTransparency=('HSL'):sub(i,i),colors.TEXT_DIM,1
        label.Size,label.Font,label.TextSize=UDim2.new(0,26,1,0),Enum.Font.GothamBold,12
        local box=Instance.new('TextBox',field)
        fields[i]=box
        box.Name,box.Position,box.Size='Value',UDim2.fromOffset(23,0),UDim2.new(1,-25,1,0)
        box.BackgroundTransparency,box.TextColor3,box.Font,box.TextSize=1,colors.TEXT,Enum.Font.Code,15
        box.ClearTextOnFocus=false
        if popup then
            label.Position,label.Size=UDim2.new(0,0,1,2),UDim2.new(1,0,0,38)
            label.TextColor3=colors.TEXT
            box.Position,box.Size=UDim2.new(),UDim2.fromScale(1,1)
            local border=Instance.new('UIStroke',field)
            border.Color=colors.BORDER
        end
        local before
        box.Focused:Connect(function()
            before=box.Text
            box.CursorPosition,box.SelectionStart=#box.Text+1,1
        end)
        box.FocusLost:Connect(function()
            if box.Text==before then return end
            local raw=box.Text:match('^%s*(.-)%s*$')
            local hsl=format.Text=='HSL'
            if hsl and i>1 then raw=raw:gsub('%%$','') end
            local n=tonumber(raw)
            local limit=if hsl then (i==1 and 360 or 100) else 255
            if not n or n%1~=0 or n<0 or n>limit then draw(); return end
            if hsl then
                local values={channels()}
                values[i]=n/limit
                edgeSaturation=(values[3]==0 or values[3]==1) and values[2] or nil
                h,s,v=hslToHsv(table.unpack(values))
            else
                local color=Color3.fromHSV(h,s,v)
                local rgb={color.R,color.G,color.B}
                rgb[i]=n/255
                sync(Color3.new(table.unpack(rgb)))
            end
            onPick(draw())
        end)
    end
    format.Activated:Connect(function()
        format.Text=if format.Text=='HSL' then 'HEX' elseif format.Text=='HEX' then 'RGB' else 'HSL'
        hex.Visible=format.Text=='HEX'
        format.TextTransparency=popup and not hex.Visible and 1 or 0
        format.BackgroundTransparency=hex.Visible and .4 or 1
        for i,b in fields do
            b.Parent.Visible=not hex.Visible
            b.Parent.TextLabel.Text=format.Text:sub(i,i)
        end
        draw()
    end)
    draw()
    local function fit()
        if popup then
            square.Position,square.Size=UDim2.fromOffset(12,50),UDim2.new(1,-24,1,-194)
            hue.Position,hue.Size=UDim2.new(0,94,1,-116),UDim2.new(1,-110,0,12)
            hex.Position,hex.Size=UDim2.new(0,12,1,-88),UDim2.new(1,-24,0,touch and 44 or 40)
            format.Position,format.Size=UDim2.new(0,12,1,-44),UDim2.new(1,-24,0,44)
            for i,b in fields do
                b.Parent.Position=UDim2.new((i-1)/3,12-(i-1)*5,1,-88)
                b.Parent.Size=UDim2.new(1/3,-15,0,44)
            end
            return
        end
        local width=panel.AbsoluteSize.X
        local size=math.clamp(width-84,96,touch and 132 or 162)
        local side=width>=size+196
        local bar=touch and 40 or 26
        local left=side and 12 or math.floor((width-size-bar-14)/2)
        square.Position,square.Size=UDim2.fromOffset(left,10),UDim2.fromOffset(size,size)
        hue.Position,hue.Size=UDim2.fromOffset(left+size+14,10),UDim2.fromOffset(bar,size)
        panel.Size=UDim2.new(1,0,0,size+60+(side and 0 or 56))
        format.Size=side and UDim2.new(1,-left-size-bar-42,0,44) or UDim2.new(1,-16,0,44)
        format.Position=UDim2.new(0,side and left+size+bar+30 or 8,1,-46)
        hex.Position,hex.Size=UDim2.fromOffset(format.Position.X.Offset,side and math.floor(size/2)-12 or size+18),format.Size
        for i,b in fields do
            local x=left+size+bar+30
            b.Parent.Position=side and UDim2.fromOffset(x,10+(i-1)*(size+6)/3) or UDim2.new((i-1)/3,8,0,size+18)
            b.Parent.Size=side and UDim2.new(1,-x-12,0,(size-12)/3) or UDim2.new(1/3,-16,0,46)
        end
    end
    panel:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
    fit()
    local move,ended,blur
    local function stop()
        if not move then return end
        move:Disconnect(); ended:Disconnect(); blur:Disconnect(); move=nil
        page.ScrollingEnabled=true
    end
    panel.Destroying:Connect(stop)
    panel:GetPropertyChangedSignal('Visible'):Connect(stop)
    panel.Parent:GetPropertyChangedSignal('Visible'):Connect(stop)
    for _,area in {square,hue} do
        local hit=area==hue and hueHit or area
        hit.Active=true
        hit.InputBegan:Connect(function(first)
            local mouse=first.UserInputType==Enum.UserInputType.MouseButton1
            if move or not (mouse or first.UserInputType==Enum.UserInputType.Touch) then return end
            local function update(input)
                local pos=area.AbsolutePosition
                local y=math.clamp((input.Position.Y-pos.Y)/area.AbsoluteSize.Y,0,1)
                local x=math.clamp((input.Position.X-pos.X)/area.AbsoluteSize.X,0,1)
                if area==hue then h=1-(popup and x or y) else s,v,edgeSaturation=x,1-y,nil end
                onPick(draw())
            end
            page.ScrollingEnabled=false
            move=uis.InputChanged:Connect(function(input)
                if input==first or mouse and input.UserInputType==Enum.UserInputType.MouseMovement then update(input) end
            end)
            ended=uis.InputEnded:Connect(function(input) if input==first or mouse and input.UserInputType==first.UserInputType then stop() end end)
            blur=uis.WindowFocusReleased:Connect(stop)
            update(first)
        end)
    end
    return sync
end

local function build()
    Library:SetTheme("Violet")
    local function motionAnchor(closing)
        local prompt=Library.Gui:FindFirstChild('KeyPrompt')
        return not closing and prompt and prompt.Panel.Orbit or reopen
    end
    local Window = Library:CreateWindow('Arod','Modern',{icon='orbit',hideOnClose=true,motionAnchor=motionAnchor})
    local main = Window:CreateFolder("Main", "settings")
    local configs = Window:CreateFolder("Settings", "gear", true)
    local cfg = Library:CreateConfig(Library.UI.ControlFolder, 'Default')
    local function report(key)
        return function(value)
            print("Arod", key, if type(value) == "table" then table.concat(value, ", ") else tostring(value))
        end
    end
    local function bind(key, control, default)
        cfg:Register(key,control,default)
        control:Set(default)
        return control
    end
    local general = main:Section('General')
    local preferences = main:Section('Preferences')
    local profile = main:Section('Profile')
    local notifications = general:AddToggle('Notifications', 'Show notifications for profile changes.', false, function(enabled)
        report("Notifications")(enabled)
        if enabled then
            Library:Notify({
                Title="Notifications enabled", Content="Send a test notification?",
                Icon="orbit", Color=Color3.fromRGB(101,218,189),
                OnYes=function()
                    Library:Notify({Title="Test successful",Content="Arod notifications are working.",Icon="check"})
                end,
                OnNo=function() report("Test notification")("Skipped") end,
            })
        end
    end,"bell")
    bind("notifications", notifications, false)
    bind("volume", general:AddControl(main:Slider("Volume", 0, 100, 50, report("Volume"))), 50)
    bind("quality", preferences:AddControl(main:Dropdown("Quality", {"Low", "Medium", "High"}, report("Quality"),"monitor")), "High")
    bind("alerts", preferences:AddControl(main:Dropdown("Alerts", {"Friends", "Messages", "Events"}, report("Alerts"), "pulse", true, 2)), {"Friends"})
    bind("name", profile:AddControl(main:TextBox("Display name", "", "Type a name", report("Name"))), "")
    bind("shortcut", profile:AddControl(main:Keybind("Shortcut", Enum.KeyCode.K, report("Shortcut"))), Enum.KeyCode.K)
    local switch
    local tabs = configs:ButtonRow("Config",function() switch("Config") end,
        "User Info",function() switch("User") end,
        "Appearance",function() switch("Appearance") end,
        "JSON Editor",function() switch("Editor") end)
    tabs:SetIcons({'configs','palette','code','badge'},'Stacked')
    local tabRow = tabs.Left.Parent
    local pad=Instance.new('UIPadding',tabRow)
    pad.PaddingLeft,pad.PaddingRight=UDim.new(0,3),UDim.new(0,3)
    local page = tabRow.Parent
    local frame = page.Parent
    local colors = Library:ThemeColors()
    local touch = uis.PreferredInput == Enum.PreferredInput.Touch
    tabRow.LayoutOrder = -1
    local function fitTabs()
        local compact = tabRow.AbsoluteSize.X < 352
        tabs.Middle.TextLabel.Text = compact and 'Style' or 'Appearance'
        tabs.MiddleRight.TextLabel.Text = compact and 'JSON' or 'JSON Editor'
        tabs.Right.TextLabel.Text = compact and 'User' or 'User Info'
    end
    tabRow:GetPropertyChangedSignal('AbsoluteSize'):Connect(fitTabs)
    fitTabs()
    local function header(name,caption)
        local bar = Instance.new('Frame',page)
        bar.Name,bar.Size,bar.BackgroundColor3 = name,UDim2.new(1,0,0,34),colors.SURFACE
        Instance.new('UICorner',bar).CornerRadius = UDim.new(0,8)
        local title = Instance.new('TextLabel',bar)
        title.Name,title.Text,title.BackgroundTransparency = 'Title',caption,1
        title.Font,title.TextSize,title.TextColor3 = Enum.Font.GothamBold,13,colors.TEXT
        title.Position,title.Size = UDim2.fromOffset(12,0),UDim2.new(1,-112,1,0)
        title.TextXAlignment,title.TextTruncate = Enum.TextXAlignment.Left,Enum.TextTruncate.AtEnd
        local value = title:Clone()
        value.Name,value.Text,value.TextXAlignment = 'Value','',Enum.TextXAlignment.Right
        value.Position,value.Size = UDim2.new(1,-100,0,0),UDim2.new(0,88,1,0)
        value.TextColor3,value.Parent = colors.ACCENT,bar
        return title,value
    end
    local groups = {}
    local function collect(group)
        for _,row in page:GetChildren() do
            if row:IsA("GuiObject") and row~=tabRow and row.Name~='PageSwitcher' and not groups[row] then
                groups[row]=group
            end
        end
    end
    local theme,appearance = {},nil
    function theme:Get() return Library:GetTheme() end
    local themeRows=Library.UI.Section(page,'ThemeSection','Theme',1).Rows
    themeRows.UIListLayout.Padding=UDim.new(0,6)
    local palette = Instance.new('Frame',themeRows)
    palette.Name,palette.BackgroundTransparency = 'ThemeSwatches',1
    palette.Size=UDim2.new(1,0,0,0)
    palette.LayoutOrder=1
    theme.categories={'Color Themes','Brand Themes','Content Creators','Website Themes'}
    theme.presets={
        {{'Dark','101114','1D1F24','E7E9EE'},{'Blue','0D1928','193857','87C6F4'},
         {'Purple','191528','302847','CAB5FF'},{'Red','1C1010','392123','FF8585'},
         {'Orange','21170E','403121','F1B986'},{'Pink','1C121C','42303E','F0ADCC'},
         {'Sakura','FFF5F8','FFE6EF','A53561','301C2B'},{'Green','0C1C13','1B3928','80DE9E'},
         {'Teal','091C1D','153A3D','6ADAD6'},{'Cyan','0D1C27','153745','65D7F1'},
         {'Yellow','1C180D','3D3419','F4D572'},{'Indigo','101329','262A54','A6AEFF'},
         {'Light','F2F4F7','FFFFFF','253655','11161F'}},
        {{'Roblox','121417','25282D','F0F1F4'},{'Roblox 2008','D6EBFC','F6FAFF','BE2429','14263C'}},
        {{'Sir Meme','0B1611','1D2722','DF85FF'},{'Olemad','191410','322820','EDBD86'},
         {'MIRKO KING','171609','333015','FFE447'},{'darkModz','1A080B','350E13','FF626A'},
         {'Poison Scripts','101608','293714','CEEF66'},{'vaehz','130D23','2A184B','BF8AFF'},
         {'ZeroDetections','0F1420','1D2840','FF6479'}},
        {{'WEAO','0A1812','172F25','6DEF9F'},{'Voxlis','071525','102C4B','58B3FF'},
         {'Inject Today','101117','22242F','FF7379'},{'Pulsery','0D1323','1A2340','9BAFFF'},
         {'Rscripts','121418','24272D','D8E8FF'},{'ScriptBlox','10182D','1B2B4A','9E91FF'},
         {'Roblox Scripts','140F20','2A1B3C','E797FA'},{'HaxHell','1D100A','361C14','FF9347'},
         {'Roblox Offsets','131314','252526','E1DED8'},{'Vermillion','190A0A','3E1211','FF5F58'}},
    }
    theme.originals=Library:Themes()
    for _,category in theme.presets do
        for _,preset in category do
            local name,bg,surface,accent,fg=table.unpack(preset)
            local background,fill=Color3.fromHex(bg),Color3.fromHex(surface)
            local highlight,text=Color3.fromHex(accent),Color3.fromHex(fg or 'F5F6F9')
            assert(Library:AddTheme(name,{
                BG=background,SURFACE=fill,SURFACE2=fill:Lerp(text,.075),BORDER=fill:Lerp(text,.24),
                ACCENT=highlight,ACCENT_DIM=background:Lerp(highlight,.28),TEXT=text,TEXT_DIM=fill:Lerp(text,.75),
            }))
        end
    end
    local function applyColor(text)
        local hex = text:match('^%s*#?(%x%x%x%x%x%x)%s*$')
        if hex then appearance:SelectTheme('#'..hex:upper()) else
            Library:Notify({Title='Invalid color',Content='Enter six hex digits, for example #31D7AB.'})
        end
    end
    local accent = configs:InputRow('Custom color · #31D7AB','Apply color',applyColor)
    accent.Button.Parent.Name = 'CustomAccent'
    accent.Button.Parent.LayoutOrder=3
    accent.Button.Parent.Parent=themeRows
    local syncPicker=colorPicker(page,function(color) accent:Set('#'..color:ToHex():upper()) end,touch)
    local box = accent.Box
    box.Position,box.Size = UDim2.fromOffset(38,2),UDim2.new(1,-46,1,-4)
    local preview = Instance.new('Frame',box.Parent)
    preview.Name,preview.Size,preview.Position='Preview',UDim2.fromOffset(18,18),UDim2.new(0,11,.5,-9)
    preview:SetAttribute('FixedColor','BackgroundColor3')
    Instance.new('UICorner',preview).CornerRadius=UDim.new(0,5)
    -- Follow the existing theme repaint, leaving a manually entered color intact until Apply.
    local function followRainbow()
        if theme:Get()~='Rainbow' or not page.Visible or not themeRows.Parent.Visible or not themeRows.Visible or box.Text~='' or box:IsFocused() then return end
        local focused=uis:GetFocusedTextBox()
        if focused and focused:IsDescendantOf(themeRows.ColorPicker) then return end
        local color=Library:ThemeColors().ACCENT
        preview.BackgroundColor3=color
        syncPicker(color)
    end
    themeRows.Parent:GetPropertyChangedSignal('Visible'):Connect(followRainbow)
    themeRows:GetPropertyChangedSignal('Visible'):Connect(followRainbow)
    page:GetPropertyChangedSignal('Visible'):Connect(followRainbow)
    box:GetPropertyChangedSignal('Text'):Connect(function()
        local hex=box.Text:match('^%s*#?(%x%x%x%x%x%x)%s*$')
        preview.BackgroundColor3=hex and Color3.fromHex(hex) or Library:ThemeColors().ACCENT
        if hex and box:IsFocused() then syncPicker(preview.BackgroundColor3) end
    end)
    box.FocusLost:Connect(function(enter) if enter then applyColor(box.Text) end end)
    function theme:KeepAccentDraft()
        local text,color=box.Text,preview.BackgroundColor3
        return function()
            accent:Set(text)
            preview.BackgroundColor3=color
            syncPicker(color)
        end
    end
    function theme:Set(name)
        if not Library:SetTheme(name,appearance and appearance:Palette()) then return end
        if appearance then appearance:ThemeChanged() end
        local customAccent=appearance and appearance:Palette().ACCENT
        accent:Set(customAccent and '#'..customAccent:ToHex():upper() or name:sub(1,1)=='#' and name or '')
        box.PlaceholderText = name..'  ·  Custom hex'
        preview.BackgroundColor3 = Library:ThemeColors().ACCENT
        syncPicker(preview.BackgroundColor3)
    end
    theme:Set('Violet')
    appearance=buildAppearance(Library,configs,main,tabs,theme,function(group) switch(group) end,formatted,colorPicker,Window)
    appearance:Set(appearance.Defaults)
    cfg:Register('preferences',appearance.Preferences,appearance.Preferences:Get())
    local iconRows=Library.UI.Section(page,'IconSection','Custom Icon',5,nil,16).Rows
    iconRows.BackgroundColor3,iconRows.BackgroundTransparency=colors.BG,.12
    Instance.new('UICorner',iconRows).CornerRadius=UDim.new(0,10)
    iconRows.UIListLayout.Padding=UDim.new(0,14)
    local custom = configs:CustomIcon(function(source,icons)
        return appearance:SaveIcons(source,icons)
    end)
    theme.icons=custom
    for _,child in custom.Rows do child.Parent=iconRows end
    collect("Appearance")
    local names=cfg:List()
    if #names==0 and not cfg:ReadCode('Default') then
        local ok,err=cfg:SaveAs('Default')
        if not ok then Library:Notify({Title='Config unavailable',Content=err}) end
    elseif not table.find(names,cfg:Current()) then cfg:SetCurrent(names[1]) end
    if cfg:GetAutoLoad() then
        local ok,err=cfg:Load()
        if not ok then Library:Notify({Title='Could not load config',Content=err}) end
    end
    local current,count = header('ConfigSummary','')
    local list = cfg:CreateManager(configs,{title="Selected config",icons=false})
    local function updateSummary()
        current.Text = 'Current: '..(cfg:Current() or 'None')
        count.Text = #list.Model.items..' saved'
    end
    local renderList = list.Model.onChange
    list.Model.onChange = function() renderList(); updateSummary() end
    updateSummary()
    configs:Label(Library.UI.Persistent and 'Controls: Arod UI/Configs. Save the look separately in Appearance → Saved themes.' or 'Controls and themes are separate. Export each JSON to keep it after Play stops.')
    collect("Config")
    local profiles=configs:ConfigList('Saved profile',cfg:List(),{
        headerName='EditorProfiles',selectOnly=true,onRefresh=function() return cfg:List() end,
        emptyText='Create a profile in Config or import JSON.',
    })
    local file,bytes = header('EditorHeader','settings.json')
    local doc=configs:CodeEditor(touch and 154 or 134)
    local message=file:Clone()
    message.Name,message.Text,message.Parent='Message','',file.Parent
    message.Font,message.TextSize,message.TextColor3=Enum.Font.GothamMedium,12,colors.TEXT_DIM
    message.Position,message.Size=UDim2.fromOffset(12,29),UDim2.new(1,-24,0,34)
    message.TextWrapped,message.Visible=true,false
    local function status(text)
        message.Text,message.Visible=text,text~=''
        file.Parent.Size=UDim2.new(1,0,0,message.Visible and 68 or 34)
        file.Size,bytes.Size=UDim2.new(1,-112,0,34),UDim2.fromOffset(88,34)
        if message.Visible then page.CanvasPosition=Vector2.zero end
    end
    local draft,pending,editing,original
    local function editorState()
        local text = doc:Get()
        file.Text = (editing or 'settings')..'.json'..(text==draft and '' or '  •  Edited')
        bytes.Text = #text..' / 4096 B'
        bytes.TextColor3 = #text>4096 and Library:ThemeColors().DANGER or Library:ThemeColors().ACCENT
    end
    doc.Box:GetPropertyChangedSignal('Text'):Connect(function()
        editorState()
        if doc:Get()~=draft then status('') end
    end)
    local buttons = {Config=tabs.Left, Appearance=tabs.Middle, Editor=tabs.MiddleRight, User=tabs.Right}
    local active, showUser
    local initializing=true
    switch=function(group)
        local friends=group=='Friends'
        if friends then group='User' end
        page.CanvasPosition=Vector2.zero
        if active==group and group~="User" then appearance.Visit(group); return end
        if pending then pending:Destroy(); pending=nil end
        active=group
        list:Close()
        profiles:Close()
        for row,owner in pairs(groups) do
            -- Open lists manage their own visibility; never open one on tab entry.
            if row.Name=="List" or row.Name=="DropList" then
                if owner~=group then row.Visible=false end
            else
                row.Visible=owner==group
            end
        end
        -- Remove the old rows first so the scroller hit-tests the new tabs on first open.
        showUser(group=="User" and (friends and 'Friends' or 'Profile') or nil)
        tabs:Select(buttons[group])
        if not initializing then appearance.Visit(friends and 'Friends' or group) end
        if group=='Config' then updateSummary() end
        if group=='Editor' then
            profiles:SetItems(cfg:List())
            if not profiles:Get() then profiles:Set(list:Get() or cfg:Current()) end
        end
        if group=="Editor" and not editing and doc:Get()==draft then
            local code = cfg:ExportCode()
            if code then draft=formatted(code); doc:Set(draft); editorState(); status('') end
        end
    end
    local function export(silent)
        local text=cfg:ExportCode()
        if not text then status("Couldn't export settings."); return end
        editing,original=nil,nil
        draft=formatted(text)
        doc:Set(draft)
        editorState()
        status('')
        if not silent and notifications:Get() then
            Library:Notify({Title="Settings exported",Content="Your current settings are in the JSON editor.",Icon="check"})
        end
    end
    local function replaceDraft(question,action)
        if pending then pending:Destroy() end
        local text = doc:Get()
        if text=='' or text==draft then action(); return end
        pending=Library:Notify({Title=question,Content='Your edits will be lost.',Icon='code',OnYes=function()
            if page.Parent and frame.Visible and page.Visible and active=='Editor' and doc:Get()==text then action() end
        end})
    end
    local actions=configs:ButtonRow('Edit',function()
        local name=profiles:Get()
        if not name then status('Select a saved profile first.'); return end
        replaceDraft('Open '..name..'?',function()
            if profiles:Get()~=name then return end
            local raw,err=cfg:ReadCode(name)
            if not raw then status(err); return end
            local ok,text=pcall(formatted,raw)
            if not ok then status('Could not read this profile.'); return end
            editing,original,draft=name,raw,text
            doc:Set(text); editorState(); status('')
            page.CanvasPosition=Vector2.zero
        end)
    end,'Save',function()
        if not editing or profiles:Get()~=editing then status('Select a profile and press Edit before saving.'); return end
        local ok,err=cfg:SaveCode(editing,doc:Get(),original)
        if not ok then status(err); return end
        original=cfg:ReadCode(editing)
        draft=formatted(original); doc:Set(draft)
        list:SetItems(cfg:List()); list:Set(editing)
        editorState(); status('Saved and applied '..editing..'.')
    end)
    actions.Left.Parent.Name='EditorActions'
    page.EditorProfiles.LayoutOrder=0
    for _,child in page:GetChildren() do
        if child.Name=='List' and not groups[child] then child.LayoutOrder=1 end
    end
    actions.Left.Parent.LayoutOrder,file.Parent.LayoutOrder,page.CodeEditor.LayoutOrder=2,3,4
    configs:ButtonRow("Export current",function() replaceDraft('Replace edited JSON?',export) end,"Import as new",function()
        if #doc:Get()>4096 then status('Trim the JSON to 4096 bytes before importing.'); return end
        local valid,data=pcall(http.JSONDecode,http,doc:Get())
        if not valid or type(data)~='table' then status('Check JSON syntax and paste a complete config.'); return end
        local ok,name=cfg:ImportCode(doc:Get())
        if not ok then status(name or "Invalid JSON. Check the settings and try again."); return end
        list:SetItems(cfg:List()); list:Set(name)
        profiles:SetItems(cfg:List()); profiles:Set(name)
        editing,original=name,cfg:ReadCode(name)
        draft=formatted(original); doc:Set(draft)
        editorState()
        status(data.theme and 'Controls loaded. Import the original JSON in Saved themes for its look.' or 'Loaded '..name..'. Original profiles kept.')
        if notifications:Get() then Library:Notify({Title="Profile imported",Content=name,Icon="check"}) end
    end)
    configs:ButtonRow(Library.UI.CanCopy and 'Copy JSON' or 'Select all',function()
        if Library.UI.Copy(doc:Get()) then status('Settings JSON copied.'); return end
        doc.Box:CaptureFocus()
        doc.Box.CursorPosition=#doc:Get()+1
        doc.Box.SelectionStart=1
        status(touch and 'Hold the selection, then tap Copy.' or 'Press Ctrl+C or Cmd+C to copy.')
    end,"Clear editor",function()
        replaceDraft('Clear edited JSON?',function() doc:Set('') end)
    end)
    collect("Editor")
    local footer = configs.Footer
    showUser = addProfile(configs, page)
    footer.Profile.Activated:Connect(function() switch("User") end)
    footer.Settings.Activated:Connect(function() switch("Config") end)
    export(true)
    switch("Config")
    initializing=false
    appearance:Attach(groups)
    page:GetPropertyChangedSignal('Visible'):Connect(function()
        -- Reset on page exit so Studio updates tab hit areas before the shorter Config page opens.
        if not page.Visible and frame.Visible and frame.Sidebar.Visible then page.CanvasPosition=Vector2.zero end
    end)
    tabRow.SelectionBubble.UIStroke:GetPropertyChangedSignal('Color'):Connect(followRainbow)
    -- Let TweenService consume the first layout's long frame before starting the crossfade.
    if Library:MotionInfo(.28).Time > 0 then
        task.wait()
        task.wait()
    end
    Library:Start()
    frame:GetPropertyChangedSignal('Visible'):Connect(function()
        if not frame.Visible then
            if pending then pending:Destroy(); pending=nil end
            list:Close()
            profiles:Close()
            local image=appearance:Get().ReopenImage
            launcherIcon(image~='' and image or custom:Get(),Library:ThemeColors())
        end
        reopen.Visible = not frame.Visible
    end)
    return Window
end

local editor
local remembered=false
local function openEditor(remember)
    remembered=remember
    if editor then editor:Show() else editor=build() end
end
local function open()
    reopen.Visible=false
    if not KeySystem.Enabled or remembered then openEditor(remembered); return end
    local prompt=require(script:WaitForChild('KeyPrompt'))
    prompt.Show(script.Parent,Library,KeySystem,openEditor,function() reopen.Visible=true end)
end
open()

local drag = Instance.new("UIDragDetector", reopen)
drag.BoundingUI = script.Parent
drag.BoundingBehavior = Enum.UIDragDetectorBoundingBehavior.EntireObject
local press, origin, moved
local tapSlop = 6
drag.DragStart:Connect(function(point)
    press, origin, moved = point, reopen.Position, false
end)
drag.DragContinue:Connect(function(point)
    if (point - press).Magnitude >= tapSlop then moved = true end
end)
-- The detector receives pointer taps too. Keep small finger movements from shifting the button.
drag.DragEnd:Connect(function(point)
    if not moved and (point - press).Magnitude < tapSlop and reopen.Visible then
        reopen.Position = origin
        open()
    end
end)
reopen.Activated:Connect(function(input)
    local kind = input.UserInputType
    if reopen.Visible and kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then open() end
end)
Library.Gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    local limit = Library.Gui.AbsoluteSize - reopen.AbsoluteSize
    local pos = reopen.Position
    local x = math.clamp(pos.X.Offset, 0, math.max(0, limit.X))
    local y = math.clamp(pos.Y.Offset, 0, math.max(0, limit.Y))
    reopen.Position = UDim2.fromOffset(x, y)
end)
