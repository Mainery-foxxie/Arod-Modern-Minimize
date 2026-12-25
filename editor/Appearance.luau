-- Settings for the Modern demo. Only an explicit Save updates a stored theme.
local Http = game:GetService('HttpService')
local Assets = game:GetService('AssetService')
local Input = game:GetService('UserInputService')
local Run = game:GetService('RunService')
local Gui = game:GetService('GuiService')
local Gif = require(game:GetService('ReplicatedStorage'):WaitForChild('ReopenGif'))
local white = Color3.new(1,1,1)
local offset = UDim2.fromOffset
local full = UDim2.fromScale(1,1)
local center = Vector2.new(.5,.5)
local fonts = {'Gotham','BuilderSans','SourceSans','Roboto','Nunito','Ubuntu','Arial','RobotoMono'}
local fontNames,faces,aliases={},{},{}
do
    local service=game:GetService('TextService')
    local families,listed={},{}
    local function include(family)
        if not table.find(families,family) then table.insert(families,family) end
    end
    local function add(name,face,alias)
        if faces[name] then return end
        table.insert(fontNames,name)
        faces[name]=face
        aliases[name]=(name..' '..alias):lower():gsub('%s','')
    end
    for _,item in Enum.Font:GetEnumItems() do
        if item==Enum.Font.Unknown then continue end
        local face=Font.fromEnum(item)
        include(face.Family)
        add(item.Name,face,face.Family:match('([^/]+)%.json$') or '')
    end
    -- These bundled families also have faces without a legacy Enum.Font entry.
    for _,name in {'BuilderExtended','BuilderMono','Montserrat','LegacyArimo','NotoSansCJKFallback'} do
        include(Font.fromName(name).Family)
    end
    for _,family in families do
        local ok,info=pcall(service.GetFamilyInfoAsync,service,family)
        if not ok or listed[info.Name] then continue end
        listed[info.Name]=true
        for _,style in info.Faces do
            local key=info.Name..' '..style.Name
            local found=false
            for _,name in fontNames do
                local f=faces[name]
                if f.Family==family and f.Weight==style.Weight and f.Style==style.Style then
                    aliases[name]..=key:lower():gsub('%s','')
                    found=true
                end
            end
            if not found then add(key,Font.new(family,style.Weight,style.Style),family:match('([^/]+)%.json$') or '') end
        end
    end
    table.sort(fontNames)
end
local roles = {
    {'BG','Background','Main window'}, {'SURFACE','Surface','Panels and rows'},
    {'TEXT','Foreground','Primary text'}, {'BORDER','Border','Dividers and outlines'},
    {'ACCENT','Accent','Highlights and controls'}, {'ACCENT_DIM','Accent glow','Glow and avatar tint'},
    {'DANGER','Danger','Errors and delete actions'}, {'WARNING','Warning','Limits and cautions'},
    {'SUCCESS','Success','Saved and confirmed actions'},
    {'SURFACE2','Button fill','Raised controls and selection backgrounds'},
    {'TEXT_DIM','Secondary text','Hints, placeholders and inactive icons'},
    {'SIDEBAR','Navbar','Main navigation background','BG'},
    {'INPUT','Input fill','Settings text fields','BG'},
    {'DIVIDER','Divider','Lines between settings','BORDER'},
    {'TRACK','Slider track','Unfilled slider rails','BORDER'},
    {'THUMB','Slider thumb','Slider handles','TEXT'},
    {'SCROLLBAR','Scrollbar','Settings and navigation scrollbars','ACCENT'},
}
local inherits={}
for _,role in roles do inherits[role[1]]=role[4] end
local sizing = {
    {'ControlHeightSmall','Control height (small)','Compact fields and swatches'},
    {'ControlHeightMedium','Control height (medium)','Standard buttons and inputs'},
    {'ControlHeightLarge','Control height (large)','Primary actions and tab bars'},
    {'RadiusSmall','Radius (small)','Compact controls and inputs'},
    {'RadiusMedium','Radius (medium)','Buttons and menus'},
    {'RadiusLarge','Radius (large)','Panels and cards'},
}
local timing = {
    {'FastDuration','Fast motion duration','Hover and press feedback'},
    {'BaseDuration','Base motion duration','Menus, panels and tabs'},
    {'SlowDuration','Slow motion duration','Long transitions and gear turns'},
    {'StandardEasing','Standard easing','Fast and base transitions'},
    {'SoftEasing','Soft easing','Gentler, longer transitions'},
}
local gif=script:FindFirstChild('GIF')
local defaults = {
    Background=gif and 'GIF' or 'Ember', Image='', Video='', PanelOpacity=10, GuiTransparency=0, BackgroundStrength=42, BackgroundBlur=0, BackgroundSaturation=200,
    EnableAnimations=true, AnimationSpeed=1, AnimationStyle='Snappy', ButtonSound='Off',
    MusicSource='File', MusicTrack='', MusicLibrary={}, MusicVolume=50, MusicOnlyFocused=false, MusicTitlebarVisualizer=true,
    InterfaceGrid=false, AppFont='Gotham', ColorfulIcons=true, IconColorShift=0,
    ShowAccountProfile=false, ShowNavigationArrows=true, ReopenIconShape='Rounded', ReopenImage=Gif.bundled, WindowCornerRadius=24, WindowBorderThickness=1,
    BackgroundZoom=100, BackgroundX=50, BackgroundY=50, PauseWhileTyping=false, PauseWhenUnfocused=false,
    WindowOpacity=100, SolidWhenFocused=false, WindowBorderColor='', RainbowBorder=false, PanelDepth=2, NavigationStyle='Tab bar', TopBarStyle='Icon + Label', NavbarPosition='Left',
    CustomCursor=false, CursorSize=20, CursorColor='', CursorOpacity=100, CursorEffect='Glow', CursorImage='', CursorCentered=false, CursorBlurry=false,
    ControlHeightSmall=28, ControlHeightMedium=34, ControlHeightLarge=40,
    RadiusSmall=8, RadiusMedium=10, RadiusLarge=14,
    FastDuration=120, BaseDuration=180, SlowDuration=280,
    StandardEasing='cubic-bezier(0.16, 1, 0.3, 1)', SoftEasing='cubic-bezier(0.22, 1, 0.36, 1)',
}
for _,role in roles do defaults[role[1]]='' end
local limits = {
    MusicVolume={0,100},
    PanelOpacity={0,100}, GuiTransparency={0,100}, BackgroundStrength={0,100}, BackgroundBlur={0,24}, BackgroundSaturation={0,200},
    BackgroundZoom={100,300}, BackgroundX={0,100}, BackgroundY={0,100}, WindowOpacity={10,100},
    AnimationSpeed={.5,2,.1}, IconColorShift={0,360}, WindowCornerRadius={0,24}, WindowBorderThickness={0,6}, PanelDepth={0,4,.05},
    CursorSize={12,64}, CursorOpacity={10,100},
    ControlHeightSmall={22,40}, ControlHeightMedium={26,48}, ControlHeightLarge={32,64},
    RadiusSmall={0,16}, RadiusMedium={0,20}, RadiusLarge={0,28},
    FastDuration={0,500,10}, BaseDuration={0,750,10}, SlowDuration={0,1000,10},
}
local choices = {
    MusicSource={'File','URL'},
    Background={'None','Theme','Arod','Ember','Image','Video'}, AppFont=fontNames, AnimationStyle={'Smooth','Snappy','Minimal'},
    ButtonSound={'Off','Tick','Soft'}, NavigationStyle={'Page switcher','Tab bar'}, TopBarStyle={'Icon only','Icon + Label'},
    NavbarPosition={'Top','Bottom','Left','Right'}, ReopenIconShape={'Square','Rounded','Circle'},
}
if gif then table.insert(choices.Background,'GIF') end
-- Music and account visibility belong to the control profile, even though their widgets are here.
local preferenceKeys={'MusicSource','MusicTrack','MusicLibrary','MusicVolume','MusicOnlyFocused','MusicTitlebarVisualizer','ShowAccountProfile'}
local function variableName(key)
    return '--'..(key=='TEXT' and 'fg' or key:gsub('(%l)(%u)','%1-%2'):gsub('_','-'):lower())
end
local function unitOf(key)
    if key:match('Duration$') then return 'ms' end
    if key=='AnimationSpeed' then return '×' end
    if key=='IconColorShift' then return '°' end
    if key=='BackgroundZoom' or key=='BackgroundX' or key=='BackgroundY' or key=='MusicVolume' then return '%' end
    if key:match('Opacity$') or key:match('Transparency$') or key=='BackgroundStrength' or key=='BackgroundSaturation' then return '%' end
    return 'px'
end
local function mediaSource(ui,key,value)
    if key=='ReopenImage' then return Gif.source(value) or ui.MediaId(value,'Image') or ui.MediaId(value,'GIF') end
    if key=='Image' then return ui.MediaId(value,'Image') or ui.MediaId(value,'GIF') end
    return ui.MediaId(value,key=='CursorImage' and 'Image' or key)
end

local function valid(data, ui)
    if type(data)~='table' then return false end
    local tracks={}
    for key,v in data do
        if defaults[key]==nil or type(v)~=type(defaults[key]) then return false end
        local range=limits[key]
        if range then
            if not (v>=range[1] and v<=range[2]) or math.abs(v/(range[3] or 1)-math.round(v/(range[3] or 1)))>.00001 then return false end
        elseif choices[key] then
            if not table.find(choices[key],v) then return false end
        elseif key=='MusicLibrary' then
            if #v>8 then return false end
            local count=0
            for i,track in v do
                count+=1
                if type(i)~='number' or i%1~=0 or i<1 or i>#v or type(track)~='table' then return false end
                if type(track.id)~='string' or ui.MediaId(track.id,'Audio')~=track.id or tracks[track.id] then return false end
                if type(track.name)~='string' or #track.name>64 or not track.name:find('%S') or track.name:find('%c') then return false end
                for field in track do if field~='name' and field~='id' then return false end end
                tracks[track.id]=true
            end
            if count~=#v then return false end
        elseif key=='MusicTrack' then continue
        elseif key=='ReopenImage' and Gif.source(v) then continue
        elseif key=='Image' or key=='Video' or key=='CursorImage' or key=='ReopenImage' then
            if v~='' and mediaSource(ui,key,v)~=v then return false end
        elseif key=='StandardEasing' or key=='SoftEasing' then
            if not ui.Curve(v) then return false end
        elseif type(v)=='string' and v~='' and not v:match('^#%x%x%x%x%x%x$') then return false end
    end
    if data.MusicTrack and data.MusicTrack~='' and not tracks[data.MusicTrack] then return false end
    return (data.Background~='Image' and data.Background~='Video') or (data[data.Background] or '')~=''
end

local function make(parent,class,name,pos,size,color)
    local obj=Instance.new(class)
    obj.Name,obj.Position,obj.Size=name,pos,size
    obj.BackgroundTransparency,obj.BorderSizePixel=color and 0 or 1,0
    if color then obj.BackgroundColor3=color end
    if obj:IsA('GuiButton') then obj.Text=''; obj.AutoButtonColor=false end
    obj.Parent=parent
    return obj
end
local function round(obj,r)
    local c=Instance.new('UICorner',obj)
    c.CornerRadius=UDim.new(0,r)
    return c
end
local function outline(obj,color,width)
    local stroke=Instance.new('UIStroke',obj)
    stroke.Color,stroke.Thickness,stroke.ApplyStrokeMode=color,width or 1,Enum.ApplyStrokeMode.Border
    return stroke
end
local function text(parent,name,value,pos,size,color,px,bold)
    local t=make(parent,'TextLabel',name,pos,size)
    t.Text,t.TextSize,t.Font=value,px or 12,bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
    t.TextColor3,t.TextXAlignment,t.TextTruncate=color,Enum.TextXAlignment.Left,Enum.TextTruncate.AtEnd
    return t
end
local function stack(parent,name,gap)
    local f=make(parent,'Frame',name,UDim2.new(),UDim2.new(1,0,0,0))
    local l=Instance.new('UIListLayout',f)
    l.SortOrder,l.Padding=Enum.SortOrder.LayoutOrder,UDim.new(0,gap or 0)
    l:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function() f.Size=UDim2.new(1,0,0,l.AbsoluteContentSize.Y) end)
    return f
end
local function row(parent,name,h,class,color)
    return make(parent,class or 'Frame',name,UDim2.new(),UDim2.new(1,0,0,h),color)
end
local function gradient(obj)
    local g=Instance.new('UIGradient',obj)
    local stops={}
    for i=0,6 do table.insert(stops,ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,.74,1))) end
    g.Color=ColorSequence.new(stops)
    return g
end

-- Keep the editor readable even while the user is trying low-contrast colors.
local ink=Color3.fromHex('F5F6F9')
local muted=Color3.fromHex('B0B5C2')
local card=Color3.fromHex('23262E')
local lineColor=Color3.fromHex('3B3F4B')
local base=Color3.fromHex('16181E')
local highlight=Color3.fromHex('B7A4FF')
local function glyph(ui,parent,kind,x,color)
    local icon=ui.Icon(parent,kind,x,color)
    icon:SetAttribute('KeepColor',true)
    return icon
end

local function sidebarSearch(ui,frame,items)
    local sidebar=frame.Sidebar
    local input=sidebar.TextBox
    local colors=ui.Colors
    input:SetAttribute('SearchAll',true)
    input:SetAttribute('PanelFill',true)
    input.TextSize,input.TextXAlignment=12,Enum.TextXAlignment.Left
    local padding=Instance.new('UIPadding',input)
    local clear=make(sidebar,'TextButton','ClearSearch',UDim2.new(),UDim2.new())
    clear.ZIndex=input.ZIndex+2
    local cross=glyph(ui,clear,'close',0,colors.TEXT_DIM)
    cross.AnchorPoint,cross.Position=center,UDim2.fromScale(.5,.5)
    Instance.new('UIScale',cross).Scale=.7
    local panel=make(frame,'Frame','SearchResults',UDim2.new(),UDim2.new(),colors.SURFACE)
    panel.Visible,panel.Active,panel.ZIndex=false,true,20
    round(panel,10); outline(panel,colors.BORDER)
    local shadow=Instance.new('UIShadow',panel)
    shadow.Offset,shadow.BlurRadius,shadow.Transparency=offset(0,5),UDim.new(0,14),.55
    local list=make(panel,'ScrollingFrame','List',offset(5,5),UDim2.new(1,-10,1,-10))
    list:SetAttribute('Menu',true)
    list.ScrollingDirection,list.ScrollBarThickness=Enum.ScrollingDirection.Y,3
    list.ScrollBarImageColor3,list.VerticalScrollBarInset=colors.ACCENT,Enum.ScrollBarInset.ScrollBar
    Instance.new('UIListLayout',list).SortOrder=Enum.SortOrder.LayoutOrder
    local empty=text(panel,'Empty','No matches. Try opacity, sound or border.',offset(11,0),UDim2.new(1,-22,1,0),colors.TEXT_DIM,12)
    local buttons,found={},{}
    local function choose(index)
        local match=found[index]
        if not panel.Visible or not match then return end
        input.Text=''
        input:ReleaseFocus()
        match.jump()
    end
    for i=1,12 do
        local b=make(list,'TextButton','Result'..i,UDim2.new(),UDim2.new(1,0,0,42),colors.SURFACE2)
        b.BackgroundTransparency,b.LayoutOrder=1,i
        round(b,6)
        text(b,'Caption','',offset(9,4),UDim2.new(1,-38,0,18),colors.TEXT,13,true)
        text(b,'Path','',offset(9,22),UDim2.new(1,-38,0,16),colors.TEXT_DIM,11)
        local arrow=glyph(ui,b,'chevron',0,colors.ACCENT)
        arrow.AnchorPoint,arrow.Position,arrow.Rotation=center,UDim2.new(1,-14,.5,0),-90
        Instance.new('UIScale',arrow).Scale=.65
        b.MouseEnter:Connect(function() ui.Tween(b,'Fast',{BackgroundTransparency=0}) end)
        b.MouseLeave:Connect(function() ui.Tween(b,'Fast',{BackgroundTransparency=1}) end)
        b.Activated:Connect(function() choose(i) end)
        buttons[i]=b
    end
    local function place()
        local size=input.AbsoluteSize
        clear.Position,clear.Size=input.Position+offset(size.X-30,0),offset(30,size.Y)
        if not panel.Visible then return end
        local p=input.AbsolutePosition-frame.AbsolutePosition
        local screen=frame.AbsoluteSize
        local h=buttons[1].Size.Y.Offset
        local above,below=p.Y-54,screen.Y-p.Y-size.Y-14
        local rows=math.min(5,math.max(1,#found),math.max(1,math.floor((math.max(above,below)-10)/h)))
        local w,height=math.clamp(screen.X-20,1,266),rows*h+10
        local x=p.X>screen.X/2 and p.X+size.X-w or p.X
        local y=below>=height or below>=above and p.Y<54
        panel.Position=offset(math.clamp(x,6,math.max(6,screen.X-w-6)),math.clamp(y and p.Y+size.Y+6 or p.Y-height-6,6,math.max(6,screen.Y-height-6)))
        panel.Size=offset(w,height)
    end
    local function refresh()
        local typed=input.Text~=''
        clear.Visible=typed
        padding.PaddingLeft,padding.PaddingRight=UDim.new(0,typed and 9 or 30),UDim.new(0,typed and 31 or 8)
        found=ui.SearchFilter(input.Text,items,12)
        panel.Visible=frame.Visible and input.Text:find('%S')~=nil
        if not panel.Visible then return end
        local h=Input.PreferredInput==Enum.PreferredInput.Touch and 46 or 42
        empty.Visible,list.Visible=#found==0,#found>0
        list.CanvasSize,list.CanvasPosition=offset(0,#found*h),Vector2.zero
        for i,b in buttons do
            local result=found[i]
            b.Visible=result~=nil
            if result then
                b.Size=UDim2.new(1,0,0,h)
                b.Caption.Text,b.Path.Text=result.name,result.path
            end
        end
        place()
    end
    clear.Activated:Connect(function() input.Text=''; input:CaptureFocus() end)
    input:GetPropertyChangedSignal('Text'):Connect(refresh)
    for _,key in {'AbsoluteSize','AbsolutePosition'} do input:GetPropertyChangedSignal(key):Connect(place) end
    frame:GetPropertyChangedSignal('Visible'):Connect(function() if not frame.Visible then panel.Visible=false end end)
    input.Focused:Connect(function() input.UIStroke.Color=colors.ACCENT; refresh() end)
    input.FocusLost:Connect(function(enter) input.UIStroke.Color=colors.BORDER; if enter then choose(1) end end)
    local conn=Input.InputBegan:Connect(function(event)
        if not panel.Visible then return end
        if event.KeyCode==Enum.KeyCode.Escape or event.KeyCode==Enum.KeyCode.ButtonB then
            panel.Visible=false; input:ReleaseFocus()
        elseif event.UserInputType==Enum.UserInputType.MouseButton1 or event.UserInputType==Enum.UserInputType.Touch then
            local function within(obj)
                local delta=Vector2.new(event.Position.X,event.Position.Y)-obj.AbsolutePosition
                local size=obj.AbsoluteSize
                return delta.X>=0 and delta.Y>=0 and delta.X<size.X and delta.Y<size.Y
            end
            if not within(input) and not within(panel) then panel.Visible=false end
        end
    end)
    frame.Destroying:Once(function() conn:Disconnect() end)
    refresh(); place()
end

local function dialog(frame,ui,name,caption,width,height)
    local overlay=make(frame.Parent,'TextButton',name,UDim2.new(),full,Color3.new())
    overlay.Visible,overlay.ZIndex,overlay.BackgroundTransparency=false,9600,.39
    local panel=make(overlay,'TextButton','Panel',UDim2.fromScale(.5,.5),UDim2.new(1,-20,1,-16),base)
    panel.AnchorPoint=center
    Instance.new('UISizeConstraint',panel).MaxSize=Vector2.new(width,height)
    round(panel,14); outline(panel,lineColor)
    local shadow=Instance.new('UIShadow',panel)
    shadow.Offset,shadow.BlurRadius,shadow.Transparency=offset(0,10),UDim.new(0,24),.55
    local logo=glyph(ui,panel,name=='ThemeEditor' and 'palette' or 'book',16,highlight)
    logo.Position=offset(16,14)
    local title=text(panel,'Heading',caption,offset(44,0),UDim2.new(1,-100,0,46),ink,16,true)
    local close=make(panel,'TextButton','Close',UDim2.new(1,-46,0,0),offset(44,44))
    glyph(ui,close,'close',13,muted)
    make(panel,'Frame','Rule',offset(0,45),UDim2.new(1,0,0,1),lineColor).BackgroundTransparency=.46
    local list=make(panel,'ScrollingFrame','List',offset(14,52),UDim2.new(1,-28,1,-64))
    list.ScrollingDirection,list.ScrollBarThickness,list.ScrollBarImageColor3=Enum.ScrollingDirection.Y,4,muted
    list.CanvasSize=UDim2.new()
    local flow=Instance.new('UIListLayout',list)
    flow.SortOrder,flow.Padding=Enum.SortOrder.LayoutOrder,UDim.new(0,6)
    flow:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
        list.CanvasSize=offset(0,flow.AbsoluteContentSize.Y+4)
    end)
    frame.Destroying:Once(function() overlay:Destroy() end)
    return overlay,panel,list,title
end

local function reference(frame,ui,root,prefs,show)
    local overlay,panel,list=dialog(frame,ui,'CustomizationReference','Customization reference',756,548)
    local categories=make(panel,'ScrollingFrame','Categories',offset(10,58),UDim2.new(0,156,1,-70))
    categories.CanvasSize,categories.AutomaticCanvasSize=UDim2.new(),Enum.AutomaticSize.Y
    categories.ScrollBarThickness,categories.ScrollBarImageColor3=3,lineColor
    local nav=Instance.new('UIListLayout',categories)
    nav.SortOrder,nav.Padding=Enum.SortOrder.LayoutOrder,UDim.new(0,4)
    local divider=make(panel,'Frame','Divider',offset(175,46),UDim2.new(0,1,1,-46),lineColor)
    divider.BackgroundTransparency=.5
    local search=make(panel,'TextBox','Search',offset(190,58),UDim2.new(1,-350,0,38),card)
    search.Text,search.PlaceholderText,search.ClearTextOnFocus='','Search settings or variables',false
    search.Font,search.TextSize,search.TextColor3,search.PlaceholderColor3=Enum.Font.GothamMedium,13,ink,muted
    search.TextXAlignment,search.ClipsDescendants=Enum.TextXAlignment.Left,true
    Instance.new('UIPadding',search).PaddingLeft=UDim.new(0,35)
    glyph(ui,search,'search',-25,muted)
    round(search,8)
    local toggle=make(panel,'TextButton','ShowAdvanced',UDim2.new(1,-154,0,55),offset(146,44))
    local check=make(toggle,'Frame','Box',offset(6,13),offset(18,18),card)
    round(check,5); outline(check,muted)
    local tick=ui.Icon(check,'check',0,ink)
    tick.Visible=false; tick:SetAttribute('KeepColor',true)
    text(toggle,'Caption','Show advanced',offset(33,0),UDim2.new(1,-34,1,0),ink,12)
    local info=text(panel,'Hint','',offset(190,98),UDim2.new(1,-202,0,24),muted,12)
    local function fit()
        local narrow=panel.AbsoluteSize.X<625
        local left,top=narrow and 12 or 190,narrow and 104 or 58
        categories.Position=offset(10,narrow and 51 or 58)
        categories.Size=narrow and UDim2.new(1,-20,0,48) or UDim2.new(0,156,1,-70)
        nav.FillDirection=narrow and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
        categories.AutomaticCanvasSize=narrow and Enum.AutomaticSize.X or Enum.AutomaticSize.Y
        categories.ScrollingDirection=narrow and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
        divider.Visible=not narrow
        search.Position,search.Size=offset(left,top),UDim2.new(1,-left-160,0,38)
        search.PlaceholderText=narrow and 'Search' or 'Search settings or variables'
        toggle.Position=UDim2.new(1,-154,0,top-3)
        info.Position,info.Size=offset(left,top+40),UDim2.new(1,-left-10,0,24)
        list.Position,list.Size=offset(left,top+66),UDim2.new(1,-left-9,1,-top-74)
    end
    panel:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
    fit()
    local all: {{[string]: any}}={}
    local function group(name,items,advanced)
        local section={name=name,items=items,advanced=advanced}
        table.insert(all,section)
    end
    group('Colors',roles)
    group('Typography',{{'AppFont','App font','The interface font. Code stays monospaced.'}})
    group('Window',{{'ShowAccountProfile','Account profile visibility','Off when Hide account profile is on. Controls whether the sidebar shows your name and avatar.'},'ShowNavigationArrows',
        'WindowOpacity','SolidWhenFocused',
        {'ReopenIconShape','Reopen icon shape','Shape of the floating button shown when you close Arod.'},
        {'ReopenImage','Reopen image','Roblox image ID or direct Discord, GIPHY, Tenor or Imgur GIF link.'}})
    group('Cursor',{'CustomCursor','CursorSize','CursorColor','CursorOpacity','CursorEffect','CursorImage','CursorCentered','CursorBlurry'})
    group('Interface',{'InterfaceGrid','ColorfulIcons','IconColorShift'})
    group('Layout',{'WindowCornerRadius','WindowBorderThickness','PanelDepth','WindowBorderColor','RainbowBorder',table.unpack(sizing)})
    group('Motion',timing,true)
    group('Animations',{'EnableAnimations','AnimationSpeed','AnimationStyle','ButtonSound'})
    group('Music',{{'MusicSource','Music source','Choose a saved track or add a Roblox audio ID.'},'MusicVolume','MusicOnlyFocused','MusicTitlebarVisualizer'})
    group('Background',{{'Background','Background','Selecting a theme applies its artwork or color. Choose GIF to bring back the lanterns.'},{'Image','Image ID','Image filtering needs permission to edit the asset.'},{'Video','Video ID','Use a Roblox video uploaded through Asset Manager.'},'PanelOpacity','GuiTransparency','BackgroundStrength','BackgroundBlur','BackgroundSaturation',
        'BackgroundZoom','BackgroundX','BackgroundY','PauseWhileTyping','PauseWhenUnfocused'})
    group('Navigation',{'NavbarPosition',{'NavigationStyle','Navigation style','Switch between settings pages with a menu or tabs.'},{'TopBarStyle','Top bar style','Show icons alone or with the page names.'}})
    local function describe(key,v,def)
        if key=='PanelDepth' then return math.round(v*100)..'%' end
        if v=='' then
            local effective=ui.Colors[inherits[key] or key] or (key=='WindowBorderColor' and ui.Colors.BORDER) or (key=='CursorColor' and white)
            if effective then return def and 'Theme default' or '#'..effective:ToHex():upper() end
            return 'None'
        end
        if type(v)=='boolean' then return v and 'On' or 'Off' end
        return type(v)=='number' and tostring(v)..unitOf(key) or v
    end
    local function selectable(parent,key,value,i)
        local left=(i-1)/3
        local x=12-(i-1)*6
        text(parent,key..'Label',key,UDim2.new(left,x,0,57),UDim2.new(1/3,-14,0,18),muted,11)
        local box=make(parent,'TextBox',key,UDim2.new(left,x,0,77),UDim2.new(1/3,-37,0,31),base)
        box.Text,box.Font,box.TextSize,box.TextColor3=value,Enum.Font.Code,13,ink
        box.TextEditable,box.ClearTextOnFocus,box.TextXAlignment=false,false,Enum.TextXAlignment.Left
        box.ClipsDescendants,box.TextTruncate=true,Enum.TextTruncate.AtEnd
        Instance.new('UIPadding',box).PaddingLeft=UDim.new(0,7)
        round(box,6)
        local copy=make(parent,'TextButton','Copy'..key,UDim2.new(left+1/3,x-42,0,77),offset(30,31),base)
        round(copy,6)
        local icon=glyph(ui,copy,'copy',6,muted)
        Instance.new('UIScale',icon).Scale=.8
        local function selectValue()
            box.TextTruncate=Enum.TextTruncate.None
            box.CursorPosition,box.SelectionStart=#box.Text+1,1
            info.Text=Input.PreferredInput==Enum.PreferredInput.Touch and 'Hold the selection, then tap Copy.' or 'Selected. Press Ctrl+C or Cmd+C to copy.'
        end
        copy.Activated:Connect(function()
            if ui.Copy(box.Text) then info.Text='Copied '..key..'.'; return end
            box:CaptureFocus(); selectValue()
        end)
        box.Focused:Connect(function()
            task.defer(function() if box:IsFocused() then selectValue() end end)
        end)
        box.FocusLost:Connect(function() box.TextTruncate=Enum.TextTruncate.AtEnd end)
        return box
    end
    local selected,filter
    local icons={All='grid',Colors='palette',Typography='edit',Window='monitor',Cursor='cursor',Layout='settings',Interface='grid',Motion='pulse',Animations='spark',Background='photo',Navigation='configs',Music='music'}
    local function tab(name)
        local b=make(categories,'TextButton',name,UDim2.new(),offset(150,42),card)
        round(b,8)
        glyph(ui,b,icons[name],11,muted)
        text(b,'Caption',name=='All' and 'All settings' or name,offset(37,0),UDim2.new(1,-40,1,0),ink,13)
        b.Activated:Connect(function()
            selected=name
            search.Text=''
            filter()
        end)
        return b
    end
    tab('All')
    for _,section in all do section.tab=tab(section.name) end
    local function build()
        for _,section in all do
            section.heading=row(list,'Category',26,'TextLabel')
            local heading=section.heading
            heading.TextColor3,heading.TextSize,heading.Font,heading.TextXAlignment=muted,11,Enum.Font.GothamBold,Enum.TextXAlignment.Left
            section.rows={}
            for index,item in section.items do
                local key,caption,desc
                if type(item)=='table' then key,caption,desc=table.unpack(item) else
                    key=item
                    local control=root:FindFirstChild(key,true)
                    caption,desc=control.Label.Text,control.Description.Text
                end
                local variable=variableName(key)
                local r=row(list,key,120,'Frame',card)
                r.Size=UDim2.new(1,-8,0,120); round(r,10)
                local left=12
                if ui.Colors[key] or inherits[key] or key=='WindowBorderColor' or key=='CursorColor' then
                    local swatch=make(r,'Frame','Swatch',offset(13,13),offset(30,30),ink)
                    round(swatch,8); outline(swatch,lineColor)
                    left=54
                end
                text(r,'Title',caption,offset(left,8),UDim2.new(.66,-left,0,20),ink,14,true)
                local id=text(r,'Key',key,UDim2.new(.66,0,0,8),UDim2.new(.34,-12,0,20),highlight,13)
                id.Font,id.TextXAlignment=Enum.Font.Code,Enum.TextXAlignment.Right
                text(r,'Description',desc,offset(left,28),UDim2.new(1,-left-10,0,20),muted,12)
                selectable(r,'Variable',variable,1)
                selectable(r,'Current','',2)
                selectable(r,'Default',describe(key,defaults[key],true),3)
                local keywords=table.concat({key,caption,desc,variable,section.name},' '):lower()
                local advanced=section.name=='Colors' and index>9 or section.name=='Layout' and index>5
                table.insert(section.rows,{card=r,index=keywords,advanced=advanced})
            end
        end
    end
    filter=function()
        local query=search.Text:lower()
        local total=0
        if not tick.Visible and selected=='Motion' then selected='All' end
        for _,b in categories:GetChildren() do
            if not b:IsA('TextButton') then continue end
            b.BackgroundTransparency=b.Name==selected and 0 or 1
            b.Caption.TextColor3=b.Name==selected and ink or muted
            ui.Tint(b.Symbol,b.Name==selected and highlight or muted,true)
        end
        for _,section in all do
            section.tab.Visible=tick.Visible or not section.advanced
            local count=0
            for _,data in section.rows do
                local r=data.card
                r.Visible=section.tab.Visible and (tick.Visible or not data.advanced) and (selected=='All' or selected==section.name) and data.index:find(query,1,true)~=nil
                if r.Visible then
                    count+=1; r.Current.Text=describe(r.Name,prefs()[r.Name])
                    if r:FindFirstChild('Swatch') then r.Swatch.BackgroundColor3=Color3.fromHex(r.Current.Text:sub(2)) end
                end
            end
            section.heading.Visible=count>0
            section.heading.Text=section.name:upper()..'   '..count
            total+=count
        end
        list.CanvasPosition=Vector2.zero
        info.Text=total==0 and 'No matches. Try Show advanced.' or total..(total==1 and ' setting' or ' settings')..'   ·   Select a value to copy it.'
    end
    search:GetPropertyChangedSignal('Text'):Connect(function()
        if search.Text~='' then selected='All' end
        if all[1].heading then filter() end
    end)
    toggle.Activated:Connect(function() tick.Visible=not tick.Visible; filter() end)
    return function()
        if not all[1].heading then build() end
        selected='All'; categories.CanvasPosition=Vector2.zero
        search.Text=''; filter()
        show(overlay); fit()
    end
end

local starters={
    -- Window, surface, controls, text, secondary text, accent.
    {'Midnight','101824','19263A','253650','EFF6FF','ADBDD5','77B9FF'},
    {'Iris','171326','29223F','392F54','F5F0FF','C4B8DD','C6ABFF'},
    {'Pine','0D1B18','162C25','203F35','EFFDF7','AFCCC1','68E2B1'},
    {'Rose','211319','38202B','492E3B','FFF0F5','DABBC9','FF93B7'},
    {'Amber','1D1710','30261A','413222','FFF6E5','D1C1AB','FFBD65'},
    {'Day','EFF2F7','FFFFFF','DDE6F3','152035','4C5E78','2058C5'},
}

local function livePreview(panel,ui)
    local preview=make(panel,'Frame','LivePreview',UDim2.new(),offset(282,180),base)
    preview.AnchorPoint=center
    round(preview,11)
    local rim=outline(preview,lineColor)
    local scale=Instance.new('UIScale',preview)
    local top=make(preview,'Frame','Header',offset(0,0),offset(282,36))
    local logo=glyph(ui,top,'orbit',11,highlight)
    local title=text(top,'NameLabel','Arod',offset(36,0),offset(176,36),ink,13,true)
    local dots={}
    for i=1,3 do
        local dot=make(top,'Frame','Dot',offset(229+i*12,15),offset(6,6),muted)
        round(dot,3); table.insert(dots,dot)
    end
    local rule=make(preview,'Frame','Rule',offset(0,36),offset(282,1),lineColor)
    local sidebar=make(preview,'Frame','Sidebar',offset(8,47),offset(83,123))
    local selected=make(sidebar,'Frame','Main',UDim2.new(),offset(83,30),card)
    round(selected,7)
    local home=glyph(ui,selected,'house',8,ink)
    local main=text(selected,'Caption','Main',offset(32,0),offset(47,30),ink,12,true)
    local settings=text(sidebar,'Settings','Settings',offset(31,34),offset(51,30),muted,11)
    local gear=glyph(ui,sidebar,'gear',8,muted); gear.Position=offset(8,40)
    local titleLabel=text(preview,'Section','Controls',offset(102,45),offset(165,22),ink,13,true)
    local toggle=make(preview,'TextButton','Notifications',offset(101,71),offset(171,40),card)
    round(toggle,8)
    local label=text(toggle,'Label','Notifications',offset(10,0),offset(108,40),ink,12)
    local paint=ui.Switch(toggle,true)
    local enabled=true
    toggle.Activated:Connect(function() enabled=not enabled; paint(enabled,true) end)
    local slider=make(preview,'Frame','Volume',offset(101,118),offset(171,51),card)
    round(slider,8)
    local volume=text(slider,'Label','Volume',offset(10,5),offset(80,18),ink,12)
    local value=make(slider,'TextBox','Value',offset(123,3),offset(38,22))
    value.Font,value.TextSize,value.ClearTextOnFocus=Enum.Font.GothamBold,12,false
    local track=make(slider,'Frame','Track',offset(12,33),offset(147,4),lineColor)
    local fill=make(track,'Frame','Fill',UDim2.new(),full,highlight)
    local thumb=make(track,'Frame','Thumb',UDim2.new(),offset(11,11),ink)
    thumb.AnchorPoint=center
    round(track,2); round(fill,2); round(thumb,6)
    ui.Slider(track,fill,thumb,value,0,100,65,nil)
    local function paintPreview(name)
        local c=ui.Colors
        title.Text=name~='' and name or 'Arod'
        preview.BackgroundColor3,rim.Color,rule.BackgroundColor3=c.BG,c.BORDER,c.BORDER
        selected.BackgroundColor3,toggle.BackgroundColor3,slider.BackgroundColor3=c.SURFACE2,c.SURFACE,c.SURFACE
        for _,l in {title,titleLabel,label,volume} do l.TextColor3=c.TEXT end
        main.TextColor3,settings.TextColor3,value.TextColor3=c.ACCENT,c.TEXT_DIM,c.ACCENT
        for _,dot in dots do dot.BackgroundColor3=c.TEXT_DIM end
        ui.Tint(logo,c.ACCENT,true);ui.Tint(home,c.ACCENT,true);ui.Tint(gear,c.TEXT_DIM,true)
        track.BackgroundColor3,fill.BackgroundColor3,thumb.BackgroundColor3=c.BORDER,c.ACCENT,c.TEXT
        paint(enabled,false)
    end
    return preview,scale,paintPreview
end

local function themeEditor(frame,ui,show,openPicker,change,theme,snapshot,restore,store,readTheme,commit)
    local overlay,panel,list,heading=dialog(frame,ui,'ThemeEditor','New theme',728,456)
    local function action(parent,name,caption,pos,size,primary)
        local b=make(parent,'TextButton',name,pos,size,primary and ink or card)
        b.Text,b.TextSize,b.Font,b.TextColor3=caption,13,Enum.Font.GothamBold,primary and card or ink
        b.AutoButtonColor=true
        round(b,9)
        return b
    end
    local preview,scale,redraw=livePreview(panel,ui)
    local divider=make(panel,'Frame','Divider',UDim2.new(),UDim2.new(),lineColor)
    divider.BackgroundTransparency=.48
    local live=text(panel,'PreviewTitle','Live preview',offset(18,58),offset(132,24),ink,14,true)
    local hint=text(panel,'PreviewHint','Try the toggle and slider.',offset(18,82),offset(260,18),muted,12)
    local paletteTitle=text(panel,'PaletteTitle','Starting palette',UDim2.new(),offset(144,22),ink,13,true)
    local paletteName=text(panel,'PaletteName','',UDim2.new(),offset(104,22),muted,12)
    paletteName.TextXAlignment=Enum.TextXAlignment.Right
    local palettes=make(panel,'Frame','Palettes',UDim2.new(),UDim2.new())
    local label=text(panel,'NameLabel','Theme name',UDim2.new(),offset(162,18),muted,12,true)
    local name=make(panel,'TextBox','ThemeName',UDim2.new(),UDim2.new(),card)
    name.Text,name.PlaceholderText,name.ClearTextOnFocus='','Name your theme',false
    name.TextColor3,name.PlaceholderColor3,name.Font,name.TextSize=ink,muted,Enum.Font.GothamMedium,14
    name.TextXAlignment,name.ClipsDescendants=Enum.TextXAlignment.Left,true
    Instance.new('UIPadding',name).PaddingLeft=UDim.new(0,12)
    round(name,8)
    local rail=make(panel,'Frame','Modes',UDim2.new(),UDim2.new(),Color3.fromHex('0F1116'))
    round(rail,10)
    local basic=action(panel,'Basic','Basic',UDim2.new(),UDim2.new(),true)
    local advanced=action(panel,'Advanced','Advanced',UDim2.new(),UDim2.new())
    local cancel=action(panel,'Cancel','Cancel',UDim2.new(),UDim2.new())
    local add=action(panel,'Add','Add theme',UDim2.new(),UDim2.new(),true)
    add.BackgroundColor3=highlight
    local errorText=text(panel,'Error','',UDim2.new(),UDim2.new(),Color3.fromRGB(255,151,160),12)
    errorText.TextXAlignment=Enum.TextXAlignment.Center
    local function fit()
        local w,h=panel.AbsoluteSize.X,panel.AbsoluteSize.Y
        if w<1 or h<1 then return end
        local split=w>=594
        local short=h<402
        local left=split and math.floor(w*.44) or 0
        local x,width=left+14,w-left-28
        local half=math.floor(width/2)
        divider.Visible=split
        divider.Position,divider.Size=offset(left,46),offset(1,h-46)
        live.Visible,hint.Visible=split and not short,split and not short
        paletteTitle.Visible,paletteName.Visible=live.Visible,live.Visible
        local previewWidth=split and left-32 or width
        local previewHeight=split and (short and h-110 or h-245) or h-484
        preview.Visible=previewHeight>=100
        scale.Scale=math.max(.1,math.min(previewWidth/282,previewHeight/180))
        preview.Position=offset(split and left/2 or w/2,(live.Visible and 111 or 52)+previewHeight/2)
        paletteTitle.Position,paletteName.Position=offset(18,h-112),offset(left-121,h-112)
        local paletteY=split and (short and h-54 or h-82) or (preview.Visible and 58+previewHeight or 50)
        palettes.Position,palettes.Size=offset(12,paletteY),offset((split and left or w)-24,48)
        local top=split and 55 or paletteY+54
        label.Visible=split and not short
        label.Position=offset(x+2,top)
        if label.Visible then top+=22 end
        local compact=short and split
        name.Position=offset(x,top)
        name.Size=offset(compact and half-17 or width,38)
        local y=compact and top or top+46
        local start=compact and x+half-10 or x
        local span=x+width-start
        rail.Position,rail.Size=offset(start,y),offset(span,38)
        basic.Position,advanced.Position=offset(start+3,y+3),offset(start+span/2+1,y+3)
        basic.Size,advanced.Size=offset(span/2-4,32),offset(span/2-4,32)
        local reserve=errorText.Text=='' and 61 or 81
        list.Position,list.Size=offset(x,y+47),offset(width+5,math.max(48,h-y-47-reserve))
        cancel.Position,add.Position=offset(x,h-52),offset(x+half+4,h-52)
        cancel.Size,add.Size=offset(half-4,40),offset(width-half-4,40)
        errorText.Position,errorText.Size=offset(x,h-77),offset(width,22)
    end
    panel:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
    errorText:GetPropertyChangedSignal('Text'):Connect(fit)
    local before,editing,invalid,restoreAccent
    local entries={}
    local function mode(extra)
        for _,b in {basic,advanced} do
            local active=(b==advanced)==extra
            b.BackgroundTransparency=active and 0 or 1
            b.BackgroundColor3,b.TextColor3=card,active and ink or muted
        end
        for i,entry in entries do entry.row.Visible=extra or i<=4 end
        list.CanvasPosition=Vector2.zero
    end
    basic.Activated:Connect(function() mode(false) end)
    advanced.Activated:Connect(function() mode(true) end)
    local function refresh()
        for _,entry in entries do
            local color=ui.Colors[entry.key]
            if not entry.hex:IsFocused() and not invalid[entry.key] then entry.hex.Text='#'..color:ToHex():upper() end
            entry.swatch.BackgroundColor3=color
        end
        redraw(name.Text)
    end
    name:GetPropertyChangedSignal('Text'):Connect(function()
        if before then errorText.Text=''; redraw(name.Text) end
    end)
    local function selectPalette(preset)
        paletteName.Text=preset and preset[1] or 'Custom'
        for _,b in palettes:GetChildren() do b.Swatch.UIStroke.Enabled=preset~=nil and preset[1]==b.Name end
        if not preset then return end
        local draft=snapshot()
        local p=draft.appearance
        for i,key in {'BG','SURFACE','SURFACE2','TEXT','TEXT_DIM','ACCENT'} do p[key]='#'..preset[i+1] end
        p.BORDER='#'..Color3.fromHex(preset[3]):Lerp(Color3.fromHex(preset[5]),.2):ToHex():upper()
        p.ACCENT_DIM='#'..Color3.fromHex(preset[2]):Lerp(Color3.fromHex(preset[7]),.35):ToHex():upper()
        p.Background,p.PanelOpacity,p.ColorfulIcons='None',100,false
        invalid={}; errorText.Text=''
        restore(draft); refresh()
    end
    for i,preset in starters do
        local b=make(palettes,'TextButton',preset[1],UDim2.fromScale((i-1)/#starters,0),UDim2.fromScale(1/#starters,1))
        local dot=make(b,'Frame','Swatch',UDim2.fromScale(.5,.5),offset(32,32),white)
        dot.AnchorPoint=center; round(dot,16)
        outline(dot,ink,1.5).BorderOffset=UDim.new(0,3)
        local wash=Instance.new('UIGradient',dot)
        wash.Rotation=45
        local a,bg=Color3.fromHex(preset[7]),Color3.fromHex(preset[4])
        wash.Color=ColorSequence.new({ColorSequenceKeypoint.new(0,a),ColorSequenceKeypoint.new(.52,a),ColorSequenceKeypoint.new(.53,bg),ColorSequenceKeypoint.new(1,bg)})
        b.Activated:Connect(function() selectPalette(preset) end)
    end
    for i,index in {1,2,3,5,4,10,11,6,7,8,9} do
        local key,caption=table.unpack(roles[index])
        if key=='TEXT' then caption='Text' end
        local r=row(list,key,46,'Frame',card)
        r.Size=UDim2.new(1,-6,0,46); round(r,9)
        text(r,'Label',caption,offset(13,0),UDim2.new(1,-180,1,0),ink,13,true)
        local swatch=action(r,'Swatch','',UDim2.new(1,-163,0,6),offset(34,34))
        swatch:SetAttribute('FixedColor','BackgroundColor3')
        outline(swatch,lineColor)
        local hex=make(r,'TextBox','Hex',UDim2.new(1,-122,0,6),offset(85,34),base)
        hex.ClearTextOnFocus,hex.Font,hex.TextSize,hex.TextColor3=false,Enum.Font.Code,15,ink
        hex.ClipsDescendants=true; round(hex,7)
        local reset=make(r,'TextButton','Reset',UDim2.new(1,-35,0,0),offset(35,44))
        ui.Icon(reset,'reset',8,muted):SetAttribute('KeepColor',true)
        table.insert(entries,{row=r,key=key,hex=hex,swatch=swatch})
        local function preview(value)
            invalid[key]=nil
            errorText.Text=''
            change(key,value)
            selectPalette(nil); refresh()
        end
        hex:GetPropertyChangedSignal('Text'):Connect(function()
            if not before or not hex:IsFocused() then return end
            local rgb=hex.Text:match('^%s*#?(%x%x%x%x%x%x)%s*$')
            if rgb then preview('#'..rgb:upper()) else invalid[key]=true end
        end)
        hex.FocusLost:Connect(function()
            if not before then return end
            if invalid[key] then errorText.Text='Enter six hex digits for '..caption..'.'
            else hex.Text='#'..ui.Colors[key]:ToHex():upper() end
        end)
        swatch.Activated:Connect(function() openPicker(swatch,caption,preview) end)
        reset.Activated:Connect(function() preview('') end)
    end
    cancel.Activated:Connect(function() overlay.Visible=false end)
    add.Activated:Connect(function()
        if not before then return end
        local key=next(invalid)
        if key then errorText.Text='Fix the '..key..' color before saving.'; return end
        local value=name.Text:match('^%s*(.-)%s*$')
        if value=='' or #value>32 or value:find('%c') then errorText.Text='Enter a name of 1–32 characters.'; return end
        if value~=editing and store.exists(value) then errorText.Text='That name is taken. Choose another.'; return end
        local ok,reason=commit(value,editing)
        if not ok then errorText.Text=reason; return end
        before,restoreAccent=nil,nil
        overlay.Visible=false
    end)
    overlay:GetPropertyChangedSignal('Visible'):Connect(function()
        if overlay.Visible then fit(); return end
        if before then
            local previous=before
            before=nil
            restore(previous)
            restoreAccent(); restoreAccent=nil
        end
    end)
    return function(existing)
        before,editing,invalid=snapshot(),existing,{}
        restoreAccent=theme:KeepAccentDraft()
        if existing and not restore(readTheme(existing)) then before,restoreAccent=nil,nil; return end
        local n=1
        while store.exists('Custom '..n) do n+=1 end
        heading.Text=existing and 'Edit theme' or 'New theme'
        add.Text=existing and 'Save changes' or 'Add theme'
        name.Text=existing or 'Custom '..n
        errorText.Text=''
        selectPalette(nil); refresh()
        mode(false); show(overlay); fit()
    end
end

-- Two sliding sums keep a blur pass linear in the number of pixels, independent of radius.
local function blurPass(src,dst,lines,length,stride,step,radius)
    local width=radius*2+1
    for line=0,lines-1 do
        local start=line*stride
        for channel=0,3 do
            local base=start+channel
            local sum=0
            for x=-radius,radius do sum+=buffer.readu8(src,base+math.clamp(x,0,length-1)*step) end
            for x=0,length-1 do
                buffer.writeu8(dst,base+x*step,math.round(sum/width))
                sum+=buffer.readu8(src,base+math.min(x+radius+1,length-1)*step)-buffer.readu8(src,base+math.max(x-radius,0)*step)
            end
        end
    end
end
local function filterPixels(src,size,saturation,radius)
    local bytes=buffer.len(src)
    local out=buffer.create(bytes)
    for i=0,bytes-4,4 do
        local r,g,b=buffer.readu8(src,i),buffer.readu8(src,i+1),buffer.readu8(src,i+2)
        local y=.2126*r+.7152*g+.0722*b
        buffer.writeu8(out,i,math.clamp(y+(r-y)*saturation,0,255))
        buffer.writeu8(out,i+1,math.clamp(y+(g-y)*saturation,0,255))
        buffer.writeu8(out,i+2,math.clamp(y+(b-y)*saturation,0,255))
        buffer.writeu8(out,i+3,buffer.readu8(src,i+3))
    end
    if radius>0 then
        local tmp=buffer.create(bytes)
        blurPass(out,tmp,size.Y,size.X,size.X*4,4,radius)
        blurPass(tmp,out,size.X,size.Y,4,size.X*4,radius)
    end
    return out
end

local function themeGallery(lib,palette,theme,optionMenu,selectTheme,createTheme,openSaved,artReady)
    local ui=lib.UI
    local colors=ui.Colors
    local categories=theme.categories
    local current=categories[1]
    local choices,tiles={},{}
    local heading=text(palette,'Heading','Theme',offset(6,2),UDim2.new(1,-210,0,20),colors.TEXT,14,true)
    local active=text(palette,'Active','',offset(6,22),UDim2.new(1,-210,0,19),colors.TEXT_DIM,12)
    local category=make(palette,'TextButton','ThemeCategory',UDim2.new(1,-198,0,0),offset(198,46),colors.SURFACE2)
    round(category,8)
    local create=make(palette,'TextButton','Create',UDim2.new(),UDim2.new(),colors.SURFACE)
    create:SetAttribute('PanelFill',true)
    round(create,8); outline(create,colors.BORDER)
    local plus=glyph(ui,create,'add',0,colors.ACCENT)
    plus.AnchorPoint,plus.Position=center,UDim2.new(.5,0,0,16)
    local addLabel=text(create,'Caption','Add Custom Theme',offset(3,28),UDim2.new(1,-6,1,-30),colors.TEXT,11,true)
    addLabel.TextXAlignment,addLabel.TextWrapped=Enum.TextXAlignment.Center,true
    create.Activated:Connect(createTheme)
    local savedButton=make(palette,'TextButton','Saved',UDim2.new(),offset(125,44),colors.SURFACE2)
    savedButton.Text,savedButton.TextSize,savedButton.TextColor3,savedButton.Font='Saved themes',12,colors.TEXT,Enum.Font.GothamMedium
    savedButton:SetAttribute('PanelFill',true)
    savedButton.AutoButtonColor=true
    round(savedButton,8); outline(savedButton,colors.BORDER)
    savedButton.Activated:Connect(openSaved)
    local atlas,loading
    local function loadAtlas()
        local data=script:FindFirstChild('ThemeBanners')
        local size=Vector2.new(720,300)
        local image
        if data then
            local enc=game:GetService('EncodingService')
            local rgba=enc:DecompressBuffer(enc:Base64Decode(buffer.fromstring(data.Value)),Enum.CompressionAlgorithm.Zstd)
            image=Assets:CreateEditableImage({Size=size})
            if image then image:WritePixelsBuffer(Vector2.zero,size,rgba) end
        elseif ui.WebMedia then
            local uri=ui.ResolveMedia(ui.Artwork..'ThemeBanners.png','Image')
            if uri then image=Assets:CreateEditableImageAsync(Content.fromUri(uri)) end
        end
        if not image then return end
        if not palette.Parent or image.Size~=size then image:Destroy(); return end
        atlas=image
        palette.Destroying:Once(function() image:Destroy() end)
        for _,tile in tiles do
            local banner=tile:FindFirstChild('Banner')
            if banner then
                banner.ImageContent=Content.fromObject(image)
                tile.Swatch.Visible,banner.Visible=false,true
            end
        end
    end
    local function ensureAtlas()
        if atlas or loading then return end
        if not ui.WebMedia then pcall(loadAtlas); return end
        loading=true
        task.defer(function()
            local ok=pcall(loadAtlas)
            loading=false
            if not palette.Parent then return end
            if ok and atlas then artReady()
            else warn('Arod: ThemeBanners.png unavailable. Showing color swatches.') end
        end)
    end
    local function card(name,group,index)
        local b=make(palette,'TextButton',name,UDim2.new(),UDim2.new(),colors.SURFACE2)
        b.BackgroundTransparency=1
        b:SetAttribute('Category',group)
        round(b,8)
        local border=outline(b,colors.TEXT,1.5)
        border.Enabled=false
        local strip=make(b,'Frame','Swatch',offset(5,6),UDim2.new(1,-10,1,-32),white)
        strip:SetAttribute('FixedColor','BackgroundColor3')
        round(strip,5)
        local p=lib:ThemeColors(name)
        local stops={}
        if name=='Rainbow' then
            for i=0,6 do table.insert(stops,ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,.65,1))) end
        else
            for i,color in {p.BG,p.SURFACE,p.ACCENT,p.TEXT} do
                table.insert(stops,ColorSequenceKeypoint.new((i-1)/4,color))
                table.insert(stops,ColorSequenceKeypoint.new(i==4 and 1 or i/4-.001,color))
            end
        end
        Instance.new('UIGradient',strip).Color=ColorSequence.new(stops)
        if index then
            local banner=make(b,'ImageLabel','Banner',strip.Position,strip.Size)
            banner.ImageRectOffset=Vector2.new(index%4*180,math.floor(index/4)*60)
            banner.ImageRectSize=Vector2.new(180,60)
            banner.Visible=false
            round(banner,5)
        end
        local caption=text(b,'Caption',name,UDim2.new(0,5,1,-24),UDim2.new(1,-10,0,21),colors.TEXT,11,true)
        local check=glyph(ui,b,'check',0,colors.TEXT)
        check.Name,check.Visible='Checkmark',false
        check.Position=UDim2.new(1,-21,1,-23)
        Instance.new('UIScale',check).Scale=.82
        b.MouseEnter:Connect(function() ui.Tween(b,'Fast',{BackgroundTransparency=.68}) end)
        b.MouseLeave:Connect(function() ui.Tween(b,'Fast',{BackgroundTransparency=1}) end)
        b.Activated:Connect(function() selectTheme(name,index~=nil) end)
        tiles[name]=b
        return b
    end
    local grouped,bannerIndex={},0
    for i,name in categories do
        local items=theme.presets[i]
        grouped[name]={}
        if i==1 then
            for _,original in theme.originals do table.insert(grouped[name],card(original,name,nil)) end
        end
        for _,preset in items do
            table.insert(grouped[name],card(preset[1],name,i>1 and bannerIndex or nil))
            if i>1 then bannerIndex+=1 end
        end
        choices[name]={Name=name..' ('..#grouped[name]..')'}
    end
    local function fit()
        local width=palette.AbsoluteSize.X
        if width<=0 then return end
        local narrow=width<318
        local columns=math.clamp(math.floor(width/130),1,3)
        local top=narrow and 84 or 54
        heading.Size=offset(narrow and 64 or width-211,20)
        active.Position=narrow and offset(68,2) or offset(6,22)
        active.Size=offset(math.max(1,width-(narrow and 76 or 211)),19)
        category.Position=narrow and offset(3,29) or UDim2.new(1,-201,0,0)
        category.Size=narrow and UDim2.new(1,-6,0,46) or offset(198,46)
        local function place(b,n,h)
            b.Position=UDim2.new(n%columns/columns,4,0,top+math.floor(n/columns)*(h+6))
            b.Size=UDim2.new(1/columns,-8,0,h)
        end
        local h=current==categories[1] and 60 or math.clamp(math.floor((width/columns-18)/3)+32,70,108)
        place(create,0,h)
        for i,b in grouped[current] do place(b,i,h) end
        top+=math.ceil((#grouped[current]+1)/columns)*(h+6)
        savedButton.Position,savedButton.Size=offset(4,top),UDim2.new(1,-8,0,44)
        palette.Size=UDim2.new(1,0,0,top+50)
    end
    local renderMenu
    local function show(name)
        current=name
        if name~=categories[1] then ensureAtlas() end
        for group,items in grouped do
            for _,b in items do
                b.Visible=group==name
            end
        end
        renderMenu(); fit()
    end
    renderMenu=optionMenu(category,'ThemeCategory',categories,choices,function() return current end,show)
    palette:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
    show(current)
    if ui.WebMedia then ensureAtlas() end
    local function paint(name,custom)
        if not custom and tiles[name] and active.Text~=name then
            local group=tiles[name]:GetAttribute('Category')
            if group~=current then show(group) end
        end
        active.Text=custom and 'Custom' or name
        for key,b in tiles do
            local selected=not custom and key==name
            b.Checkmark.Visible,b.UIStroke.Enabled=selected,selected
            b.Caption.Size=UDim2.new(1,selected and -26 or -10,0,21)
        end
        local banner=tiles[name] and tiles[name]:FindFirstChild('Banner')
        if banner then ensureAtlas() end
        return banner,atlas
    end
    local function index(items,openPage,reveal)
        local function register(name,target,group,more)
            table.insert(items,{name=name,path='Appearance › Theme',more=more or 'theme',jump=function()
                openPage('Appearance')
                if group then show(group) end
                reveal(target,nil,true)
            end})
        end
        register('Theme category',category,nil,'theme gallery presets')
        register('Add Custom Theme',create,nil,'new theme editor')
        register('Saved themes',savedButton)
        for _,name in categories do register(name,category,name,'theme category') end
        for name,b in tiles do register(name,b,b:GetAttribute('Category'),'theme preset') end
    end
    return paint,index
end

local function musicPlayer(frame,lib,prefs,status,transport)
    local bars=make(frame.TitleBar,'Frame','MusicVisualizer',UDim2.new(0,106,.5,-10),offset(24,20))
    bars.ZIndex,bars.Visible=13,false
    local meters={}
    for i=1,4 do
        local bar=make(bars,'Frame','Band'..i,offset((i-1)*6,20),offset(3,2),lib.UI.Colors.ACCENT)
        bar.AnchorPoint=Vector2.new(0,1)
        round(bar,2);meters[i]=bar
    end
    local player,analyzer,connection,activeId
    local focused,wanted,failed=true,false,false
    local function stopMeter()
        if connection then connection:Disconnect();connection=nil end
        if analyzer then analyzer.SpectrumEnabled=false end
        bars.Visible=false
    end
    local function release()
        stopMeter()
        if player then player:Destroy() end
        player,analyzer,activeId=nil,nil,nil
        wanted,failed=false,false
    end
    local function meter(enabled)
        if not enabled then stopMeter();return end
        if connection then return end
        analyzer.SpectrumEnabled,bars.Visible=true,true
        local elapsed=0
        connection=Run.Heartbeat:Connect(function(dt)
            elapsed+=dt
            if elapsed<1/24 then return end
            elapsed=0
            local spectrum=analyzer:GetSpectrum()
            local start=1
            for i,hz in {240,1000,4000,16000} do
                local last=math.min(#spectrum,math.max(start,math.floor(#spectrum*hz/24000)))
                local peak=0
                for j=start,last do peak=math.max(peak,spectrum[j]) end
                meters[i].Size=offset(3,math.clamp(math.round(math.sqrt(peak)*65),2,20))
                start=last+1
            end
        end)
    end
    local function update()
        local p=prefs()
        if not frame.Visible or activeId~=p.MusicTrack then release() end
        local name
        for _,track in p.MusicLibrary do if track.id==p.MusicTrack then name=track.name;break end end
        transport.Visible=name~=nil
        transport.Toggle.Text=wanted and 'Pause' or 'Play'
        if not name then
            status.Text=#p.MusicLibrary==0 and 'No music added yet.' or 'Choose a saved track.'
            return
        end
        local paused=p.MusicOnlyFocused and not focused
        if player then
            player.Volume=p.MusicVolume/100
            local playing=wanted and not paused and player.IsReady
            if playing and not player.IsPlaying then player:Play()
            elseif not playing and player.IsPlaying then player:Stop() end
            meter(playing and p.MusicTitlebarVisualizer and frame.Sidebar.Visible and lib:MotionInfo(1).Time>0)
        end
        status.Text=if failed then 'Audio unavailable. Check the ID and access.'
            elseif not wanted then name
            elseif paused then 'Paused while unfocused · '..name
            elseif player.IsReady then 'Playing · '..name else 'Loading · '..name
    end
    local function play()
        local id=prefs().MusicTrack
        if id=='' then return end
        if not player or activeId~=id or failed then
            release()
            activeId=id
            player=Instance.new('AudioPlayer')
            player.Name,player.Looping,player.Parent='MusicPlayer',true,frame
            analyzer=Instance.new('AudioAnalyzer',player)
            analyzer.SpectrumEnabled=false
            for _,dest in {Instance.new('AudioDeviceOutput',player),analyzer} do
                local wire=Instance.new('Wire',player)
                wire.SourceInstance,wire.TargetInstance=player,dest
            end
            local request=player
            request:GetPropertyChangedSignal('IsReady'):Connect(function()
                if player==request and not failed then update() end
            end)
            task.spawn(function()
                local uri=lib.UI.ResolveMedia(id,'Audio')
                if player~=request then return end
                if not uri then release(); failed=true; activeId=id; update(); return end
                request.Asset=uri
            end)
            task.delay(12,function()
                if player==request and not request.IsReady then
                    release(); failed=true; activeId=id; update()
                end
            end)
        end
        wanted=true
        update()
    end
    transport.Toggle.Activated:Connect(function()
        if wanted then wanted=false;update() else play() end
    end)
    local listeners={
        Input.WindowFocused:Connect(function() focused=true; update() end),
        Input.WindowFocusReleased:Connect(function() focused=false; update() end),
        Gui:GetPropertyChangedSignal('ReducedMotionEnabled'):Connect(update),
    }
    frame:GetPropertyChangedSignal('Visible'):Connect(update)
    frame.Sidebar:GetPropertyChangedSignal('Visible'):Connect(update)
    frame.Destroying:Once(function()
        for _,c in listeners do c:Disconnect() end
        release()
    end)
    return play,update
end

local function backdrop(frame,lib,prefs,hint,tiles,win,page,root)
    local wall=make(frame,'CanvasGroup','Backdrop',UDim2.new(),full)
    wall.ZIndex=-2
    local image=make(wall,'ImageLabel','Artwork',UDim2.new(),full)
    image.Image=''
    local movie=make(wall,'VideoFrame','Movie',UDim2.new(),full)
    movie.Looped,movie.Volume,movie.Visible=true,0,false
    local track=tiles.GIF.Parent
    local videoPreview=movie:Clone()
    videoPreview.ZIndex,videoPreview.Parent=3,tiles.Video.Preview
    tiles.Video.Preview.UICorner:Clone().Parent=videoPreview
    local shade=make(wall,'Frame','Shade',UDim2.new(),full,lib:ThemeColors().BG)
    shade.ZIndex=3
    local canBlur,blur=pcall(Instance.new,'UIBlur',shade)
    if canBlur then blur.Enabled=false end
    local grid=make(frame,'Frame','InterfaceGrid',UDim2.new(),full)
    grid.ZIndex=-1
    local function gridSize()
        if not grid.Visible then return end
        local w,h=grid.AbsoluteSize.X,grid.AbsoluteSize.Y
        local index=0
        local function line(pos,size)
            index+=1
            local f=grid:FindFirstChild(tostring(index)) or make(grid,'Frame',tostring(index),pos,size,white)
            f.Position,f.Size,f.BackgroundTransparency=pos,size,.936+.064*prefs().GuiTransparency/100
        end
        for x=24,w-10,24 do line(offset(x,9),UDim2.new(0,1,1,-18)) end
        for y=24,h-10,24 do line(offset(9,y),UDim2.new(1,-18,0,1)) end
        for _,f in grid:GetChildren() do if tonumber(f.Name)>index then f:Destroy() end end
    end
    grid:GetPropertyChangedSignal('AbsoluteSize'):Connect(gridSize)
    local current,source,pixels,generation,filterId=nil,nil,nil,0,0
    local animations={}
    local refreshMedia
    local previews={}
    local focused,paused=true,false
    local function updateFocus()
        local p=prefs()
        local box=Input:GetFocusedTextBox()
        local typing=box and box:IsDescendantOf(frame.Parent)
        paused=(p.PauseWhenUnfocused and not focused) or (p.PauseWhileTyping and typing)
        win:SetOpacity(p.SolidWhenFocused and focused and 1 or p.WindowOpacity/100)
        refreshMedia()
    end
    local function release()
        filterId+=1
        image.ImageContent=Content.none
        if source then source:Destroy(); source=nil end
        pixels=nil
        movie.Playing=false
        movie.Video=''
    end
    local function thumbnail(kind)
        if previews[kind] then return end
        local thumb=Assets:CreateEditableImage({Size=Vector2.new(72,50)})
        if thumb then
            thumb:DrawImageTransformed(thumb.Size/2,thumb.Size/source.Size,0,source)
            tiles[kind].Preview.ImageContent=Content.fromObject(thumb)
            previews[kind]=thumb
        end
    end
    local function effects()
        local p=prefs()
        local radius=p.BackgroundBlur
        if canBlur then
            local strength=blur.Strength.EnumType
            blur.Strength=radius<9 and strength.Light or radius<17 and strength.Medium or strength.Heavy
            blur.Enabled=not pixels and radius>0 and wall.Visible
        end
        updateFocus()
        if not pixels then return end
        filterId+=1
        local token=filterId
        task.delay(.075,function()
            if token~=filterId or not source or not frame.Parent then return end
            local size=source.Size
            local r=math.round(radius*math.min(size.X/math.max(frame.AbsoluteSize.X,1),size.Y/math.max(frame.AbsoluteSize.Y,1)))
            source:WritePixelsBuffer(Vector2.zero,size,filterPixels(pixels,size,p.BackgroundSaturation/100,math.clamp(r,0,24)))
            if p.Background=='Ember' or p.Background=='Arod' then thumbnail(p.Background) end
        end)
    end
    local function inView(tile)
        if not (page.Visible and root.Visible and track.Parent.Parent.Visible and tile.Visible) then return false end
        local top=tile.AbsolutePosition.Y-page.AbsolutePosition.Y
        local left=tile.AbsolutePosition.X-track.AbsolutePosition.X
        return top<page.AbsoluteWindowSize.Y and top+tile.AbsoluteSize.Y>0
            and left<track.AbsoluteWindowSize.X and left+tile.AbsoluteSize.X>0
    end
    -- Each tile owns one canvas. The background borrows it while selected.
    local function prepareGIF(player,clip)
        local size,frames
        if clip then
            size,frames=Vector2.new(clip.width,clip.height),clip.frames
        else
            local w,h=gif.Value:match('^(%d+)x(%d+)$')
            size=Vector2.new(tonumber(w),tonumber(h))
            frames=gif:GetChildren()
            table.sort(frames,function(a,b) return a.Name<b.Name end)
        end
        local enc=game:GetService('EncodingService')
        local delays={}
        for i,item in frames do delays[i]=math.max(20,clip and item.ms or tonumber(item.Value:match('^(%d+):')))/1000 end
        local index,remaining=1,delays[1]
        local canvas=assert(Assets:CreateEditableImage({Size=size}))
        player.canvas=canvas
        local function draw()
            if clip then canvas:WritePixelsBuffer(Vector2.zero,size,frames[index].pixels); return end
            local encoded=frames[index].Value:match('^%d+:(.+)$')
            local data=enc:Base64Decode(buffer.fromstring(encoded))
            local rgba=enc:DecompressBuffer(data,Enum.CompressionAlgorithm.Zstd)
            canvas:WritePixelsBuffer(Vector2.zero,size,rgba)
        end
        draw()
        if #frames<2 then return end
        player.advance=function(dt)
            remaining-=dt
            if remaining>0 then return end
            repeat
                index=index%#frames+1
                remaining+=delays[index]
            until remaining>0
            if not pcall(draw) then
                player.playback:Disconnect(); player.playback,player.advance=nil,nil
                if image.ImageContent.Object==canvas then hint.Text='Could not read a GIF frame.' end
            end
        end
    end
    local function discard(kind)
        local item=animations[kind]
        if not item then return end
        animations[kind]=nil
        if item.playback then item.playback:Disconnect() end
        if item.canvas then
            local preview=tiles[kind].Preview
            if preview.ImageContent.Object==item.canvas then preview.ImageContent=Content.none end
            item.canvas:Destroy()
        end
    end
    local function prepare(kind,item)
        local function currentItem() return animations[kind]==item and frame.Parent~=nil end
        local message
        local ok=pcall(function()
            if kind=='GIF' and gif then prepareGIF(item); return end
            local bytes
            if kind=='Video' then bytes,message=lib.UI.VideoLoop(item.url,currentItem)
            else bytes=lib.UI.ResolveMedia(item.url,'GIF') end
            assert(bytes and currentItem())
            local start=os.clock()
            local clip=Gif.decode(bytes,function()
                if os.clock()-start>.006 then task.wait(); start=os.clock() end
                assert(currentItem(),'Media changed')
            end,400)
            if currentItem() then prepareGIF(item,clip) end
        end)
        if not currentItem() then return end
        if ok then
            tiles[kind].Preview.ImageContent=Content.fromObject(item.canvas)
        else
            if item.canvas then item.canvas:Destroy();item.canvas=nil end
            item.error=message or (kind=='Video' and 'Video loop unavailable. Try another file.' or 'GIF unavailable. Check the file or link.')
        end
        refreshMedia()
    end
    refreshMedia=function()
        if not frame.Parent then return end
        local p=prefs()
        local open=frame.Parent.Enabled and frame.Visible and frame.Sidebar.Visible
        local motion=open and not paused and p.EnableAnimations and not Gui.ReducedMotionEnabled
        local showWall=p.GuiTransparency<100 and p.BackgroundStrength>0
        local function sync(kind,url)
            local item=animations[kind]
            if item and item.url~=url then discard(kind); item=nil end
            if not url then return end
            local active=p.Background==kind
            local visible=open and inView(tiles[kind])
            if not item then
                if not active and not visible then return end
                item={url=url}
                animations[kind]=item
                task.defer(prepare,kind,item)
            end
            if active then
                if item.error then hint.Text=item.error
                elseif item.canvas and image.ImageContent.Object~=item.canvas then
                    image.ImageContent=Content.fromObject(item.canvas)
                    hint.Text=kind=='Video' and 'Video loop · muted' or 'GIF · saturation applies to still images only.'
                end
            end
            if item.advance and motion and (visible or (active and showWall)) then
                if not item.playback then item.playback=Run.Heartbeat:Connect(item.advance) end
            elseif item.playback then item.playback:Disconnect(); item.playback=nil end
        end
        sync('GIF',(gif or lib.UI.WebMedia) and lib.UI.Artwork..'Lanterns-Wallpaper.gif')
        sync('Image',p.Image:match('^https://') and lib.UI.MediaId(p.Image,'GIF'))
        sync('Video',p.Video:match('^https://') and p.Video)
        local video=open and inView(tiles.Video) and p.Video:match('^%d+$')
        local uri=video and 'rbxassetid://'..video or ''
        if videoPreview.Video~=uri then videoPreview.Video=uri end
        videoPreview.Visible=uri~=''
        videoPreview.Playing=motion and videoPreview.Visible
        movie.Playing=motion and movie.Visible and showWall
    end
    local function load(kind,id)
        generation+=1
        local token=generation
        release()
        wall.Visible=kind~='None'
        movie.Visible=kind=='Video' and not id:match('^https://')
        image.Visible=wall.Visible and not movie.Visible
        image.ScaleType=kind=='Theme' and Enum.ScaleType.Fit or Enum.ScaleType.Crop
        hint.Text=''
        if not wall.Visible then return end
        if kind=='Theme' then
            local preview=tiles.Theme.Preview
            local atlas=preview.ImageContent.Object
            if not atlas then wall.Visible=false; current=nil; return end
            local ok=pcall(function()
                local size=preview.ImageRectSize
                pixels=atlas:ReadPixelsBuffer(preview.ImageRectOffset,size)
                source=assert(Assets:CreateEditableImage({Size=size}))
                source:WritePixelsBuffer(Vector2.zero,size,pixels)
                image.ImageContent=Content.fromObject(source)
            end)
            if not ok then
                release()
                hint.Text='Theme artwork unavailable. Showing the theme color.'
            end
            return
        end
        if kind=='GIF' or (kind=='Image' and id:match('^https://') and lib.UI.MediaId(id,'GIF')) or (kind=='Video' and not movie.Visible) then
            if animations[kind] and animations[kind].error then discard(kind) end
            hint.Text=kind=='Video' and 'Preparing loop… Run arod_video.py on this PC.' or 'Loading GIF…'
            return
        end
        if kind=='Video' then
            hint.Text='Loading video…'
            task.spawn(function()
                local uri=lib.UI.ResolveMedia(id,'Video')
                if generation~=token then return end
                if not uri then current=nil; hint.Text='Video unavailable. Check the link.'; return end
                movie.Video=uri
                updateFocus()
                hint.Text='Muted video · saturation is available for still images.'
                task.delay(8,function()
                    if generation==token and not movie.IsLoaded then current=nil; hint.Text='Video unavailable. Check the format or access.' end
                end)
            end)
            return
        end
        local linked=kind=='Image' or (kind=='Ember' and not script:FindFirstChild('Ember'))
        if linked then hint.Text='Loading image…' end
        task.spawn(function()
            local raw,canvas
            local uri
            if linked then
                uri=lib.UI.ResolveMedia(kind=='Ember' and lib.UI.Artwork..'Ember.png' or id,'Image')
                if token~=generation then return end
                if not uri then current=nil; hint.Text='Image unavailable. Check the link and try again.'; return end
                image.Image=uri
                tiles[kind].Preview.Image=uri
            end
            local ok=pcall(function()
                local size=Vector2.new(384,264)
                if linked then
                    raw=Assets:CreateEditableImageAsync(Content.fromUri(uri))
                    if token~=generation then return end
                    local ratio=math.min(1,384/math.max(raw.Size.X,raw.Size.Y))
                    size=Vector2.new(math.max(1,math.round(raw.Size.X*ratio)),math.max(1,math.round(raw.Size.Y*ratio)))
                end
                canvas=assert(Assets:CreateEditableImage({Size=size}))
                if kind=='Ember' and not linked then
                    local enc=game:GetService('EncodingService')
                    local packed=script:FindFirstChild('Ember') :: StringValue
                    local data=enc:Base64Decode(buffer.fromstring(packed.Value))
                    pixels=enc:DecompressBuffer(data,Enum.CompressionAlgorithm.Zstd)
                elseif kind=='Arod' then
                    for i=0,11 do
                        local x=math.floor(192+math.cos(i*.52)*160)
                        local y=math.floor(132+math.sin(i*.52)*88)
                        canvas:DrawCircle(Vector2.new(x,y),65+i*4,Color3.fromHSV(.55+i*.026,.68,.84),.67,Enum.ImageCombineType.AlphaBlend)
                    end
                    pixels=canvas:ReadPixelsBuffer(Vector2.zero,size)
                else
                    canvas:DrawImageTransformed(size/2,size/raw.Size,0,raw)
                    pixels=canvas:ReadPixelsBuffer(Vector2.zero,size)
                end
                image.ImageContent=Content.fromObject(canvas)
            end)
            if raw then raw:Destroy() end
            if token~=generation then if canvas then canvas:Destroy() end; return end
            if ok then
                source=canvas
                hint.Text=''
            else
                if canvas then canvas:Destroy() end
                pixels=nil
                hint.Text=linked and 'View only. Saturation requires image edit permission.' or 'Enable Mesh / Image APIs to use this preset.'
                if linked then task.delay(5,function()
                    if generation==token and not image.IsLoaded then current=nil; hint.Text='Image unavailable. Check the ID and permissions.' end
                end) end
            end
            effects()
        end)
    end
    local listeners={
        Gui:GetPropertyChangedSignal('ReducedMotionEnabled'):Connect(updateFocus),
        Input.WindowFocused:Connect(function() focused=true; updateFocus() end),
        Input.WindowFocusReleased:Connect(function() focused=false; updateFocus() end),
        Input.TextBoxFocused:Connect(updateFocus),
        Input.TextBoxFocusReleased:Connect(updateFocus),
    }
    frame.Destroying:Connect(function()
        generation+=1; release()
        for kind in animations do discard(kind) end
        for _,connection in listeners do connection:Disconnect() end
        for _,object in previews do object:Destroy() end
    end)
    frame:GetPropertyChangedSignal('Visible'):Connect(updateFocus)
    frame.Sidebar:GetPropertyChangedSignal('Visible'):Connect(updateFocus)
    table.insert(listeners,frame.Parent:GetPropertyChangedSignal('Enabled'):Connect(refreshMedia))
    for _,obj in {page,root,track.Parent.Parent} do obj:GetPropertyChangedSignal('Visible'):Connect(refreshMedia) end
    for _,obj in {page,track} do
        obj:GetPropertyChangedSignal('CanvasPosition'):Connect(refreshMedia)
        obj:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(refreshMedia)
    end
    track:GetPropertyChangedSignal('AbsolutePosition'):Connect(refreshMedia)
    frame:GetPropertyChangedSignal('AbsoluteSize'):Connect(function() if prefs().BackgroundBlur>0 then effects() end end)
    round(wall,24)
    return function(key)
        local p=prefs()
        if not key or key=='BackgroundZoom' or key=='BackgroundX' or key=='BackgroundY' then
            local z=p.BackgroundZoom/100
            local pos=UDim2.fromScale((1-z)*p.BackgroundX/100,(1-z)*p.BackgroundY/100)
            for _,media in {image,movie} do media.Size,media.Position=UDim2.fromScale(z,z),pos end
        end
        grid.Visible=p.InterfaceGrid and p.GuiTransparency<100
        if not key or key=='InterfaceGrid' or key=='GuiTransparency' then gridSize() end
        local id=p.Background=='Theme' and lib:GetTheme() or p[p.Background] or ''
        if current~=p.Background..id or (key=='Background' and animations[p.Background] and animations[p.Background].error) then
            current=p.Background..id
            load(p.Background,id)
        end
        if not key or key=='GuiTransparency' then
            local fade=p.GuiTransparency/100
            wall.GroupTransparency=fade
            local target=.055+.945*fade
            frame:SetAttribute('GuiBackdropTransparency',target)
            if frame.Visible then lib.UI.Tween(frame,0,{BackgroundTransparency=target}) else frame.BackgroundTransparency=target end
        end
        shade.BackgroundTransparency=p.BackgroundStrength/100
        wall.UICorner.CornerRadius=UDim.new(0,p.WindowCornerRadius)
        if not key or key=='BackgroundBlur' or key=='BackgroundSaturation' or key=='Background' then effects() else updateFocus() end
    end
end

local function navigation(lib,page,main,configs,tabs,prefs,navigate)
    local frame=page.Parent
    local title=frame.TitleBar
    local ui=lib.UI
    local colors=ui.Colors
    local history,index={'Main'},1
    local function arrow(name,x,angle)
        local b=make(title,'TextButton',name,UDim2.new(1,x,.5,-22),offset(44,44))
        b.ZIndex=13
        local symbol=ui.Icon(b,'chevron',13,colors.TEXT)
        symbol.Rotation=angle
        return b
    end
    local back=arrow('Back',-168,90)
    local forward=arrow('Forward',-124,-90)
    local function controls()
        for _,b in {back,forward} do
            local enabled=if b==back then index>1 else index<#history
            b.Interactable=enabled
            for _,part in b.Symbol:GetChildren() do if part:IsA('Frame') then part.BackgroundTransparency=enabled and 0 or .68 end end
        end
    end
    local function titleLayout()
        local p=prefs()
        local small=title.Size.Y.Offset==27
        local right=small and 32 or p.ShowNavigationArrows and 170 or 82
        back.Visible,forward.Visible=not small and p.ShowNavigationArrows,not small and p.ShowNavigationArrows
        local caption=title:FindFirstChildOfClass('TextLabel')
        caption.Size=UDim2.new(1,-right-caption.Position.X.Offset,1,-4)
    end
    title:GetPropertyChangedSignal('AbsoluteSize'):Connect(titleLayout)
    local names={Config='Config',Appearance='Appearance',Editor='JSON Editor',User='User Info',Friends='Friends'}
    local symbols={Config='configs',Appearance='palette',Editor='code',User='badge',Friends='friends'}
    local holder=stack(page,'PageSwitcher',3)
    holder.LayoutOrder=-10
    local head=row(holder,'Current',46,'TextButton',colors.SURFACE)
    round(head,8)
    local caption=text(head,'Caption','',offset(40,0),UDim2.new(1,-78,1,0),colors.TEXT,14,true)
    local chevron=ui.Icon(head,'chevron',0,colors.TEXT_DIM)
    chevron.Position=UDim2.new(1,-30,.5,-9)
    chevron.Name='Arrow'
    local list=stack(holder,'Pages',3)
    list.Visible=false
    local function choose(group)
        if group=='Main' then main.Page.open() else configs.Page.open(); navigate(group) end
    end
    for _,group in {'Config','Appearance','Editor','User','Friends'} do
        local b=row(list,group,46,'TextButton',colors.SURFACE)
        round(b,8)
        ui.Icon(b,symbols[group],12,colors.TEXT)
        text(b,'Caption',names[group],offset(40,0),UDim2.new(1,-48,1,0),colors.TEXT,13)
        b.Activated:Connect(function() list.Visible=false; choose(group) end)
    end
    head.Activated:Connect(function()
        list.Visible=not list.Visible
        ui.Tween(chevron,'Base',{Rotation=list.Visible and 180 or 0})
    end)
    local function refresh()
        local group=history[index]
        if group=='Main' then group='Config' end
        local switcher=prefs().NavigationStyle=='Page switcher'
        local labels=prefs().TopBarStyle=='Icon + Label'
        if page.Visible then frame.PageHeading.Text=names[group] end
        holder.Visible,tabs.Left.Parent.Visible=switcher and page.Visible,not switcher and page.Visible
        caption.Text,caption.Visible=names[group],labels
        list.Visible,chevron.Rotation=false,0
        if head:FindFirstChild('Symbol') then head.Symbol:Destroy() end
        local sym=ui.Icon(head,symbols[group],12,colors.ACCENT)
        if not labels then sym.Position=UDim2.new(.5,-9,.5,-9) end
        for _,b in {tabs.Left,tabs.Middle,tabs.MiddleRight,tabs.Right} do b.TextLabel.Visible=labels end
        local userTabs=page:FindFirstChild('UserInfoTabs')
        if userTabs then userTabs.Profile.TextLabel.Visible=labels; userTabs.Friends.TextLabel.Visible=labels end
        controls(); titleLayout()
    end
    local function visit(group)
        if history[index]~=group then
            while #history>index do table.remove(history) end
            table.insert(history,group)
            if #history>50 then table.remove(history,1) end
            index=#history
        end
        refresh()
    end
    local function move(delta)
        if not history[index+delta] then return end
        index+=delta
        choose(history[index]); refresh()
    end
    back.Activated:Connect(function() move(-1) end)
    forward.Activated:Connect(function() move(1) end)
    main.Page.button.Activated:Connect(function() visit('Main') end)
    local function attach()
        page:GetPropertyChangedSignal('Visible'):Connect(refresh)
        page.UserInfoTabs.Friends.Activated:Connect(function() visit('Friends') end)
        page.UserInfoTabs.Profile.Activated:Connect(function() visit('User') end)
        refresh()
    end
    return visit,refresh,attach
end

local function decorate(lib,frame,prefs)
    local ui=lib.UI
    local audio=Instance.new('AudioPlayer',frame)
    audio.Name,audio.Asset,audio.Volume='ButtonSound','rbxasset://sounds/volume_slider.ogg',.32
    local wire=Instance.new('Wire',audio)
    wire.SourceInstance,wire.TargetInstance=audio,Instance.new('AudioDeviceOutput',audio)
    local function play()
        local mode=prefs().ButtonSound
        if mode=='Off' or not audio.Parent then return end
        audio.PlaybackSpeed=mode=='Tick' and 2.6 or 1.3
        audio.TimePosition=0; audio:Play()
    end
    local original=setmetatable({},{__mode='k'})
    local function font(obj)
        if obj:GetAttribute('PreviewFont') or (original[obj] or obj.Font)==Enum.Font.Code then return end
        local base=original[obj] or obj.Font
        if base==Enum.Font.Unknown then return end
        original[obj]=base
        local name=prefs().AppFont
        local bold=base==Enum.Font.GothamBold or base==Enum.Font.GothamBlack
        local useBold=bold and (name=='BuilderSans' or name=='SourceSans' or name=='Arial')
        local target=name=='Gotham' and Font.fromEnum(base) or faces[useBold and name..'Bold' or name]
        if obj.FontFace~=target then obj.FontFace=target end
    end
    local function icon(obj)
        local kind=obj:GetAttribute('Icon')
        if not kind or obj:GetAttribute('KeepColor') then return end
        local hue=0
        for j=1,#kind do hue=(hue*31+string.byte(kind,j))%360 end
        local color=prefs().ColorfulIcons and Color3.fromHSV(((hue+prefs().IconColorShift)%360)/360,.6,1) or nil
        obj:SetAttribute('Tint',color)
        local label=obj.Parent:FindFirstChildOfClass('TextLabel')
        local normal=if obj:GetAttribute('Selected') then ui.Colors.ACCENT elseif label and label.Name=='TextLabel' then label.TextColor3 else ui.Colors.TEXT_DIM
        ui.Tint(obj,color or normal,color~=nil)
    end
    local sidebar=frame.Sidebar
    local highlight=sidebar:FindFirstChild('SelectionBubble',true)
    local tint=highlight and highlight:FindFirstChild('Tint')
    local tintOpacity=tint and 1-tint.BackgroundTransparency
    local tabRows={}
    local function stylePanel(obj)
        local p=prefs()
        local opacity=p.PanelOpacity/100
        if tabRows[obj] then
            local visibility=1-p.GuiTransparency/100
            opacity*=visibility
            local bubble=obj.SelectionBubble
            bubble.BackgroundTransparency=1-opacity
            bubble.Tint.BackgroundTransparency=1-.1*opacity
            bubble.UIStroke.Transparency=1-.35*visibility
            local shadow=obj:FindFirstChildOfClass('UIShadow')
            if shadow then shadow.Transparency=1-.45*opacity end
            for _,edge in tabRows[obj] do edge.Transparency=1-.8*(1-visibility)^2 end
        end
        obj.BackgroundTransparency=1-opacity
        if obj==highlight and tint then
            tint.BackgroundTransparency=1-tintOpacity*p.PanelOpacity/100
        end
        if not obj:GetAttribute('Panel') then return end
        local depth=obj:FindFirstChild('Depth') or Instance.new('UIShadow',obj)
        depth.Name,depth.Enabled='Depth',p.PanelDepth>0
        depth.Offset,depth.BlurRadius=offset(0,p.PanelDepth),UDim.new(0,p.PanelDepth*3)
        depth.Transparency,depth.Color=.78,Color3.new()
    end
    local rows={ButtonRow='Medium',InputRow='Medium',CustomAccent='Medium',EditorActions='Medium',
        TabRow='Large',UserInfoTabs='Large',CopyActions='Large'}
    local actionRows={ProfileHeader=true,EditorProfiles=true,Pages=true,PageSwitcher=true,
        Kind=true,Source=true,Actions=true,SavedTheme=true}
    local function sizeControl(obj)
        local p=prefs()
        local size=rows[obj.Name] or obj:GetAttribute('ControlSize')
        if size then
            local h=p['ControlHeight'..size]
            if Input.PreferredInput==Enum.PreferredInput.Touch then h=math.max(h,size=='Small' and 40 or 48) end
            if obj:GetAttribute('ControlSize') then
                obj.Position=UDim2.new(obj.Position.X.Scale,obj.Position.X.Offset,.5,-math.floor(h/2))
            end
            obj.Size=UDim2.new(obj.Size.X.Scale,obj.Size.X.Offset,0,h)
        end
        local corner=obj:FindFirstChildOfClass('UICorner')
        if not corner then return end
        local role=if obj:GetAttribute('Panel') then 'Large' else size or rows[obj.Parent.Name]
        if not role and (obj.Name=='DropButton' or obj.Name=='TextField' or obj.Name=='Keybind' or obj.Name=='DropList') then role='Medium' end
        if role then corner.CornerRadius=UDim.new(0,p['Radius'..role]) end
    end
    local gui=frame.Parent
    local editor,referencePanel,picker=gui.ThemeEditor,gui.CustomizationReference,gui.ColorPopover
    local function apply(obj,kind)
        if not obj.Parent or obj:GetAttribute('FixedColor')=='*' then return end
        if obj:IsA('TextLabel') or obj:IsA('TextButton') or obj:IsA('TextBox') then
            if not kind or kind=='AppFont' then font(obj) end
        end
        if obj:IsA('Frame') and obj:GetAttribute('Icon') and (not kind or kind=='ColorfulIcons' or kind=='IconColorShift') then icon(obj) end
        if (not kind or kind=='PanelDepth' or kind=='PanelOpacity') and (obj==sidebar or obj:GetAttribute('Panel') or obj:GetAttribute('PanelFill')) then stylePanel(obj) end
        if not kind or kind:match('^ControlHeight') or kind:match('^Radius') then sizeControl(obj) end
    end
    local function bind(obj)
        if not obj.Parent then return end
        if obj:IsA('GuiButton') then obj.Activated:Connect(play) end
        if obj:IsDescendantOf(editor) or obj:IsDescendantOf(referencePanel) or obj:IsDescendantOf(picker) then
            obj:SetAttribute('FixedColor','*')
            return
        end
        if not obj:IsA('GuiObject') then return end
        local parent=obj.Parent
        if obj.Name=='TabRow' or obj.Name=='UserInfoTabs' then
            local edges={}
            for _,button in obj:GetChildren() do
                if button:IsA('TextButton') then
                    local edge=Instance.new('UIStroke',button.TextLabel)
                    edge.Color=ui.Colors.BG
                    table.insert(edges,edge)
                end
            end
            tabRows[obj]=edges
            obj:SetAttribute('PanelFill',true)
        elseif obj==highlight then
            obj:SetAttribute('PanelFill',true)
        elseif obj:IsA('TextButton') and obj.BackgroundTransparency==0 and (rows[parent.Name] or actionRows[parent.Name] or obj.Name=='OpenFolder') then
            obj:SetAttribute('PanelFill',true)
        elseif (obj:IsA('Frame') or obj:IsA('TextButton')) and parent~=sidebar and parent:IsA('ScrollingFrame') and not parent:GetAttribute('Menu') and obj.BackgroundTransparency==0 and obj.Name~='CodeEditor' then
            obj:SetAttribute('Panel',true)
        end
        if (obj:IsA('TextButton') or (obj:IsA('TextLabel') and (obj.Parent:IsA('TextButton') or obj.Parent.Name=='DropOption'))) and not obj:GetAttribute('PreviewFont') then
            obj:GetPropertyChangedSignal('Font'):Connect(function()
                if (obj.Font==Enum.Font.GothamBold or obj.Font==Enum.Font.GothamMedium) and obj.FontFace~=faces[prefs().AppFont] then original[obj]=obj.Font; font(obj) end
            end)
        end
        apply(obj)
    end
    for _,obj in gui:GetDescendants() do bind(obj) end
    local added=gui.DescendantAdded:Connect(function(obj)
        task.defer(function() if frame.Parent then bind(obj) end end)
    end)
    frame.Destroying:Connect(function() added:Disconnect() end)
    return function(key)
        if key=='GuiTransparency' then
            for row in tabRows do stylePanel(row) end
            return
        end
        for _,obj in gui:GetDescendants() do if obj:IsA('GuiObject') then apply(obj,key) end end
    end
end

return function(lib,configs,main,tabs,theme,navigate,formatted,colorPicker,win)
    local ui=lib.UI
    if ui.WebMedia and not table.find(choices.Background,'GIF') then
        table.insert(choices.Background,'GIF')
        defaults.Background='GIF'
    end
    local colors=ui.Colors
    local page=tabs.Left.Parent.Parent
    local frame=page.Parent
    local touch=Input.PreferredInput==Enum.PreferredInput.Touch
    local state=table.clone(defaults)
    local function prefs() return state end
    local visit,refreshNav,attach=navigation(lib,page,main,configs,tabs,prefs,navigate)
    local ref: {[string]: any}={Visit=visit,Defaults=defaults}
    local render={}
    local function onRender(key,paint)
        local previous=render[key]
        render[key]=previous and function(animate) previous(animate); paint(animate) end or paint
    end
    local colorTargets={}
    local function target(key,obj,property)
        local list=colorTargets[key] or {}
        colorTargets[key]=list
        table.insert(list,{obj,property or 'BackgroundColor3'})
    end
    target('SIDEBAR',frame.Sidebar)
    target('INPUT',frame.Sidebar.TextBox)
    target('SCROLLBAR',frame.Sidebar.ScrollingFrame,'ScrollBarImageColor3')
    for _,child in frame:GetChildren() do
        if child:IsA('ScrollingFrame') then target('SCROLLBAR',child,'ScrollBarImageColor3') end
    end
    local function applyColor(key)
        local override=state[key]~=''
        local color=override and Color3.fromHex(state[key]:sub(2)) or colors[inherits[key]]
        for _,spec in colorTargets[key] do
            local obj,property=spec[1],spec[2]
            obj:SetAttribute('FixedColor',override and property or nil)
            obj[property]=color
        end
    end
    local decorateAll,applyBackdrop,update
    local function change(key,value)
        state[key]=value
        update(key)
    end
    local function notify(title,body,role)
        lib:Notify({Title=title,Content=body,Color=colors[role or 'SUCCESS'],Icon=role and 'bell' or 'check'})
    end
    local root=stack(page,'Appearance',9)
    root.LayoutOrder=4
    local settings,seen,sectionNames={},{},{}
    local function button(parent,name,caption,pos,size,callback)
        local b=make(parent,'TextButton',name,pos,size,colors.SURFACE2)
        b.Text,b.TextColor3,b.Font,b.TextSize=caption,colors.TEXT,Enum.Font.GothamMedium,12
        b.TextTruncate=Enum.TextTruncate.AtEnd
        round(b,8)
        b.AutoButtonColor=true
        if callback then b.Activated:Connect(callback) end
        return b
    end
    local function field(parent,name,hint,pos,size)
        local b=make(parent,'TextBox',name,pos,size,colors.BG)
        if b:IsDescendantOf(root) then target('INPUT',b) end
        b.Text,b.PlaceholderText,b.ClearTextOnFocus='',hint,false
        b.TextColor3,b.PlaceholderColor3,b.TextSize,b.Font=colors.TEXT,colors.TEXT_DIM,13,Enum.Font.GothamMedium
        b.TextTruncate,b.ClipsDescendants=Enum.TextTruncate.AtEnd,true
        b.Focused:Connect(function() b.TextTruncate=Enum.TextTruncate.None end)
        b.FocusLost:Connect(function() b.TextTruncate=Enum.TextTruncate.AtEnd end)
        round(b,7); outline(b,colors.BORDER).Transparency=.5
        return b
    end
    local function section(name,caption)
        local body=ui.Section(root,name,caption:upper(),#root:GetChildren()).Rows
        sectionNames[body.Parent]=caption
        body.BackgroundColor3,body.BackgroundTransparency=colors.SURFACE,.9
        body:SetAttribute('Panel',true)
        round(body,10); outline(body,colors.BORDER).Transparency=.6
        return body
    end
    local function entry(parent,key,heading,desc,icon,room,kind)
        local r=row(parent,key,56,kind=='toggle' and 'TextButton' or 'Frame')
        local left=icon and 37 or 12
        local segments=kind=='segments' and make(r,'Frame','Control',UDim2.new(),UDim2.new())
        local needed=segments and 124 or math.min(#heading*7+5,167)
        if icon=='font' then text(r,'FontIcon','Aa',offset(10,0),offset(24,48),colors.SUCCESS,12,true)
        elseif icon then ui.Icon(r,icon,10,colors.ACCENT) end
        local name=text(r,'Label',heading,offset(left,0),UDim2.new(1,-left-room,1,0),colors.TEXT,13,true)
        local detail=text(r,'Description',desc,offset(left,28),UDim2.new(1,-left-room,0,20),colors.TEXT_DIM,11)
        if not seen[key] then
            seen[key]=true
            local group=parent
            while group.Parent~=root do group=group.Parent end
            local path='Appearance › '..sectionNames[group]
            table.insert(settings,{name=heading,path=path,more=path..' '..desc..' '..key..' '..variableName(key),target=r})
        end
        local function fit()
            if kind=='media' then
                r.Size=UDim2.new(1,0,0,94)
                r.Symbol.Position=offset(10,9)
                name.Position,name.Size=offset(left,8),offset(110,20)
                detail.Position,detail.Size=offset(148,8),UDim2.new(1,-160,0,20)
                detail.TextXAlignment=Enum.TextXAlignment.Right
                return
            end
            local w=r.AbsoluteSize.X
            local stacked=w>0 and w-left-room<needed and room>68
            local width=UDim2.new(1,-left-(stacked and 8 or room),0,20)
            local show=desc~='' and (stacked or w-left-room>=140)
            detail.Visible=show
            name.Position=offset(left,show and 8 or 14)
            name.Size,detail.Size=width,width
            local h=stacked and (segments and 86 or 98) or (show or segments) and 56 or 48
            if r.Size.Y.Offset~=h then r.Size=UDim2.new(1,0,0,h) end
            if segments then
                name.Position=offset(left,stacked and 10 or 18)
                r.Symbol.Position=offset(10,stacked and 11 or 19)
                segments.Position=stacked and offset(9,36) or UDim2.new(1,-room,0,6)
                segments.Size=stacked and UDim2.new(1,-18,0,44) or offset(room-9,44)
                return
            end
            if r:FindFirstChild('Symbol') then r.Symbol.Position=UDim2.new(0,10,stacked and 0 or .5,stacked and 15 or -9) end
            local control=r:FindFirstChild('Control')
            if control then control.Position=UDim2.new(1,-room,0,stacked and 50 or (h-44)/2) end
        end
        local divider=make(r,'Frame','Rule',UDim2.new(0,10,1,-1),UDim2.new(1,-20,0,1),colors.BORDER)
        target('DIVIDER',divider)
        divider.BackgroundTransparency=.54
        r:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
        fit()
        return r
    end
    local function control(r,room)
        return make(r,'Frame','Control',UDim2.new(1,-room,0,r.Size.Y.Offset>70 and 50 or (r.Size.Y.Offset-44)/2),offset(room-8,44))
    end
    local function toggle(parent,key,label,desc,icon,reset)
        local r=entry(parent,key,label,desc,icon,reset and 88 or 60,'toggle')
        ui.Tooltip(r,desc)
        -- Existing profile JSON stores visibility, while the privacy switch means hidden.
        local function checked() return if key=='ShowAccountProfile' then not state[key] else state[key] end
        local paint=ui.Switch(r,checked())
        r.Activated:Connect(function() change(key,not state[key]) end)
        if reset then
            r.SwitchTrack.Position=UDim2.new(1,-40,.5,0)
            local undo=button(r,'Reset','',UDim2.new(1,-36,.5,-22),offset(34,44),function() change(key,defaults[key]) end)
            undo.BackgroundTransparency=1; ui.Icon(undo,'reset',8,colors.TEXT_DIM)
        end
        onRender(key,function(animate) paint(checked(),animate==true) end)
    end
    local function slider(parent,key,label,desc,icon,unit,reset)
        local range=limits[key]
        local factor=key=='PanelDepth' and 100 or 1
        local room=reset and 174 or 154
        local r=entry(parent,key,label,desc,icon,room)
        local c=control(r,room)
        local bar=make(c,'Frame','Track',offset(6,20),offset(82,4),colors.BORDER)
        round(bar,2)
        local fill=make(bar,'Frame','Fill',UDim2.new(),full,colors.ACCENT)
        round(fill,2)
        if key=='IconColorShift' then
            bar.BackgroundColor3=white; bar:SetAttribute('FixedColor','BackgroundColor3'); gradient(bar); fill.Visible=false
        end
        local thumb=make(bar,'Frame','Thumb',UDim2.new(),offset(16,13),colors.TEXT)
        if key~='IconColorShift' then target('TRACK',bar) end
        target('THUMB',thumb)
        thumb.AnchorPoint=center; round(thumb,7)
        local value=field(c,'Value','',offset(96,5),offset(47,34))
        value:SetAttribute('ControlSize','Small')
        value.Font,value.TextSize=Enum.Font.GothamMedium,12
        if unit=='ms' then value.TextSize=11 end
        local function format(v)
            if key=='PanelDepth' then return math.round(v)..unit end
            return (key=='AnimationSpeed' and string.format('%.1f',v) or tostring(v))..unit
        end
        local s=ui.Slider(bar,fill,thumb,value,range[1]*factor,range[2]*factor,state[key]*factor,function(v)
            change(key,math.round(v*100/factor)/100)
        end,(range[3] or 1)*factor,format,page)
        onRender(key,function() s:Set(state[key]*factor) end)
        if reset then
            local b=button(c,'Reset','',offset(145,0),offset(24,44),function() change(key,defaults[key]) end)
            b.BackgroundTransparency=1; ui.Icon(b,'reset',4,colors.TEXT_DIM)
        end
    end
    local function segmented(parent,key,label,icon)
        local options=choices[key]
        local c=entry(parent,key,label,'',icon,235,'segments').Control
        local inset=touch and 0 or 3
        local track=make(c,'Frame','Track',offset(0,inset),UDim2.new(1,0,1,-2*inset),colors.SURFACE)
        track:SetAttribute('PanelFill',true)
        round(track,10); outline(track,colors.BORDER).Transparency=.45
        local bubble=make(c,'Frame','SelectionBubble',UDim2.new(),UDim2.new(1/#options,-6,1,-2*inset-6),colors.ACCENT)
        bubble.BackgroundTransparency,bubble.ZIndex=.84,2
        round(bubble,7); outline(bubble,colors.ACCENT).Transparency=.36
        local buttons={}
        for i,option in options do
            local b=button(c,option,option,UDim2.fromScale((i-1)/#options,0),UDim2.fromScale(1/#options,1),function() change(key,option) end)
            b.BackgroundTransparency,b.AutoButtonColor,b.ZIndex=1,false,3
            b.TextScaled,b.TextWrapped,b.TextTruncate=true,false,Enum.TextTruncate.None
            local limit=Instance.new('UITextSizeConstraint',b)
            limit.MinTextSize,limit.MaxTextSize=10,12
            local pad=Instance.new('UIPadding',b)
            pad.PaddingLeft,pad.PaddingRight=UDim.new(0,6),UDim.new(0,6)
            b.MouseEnter:Connect(function() if state[key]~=option then b.TextColor3=colors.TEXT end end)
            b.MouseLeave:Connect(function() if state[key]~=option then b.TextColor3=colors.TEXT_DIM end end)
            buttons[i]=b
        end
        render[key]=function(animate)
            local selected=table.find(options,state[key])
            ui.Tween(bubble,animate and 'Base' or 0,{Position=UDim2.new((selected-1)/#options,3,0,inset+3)})
            for i,b in buttons do
                local active=i==selected
                b.TextColor3=active and colors.TEXT or colors.TEXT_DIM
                b.Font=active and Enum.Font.GothamBold or Enum.Font.GothamMedium
            end
        end
    end
    -- Keep menus outside the scrolling page so the list never moves or clips its neighbours.
    local menus=make(frame.Parent,'Frame','AppearanceMenus',UDim2.new(),full)
    menus.Visible,menus.ZIndex=false,9500
    local dismiss=make(menus,'TextButton','Dismiss',UDim2.new(),full)
    dismiss.Selectable=false
    local hideMenu
    local function closeMenu()
        if hideMenu then hideMenu(); hideMenu=nil end
        menus.Visible=false
    end
    dismiss.Activated:Connect(closeMenu)
    for _,obj in {frame,page,root} do obj:GetPropertyChangedSignal('Visible'):Connect(closeMenu) end
    page:GetPropertyChangedSignal('CanvasPosition'):Connect(closeMenu)
    menus:GetPropertyChangedSignal('AbsoluteSize'):Connect(closeMenu)
    frame.Destroying:Once(function() menus:Destroy() end)
    local function optionMenu(b,key,options,names,currentOption,pick)
        b:SetAttribute('PanelFill',true)
        local edge=outline(b,colors.BORDER)
        edge.Transparency=.35
        local value=text(b,'Value','',offset(12,0),UDim2.new(1,-42,1,0),colors.TEXT,12)
        local arrow=glyph(ui,b,'chevron',0,colors.TEXT_DIM)
        arrow.AnchorPoint,arrow.Position=center,UDim2.new(1,-18,.5,0)
        Instance.new('UIScale',arrow).Scale=.8
        local menu=make(menus,'Frame',key..'Options',UDim2.new(),UDim2.new(),colors.SURFACE)
        menu.Visible,menu.ZIndex=false,2
        round(menu,11); outline(menu,colors.BORDER)
        local shadow=Instance.new('UIShadow',menu)
        shadow.Offset,shadow.BlurRadius,shadow.Transparency=offset(0,5),UDim.new(0,14),.55
        local list=make(menu,'ScrollingFrame','Choices',offset(5,5),UDim2.new(1,-10,1,-10))
        list:SetAttribute('Menu',true)
        local height=touch and 46 or 34
        list.CanvasSize,list.ScrollBarThickness,list.ScrollBarImageColor3=offset(0,#options*height),3,colors.ACCENT
        list.VerticalScrollBarInset=Enum.ScrollBarInset.ScrollBar
        list.Active,list.ElasticBehavior=true,Enum.ElasticBehavior.Never
        list.ScrollingDirection=Enum.ScrollingDirection.Y
        Instance.new('UIListLayout',list).SortOrder=Enum.SortOrder.LayoutOrder
        local function hide()
            if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(menu) then Gui.SelectedObject=b end
            menu.Visible=false
            edge.Color=colors.BORDER
            ui.Tween(arrow,'Base',{Rotation=0})
        end
        b:GetPropertyChangedSignal('AbsolutePosition'):Connect(function() if menu.Visible then closeMenu() end end)
        b.Activated:Connect(function()
            if menu.Visible then closeMenu(); return end
            closeMenu()
            local pos=b.AbsolutePosition-menus.AbsolutePosition
            local screen,size=menus.AbsoluteSize,b.AbsoluteSize
            local above,below=pos.Y-14,screen.Y-pos.Y-size.Y-14
            -- On short screens the category list can overlap the trigger instead of hiding rows.
            local room=key=='ThemeCategory' and screen.Y-16 or math.max(above,below)
            local count=math.min(5,#options,math.max(1,math.floor((room-10)/height)))
            local w,h=math.min(size.X,screen.X-16),count*height+10
            local selected=table.find(options,currentOption())
            local y=below>=h and pos.Y+size.Y+6 or pos.Y-h-6
            if h>math.max(above,below) then y=pos.Y+(size.Y-height)/2-5-(selected-1)*height end
            menu.Size=offset(w,h)
            menu.Position=offset(math.clamp(pos.X+size.X-w,8,screen.X-w-8),math.clamp(y,8,math.max(8,screen.Y-h-8)))
            hideMenu=hide
            menus.Visible,menu.Visible=true,true
            list.CanvasPosition=Vector2.new(0,math.clamp(selected-1-math.floor(count/2),0,#options-count)*height)
            if Gui.SelectedObject==b then Gui.SelectedObject=list[currentOption()] end
            edge.Color=colors.ACCENT
            ui.Tween(arrow,'Base',{Rotation=180})
        end)
        for i,opt in options do
            local item=button(list,opt,'',UDim2.new(),UDim2.new(1,0,0,height),function() closeMenu(); pick(opt) end)
            item.LayoutOrder,item.AutoButtonColor,item.BackgroundColor3=i,false,colors.ACCENT
            text(item,'Caption',names and names[opt] and names[opt].Name or opt,offset(9,0),UDim2.new(1,-35,1,0),colors.TEXT,12)
            local check=glyph(ui,item,'check',0,colors.ACCENT)
            check.AnchorPoint,check.Position=center,UDim2.new(1,-15,.5,0)
            Instance.new('UIScale',check).Scale=.8
            item.MouseEnter:Connect(function() if opt~=currentOption() then ui.Tween(item,'Fast',{BackgroundTransparency=.91}) end end)
            item.MouseLeave:Connect(function() if opt~=currentOption() then ui.Tween(item,'Fast',{BackgroundTransparency=1}) end end)
        end
        return function()
            if menu.Visible then closeMenu() end
            value.Text=list[currentOption()].Caption.Text
            for _,opt in options do
                local item=list[opt]
                item.Symbol.Visible=opt==currentOption()
                item.Caption.Font=opt==currentOption() and Enum.Font.GothamBold or Enum.Font.GothamMedium
                ui.Tween(item,0,{BackgroundTransparency=opt==currentOption() and .82 or 1})
            end
        end
    end
    local function dropdown(parent,key,label,desc,icon,names)
        local room=names and 202 or 158
        local r=entry(parent,key,label,desc,icon,room)
        local pad=touch and 0 or 3
        local b=button(control(r,room),'Dropdown','',offset(0,pad),UDim2.new(1,0,1,-2*pad))
        render[key]=optionMenu(b,key,choices[key],names,function() return state[key] end,function(opt) change(key,opt) end)
    end
    local layer=make(frame.Parent,'Frame','ColorPopover',UDim2.new(),full)
    layer.Visible,layer.ZIndex=false,9800
    local cover=make(layer,'TextButton','Dismiss',UDim2.new(),full)
    local popup=make(layer,'TextButton','Panel',UDim2.new(),offset(268,334),colors.SURFACE)
    popup.Active,popup.ZIndex=true,2
    round(popup,11); outline(popup,colors.BORDER)
    local title=text(popup,'Title','',offset(12,0),UDim2.new(1,-96,0,42),colors.TEXT,13,true)
    local accept=button(popup,'Apply','Apply',UDim2.new(1,-80,0,2),offset(74,44))
    accept.TextColor3=colors.ACCENT
    local preview=make(popup,'Frame','Preview',UDim2.new(0,48,1,-126),offset(32,32),white)
    preview:SetAttribute('FixedColor','BackgroundColor3')
    round(preview,16); outline(preview,colors.TEXT_DIM).Transparency=.3
    local sample=make(popup,'TextButton','Sample',UDim2.new(0,2,1,-132),offset(44,44))
    local pipette=Instance.new('Path2D',sample)
    local points={}
    for _,p in {{13,31},{15,25},{23,17},{21,15},{23,13},{25,15},{29,11},{33,15},{29,19},{31,21},{29,23},{27,21},{19,29},{13,31}} do
        table.insert(points,Path2DControlPoint.new(offset(p[1],p[2])))
    end
    pipette.Color3,pipette.Thickness=colors.TEXT,1.6
    pipette:SetControlPoints(points)
    local hint=text(layer,'Hint','Tap a color in Arod',UDim2.new(.5,-96,0,4),offset(192,32),colors.TEXT,13,true)
    hint.TextXAlignment,hint.BackgroundColor3,hint.BackgroundTransparency=Enum.TextXAlignment.Center,colors.BG,0
    round(hint,8)
    local picking,anchor,selection
    local function pick(color) selection=color end
    local sync=colorPicker(page,pick,touch,popup)
    local function place()
        if not anchor then return end
        local screen=layer.AbsoluteSize
        local w,h=math.min(268,screen.X-12),math.min(334,screen.Y-12)
        local x=anchor.AbsolutePosition.X+anchor.AbsoluteSize.X/2-w/2
        local y=anchor.AbsolutePosition.Y+anchor.AbsoluteSize.Y+6
        if y+h>screen.Y-6 and anchor.AbsolutePosition.Y>h+12 then y=anchor.AbsolutePosition.Y-h-6 end
        popup.Size=offset(w,h)
        popup.Position=offset(math.clamp(x,6,screen.X-w-6),math.clamp(y,6,screen.Y-h-6))
    end
    local function closePicker()
        layer.Visible=false
        picking,anchor=nil,nil
    end
    layer:GetPropertyChangedSignal('AbsoluteSize'):Connect(place)
    page:GetPropertyChangedSignal('Visible'):Connect(closePicker)
    root:GetPropertyChangedSignal('Visible'):Connect(closePicker)
    local dismissDialog
    local function showDialog(overlay)
        if dismissDialog then dismissDialog() end
        dismissDialog=function() overlay.Visible=false end
        overlay.Visible=true
    end
    local function bindDialog(overlay)
        overlay.Panel.Close.Activated:Connect(function() overlay.Visible=false end)
        overlay:GetPropertyChangedSignal('Visible'):Connect(function()
            if not overlay.Visible then dismissDialog=nil; closePicker() end
        end)
        root:GetPropertyChangedSignal('Visible'):Connect(function() if not root.Visible then overlay.Visible=false end end)
    end
    local keyboard=Input.InputBegan:Connect(function(input)
        if input.KeyCode~=Enum.KeyCode.Escape and input.KeyCode~=Enum.KeyCode.ButtonB then return end
        if menus.Visible then closeMenu() elseif layer.Visible then closePicker() elseif dismissDialog then dismissDialog() end
    end)
    frame.Destroying:Once(function() keyboard:Disconnect(); layer:Destroy() end)
    sample.Activated:Connect(function() popup.Visible,hint.Visible=false,true end)
    cover.Activated:Connect(function(input)
        if popup.Visible then closePicker(); return end
        -- Roblox exposes UI colors but not the desktop framebuffer.
        local pos=input.Position
        for _,obj in frame.Parent.Parent:GetGuiObjectsAtPosition(pos.X,pos.Y) do
            if not obj:IsDescendantOf(frame.Parent) or obj:IsDescendantOf(layer) or obj==layer then continue end
            if (obj:IsA('TextLabel') or obj:IsA('TextButton') or obj:IsA('TextBox')) and obj.Text~='' and obj.TextTransparency<1 then
                selection=obj.TextColor3
            elseif obj.BackgroundTransparency<1 then selection=obj.BackgroundColor3
            else continue end
            sync(selection)
            break
        end
        popup.Visible,hint.Visible=true,false
    end)
    accept.Activated:Connect(function()
        if picking then picking('#'..selection:ToHex():upper()) end
        closePicker()
    end)
    local function openPicker(swatch,label,commit)
        picking,anchor,selection=commit,swatch,swatch.BackgroundColor3
        title.Text=label
        layer.Visible,popup.Visible,hint.Visible=true,true,false
        place(); sync(selection)
    end
    local function colorRow(parent,key,label,desc,icon)
        local r=entry(parent,key,label,desc,icon,146)
        local c=control(r,146)
        local swatch=button(c,'Swatch','',offset(0,8),offset(27,28))
        swatch:SetAttribute('FixedColor','BackgroundColor3'); outline(swatch,colors.TEXT_DIM).Transparency=.35
        local input=field(c,'Hex','Default',offset(33,5),offset(79,34))
        input:SetAttribute('ControlSize','Small')
        swatch:SetAttribute('ControlSize','Small')
        input.TextSize=12
        swatch.Activated:Connect(function()
            openPicker(swatch,label,function(hex) change(key,hex) end)
        end)
        local clear=button(c,'Reset','',offset(113,0),offset(25,44),function() change(key,'') end)
        clear.BackgroundTransparency=1; ui.Icon(clear,'reset',4,colors.TEXT_DIM)
        input.FocusLost:Connect(function()
            local hex=input.Text:match('^%s*#?(%x%x%x%x%x%x)%s*$')
            if hex or input.Text=='' then change(key,hex and '#'..hex:upper() or '')
            else input.Text=state[key]; notify('Invalid color','Enter six hex digits or leave the field empty.','WARNING') end
        end)
        onRender(key,function()
            input.Text=state[key]
            swatch.BackgroundColor3=state[key]~='' and Color3.fromHex(state[key]:sub(2)) or colors[inherits[key] or key] or (key=='CursorColor' and white or colors.BORDER)
        end)
    end

    local bg=section('Background','Background')
    local gallery=row(bg,'Gallery',80)
    local custom=stack(bg,'AddMedia',4)
    custom.Visible=false
    local mediaKind='Image'
    local add=row(custom,'Kind',44)
    local imageTab=button(add,'Image','Image',offset(8,0),UDim2.new(.3,-6,1,0))
    local videoTab=button(add,'Video','Video',UDim2.new(.3,6,0,0),UDim2.new(.3,-6,1,0))
    button(add,'UploadHelp',ui.WebMedia and 'URL help' or 'Upload help',UDim2.new(.6,6,0,0),UDim2.new(.4,-14,1,0),function()
        if ui.WebMedia then
            lib:Notify({Title='Direct HTTPS links',Content='Paste a GIF, image, MP4 or WebM from raw GitHub, Discord attachments, Imgur, GIPHY or Tenor. Videos need arod_video.py.',Icon='import',Duration=8})
        else
            lib:Notify({Title='Upload in Studio',Content='Import with Asset Manager, then paste the Roblox asset ID here.',Icon='import',Duration=8})
        end
    end)
    local line=row(custom,'Source',44)
    local media=field(line,'Asset',ui.WebMedia and 'ID, image, GIF, MP4 or WebM URL' or 'Roblox ID or link',offset(8,0),UDim2.new(1,-106,1,0))
    local function selectMedia(kind)
        mediaKind=kind
        imageTab.TextColor3=kind=='Image' and colors.ACCENT or colors.TEXT
        videoTab.TextColor3=kind=='Video' and colors.ACCENT or colors.TEXT
        media.Text=state[kind]
    end
    imageTab.Activated:Connect(function() selectMedia('Image') end)
    videoTab.Activated:Connect(function() selectMedia('Video') end)
    selectMedia('Image')
    local function useMedia()
        local id=mediaSource(ui,mediaKind,media.Text)
        if not id and ui.WebMedia then
            local other=mediaKind=='Video' and 'Image' or 'Video'
            id=mediaSource(ui,other,media.Text)
            if id then mediaKind=other end
        end
        if not id then notify('Invalid media',ui.WebMedia and 'Use a Roblox ID or a direct link from URL help.' or 'Paste an image or video ID or its Roblox link.','WARNING'); return end
        state[mediaKind]=id; custom.Visible=false; change('Background',mediaKind)
    end
    button(line,'Apply','Use URL',UDim2.new(1,-90,0,0),offset(82,44),useMedia)
    media.FocusLost:Connect(function(enter) if enter then useMedia() end end)
    local hint=row(bg,'MediaStatus',32,'TextLabel')
    hint.Text,hint.TextColor3,hint.TextSize,hint.TextWrapped,hint.Font='',colors.TEXT_DIM,11,true,Enum.Font.GothamMedium
    hint.Visible=false
    hint:GetPropertyChangedSignal('Text'):Connect(function() hint.Visible=hint.Text~='' end)
    local track=make(gallery,'ScrollingFrame','Choices',offset(5,0),UDim2.new(1,-10,1,0))
    track.ScrollBarThickness,track.ScrollingDirection=2,Enum.ScrollingDirection.X
    local tiles={}
    local mediaTypes={'None','Theme','Arod','Ember','GIF','Image','Video','Add'}
    for _,kind in mediaTypes do
        local tile=button(track,kind,'',UDim2.new(),offset(49,49),function()
            if kind=='Add' then custom.Visible=not custom.Visible; selectMedia(mediaKind)
            elseif kind=='GIF' and not gif and not ui.WebMedia then
                notify('Add a GIF','Run import_gif.py with a local GIF, then open the new place and select GIF.','WARNING')
            else custom.Visible=false; change('Background',kind) end
        end)
        local label=text(tile,'Caption',kind,offset(-4,51),offset(57,18),colors.TEXT_DIM,11)
        label.TextXAlignment=Enum.TextXAlignment.Center
        outline(tile,colors.TEXT,1.5)
        local glyph=ui.Icon(tile,({None='close',Theme='palette',Arod='orbit',Ember='sun',GIF='pulse',Add='add',Image='photo',Video='monitor'})[kind],15,colors.TEXT)
        glyph.Position=UDim2.new(.5,-9,.5,-9)
        if kind~='None' and kind~='Add' then
            local thumbnail=make(tile,'ImageLabel','Preview',UDim2.new(),full)
            thumbnail.ZIndex,thumbnail.ScaleType=3,Enum.ScaleType.Crop
            local corner=tile.UICorner:Clone()
            corner.Parent=thumbnail
            tile.UICorner:GetPropertyChangedSignal('CornerRadius'):Connect(function()
                corner.CornerRadius=tile.UICorner.CornerRadius
            end)
        end
        local mark=make(tile,'Frame','Checkmark',offset(6,6),offset(15,15),colors.TEXT)
        mark.ZIndex=4; round(mark,8)
        local check=ui.Icon(mark,'check',0,colors.BG); check:SetAttribute('KeepColor',true)
        check.AnchorPoint,check.Position=center,UDim2.fromScale(.5,.5)
        Instance.new('UIScale',check).Scale=.65
        tiles[kind]=tile
    end
    local lastImage
    render.Background=function()
        local x=6
        local hasArt=tiles.Theme.Preview.ImageContent.Object~=nil
        local selected=if state.Background=='Theme' and not hasArt then 'None' else state.Background
        for _,kind in mediaTypes do
            local b=tiles[kind]
            b.Visible=if kind=='Theme' then hasArt else state[kind]~=''
            b.Position=offset(x,7)
            if b.Visible then x+=61 end
            b.Checkmark.Visible=kind==selected
            b.UIStroke.Enabled=b.Checkmark.Visible
        end
        if lastImage~=state.Image then
            lastImage=state.Image
            local id=ui.MediaId(state.Image,'Image')
            tiles.Image.Caption.Text=state.Image:match('^https://') and ui.MediaId(state.Image,'GIF') and 'GIF' or 'Image'
            ui.IconImage(tiles.Image.Preview,id and (id:match('^%d+$') and 'rbxassetid://'..id or id) or '')
        end
        track.CanvasSize=offset(x,0)
    end
    if ui.WebMedia then ui.IconImage(tiles.Ember.Preview,ui.Artwork..'Ember.png') end
    applyBackdrop=backdrop(frame,lib,prefs,hint,tiles,win,page,root)
    slider(bg,'PanelOpacity','Panel opacity','Panels, tabs and buttons','sun','%')
    slider(bg,'GuiTransparency','GUI transparency','Window, artwork and tabs','sun','%')
    slider(bg,'BackgroundStrength','Background strength','Image visibility','photo','%')
    slider(bg,'BackgroundBlur','Background blur','Soften the backdrop','orbit','px')
    slider(bg,'BackgroundSaturation','Background saturation','Still image intensity','palette','%')
    local position=entry(bg,'PositionZoom','Position & zoom','','settings',164)
    local adjustments=stack(bg,'Adjustments')
    do
        adjustments.Visible=false
        local adjust=button(position,'Adjust','Adjust background',UDim2.new(1,-160,.5,-22),offset(152,44),function()
            adjustments.Visible=not adjustments.Visible
        end)
        local function align()
            adjust.Position=UDim2.new(1,-160,0,position.Size.Y.Offset>56 and 46 or 2)
        end
        position:GetPropertyChangedSignal('Size'):Connect(align); align()
        adjust:SetAttribute('PanelFill',true)
        adjustments:GetPropertyChangedSignal('Visible'):Connect(function()
            adjust.Text=adjustments.Visible and 'Done' or 'Adjust background'
        end)
        slider(adjustments,'BackgroundZoom','Zoom','Enlarge the background','search','%')
        slider(adjustments,'BackgroundX','Horizontal position','Left to right when zoomed','navbar','%')
        slider(adjustments,'BackgroundY','Vertical position','Top to bottom when zoomed','monitor','%')
        local reset=row(adjustments,'Reset',44,'TextButton',colors.SURFACE2)
        reset.Text,reset.TextColor3,reset.TextSize,reset.Font='Reset position & zoom',colors.ACCENT,13,Enum.Font.GothamMedium
        reset:SetAttribute('PanelFill',true); round(reset,8)
        reset.Activated:Connect(function()
            for _,key in {'BackgroundZoom','BackgroundX','BackgroundY'} do change(key,defaults[key]) end
        end)
    end
    toggle(bg,'PauseWhileTyping','Pause while typing','Pause while editing text in Arod','keyboard')
    toggle(bg,'PauseWhenUnfocused','Pause when unfocused','Pause when Roblox loses focus','eye')
    slider(bg,'WindowOpacity','Window opacity','Fade the whole window','orbit','%')
    toggle(bg,'SolidWhenFocused','Solid when focused','Keep Arod opaque while Roblox has focus','focus')
    slider(bg,'PanelDepth','Panel depth','Panel shadow strength','layers','%')

    local refreshMusic
    do
        local music=section('Music','Music')
        local source=row(music,'Source',56)
        local mode=button(source,'Mode','',offset(8,6),offset(90,44))
        local choose=button(source,'Choose','+  Choose file',offset(104,6),UDim2.new(1,-112,0,44))
        choose.BackgroundTransparency=1
        choose.TextXAlignment=Enum.TextXAlignment.Left
        local url=field(source,'URL',ui.WebMedia and 'Audio URL or ID' or 'Roblox audio URL or ID',offset(104,6),UDim2.new(1,-170,0,44))
        local add=button(source,'Add','Add',UDim2.new(1,-62,0,6),offset(54,44))
        add:SetAttribute('PanelFill',true)
        local status=row(music,'Status',32,'TextLabel')
        status.Font,status.TextSize,status.TextColor3=Enum.Font.GothamMedium,12,colors.TEXT_DIM
        status.TextXAlignment,status.TextTruncate=Enum.TextXAlignment.Left,Enum.TextTruncate.AtEnd
        local inset=Instance.new('UIPadding',status)
        inset.PaddingLeft,inset.PaddingRight=UDim.new(0,12),UDim.new(0,10)
        local transport=row(music,'Transport',48)
        button(transport,'Toggle','Play',offset(8,0),UDim2.new(.5,-11,0,44)):SetAttribute('PanelFill',true)
        local remove=button(transport,'Remove','Remove',UDim2.new(.5,3,0,0),UDim2.new(.5,-11,0,44))
        remove:SetAttribute('PanelFill',true)
        local list=stack(music,'Tracks',3)
        list.Visible=false
        local play,refresh=musicPlayer(frame,lib,prefs,status,transport)
        refreshMusic=refresh
        local paintSource=optionMenu(mode,'MusicSource',choices.MusicSource,nil,function() return state.MusicSource end,function(v) change('MusicSource',v) end)
        local function fitMusic()
            local narrow=state.MusicSource=='URL' and source.AbsoluteSize.X<330
            source.Size=UDim2.new(1,0,0,narrow and 106 or 56)
            url.Position,url.Size=offset(narrow and 8 or 104,narrow and 56 or 6),UDim2.new(1,narrow and -76 or -172,0,44)
            add.Position=UDim2.new(1,-62,0,narrow and 56 or 6)
        end
        source:GetPropertyChangedSignal('AbsoluteSize'):Connect(fitMusic)
        render.MusicSource=function()
            local file=state.MusicSource=='File'
            choose.Visible,url.Visible,add.Visible=file,not file,not file
            list.Visible=false
            paintSource();fitMusic();refresh()
        end
        local function selectTrack(id)
            state.MusicTrack=id
            list.Visible=false
            play()
        end
        choose.Activated:Connect(function()
            if #state.MusicLibrary==0 then
                status.Text='Choose URL to add your first track.'
                return
            end
            if list.Visible then list.Visible=false;return end
            for _,v in list:GetChildren() do if v:IsA('GuiButton') then v:Destroy() end end
            for i,track in state.MusicLibrary do
                local item=row(list,'Track'..i,44,'TextButton',colors.SURFACE2)
                item:SetAttribute('PanelFill',true);round(item,8)
                text(item,'NameLabel',track.name,offset(12,0),UDim2.new(1,-50,1,0),colors.TEXT,12)
                local check=glyph(ui,item,'check',0,colors.ACCENT)
                check.Position,check.Visible=UDim2.new(1,-30,.5,-9),state.MusicTrack==track.id
                item.Activated:Connect(function() selectTrack(track.id) end)
            end
            list.Visible=true
        end)
        local function addTrack()
            local id=ui.MediaId(url.Text,'Audio')
            if not id then status.Text=ui.WebMedia and 'Use an audio ID or a direct MP3, OGG or WAV link.' or 'Enter a Roblox audio ID or asset link.';return end
            for _,track in state.MusicLibrary do
                if track.id==id then url.Text='';selectTrack(id);return end
            end
            if #state.MusicLibrary>=8 then status.Text='Library full. Remove a track first.';return end
            local label=url.Text:match('/%d+/([%w_%-]+)')
            local name=label and label:gsub('[_%-]+',' '):sub(1,36) or 'Audio'
            local tracks=table.clone(state.MusicLibrary)
            local filename=id:match('^https://[^?]*/([%w_%.%-]+)')
            table.insert(tracks,{id=id,name=filename and filename:sub(1,60) or id:match('^%d+$') and name..' '..id or 'Linked audio'})
            state.MusicLibrary=tracks
            url.Text='';selectTrack(id)
        end
        url.FocusLost:Connect(function(enter) if enter then addTrack() end end)
        add.Activated:Connect(addTrack)
        remove.Activated:Connect(function()
            local tracks=table.clone(state.MusicLibrary)
            for i,track in tracks do if track.id==state.MusicTrack then table.remove(tracks,i);break end end
            state.MusicLibrary,state.MusicTrack=tracks,''
            list.Visible=false;refresh()
        end)
        table.insert(settings,{name='Music',path='Appearance › Music',more='audio file url choose track',target=music.Parent})
        slider(music,'MusicVolume','Volume','Adjust the music volume','sound','%')
        toggle(music,'MusicOnlyFocused','Only When Focused','Pause music when the window loses focus','music')
        toggle(music,'MusicTitlebarVisualizer','Titlebar Visualizer','Show bars for the playing track in the title bar','pulse')
    end
    local anim=section('Animations','Animations')
    toggle(anim,'EnableAnimations','Enable animations','Motion throughout Arod','spark')
    slider(anim,'AnimationSpeed','Animation speed','Transition speed','pulse','×')
    segmented(anim,'AnimationStyle','Animation style','prism')
    dropdown(anim,'ButtonSound','Button sound','Play a sound on press','sound')

    local features=section('Interface','Interface')
    toggle(features,'InterfaceGrid','Interface grid','Add a subtle grid overlay','grid')
    local fontLabel=entry(features,'AppFont','App Font','Font used throughout Arod','font',107)
    local currentFont=text(fontLabel,'Current','',UDim2.new(1,-112,0,0),UDim2.new(0,101,1,0),colors.TEXT,12)
    currentFont.TextXAlignment=Enum.TextXAlignment.Right
    local fontList=row(features,'FontOptions',62,'ScrollingFrame')
    fontList.CanvasSize,fontList.AutomaticCanvasSize=UDim2.new(),Enum.AutomaticSize.X
    fontList.ScrollBarThickness,fontList.ScrollingDirection=3,Enum.ScrollingDirection.X
    local stripLayout=Instance.new('UIListLayout',fontList)
    stripLayout.FillDirection,stripLayout.SortOrder,stripLayout.Padding=Enum.FillDirection.Horizontal,Enum.SortOrder.LayoutOrder,UDim.new(0,5)
    local padding=Instance.new('UIPadding',fontList)
    padding.PaddingLeft,padding.PaddingRight,padding.PaddingTop=UDim.new(0,7),UDim.new(0,7),UDim.new(0,4)
    local tileSize=touch and offset(48,48) or offset(39,44)
    local addFont=button(fontList,'Add','+',UDim2.new(),tileSize)
    addFont.TextSize,addFont.BackgroundTransparency=21,.6
    outline(addFont,colors.BORDER)
    local function fontTile(name,order)
        local b=button(fontList,name,'Aa',UDim2.new(),tileSize,function() change('AppFont',name) end)
        b.FontFace,b.TextSize,b.LayoutOrder=faces[name],19,order
        b:SetAttribute('PreviewFont',true)
        outline(b,colors.BORDER,1.4)
        local mark=make(b,'Frame','Checkmark',offset(3,3),offset(13,13),colors.TEXT)
        round(mark,7)
        local check=ui.Icon(mark,'check',0,colors.BG)
        check:SetAttribute('KeepColor',true)
        check.AnchorPoint,check.Position=center,UDim2.fromScale(.5,.5)
        Instance.new('UIScale',check).Scale=.55
    end
    for i,name in fonts do fontTile(name,i+1) end
    render.AppFont=function()
        currentFont.Text=state.AppFont
        if not fontList:FindFirstChild(state.AppFont) then fontTile(state.AppFont,1) end
        for _,b in fontList:GetChildren() do
            if not b:FindFirstChild('Checkmark') then continue end
            local selected=b.Name==state.AppFont
            b.Checkmark.Visible=selected
            b.UIStroke.Color=selected and colors.TEXT or colors.BORDER
            b.BackgroundTransparency=selected and .25 or .65
        end
    end
    toggle(features,'ColorfulIcons','Colorful icons','Give each icon its own hue','palette')
    slider(features,'IconColorShift','Icon color shift','Rotate the palette','palette','°')
    local nav=section('Navigation','Navigation')
    dropdown(nav,'NavbarPosition','Navbar position','Where the main navigation sits','navbar')
    onRender('NavbarPosition',function()
        local edge=nav.NavbarPosition.Symbol.Edge
        local side=state.NavbarPosition
        local horizontal=side=='Top' or side=='Bottom'
        edge.Size=horizontal and offset(10,2) or offset(2,8)
        edge.Position=horizontal and offset(9,side=='Top' and 6 or 12) or offset(side=='Left' and 5 or 13,9)
    end)
    segmented(nav,'NavigationStyle','Navigation style','grid')
    segmented(nav,'TopBarStyle','Top bar style','settings')

    local function imageField(parent,key,label,description)
        local r=entry(parent,key,label,description,'photo',196)
        local c=control(r,196)
        local id=field(c,'Asset',ui.WebMedia and 'Image URL or ID' or 'Roblox image ID',offset(0,0),offset(144,44))
        local reset=button(c,'Reset','',offset(144,0),offset(44,44),function() change(key,'') end)
        reset.BackgroundTransparency=1; ui.Icon(reset,'reset',13,colors.TEXT_DIM)
        id.FocusLost:Connect(function()
            local value=id.Text:match('^%s*(.-)%s*$')
            local nextId=value=='' and '' or ui.MediaId(value,'Image')
            if not nextId then
                id.Text=state[key]
                notify('Invalid image','Use a Roblox image ID or link.','WARNING')
            elseif nextId~=state[key] then change(key,nextId)
            else id.Text=nextId end
        end)
        render[key]=function() id.Text=state[key] end
    end
    local windowRows=section('Window','Window')
    toggle(windowRows,'ShowAccountProfile','Hide account profile','Hide your name and avatar in the sidebar','user')
    onRender('ShowAccountProfile',function() configs.Footer.Profile:SetAttribute('HideIdentity',not state.ShowAccountProfile) end)
    toggle(windowRows,'ShowNavigationArrows','Show navigation arrows','Back and forward in the title bar','reset')
    segmented(windowRows,'ReopenIconShape','Reopen icon shape','orbit')
    local refreshMedia
    do
        local row=entry(windowRows,'ReopenImage','Reopen image','Roblox ID or GIF link','photo',0,'media')
        local c=make(row,'Frame','Control',offset(10,35),UDim2.new(1,-20,0,48),colors.BG)
        target('INPUT',c)
        round(c,10)
        local edge=outline(c,colors.BORDER)
        local input=field(c,'Asset',ui.WebMedia and 'Image or GIF URL, or ID' or 'Roblox ID or .gif link',offset(12,2),UDim2.new(1,-95,0,44))
        input.BackgroundTransparency,input.TextXAlignment=1,Enum.TextXAlignment.Left
        input.UIStroke.Enabled=false
        input.TextSize=14
        local status=row.Description
        local function feedback(value,failed)
            status.Text,status.TextColor3=value,failed and colors.DANGER or colors.TEXT_DIM
            edge.Color=input:IsFocused() and colors.ACCENT or failed and colors.DANGER or colors.BORDER
        end
        local reset=button(c,'Reset','Clear',UDim2.new(1,-74,0,2),offset(72,44),function()
            change('ReopenImage',state.ReopenImage=='' and Gif.bundled or '')
        end)
        reset.BackgroundTransparency=1
        reset.TextColor3=colors.ACCENT
        make(c,'Frame','Divider',UDim2.new(1,-75,0,12),offset(1,24),colors.BORDER)
        input.Focused:Connect(function()
            edge.Color,edge.Thickness=colors.ACCENT,1.5
            input.CursorPosition=#input.Text+1
            input.SelectionStart=1
        end)
        input.FocusLost:Connect(function()
            edge.Thickness=1
            local raw=input.Text:match('^%s*(.-)%s*$')
            local value=raw=='' and '' or mediaSource(ui,'ReopenImage',raw)
            if not value then
                input.Text=state.ReopenImage
                feedback('Invalid ID or image link',true)
                return
            end
            edge.Color=colors.BORDER
            change('ReopenImage',value)
        end)
        local symbol=windowRows.ReopenIconShape.Symbol
        symbol:SetAttribute('KeepColor',true)
        local preview=make(symbol,'ImageLabel','Preview',offset(-4,-4),offset(26,26),Color3.new())
        preview:SetAttribute('FixedColor','*')
        preview.ScaleType=Enum.ScaleType.Fit
        preview.ZIndex=0
        outline(preview,colors.ACCENT,1.4)
        local corner=round(preview,4)
        local function refreshImage(loaded)
            for _,part in symbol:GetChildren() do
                if part~=preview and (part:IsA('GuiObject') or part:IsA('Path2D')) then part.Visible=not loaded end
            end
        end
        local radii={Square=UDim.new(),Rounded=UDim.new(0,8),Circle=UDim.new(.5,0)}
        local launcher=frame.Parent.Reopen
        local setMedia
        setMedia,refreshMedia=require(script.ReopenMedia)(lib,page,root,preview,launcher,refreshImage,feedback)
        render.ReopenImage=function()
            input.Text=state.ReopenImage
            reset.Text=state.ReopenImage=='' and 'Use GIF' or 'Clear'
            setMedia(state.ReopenImage)
        end
        onRender('ReopenIconShape',function(animate)
            local radius=radii[state.ReopenIconShape]
            launcher.UICorner.CornerRadius=radius
            local scaled=UDim.new(radius.Scale,math.round(radius.Offset*preview.Size.X.Offset/launcher.Size.X.Offset))
            -- UDim has no Lerp method, so use TweenService for the preview radius.
            ui.Tween(corner,animate and lib:MotionInfo('Base') or 0,{CornerRadius=scaled})
        end)
    end
    slider(windowRows,'WindowCornerRadius','Window corner radius','Round the window corners','monitor','px',true)
    slider(windowRows,'WindowBorderThickness','Window border thickness','Width of the window outline','edit','px',true)
    colorRow(windowRows,'WindowBorderColor','Window border color','Leave blank to use the theme','palette')
    toggle(windowRows,'RainbowBorder','Rainbow border','Cycle the outline through the spectrum','orbit')

    local function cursorSettings()
        local api=lib.CursorLib
        local effects={}
        for k in api.Effects do table.insert(effects,k) end
        table.sort(effects,function(a,b) return api.Effects[a].Order<api.Effects[b].Order end)
        table.insert(effects,1,'None')
        choices.CursorEffect=effects
        local sectionRows=section('Cursor','Cursor')
        toggle(sectionRows,'CustomCursor','Custom cursor','Use a custom pointer with a mouse','cursor')
        local options=stack(sectionRows,'Options')
        slider(options,'CursorSize','Size','Pointer width','monitor','px',true)
        colorRow(options,'CursorColor','Cursor color','Blank uses white','palette')
        slider(options,'CursorOpacity','Cursor opacity','Pointer and effects','sun','%')
        dropdown(options,'CursorEffect','Effect','For the default arrow','spark',api.Effects)
        imageField(options,'CursorImage','Cursor image','Blank uses the arrow')
        toggle(options,'CursorCentered','Center cursor','Center the pointer on the click','grid')
        toggle(options,'CursorBlurry','Smooth image','Smooth custom image pixels','photo')
        local pointer
        local function clear()
            if pointer then pointer:Destroy(); pointer=nil end
        end
        frame.Destroying:Connect(clear)
        frame:GetPropertyChangedSignal('Visible'):Connect(function()
            if pointer then api:SetActive(pointer,frame.Visible) end
        end)
        return function(key)
            options.Visible=state.CustomCursor
            if not state.CustomCursor then clear(); return end
            local custom=state.CursorImage~=''
            options.CursorEffect.Visible=not custom
            if custom and menus.CursorEffectOptions.Visible then closeMenu() end
            options.CursorBlurry.Visible=custom
            if not pointer then pointer=api.new() end
            pointer.Size,pointer.Transparency=state.CursorSize,1-state.CursorOpacity/100
            pointer.Centered,pointer.Blurry=state.CursorCentered,state.CursorBlurry
            if pointer.Image~=state.CursorImage then
                pointer.Image=state.CursorImage
                if pointer.Image:match('^https://') then
                    local link=pointer.Image
                    task.defer(function()
                        local uri=ui.ResolveMedia(link,'Image')
                        if not uri and pointer and pointer.Image==link then notify('Cursor unavailable','Check the image URL.','WARNING') end
                    end)
                end
            end
            pointer.Color=state.CursorColor=='' and white or Color3.fromHex(state.CursorColor:sub(2))
            if not key or key=='CustomCursor' or key=='CursorEffect' or key=='CursorImage' then
                if pointer.Effects[1] then pointer.Effects[1]:Destroy() end
                local effect=state.CursorEffect
                if not custom and effect~='None' then pointer[effect](pointer,effect:find('Glow') and {Color=colors.ACCENT} or nil) end
            end
            if frame.Visible and not pointer.Active then api:SetActive(pointer) end
        end
    end
    local updateCursor=cursorSettings()

    local customization=section('Customization','Customization')
    local panels={}
    local function expand(name,detail,n)
        local head=row(customization,name,touch and 48 or 38,'TextButton')
        local arrow=ui.Icon(head,'chevron',10,colors.TEXT_DIM)
        arrow.Rotation=-90
        local caption=text(head,'Caption',name,offset(36,0),UDim2.new(1,-90,1,0),colors.TEXT,13,true)
        local hint=text(head,'Hint',detail,offset(126,0),UDim2.new(1,-168,1,0),colors.TEXT_DIM,11)
        local function align()
            local x=46+math.ceil(caption.TextBounds.X)
            hint.Position,hint.Size=offset(x,0),UDim2.new(1,-x-46,1,0)
        end
        caption:GetPropertyChangedSignal('TextBounds'):Connect(align)
        align()
        local badge=text(head,'Count',tostring(n),UDim2.new(1,-35,.5,-10),offset(24,20),colors.TEXT_DIM,12)
        badge.BackgroundTransparency,badge.BackgroundColor3,badge.TextXAlignment=.12,colors.SURFACE2,Enum.TextXAlignment.Center
        round(badge,10)
        local body=stack(customization,name..'Options')
        body.Visible=false
        panels[name]={head=head,body=body,arrow=arrow}
        head.Activated:Connect(function()
            body.Visible=not body.Visible
            ui.Tween(arrow,'Base',{Rotation=body.Visible and 0 or -90})
        end)
        return body
    end
    local palette=expand('Colors','Palette and semantic hues',9)
    for i,role in roles do
        colorRow(palette,role[1],role[2],role[3])
        palette[role[1]].Visible=i<=9
    end
    local typography=expand('Typography','Font family',1)
    local search=field(typography,'SearchFonts','Search fonts and styles',UDim2.new(),UDim2.new(1,0,0,44))
    local results=row(typography,'Results',22,'TextLabel')
    results.Font,results.TextSize,results.TextColor3=Enum.Font.GothamMedium,12,colors.TEXT_DIM
    local browser=row(typography,'MoreFonts',156,'ScrollingFrame')
    browser.ScrollBarThickness,browser.ScrollBarImageColor3,browser.ScrollingDirection=4,colors.ACCENT,Enum.ScrollingDirection.Y
    for _,label in {search,results} do label:SetAttribute('PreviewFont',true) end
    local jumpId=0
    local function reveal(target,scroller,mark)
        ui.RevealSection(target)
        local scroll=scroller or page
        jumpId+=1
        local id=jumpId
        task.defer(function()
            -- Let the nested lists update the outer canvas before scrolling to a new row.
            for _=1,3 do Run.RenderStepped:Wait() end
            if id~=jumpId or not frame.Visible or not scroll.Visible or not target:IsDescendantOf(scroll) then return end
            scroll.CanvasPosition=Vector2.new(0,scroll.CanvasPosition.Y+target.AbsolutePosition.Y-scroll.AbsolutePosition.Y-4)
            if not mark then return end
            local border=outline(target,colors.ACCENT,1.5)
            border.BorderStrokePosition=Enum.BorderStrokePosition.Inner
            task.delay(1.25,function() border:Destroy() end)
        end)
    end
    addFont.Activated:Connect(function()
        typography.Visible,panels.Typography.arrow.Rotation=true,0
        reveal(search)
    end)
    local matches,slots={},{}
    -- Reuse the visible previews so opening Settings doesn't fetch every font file.
    for i=1,8 do
        local b=button(browser,'Font','',UDim2.new(),UDim2.new(.5,-8,0,48))
        b:SetAttribute('PreviewFont',true)
        b.BackgroundTransparency=.2
        local sample=text(b,'Example','Aa',offset(5,0),offset(42,48),colors.TEXT,19)
        sample.TextXAlignment=Enum.TextXAlignment.Center
        local caption=text(b,'NameLabel','',offset(49,2),UDim2.new(1,-53,1,-4),colors.TEXT,12)
        caption.TextWrapped=true
        sample:SetAttribute('PreviewFont',true); caption:SetAttribute('PreviewFont',true)
        outline(b,colors.ACCENT,1.5)
        b.Activated:Connect(function()
            change('AppFont',b.Name)
            typography.Visible,panels.Typography.arrow.Rotation=false,-90
            fontList.CanvasPosition=Vector2.zero
            reveal(fontLabel)
        end)
        slots[i]=b
    end
    local function previews()
        local first=math.floor(browser.CanvasPosition.Y/52)*2
        for i,b in slots do
            local index=first+i
            local name=matches[index]
            b.Visible=name~=nil
            if not name then continue end
            b.Name,b.NameLabel.Text,b.Example.FontFace=name,name,faces[name]
            b.Position=UDim2.new((index-1)%2/2,3,0,math.floor((index-1)/2)*52+2)
            b.UIStroke.Enabled=name==state.AppFont
        end
    end
    local function filterFonts()
        table.clear(matches)
        local query=search.Text:lower():gsub('%s','')
        for _,name in fontNames do
            if aliases[name]:find(query,1,true) then table.insert(matches,name) end
        end
        results.Text=#matches==0 and 'No matching fonts' or #matches..(#matches==1 and ' font' or ' fonts')
        browser.CanvasPosition=Vector2.zero
        browser.CanvasSize=offset(0,math.ceil(#matches/2)*52)
        browser.Size=UDim2.new(1,0,0,math.min(156,browser.CanvasSize.Y.Offset))
        previews()
    end
    typography:GetPropertyChangedSignal('Visible'):Connect(previews)
    browser:GetPropertyChangedSignal('CanvasPosition'):Connect(previews)
    search:GetPropertyChangedSignal('Text'):Connect(filterFonts)
    filterFonts()

    local sizes=expand('Layout','Radii, borders, control sizing',5)
    slider(sizes,'WindowCornerRadius','Window corner radius','Round the window corners',nil,'px',true)
    slider(sizes,'WindowBorderThickness','Window border width','Thickness of the outer border',nil,'px',true)
    slider(sizes,'PanelDepth','Panel depth','Shadow intensity on panels',nil,'%',true)
    colorRow(sizes,'WindowBorderColor','Window border color','Leave blank to use the theme')
    toggle(sizes,'RainbowBorder','Rainbow border','Cycle the outline through the spectrum',nil,true)
    for _,item in sizing do
        slider(sizes,item[1],item[2],item[3],nil,'px',true)
        sizes[item[1]].Visible=false
    end
    local motion=expand('Motion','Animation durations and easing',#timing)
    panels.Motion.head.Visible=false
    for _,item in timing do
        local key,label,desc=table.unpack(item)
        if limits[key] then
            slider(motion,key,label,desc,nil,'ms',true)
        else
            local r=entry(motion,key,label,desc,nil,223)
            local c=control(r,223)
            local curve=field(c,'Curve','ease-out',offset(0,5),offset(187,34))
            curve.Font,curve.TextSize=Enum.Font.Code,12
            curve:SetAttribute('ControlSize','Small')
            curve.FocusLost:Connect(function()
                local value=curve.Text:lower():match('^%s*(.-)%s*$')
                if not ui.Curve(value) then
                    curve.Text=state[key]
                    notify('Invalid easing','Use linear, ease, ease-in, ease-out, ease-in-out or cubic-bezier(x1,y1,x2,y2).','WARNING')
                    return
                end
                change(key,value)
            end)
            local undo=button(c,'Reset','',offset(188,0),offset(27,44),function() change(key,defaults[key]) end)
            undo.BackgroundTransparency=1; ui.Icon(undo,'reset',4,colors.TEXT_DIM)
            render[key]=function() curve.Text=state[key] end
        end
    end
    local tools=row(customization,'Tools',touch and 56 or 46)
    local stackedTools=false
    local function tool(name,label,kind)
        local b=button(tools,name,'',UDim2.new(),UDim2.new())
        b.BackgroundTransparency=1
        local icon=glyph(ui,b,kind,0,colors.TEXT)
        icon.AnchorPoint=center
        local caption=text(b,'Label',label,UDim2.new(),UDim2.new(1,-28,0,18),colors.TEXT,12,true)
        caption.AnchorPoint,caption.Position,caption.TextXAlignment=center,UDim2.new(.5,12,.5,0),Enum.TextXAlignment.Center
        caption.TextScaled,caption.TextWrapped,caption.TextTruncate=true,false,Enum.TextTruncate.None
        local limit=Instance.new('UITextSizeConstraint',caption)
        limit.MinTextSize,limit.MaxTextSize=10,12
        local function align()
            icon.Position=stackedTools and UDim2.new(.5,0,.5,-10) or UDim2.new(.5,-math.round(caption.TextBounds.X/2)-3,.5,0)
        end
        caption:GetPropertyChangedSignal('TextBounds'):Connect(align)
        caption:GetPropertyChangedSignal('Position'):Connect(align)
        align()
        if kind=='eye' then
            icon.Pupil.Visible=false
            local slash=make(icon,'Frame','Slash',offset(9,9),offset(19,1.6),colors.TEXT)
            slash.AnchorPoint,slash.Rotation=center,45
            round(slash,1)
        end
        return b
    end
    local docs=tool('Docs','Docs','book')
    local advanced=tool('Advanced','Advanced','eye')
    local resetAll=tool('ResetAll','Reset all','reset')
    local function fitTools()
        local width=math.clamp(tools.AbsoluteSize.X-16,0,292)
        stackedTools=width<252
        tools.Size=UDim2.new(1,0,0,stackedTools and 60 or touch and 56 or 46)
        local x=4
        for _,b in {docs,advanced,resetAll} do
            local w=math.round(width*(b==docs and .26 or b==advanced and .395 or .345))
            b.Position,b.Size=offset(x,4),UDim2.new(0,w,1,-8)
            x+=w+4
            b.Label.Position=stackedTools and UDim2.new(.5,0,.5,11) or UDim2.new(.5,12,.5,0)
            b.Label.Size=UDim2.new(1,stackedTools and -4 or -28,0,18)
        end
    end
    tools:GetPropertyChangedSignal('AbsoluteSize'):Connect(fitTools)
    fitTools()
    local function setAdvanced(on)
        for i=10,#roles do palette[roles[i][1]].Visible=on end
        for _,item in sizing do sizes[item[1]].Visible=on end
        panels.Colors.head.Count.Text=on and tostring(#roles) or '9'
        panels.Layout.head.Count.Text=on and tostring(5+#sizing) or '5'
        panels.Motion.head.Visible=on
        if not on then motion.Visible=false; ui.Tween(panels.Motion.arrow,0,{Rotation=-90}) end
        advanced.Symbol.Slash.Visible,advanced.Symbol.Pupil.Visible=not on,on
        advanced.BackgroundTransparency=on and 0 or 1
        advanced.BackgroundColor3=colors.TEXT
        advanced.Label.TextColor3=on and colors.BG or colors.TEXT
        ui.Tint(advanced.Symbol,advanced.Label.TextColor3)
    end
    advanced.Activated:Connect(function()
        setAdvanced(not panels.Motion.head.Visible)
        reveal(customization)
    end)
    local resetPrompt
    local function cancelReset()
        if resetPrompt then resetPrompt:Destroy(); resetPrompt=nil end
    end
    for _,obj in {frame,page,root} do obj:GetPropertyChangedSignal('Visible'):Connect(cancelReset) end
    local function reset()
        cancelReset()
        resetPrompt=lib:Notify({Title='Reset appearance?',Content='Restore defaults. Saved themes stay in your library.',Icon='reset',OnYes=function()
            if not frame.Parent or not frame.Visible or not page.Visible or not root.Visible then return end
            ref:Set({}); theme:Set('Violet')
        end})
    end
    resetAll.Activated:Connect(reset)

    local manager=section('SavedThemes','Saved themes')
    local store=ui.ThemeStore()
    local manage=entry(manager,'Manage','Manage',ui.Persistent and 'Arod UI/Themes' or 'Saved in this Play session',nil,118)
    local folder=button(control(manage,118),'OpenFolder','Open folder',offset(0,3),UDim2.new(1,0,1,-6))
    local folderList=stack(manager,'Folder',3)
    folderList.Visible=false
    local nameRow=row(manager,'NameRow',44)
    local themeName=field(nameRow,'ThemeName','Theme name',offset(8,1),UDim2.new(1,-16,1,-2))
    local themeActions=row(manager,'Actions',68)
    local exchange=stack(manager,'Transfer',5)
    exchange.Visible=false
    local header=row(exchange,'Header',26)
    ui.Icon(header,'code',8,colors.ACCENT)
    local filename=text(header,'Filename','theme.json',offset(32,0),UDim2.new(1,-140,1,0),colors.TEXT,13,true)
    local bytes=text(header,'Bytes','',UDim2.new(1,-108,0,0),offset(100,26),colors.ACCENT,12)
    bytes.TextXAlignment=Enum.TextXAlignment.Right
    local editor=configs:CodeEditor()
    local code=editor.Box
    local panel=code.Parent.Parent
    panel.LayoutOrder,panel.Parent=1,exchange
    code.PlaceholderText='Paste theme JSON here'
    local actions=row(exchange,'Actions',touch and 48 or 40)
    actions.LayoutOrder=2
    local function fitEditor()
        local height=page.AbsoluteWindowSize.Y-header.Size.Y.Offset-actions.Size.Y.Offset-20
        panel.Size=UDim2.new(1,0,0,math.clamp(height,64,190))
    end
    page:GetPropertyChangedSignal('AbsoluteWindowSize'):Connect(fitEditor)
    fitEditor()
    button(actions,'SelectAll',ui.CanCopy and 'Copy JSON' or 'Select all',UDim2.new(),UDim2.new(1/3,-4,1,0),function()
        if ui.Copy(code.Text) then notify('Copied','Theme JSON copied to the clipboard.'); return end
        code:CaptureFocus(); code.CursorPosition=#code.Text+1; code.SelectionStart=1
    end)
    local transfer=button(actions,'Apply','Apply theme',UDim2.new(2/3,2,0,0),UDim2.new(1/3,-2,1,0))
    outline(transfer,colors.ACCENT)
    local importing,baseline=false,''
    local importDraft,exportDraft='',nil
    local function keepDraft()
        if not exchange.Visible then return end
        if importing then importDraft=code.Text
        else exportDraft=code.Text~=baseline and code.Text or nil end
        exchange.Visible=false
    end
    button(actions,'KeepDraft','Keep draft',UDim2.new(1/3,1,0,0),UDim2.new(1/3,-5,1,0),keepDraft)
    local function editorStatus()
        filename.Text='theme.json'..(code.Text~=baseline and '  •  Edited' or '')
        bytes.Text=#code.Text..' / 4096 B'
        bytes.TextColor3=#code.Text>4096 and colors.DANGER or colors.ACCENT
    end
    code:GetPropertyChangedSignal('Text'):Connect(editorStatus)
    local function snapshot()
        local style=ref:Get()
        for _,key in preferenceKeys do style[key]=nil end
        return {theme=theme:Get(),appearance=style,icon=theme.icons:Get(),savedIcons=theme.icons.Saved:Get()}
    end
    local function apply(data)
        if type(data)~='table' or type(data.theme)~='string' or not lib:ThemeColors(data.theme) or type(data.appearance)~='table' then
            notify('Invalid theme','Paste the complete JSON from Export.','DANGER'); return false
        end
        local style=table.clone(data.appearance)
        for _,key in preferenceKeys do style[key]=state[key] end
        local icons=data.icon~=nil or data.savedIcons~=nil or data.reopenIcon~=nil
        if not ref:Validate(style) or (icons and not ui.NormalizeIcons(data)) then
            notify('Invalid theme','Check the appearance and icon values.','DANGER'); return false
        end
        ref:Set(style); theme:Set(data.theme)
        if icons then theme.icons.Saved:Set(data.savedIcons); theme.icons:Set(data.icon) end
        return true
    end
    local function readTheme(name)
        local raw=store.read(name)
        if not raw or #raw>32768 then return nil end
        local ok,data=pcall(Http.JSONDecode,Http,raw)
        if ok then return data end
        return nil
    end
    local function writeTheme(name,data)
        if name=='' or ui.CleanName(name)~=name then return false,'Use 1–32 letters, digits, spaces, _ or -.' end
        local ok,raw=pcall(Http.JSONEncode,Http,data)
        if not ok then return false,'Could not encode theme.' end
        return store.write(name,raw)
    end
    function ref:SaveIcons(source,icons)
        local name=themeName.Text:match('^%s*(.-)%s*$')
        if ui.CleanName(name)~=name or not store.exists(name) then return false,'Load or save a theme in Saved themes first.' end
        local data=readTheme(name)
        if type(data)~='table' or not self:Validate(data.appearance) or type(data.theme)~='string' or not lib:ThemeColors(data.theme) then
            return false,'Could not read the saved theme.'
        end
        for _,key in preferenceKeys do data.appearance[key]=nil end
        return writeTheme(name,{theme=data.theme,appearance=data.appearance,icon=source,savedIcons=icons})
    end
    local editTheme
    local function refreshFolder()
        for _,b in folderList:GetChildren() do if b:IsA('GuiObject') then b:Destroy() end end
        local names=store.list()
        if #names==0 then
            local empty=row(folderList,'Empty',42,'TextLabel')
            empty.Text,empty.Font,empty.TextSize,empty.TextColor3='Name your theme, then press Save.',Enum.Font.GothamMedium,12,colors.TEXT_DIM
        end
        for _,name in names do
            local item=row(folderList,'SavedTheme',46)
            button(item,'Load',name,UDim2.new(),UDim2.new(1,-78,1,0),function()
                if apply(readTheme(name)) then themeName.Text=name; folderList.Visible=false; notify('Theme loaded',name) end
            end)
            button(item,'Edit','Edit',UDim2.new(1,-72,0,0),offset(72,46),function() editTheme(name) end)
        end
    end
    local openReference=reference(frame,ui,root,prefs,showDialog)
    bindDialog(frame.Parent.CustomizationReference)
    docs.Activated:Connect(openReference)
    editTheme=themeEditor(frame,ui,showDialog,openPicker,change,theme,snapshot,apply,store,readTheme,function(name,previous)
        local ok,reason=writeTheme(name,snapshot())
        if not ok then return false,reason end
        if previous and name~=previous then
            local removed=store.delete(previous)
            if not removed then notify('Original kept','Saved the new theme; the original file is still available.','WARNING') end
        end
        themeName.Text=name; refreshFolder()
        notify(previous and 'Theme updated' or 'Theme added',name)
        return true
    end)
    bindDialog(frame.Parent.ThemeEditor)
    local paintGallery,indexGallery=themeGallery(lib,page.ThemeSwatches,theme,optionMenu,
        function(name,illustrated)
            state.BG=''
            state.Background=illustrated and 'Theme' or 'None'
            ref:SelectTheme(name)
        end,
        function() editTheme() end,
        function() refreshFolder(); folderList.Visible=true; reveal(manager) end,
        function() ref:ThemeChanged() end)
    folder.Activated:Connect(function() refreshFolder(); folderList.Visible=not folderList.Visible end)
    local function applyEditor()
        if #code.Text>4096 then notify('Theme too large','Trim the JSON to 4096 bytes.','WARNING'); return false end
        local ok,data=pcall(Http.JSONDecode,Http,code.Text)
        if not ok then notify('Invalid JSON','Check the syntax. Your draft is still here.','DANGER'); return false end
        if not apply(data) then return false end
        if importing then importDraft='' else exportDraft=nil end
        baseline=code.Text
        editorStatus()
        exchange.Visible=false
        return true
    end
    local function save(overwrite)
        local name=themeName.Text:match('^%s*(.-)%s*$')
        if #name==0 or #name>32 or name:find('%c') then notify('Name required','Use 1–32 characters for the theme name.','WARNING'); return end
        if store.exists(name) and not overwrite then notify('Name already used','Choose another name or use Update.','WARNING'); return end
        if not store.exists(name) and overwrite then notify('Choose a saved theme','Open the folder to load one, or use Save.','WARNING'); return end
        if exchange.Visible and code.Text~=baseline then
            reveal(exchange)
            notify('Unsaved theme JSON','Choose Apply theme or Keep draft before saving.','WARNING')
            return
        end
        local ok,reason=writeTheme(name,snapshot())
        if not ok then notify('Could not save theme',reason,'WARNING'); return end
        refreshFolder()
        notify(overwrite and 'Theme updated' or 'Theme saved',name)
    end
    local function transferPanel(openImport)
        keepDraft()
        importing=openImport
        baseline=importing and '' or formatted(Http:JSONEncode(snapshot()))
        editor:Set(importing and importDraft or exportDraft or baseline)
        editorStatus()
        exchange.Visible=true
        reveal(exchange)
    end
    transfer.Activated:Connect(function()
        if applyEditor() then notify(importing and 'Theme imported' or 'Theme applied','Use Save or Update to keep it in your theme folder.') end
    end)
    local operations={function() save(false) end,function() save(true) end,function() transferPanel(true) end,function() transferPanel(false) end,reset}
    for i,name in {'Save','Update','Import','Export','Reset'} do
        local b=button(themeActions,name,'',UDim2.new((i-1)/5,3,0,5),UDim2.new(.2,-6,1,-10),operations[i])
        local sym=ui.Icon(b,i==2 and 'reset' or name:lower(),0,colors.TEXT)
        sym.Position=UDim2.new(.5,-9,0,9)
        local l=text(b,'Label',name,offset(0,32),UDim2.new(1,0,0,19),colors.TEXT,11)
        l.TextXAlignment=Enum.TextXAlignment.Center
    end

    local border=frame.UIStroke
    local spectrum=gradient(border)
    local glow=Instance.new('UIShadow',tabs.Left.Parent)
    glow.Offset,glow.BlurRadius,glow.Color=offset(0,2),UDim.new(0,7),colors.ACCENT_DIM
    local function spin()
        if not state.RainbowBorder or not border.Enabled or lib:MotionInfo(1).Time==0 or not frame.Visible then return end
        spectrum.Rotation=(spectrum.Rotation+2)%360
    end
    local cycle,elapsed=nil,0
    local function window()
        local radius=UDim.new(0,state.WindowCornerRadius)
        frame.UICorner.CornerRadius=radius
        border.Thickness,border.Enabled=state.WindowBorderThickness,state.WindowBorderThickness>0
        local explicit=state.WindowBorderColor~=''
        border:SetAttribute('FixedColor',(explicit or state.RainbowBorder) and 'Color' or nil)
        border.Color=if state.RainbowBorder then white elseif explicit then Color3.fromHex(state.WindowBorderColor:sub(2)) else colors.BORDER
        border.Transparency=(state.RainbowBorder or explicit) and 0 or .35
        spectrum.Enabled=state.RainbowBorder
        if cycle then cycle:Disconnect(); cycle=nil end
        if state.RainbowBorder and state.EnableAnimations and border.Enabled then
            cycle=Run.Heartbeat:Connect(function(dt)
                elapsed+=dt*state.AnimationSpeed
                if elapsed>=1/30 then elapsed=0; spin() end
            end)
        end
    end
    frame.Destroying:Connect(function() if cycle then cycle:Disconnect() end end)
    function ref:Palette()
        local extra={}
        for _,role in roles do local k=role[1]; if not role[4] and state[k]~='' then extra[k]=Color3.fromHex(state[k]:sub(2)) end end
        return extra
    end
    function ref:SelectTheme(name)
        state.ACCENT=''
        theme:Set(name)
    end
    function ref:Validate(value) return valid(value,ui) end
    local function copyTracks(tracks)
        local copy={}
        for i,track in tracks do copy[i]=table.clone(track) end
        return copy
    end
    function ref:Get()
        local copy=table.clone(state)
        copy.MusicLibrary=copyTracks(state.MusicLibrary)
        return copy
    end
    local preferences={}
    ref.Preferences=preferences
    function preferences:Extract(data)
        local result={}
        for _,key in preferenceKeys do result[key]=data[key] end
        return result
    end
    function preferences:Get()
        return self:Extract(ref:Get())
    end
    function preferences:Validate(data)
        if type(data)~='table' then return false end
        for key in data do if not table.find(preferenceKeys,key) then return false end end
        return valid(data,ui)
    end
    function preferences:Set(data)
        if not self:Validate(data) then return false end
        for _,key in preferenceKeys do
            state[key]=if data[key]==nil then defaults[key] else data[key]
        end
        state.MusicLibrary=copyTracks(state.MusicLibrary)
        for _,key in preferenceKeys do if render[key] then render[key](false) end end
        refreshMusic()
        return true
    end
    function ref:Set(value)
        if not self:Validate(value) then return false end
        state=table.clone(defaults)
        for k,v in value do if defaults[k]~=nil then state[k]=v end end
        state.MusicLibrary=copyTracks(state.MusicLibrary)
        if next(value) and value.ReopenImage==nil then state.ReopenImage='' end
        state.ReopenImage=Gif.source(state.ReopenImage) or state.ReopenImage
        update()
        return true
    end
    function ref:ThemeChanged()
        local banner,atlas=paintGallery(theme:Get(),state.ACCENT~='')
        local preview=tiles.Theme.Preview
        if banner and atlas then
            preview.ImageRectOffset,preview.ImageRectSize=banner.ImageRectOffset,banner.ImageRectSize
            preview.ImageContent=Content.fromObject(atlas)
        else
            preview.ImageContent=Content.none
        end
        render.Background()
        applyBackdrop('Background')
        window()
        for key in colorTargets do applyColor(key) end
        for _,role in roles do render[role[1]]() end
        render.WindowBorderColor()
        render.CursorColor()
        if decorateAll then decorateAll('ColorfulIcons') end
    end
    function ref:Attach(groups)
        attach()
        local indexed={}
        local function openPage(name)
            if name=='Main' then main.Page.open(); visit('Main') else configs.Page.open(); navigate(name) end
        end
        for _,tab in {{'Main','Main'},{'Config','Settings'},{'Config','Config'},{'Appearance','Appearance'},{'Editor','JSON Editor'},{'User','User Info'},{'Friends','Friends'}} do
            table.insert(indexed,{name=tab[2],path='Page',more='page',jump=function() openPage(tab[1]) end})
        end
        indexGallery(indexed,openPage,reveal)
        for _,key in {'AccountAge','Subscription','VerifiedBadge','Joined','Executor','Version'} do
            local pill=page.AccountDetails:FindFirstChild(key..'Pill')
            if not pill then continue end
            table.insert(indexed,{name=pill[key..'Label'].Text,path='User Info',more='profile account details',jump=function()
                openPage('User'); reveal(pill,page,true)
            end})
        end
        local hardware=page:FindFirstChild('HardwareID')
        if hardware then
            table.insert(indexed,{name='HWID',path='User Info',more='hardware ID',jump=function()
                openPage('User'); reveal(hardware,page,true)
            end})
        end
        for _,item in ui.SearchItems() do
            if item.win.frame~=frame then continue end
            local row=item.entry.row
            local group=groups and (groups[row] or groups[row.Parent])
            if item.entry.folder==main.Page and row:IsDescendantOf(main.Page.body) then group='Main' end
            if not group then continue end
            local path=group=='Editor' and 'JSON Editor' or group
            table.insert(indexed,{name=item.name,path=path,more=path..' '..item.more,jump=function()
                openPage(group)
                reveal(item.entry.glow or row,group=='Main' and main.Page.body or page,true)
            end})
        end
        table.insert(settings,{name='Background',path='Appearance › Background',more='image video wallpaper GIF',target=gallery})
        for _,item in settings do
            item.jump=function()
                openPage('Appearance')
                local target=item.target
                if target.Parent==adjustments then adjustments.Visible=true end
                for _,panel in panels do
                    if target.Parent~=panel.body then continue end
                    if not target.Visible or not panel.head.Visible then setAdvanced(true) end
                    panel.body.Visible=true
                    ui.Tween(panel.arrow,0,{Rotation=0})
                    break
                end
                if target.Parent==root.Cursor.Rows.Options then
                    if not state.CustomCursor then target=root.Cursor.Rows.CustomCursor
                    elseif not target.Visible then target=target.Parent.CursorImage end
                end
                reveal(target,page,true)
            end
            table.insert(indexed,item)
        end
        sidebarSearch(ui,frame,indexed)
        decorateAll=decorate(lib,frame,prefs)
        refreshNav()
    end
    update=function(key)
        if key then render[key](true) else for _,fn in render do fn(false) end end
        if not key or key=='AnimationStyle' or key=='EnableAnimations' or key=='AnimationSpeed' or key:match('Duration$') or key:match('Easing$') then
            lib:SetMotion(state.EnableAnimations,state.AnimationSpeed,state.AnimationStyle,state)
            refreshMedia()
        end
        if not key or key:match('^Music') or key=='EnableAnimations' then refreshMusic() end
        if not key or colors[key] then theme:Set(theme:Get()) end
        if key and inherits[key] then applyColor(key) end
        if not key or key:match('^Window') or key=='RainbowBorder' or key=='EnableAnimations' then window() end
        if not key or key=='NavbarPosition' then win:SetNavbarPosition(state.NavbarPosition) end
        if not key or key=='CustomCursor' or key:match('^Cursor') then updateCursor(key) end
        if not key or key=='NavbarPosition' or key=='NavigationStyle' or key=='TopBarStyle' or key=='ShowNavigationArrows' then refreshNav() end
        if not key or key=='InterfaceGrid' or key:match('^Background') or key=='EnableAnimations' or key=='WindowCornerRadius' or key=='GuiTransparency'
            or key=='WindowOpacity' or key=='SolidWhenFocused' or key=='PauseWhileTyping' or key=='PauseWhenUnfocused' then applyBackdrop(key) end
        if decorateAll and (not key or key=='GuiTransparency' or key=='PanelOpacity' or key=='PanelDepth' or key=='AppFont' or key=='ColorfulIcons' or key=='IconColorShift' or key:match('^ControlHeight') or key:match('^Radius')) then decorateAll(key) end
    end
    return ref
end
