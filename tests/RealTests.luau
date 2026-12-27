-- Run on an unlocked Real editor. Pass a marker only when testing the system clipboard.
return function(lib, marker)
    local ui=lib.UI
    local palette=assert(lib.Gui:FindFirstChild('ThemeSwatches',true),'Unlock the editor first')
    local page=palette:FindFirstAncestorOfClass('ScrollingFrame')
    assert(page.ThemeSection.Rows.ThemeSwatches==palette and page.ThemeSection.Heading:FindFirstChild('Divider'),'Missing Theme section')
    local tools=page.Appearance.Customization.Rows.Tools
    assert(not lib.Gui:FindFirstChild('CustomizationReference') and not tools:FindFirstChild('Docs'),'Docs still present')
    assert(tools.Advanced.Visible and tools.ResetAll.Visible and tools.Advanced.Size.X.Offset>0 and tools.Advanced.Size.X.Offset==tools.ResetAll.Size.X.Offset,'Customization actions must have equal space')
    local controls=game:GetService('HttpService'):JSONDecode(page.CodeEditor.Viewport.JSON.Text)
    assert(controls.theme==nil and controls.appearance==nil and controls.icon==nil and controls.savedIcons==nil,'Style fields in controls JSON')
    assert(type(controls.notifications)=='boolean' and type(controls.volume)=='number','Missing controls')
    assert(type(controls.preferences)=='table' and controls.preferences.Background==nil,'Invalid control preferences')
    local bar=page.Parent.TitleBar
    local top=page.TabRow
    if top.Visible then
        for _,b in {top.Left,top.Middle,top.MiddleRight,top.Right} do
            assert(b.AbsoluteSize.Y>=44,'Settings tab hit area is too short')
            if b.TextLabel.Visible then
                assert(b.TextLabel.TextFits and b.Symbol.AbsolutePosition.Y+b.Symbol.AbsoluteSize.Y<b.TextLabel.AbsolutePosition.Y,'Stacked tab label clipped')
            else
                assert(b.Symbol.Position.Y==UDim.new(.5,0),'Icon-only tab is off center')
            end
        end
    end
    local arrow=bar.Collapse:FindFirstChild('Arrow')
    assert(arrow and arrow.Image=='rbxassetid://6031094670','Missing minimize arrow')
    assert(arrow.Visible and (arrow.IsLoaded and arrow.ImageTransparency<1)~=arrow.Symbol.Visible,'Expected exactly one minimize or restore arrow')
    local logo=bar:FindFirstChild('CustomImage') or bar:FindFirstChild('Symbol')
    assert(logo and logo.Visible and logo.AbsolutePosition.X+logo.AbsoluteSize.X<=bar.TextLabel.AbsolutePosition.X,'Title icon hidden or overlapping')
    if arrow.Rotation==270 then
        local height=game:GetService('UserInputService').TouchEnabled and 52 or 40
        assert(bar.Size.Y.Offset==height and bar.Collapse.Size.Y.Offset==height-8,'Incorrect pill sizing')
        assert(bar.Parent.UICorner.CornerRadius==UDim.new(.5,0) and bar.BackgroundTransparency==1,'Square pill corners')
        assert(bar.OrbitBadge.Visible and bar.Divider.Visible and not bar.Back.Visible and not bar.Forward.Visible,'Incorrect pill details')
        assert(logo.AbsolutePosition+logo.AbsoluteSize/2==bar.OrbitBadge.AbsolutePosition+bar.OrbitBadge.AbsoluteSize/2,'Title icon off center in badge')
        assert(bar.TextLabel.AbsolutePosition.X+bar.TextLabel.AbsoluteSize.X<=bar.Divider.AbsolutePosition.X,'Compact title overlaps the divider')
        assert(bar.Close.Visible and bar.Close.Symbol.Visible and bar.Close.Interactable,'Compact close button missing')
        assert(bar.Collapse.AbsolutePosition.X+bar.Collapse.AbsoluteSize.X<=bar.Close.AbsolutePosition.X,'Compact buttons overlap')
        assert(bar.Close.AbsolutePosition.X+bar.Close.AbsoluteSize.X<=bar.AbsolutePosition.X+bar.AbsoluteSize.X,'Close button clipped')
    end
    local launcher=lib.Gui.Reopen
    if launcher.Visible and launcher.ImageContent.Object then
        assert(launcher.ReopenIcon.Visible and launcher.ReopenIcon:GetAttribute('Icon')=='orbit','GIF launcher lost the Arod logo')
    end
    for _,key in {'Background','Music','Animations','Interface','Navigation','Window','Cursor','Customization','SavedThemes'} do
        local section=page.Appearance[key]
        assert(section.Heading:IsA('TextButton') and section.Heading.Size.Y.Offset>=44 and section.Heading:FindFirstChild('Arrow'),'Missing collapsible section: '..key)
    end
    assert(page.IconSection.Rows.CustomIcon and page.IconSection.Rows.SavedIcons,'Missing custom icon section')
    local details=page.AccountDetails
    local name,version=identifyexecutor()
    assert(details:FindFirstChild('ExecutorPill') and details.ExecutorPill.Executor.Text==name,'Missing executor name')
    assert(details.VersionPill.Version.Text==version,'Wrong executor version')
    local age=game:GetService('Players').LocalPlayer.AccountAge
    assert(details.AccountAgePill.AccountAge.Text==age..(age==1 and ' day' or ' days'),'Wrong account age')
    assert(details.JoinedPill.Joined.Text==os.date('!%d %b %Y',os.time()-age*86400),'Wrong estimated join date')
    local hw=assert(page:FindFirstChild('HardwareID'),'Missing HWID row')
    assert(hw.Value.Text=='' and not hw.Value.Visible and hw.Show.Text=='Show' and hw.Copy.Visible,'HWID must start hidden')
    local site,count,seen=0,0,{}
    for _,tile in palette:GetChildren() do
        local b=tile:FindFirstChild('Banner')
        if not b then continue end
        local atlas=b.ImageContent.Object
        assert(atlas and b.Visible and not tile.Swatch.Visible,'Missing banner: '..tile.Name)
        assert(atlas.Size==Vector2.new(720,300) and b.ImageRectSize==Vector2.new(180,60),'Bad artwork size')
        local pixels=atlas:ReadPixelsBuffer(b.ImageRectOffset,b.ImageRectSize)
        local digest=crypt.hash(buffer.tostring(pixels),'sha256')
        assert(not seen[digest],'Duplicate crop: '..tile.Name)
        seen[digest]=true
        count+=1
        if tile:GetAttribute('Category')=='Website Themes' then site+=1 end
        if tile.Name=='Voxlis' then
            assert(digest=='a0e786228d21dbf665941f38ed8083b4f490aa1a854e9ce3cc2bde2148c69442','Wrong Voxlis artwork')
        end
    end
    assert(count==19 and site==10 and palette:FindFirstChild('Voxlis'),'Incomplete gallery')
    local png='https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/assets/images/Ember.png'
    assert(ui.Artwork..'Ember.png'==png,'Wrong public artwork path')
    assert(ui.MediaId and ui.MediaId(' '..png..' ','Image')==png,'Public image URL rejected')
    local legacy=png:gsub('/images/', '/')
    assert(ui.MediaId(legacy,'Image')==legacy,'Saved image URL rejected')
    assert(ui.MediaId('https://create.roblox.com/store/asset/123/Test','Image')=='123')
    assert(ui.ResolveMedia('123','Image')=='rbxassetid://123')
    for _,url in {'http://i.imgur.com/a.png','https://i.imgur.com@localhost/a.png','https://i.imgur.com/a.luau',
        'https://i.imgur.com.evil.example/a.jpg','https://127.0.0.1/a.png','https://i.imgur.com/a.png\nX:1',
        'https://cdn.discordapp.com/api/test.png','file:///a.png','rbxasset://Arod/media/test.png'} do
        assert(not ui.MediaId(url,'Image'),url)
    end
    assert(not ui.MediaId(png,'Video') and not ui.MediaId(png,'Audio'))
    local uri=assert(ui.ResolveMedia(png,'Image'))
    assert(uri:match('^rbxasset://') and ui.ResolveMedia(png,'Image')==uri,'Custom image not cached')
    local assets: any=game:GetService('AssetService')
    local image=assert(assets:CreateEditableImageAsync(Content.fromUri(uri)))
    assert(image.Size==Vector2.new(384,264),'Unexpected Ember image')
    image:Destroy()
    if marker then assert(ui.Copy and ui.Copy(marker),'Real clipboard unavailable') end
    return {banners=count,website=site,ember='384x264',clipboard=marker~=nil,executor=name,version=version,ageDays=age,hwidHidden=true}
end
