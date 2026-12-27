-- Pass a fresh, isolated Arod module and optionally the demo's settings page before opening Friends.
return function(lib, gui, userPage)
	gui.Enabled = false
	local covered, checks = {}, 0
	local function test(condition, label)
		assert(condition, label)
		checks += 1
	end
	test(lib.UI.MediaId('rbxassetid://00123','Image')=='123','media keeps Roblox asset IDs')
	test(not lib.UI.MediaId('https://127.0.0.1/asset.png','Image'),'local addresses rejected')
	if not lib.UI.CanCopy then test(not lib.UI.Copy('Arod'),'manual copy fallback') end
	if userPage then
		test(userPage:FindFirstChild('ConfigSummary') and userPage.ConfigSummary:FindFirstChild('Value'),'config summary')
		local themeRows=userPage.ThemeSection.Rows
		local palette=themeRows.ThemeSwatches
		test(userPage.ThemeSection.Heading.Text=='THEME' and userPage.ThemeSection.Heading.Divider.Visible and themeRows.Visible,'theme gallery opens in a collapsible section')
		test(userPage.ThemeSection.Size.Y.Offset==userPage.ThemeSection.Heading.Size.Y.Offset+themeRows.UIListLayout.AbsoluteContentSize.Y,'theme section fits the gallery and color controls')
		test(palette:FindFirstChild('ThemeCategory') and palette:FindFirstChild('Create'),'theme categories and custom editor shortcut')
		test(palette.AbsoluteSize.X>0 and palette.AbsoluteSize.Y>=palette.ThemeCategory.AbsoluteSize.Y+palette.Create.AbsoluteSize.Y,'gallery has room for the category and first row')
		test(palette.ThemeCategory.AbsoluteSize.Y>=44 and palette.Create.AbsoluteSize.X>=44 and palette.Create.AbsolutePosition.Y>=palette.ThemeCategory.AbsolutePosition.Y+palette.ThemeCategory.AbsoluteSize.Y,'category and custom theme buttons have separate hit areas')
		test(palette.Violet.Checkmark.Visible and palette.Violet.UIStroke.Enabled and not palette.Ocean.Checkmark.Visible,'only the active preset is marked')
		local categoryMenu=userPage.Parent.Parent.AppearanceMenus.ThemeCategoryOptions
		for name,count in {['Color Themes']=21,['Brand Themes']=2,['Content Creators']=7,['Website Themes']=10} do
			local n=0
			for _,card in palette:GetChildren() do
				if card:GetAttribute('Category')==name then
					n+=1
					test(card.Visible==(name=='Color Themes') and card.Caption.Text==card.Name,'initial gallery visibility: '..card.Name)
				end
			end
			test(n==count and categoryMenu.Choices[name].Caption.Text==name..' ('..count..')','category count: '..name)
		end
		test(palette.Violet:GetAttribute('Category')=='Color Themes' and palette.ThemeCategory.Value.Text=='Color Themes (21)','the category count includes the original color presets')
		test(themeRows:FindFirstChild('CustomAccent') and not userPage:FindFirstChild('DropButton'),'one theme selector plus custom color')
		test(themeRows.ColorPicker.Saturation and themeRows.ColorPicker.Hue and themeRows.ColorPicker.B.Value,'HSV picker and RGB inputs')
		test(palette.Colorful.Swatch:FindFirstChildOfClass('UIGradient'),'Colorful has a two-tone preview')
		test(userPage:FindFirstChild('EditorHeader') and userPage.EditorHeader:FindFirstChild('Value'),'editor file status')
		test(userPage:FindFirstChild('EditorProfiles') and userPage:FindFirstChild('EditorActions'),'JSON profile dropdown and actions')
		local tabs = userPage:FindFirstChild('UserInfoTabs')
		local friends = userPage:FindFirstChild('FriendsView')
		test(tabs and tabs:FindFirstChild('Profile') and tabs:FindFirstChild('Friends'), 'Profile and Friends tabs')
		local top=userPage.TabRow
		test(top.AbsoluteSize.Y==68,'Settings uses the 68px stacked tab bar')
		for _,b in {top.Left,top.Middle,top.MiddleRight,top.Right} do
			local icon,label=b.Symbol,b.TextLabel
			test(icon.AbsolutePosition.Y+icon.AbsoluteSize.Y<label.AbsolutePosition.Y and label.TextFits,'icon above readable label: '..b.Name)
			test(math.abs(icon.AbsolutePosition.X+icon.AbsoluteSize.X/2-label.AbsolutePosition.X-label.AbsoluteSize.X/2)<1,'centered tab icon: '..b.Name)
		end
		test(top.BackgroundTransparency<.15 and top.SelectionBubble.Tint.BackgroundTransparency<.9,'stacked tabs stay distinct over wallpaper')
		for _,button in {top.Left,top.Middle,top.MiddleRight,top.Right,tabs.Profile,tabs.Friends} do
			test(button:FindFirstChild('Symbol') and button.Symbol:FindFirstChildOfClass('UIScale'),'animated settings symbol: '..button.Name)
			test(button.Symbol:GetAttribute('KeepColor') and not button.Symbol:GetAttribute('Tint'),'tab icon follows label color: '..button.Name)
			test(button.TextLabel.TextScaled and button.TextLabel.UITextSizeConstraint.MinTextSize>=10,'readable tab label: '..button.Name)
		end
		local title=userPage.Parent.TitleBar
		local footer=userPage.Parent.Sidebar.Footer.Profile
		local frame=userPage.Parent
		local keyPrompt=frame.Parent.ModernDemo:FindFirstChild('KeyPrompt')
		local keyModule=keyPrompt and require(keyPrompt)
		test(keyModule and keyModule.Validate(' AROD-DEMO ','AROD-DEMO'),'key validation trims surrounding whitespace')
		local validateKey=keyModule and keyModule.Validate
		test(validateKey and not validateKey('','AROD-DEMO') and not validateKey('wrong','AROD-DEMO') and not validateKey('arod-demo','AROD-DEMO'),'key validation rejects empty, wrong, and differently cased keys')
		local prompt=keyModule.Show(gui,lib,{Key='AROD-DEMO'},function() end,function() end)
		test(prompt.Panel.KeyInput.Text=='','key prompt starts with an empty field')
		task.wait(.45)
		test(prompt.BackgroundTransparency==1 and not prompt.Active,'the game stays visible and interactive outside the unlock card')
		local card=prompt.Panel
		test(card:FindFirstChild('Orbit') and card:FindFirstChild('Icon') and card:FindFirstChild('Ember'),'unlock card uses Arod branding and the bundled backdrop')
		test(title:FindFirstChild('Symbol') and title.Symbol:GetAttribute('Icon')=='orbit' and title.Symbol:GetAttribute('KeepColor'),'default editor carries the orbit badge in the theme accent')
		test(frame.Parent.Reopen:FindFirstChildOfClass('UIStroke') and frame.Parent.Reopen.AbsoluteSize.X>=44,'reopen has a distinct outline and a touch target')
		test(frame.Parent.Reopen:IsA('ImageButton') and frame.Parent.Reopen.BackgroundColor3==Color3.new() and frame.Parent.Reopen.ReopenIcon.Visible,'reopen uses an image on black without a text fallback')
		test(card.KeyInput.Size.Y.Offset>=44 and card.Remember.Size.Y.Offset>=44 and card.Unlock.Size.Y.Offset>=44 and card.GetKey.Size.Y.Offset>=44 and card.Close.Size.Y.Offset>=44,'key prompt has touch targets')
		test(not validateKey('   ','') and not validateKey(nil,'sample') and validateKey(' Example-1 ','Example-1'),'key prompt uses the configured nonempty demo key')
		prompt:Destroy()
		test(frame:IsA('CanvasGroup') and frame.GroupTransparency==0 and frame.Visible and not frame.Parent.Reopen.Visible,'editor and controls finish the unlock fade together')
		test(math.abs(frame.BackgroundTransparency-frame:GetAttribute('GuiBackdropTransparency'))<.001,'editor motion settles at the configured backdrop')
		local highlight=frame.Sidebar:FindFirstChild('SelectionBubble',true)
		test(highlight and math.abs(highlight.BackgroundTransparency-frame.Sidebar.BackgroundTransparency)<.001,'Main selection follows sidebar opacity')
		test(highlight.Tint.BackgroundTransparency>frame.Sidebar.BackgroundTransparency and highlight.Tint.BackgroundTransparency<1,'Main selection keeps a subtle tint at default opacity')
		local nav=userPage.Appearance.Navigation.Rows
		local navbarIcon=nav.NavbarPosition.Symbol
		do
			local music=userPage.Appearance:FindFirstChild('Music')
			test(music and music.Rows:FindFirstChild('Source'),'music controls in Appearance')
			local controls=music.Rows
			local source=controls.Source
			test(source.Mode.Value.Text=='File' and source.Choose.Visible and not source.URL.Visible and not source.Add.Visible,'music starts in file mode')
			for _,button in {source.Choose,controls.Playback.Previous,controls.Playback.Shuffle,controls.Playback.Next,controls.Transport.Toggle,controls.Transport:FindFirstChild('Remove')} do
				test(button.Size.Y.Offset>=44 and button:FindFirstChild('MusicIcon') and button.MusicIcon.Image~='' and button:FindFirstChildOfClass('UIStroke'),'music action has an icon, border and touch target: '..button.Name)
			end
			test(controls.NowPlaying.Status.Text=='No music added yet.' and not controls.NowPlaying.Progress.Visible and not title.MusicVisualizer.Visible and not frame:FindFirstChild('MusicPlayer'),'no player, bars or song on first open')
			test(controls.MusicVolume.Control.Value.Text=='50%' and controls.MusicOnlyFocused.SwitchTrack.Thumb.Position.X.Scale==0 and controls.MusicTitlebarVisualizer.SwitchTrack.Thumb.Position.X.Scale==1,'music preference defaults')
			local musicPrefs=game.HttpService:JSONDecode(userPage.CodeEditor.Viewport.JSON.Text).preferences
			test(musicPrefs.MusicTrack=='' and musicPrefs.MusicSource=='File' and #musicPrefs.MusicLibrary==0 and musicPrefs.MusicVolume==50 and not musicPrefs.MusicOnlyFocused and musicPrefs.MusicTitlebarVisualizer,'empty music library and defaults exported')
		end
		test(navbarIcon:FindFirstChild('Edge') and navbarIcon.Edge.Position==UDim2.fromOffset(5,9),'navbar icon indicates the initial left edge')
		local gallery=userPage.Appearance.Background.Rows.Gallery.Choices
		local background=userPage.Appearance.Background.Rows
		test(background.Parent.Heading:IsA('TextButton') and background.Parent.Heading.Arrow:GetAttribute('Icon')=='chevron' and background.Parent.Heading.Arrow.Rotation==0,'expanded section points down')
		test(background.Parent.Size.Y.Offset==background.Parent.Heading.Size.Y.Offset+background.UIListLayout.AbsoluteContentSize.Y,'expanded section measures visible rows')
		local icons=userPage.IconSection
		test(icons.Heading.Size.Y.Offset>=44 and icons.Heading.BackgroundTransparency==1 and icons.Heading.Text=='CUSTOM ICON','minimal section title with full hit area')
		for _,h in userPage:GetDescendants() do
			if h.Name=='Heading' and h:FindFirstChild('Divider') then
				test(h.Arrow.Position.X.Scale==0 and h.Divider.Position.X.Offset>h.TextBounds.X,'left chevron and divider after title: '..h.Text)
			end
		end
		test(icons.Rows.CustomIcon.Preview and icons.Rows.SavedIcons and icons.Rows.ButtonRow and icons.Rows:FindFirstChildWhichIsA('TextBox',true),'icon controls share one section')
		local iconRows=icons.Rows
		test(iconRows.CustomIcon.BackgroundTransparency==1 and not iconRows.SavedIcons.Visible and not iconRows.TextLabel.Visible,'preview uses the panel surface with no empty rows')
		test(iconRows.InputRow.AbsoluteSize.X==iconRows.AbsoluteSize.X-32 and iconRows.ButtonRow.AbsoluteSize.Y>=44,'icon editor has inset controls and touch-sized actions')
		test(iconRows.ButtonRow.Right.BackgroundTransparency==0 and iconRows.ButtonRow.Right.BackgroundColor3==iconRows.InputRow.Action.UIStroke.Color,'save and add use the same accent')
		test(iconRows.AbsoluteSize.Y==iconRows.UIListLayout.AbsoluteContentSize.Y+32,'icon panel fits its top and bottom padding')
		for _,name in {'PositionZoom','PauseWhileTyping','PauseWhenUnfocused','WindowOpacity','SolidWhenFocused','PanelDepth'} do
			test(background:FindFirstChild(name) and background[name].Visible,'background setting: '..name)
		end
		test(not background:FindFirstChild('LogoWatermark') and not frame:FindFirstChild('Watermark',true),'no watermark')
		test(background.PositionZoom.Adjust.Text=='Adjust background' and not background.Adjustments.Visible,'position controls open on demand')
		test(background.Adjustments.BackgroundZoom.Control.Value.Text=='100%' and background.WindowOpacity.Control.Value.Text=='100%','window and background start at full size and opacity')
		test(background.PanelDepth.Control.Value.Text=='200%' and userPage.Appearance.Customization.Rows.LayoutOptions.PanelDepth.Control.Value.Text=='200%','depth is shared and shown as a percentage')
		test(not gallery.GIF.Visible and gallery.Add.Visible,'custom media available without a built-in GIF')
		test(gallery:FindFirstChild('Theme') and gallery.Theme:FindFirstChild('Preview') and not gallery.Theme.Visible,'theme artwork is available only for illustrated presets')
		local mirko=palette['MIRKO KING'].Banner
		test(mirko.ImageRectOffset==Vector2.new(0,60) and mirko.ImageRectSize==Vector2.new(180,60),'MIRKO KING uses its own banner region')
		test(gallery.None.Checkmark.Visible and not frame.Backdrop.Visible and frame.BackgroundColor3:ToHex()=='000000','solid black editor background')
		local controlsJSON=game.HttpService:JSONDecode(userPage.CodeEditor.Viewport.JSON.Text)
		test(not controlsJSON.appearance and not controlsJSON.theme and not controlsJSON.icon and not controlsJSON.savedIcons,'controls exclude themes and icons')
		test(not title.MiniPlayer.Visible and not userPage.Appearance.Music.Rows.Playback.Visible,'empty library hides playback buttons')
		test(gallery.Video.Preview.Movie.Looped and gallery.Video.Preview.Movie.Volume==0,'video list preview loops silently')
		for _,tile in {gallery.Ember,gallery.Arod,gallery.Image,gallery.GIF,gallery.Theme,gallery.Video} do
			test(tile.Preview.UICorner.CornerRadius==tile.UICorner.CornerRadius,tile.Name..' preview follows the rounded gallery tile')
		end
		local guiRoot=userPage.Parent.Parent
		for key,selected in {ButtonSound='Off',NavbarPosition='Left',CursorEffect='Glow'} do
			local trigger=userPage.Appearance:FindFirstChild(key,true).Control.Dropdown
			local menu=guiRoot:FindFirstChild(key..'Options',true)
			test(menu and not menu.Visible and not menu:IsDescendantOf(userPage),key..' menu cannot be clipped by the settings scroller')
			local list=menu:FindFirstChildOfClass('ScrollingFrame')
			test(list and list[selected].Symbol.Visible and list[selected].Caption.Text==trigger.Value.Text,key..' selection matches the field')
			test(trigger.BackgroundTransparency==nav.BackgroundTransparency,key..' follows panel opacity')
		end
		local cursors=userPage.Appearance:FindFirstChild('Cursor')
		test(cursors and cursors.Rows.CustomCursor and not cursors.Rows.Options.Visible,'custom cursor starts off')
		local touch=game:GetService('UserInputService').PreferredInput==Enum.PreferredInput.Touch
		for _,pair in {{nav.NavigationStyle,'Page switcher','Tab bar'},{nav.TopBarStyle,'Icon only','Icon + Label'}} do
			local control=pair[1].Control
			local left,right=control:FindFirstChild(pair[2]),control:FindFirstChild(pair[3])
			test(left and right and left.Visible and right.Visible and left.Active and right.Active,'both choices directly available: '..pair[1].Name)
			test(left.Position.X.Scale<right.Position.X.Scale and left.Size.X.Scale==right.Size.X.Scale,'choices sit side by side: '..pair[1].Name)
			test(control.SelectionBubble.Position.X.Scale==.5 and right.TextColor3~=left.TextColor3,'second option marked as selected: '..pair[1].Name)
			if touch then test(left.AbsoluteSize.Y>=44 and right.AbsoluteSize.Y>=44,'touch navigation targets: '..pair[1].Name) end
		end
		test(nav.NavigationStyle.Control.Size.X==nav.TopBarStyle.Control.Size.X,'navigation controls align')
		local sidebar=userPage.Parent.Sidebar
		test(sidebar.SidebarToggle.Visible and sidebar.SearchButton and not sidebar:FindFirstChild('Heading'),'sidebar chevron without a Settings heading')
		local list=sidebar.ScrollingFrame
		local main=list.Main
		test(main.Visible and main.TextLabel.Visible and main.TextLabel.Text=='Main' and main.AbsoluteSize.Y>=(touch and 48 or 40),'original labeled Main tab and hit area')
		for _,item in list:GetChildren() do
			if item:IsA('GuiButton') and item.Visible then test(item==main,'settings tabs stay in Settings: '..item.Name) end
		end
		test(sidebar.Footer.Profile.Visible and sidebar.Footer.Settings.Visible,'profile and settings remain in the footer')
		local size=frame.Size
		frame.Size=UDim2.fromOffset(420,216); task.wait()
		test(list.AbsoluteSize.Y>=main.AbsoluteSize.Y and main.AbsolutePosition.Y+main.AbsoluteSize.Y<=sidebar.Footer.AbsolutePosition.Y,'Main fits above the footer at minimum height')
		frame.Size=size; task.wait()
		test(math.abs(sidebar.BackgroundTransparency-.9)<.001 and sidebar.BackgroundTransparency==nav.BackgroundTransparency,'sidebar follows initial 10% panel opacity')
		local topTransparency=top.BackgroundTransparency
		test(tabs.AbsoluteSize.Y>=44 and tabs.BackgroundTransparency<.5 and tabs.SelectionBubble.BackgroundTransparency<.3,'profile tabs keep a visible selection and full hit targets')
		local subtabTransparency=tabs.SelectionBubble.BackgroundTransparency
		for _,surface in {palette.ThemeCategory,palette.Saved,userPage.ProfileHeader.Head,userPage.EditorProfiles.Refresh,userPage.EditorActions.Left} do
			test(surface.BackgroundTransparency==nav.BackgroundTransparency,'panel opacity on '..surface:GetFullName())
		end
		for _,menu in userPage:GetChildren() do
			if menu.Name=='List' and menu:FindFirstChild('Row') then
				local item=menu.Row
				test(item.AbsoluteSize.X<menu.AbsoluteSize.X and item:FindFirstChildOfClass('UICorner'),'profile rows fit inside the rounded list')
				if item:FindFirstChild('Mark') then test(item.Mark:GetAttribute('Icon')=='check','selected profile has a check') end
			end
		end
		test(math.abs(sidebar.TextBox.BackgroundTransparency-nav.BackgroundTransparency)<.001,'search follows panel opacity')
		local details=userPage.AccountDetails
		for _,key in {'AccountAge','Subscription','VerifiedBadge'} do
			local cell=details[key..'Pill']
			test(cell.BackgroundTransparency==1 and cell[key].Text~='' and cell[key].TextFits,'profile statistic is readable: '..key)
			if details.AbsoluteSize.X>=340 then
				test(cell[key].TextXAlignment==Enum.TextXAlignment.Center and cell[key].AbsolutePosition.Y>cell[key..'Label'].AbsolutePosition.Y,'profile value below caption: '..key)
			end
		end
		test(footer.DisplayName.TextTransparency==0,'identity stays readable')
		test(frame.Backdrop and frame.Backdrop:IsA('CanvasGroup') and math.abs(frame.Backdrop.GroupTransparency)<.001,'window backdrop starts opaque')
		local find=sidebar.TextBox
		local function results(query)
			find.Text=query; task.wait()
			return userPage.Parent:FindFirstChild('SearchResults')
		end
		local matches=results('  opacity  PANEL ')
		test(matches and matches.Visible and matches.List.Result1.Caption.Text=='Panel opacity','sidebar finds settings by separate words')
		test(matches.BackgroundTransparency<=.1 and sidebar.TextBox.TextTransparency==0,'results cover the page and search text stays visible')
		local function firstMatch(query,caption,path)
			local first=results(query).List.Result1
			test(first.Visible and first.Caption.Text==caption and first.Path.Text==path,'sidebar finds '..caption..' in '..path)
		end
		firstMatch('settings','Settings','Page')
		firstMatch('gui transparency','GUI transparency','Appearance › Background')
		firstMatch('titlebar visualizer','Titlebar Visualizer','Appearance › Music')
		firstMatch('reopen icon shape','Reopen icon shape','Appearance › Window')
		firstMatch('reopen image','Reopen image','Appearance › Window')
		firstMatch('brand themes','Brand Themes','Appearance › Theme')
		firstMatch('account age','Account age','User Info')
		firstMatch('auto load config','Auto load config','Config')
		firstMatch('saved profile','Saved profile','JSON Editor')
		test(results('volume').List.Result1.Caption.Text=='Volume','main control is searchable')
		test(results('soft easing').List.Result1.Caption.Text=='Soft easing','hidden advanced options are searchable')
		test(results('unmatched.[]%').Empty.Visible,'unmatched query gives feedback')
		test(not results('   ').Visible,'whitespace clears results')
		results('')
		local window=userPage.Appearance:FindFirstChild('Window')
		test(window and window.Visible and window.Rows.Visible,'window controls are available without expanding a menu')
		local shape=window.Rows:FindFirstChild('ReopenIconShape')
		test(shape and shape.Visible and shape:FindFirstChild('Control'),'reopen icon shape is available in Appearance')
		for _,option in {'Square','Rounded','Circle'} do
			local b=shape.Control:FindFirstChild(option)
			test(b and b.Visible and b.Active and b.AbsoluteSize.X>=44 and b.AbsoluteSize.Y>=44,'direct shape choice: '..option)
		end
		test(frame.Parent.Reopen.UICorner.CornerRadius==UDim.new(0,8) and math.abs(shape.Control.SelectionBubble.Position.X.Scale-1/3)<.001,'launcher starts as a rounded square')
		test(shape.Symbol.Preview.UICorner.CornerRadius==UDim.new(0,4),'the small preview mirrors the rounded launcher')
		test(controlsJSON.preferences.ReopenIconShape==nil,'launcher shape belongs to the theme')
		local image=window.Rows:FindFirstChild('ReopenImage')
		test(image and image.Control.Asset.Text=='' and not image.Control.Reset.Visible,'launcher starts with the title icon')
		test(image.Control.Asset.TextXAlignment==Enum.TextXAlignment.Left and image.Control.Asset.AbsoluteSize.Y>=44 and image.Control.Asset.AbsoluteSize.X>=150,'reopen field leaves room for links')
		test(controlsJSON.preferences.ReopenImage==nil,'launcher GIF belongs to the theme')
		local gif=require(game.ReplicatedStorage.ReopenGif)
		test(gif.source('https://i.imgur.com/example.gif')=='https://i.imgur.com/example.gif','custom launcher GIF link preserved')
		test(gif.isLink('https://cdn.discordapp.com/attachments/1/2/name.gif?ex=abcd&hm=123') and not gif.isLink('https://unknown.example/a.gif'),'signed GIF links use approved hosts')
		local raw=game.EncodingService:Base64Decode(buffer.fromstring('R0lGODlhAgACAIEAAP8AAAAAAAAAAAAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQACgAAACwAAAAAAgACAAAIBgABCAQQEAAh+QQBFAABACwAAAAAAgACAIEAAP8AAAAAAAAAAAAIBgABCAQQEAA7'))
		local clip=gif.decode(buffer.tostring(raw))
		test(#clip.frames==2 and clip.frames[1].ms==100 and clip.frames[2].ms==200 and buffer.readu32(clip.frames[2].pixels,0)==0xffff0000,'GIF playback preserves frame colors and timing')
		test(not pcall(gif.decode,'GIF89a'),'truncated GIF rejected')
		for _,key in {'ShowAccountProfile','ShowNavigationArrows','WindowCornerRadius','WindowBorderThickness','WindowBorderColor','RainbowBorder'} do
			local setting=window.Rows:FindFirstChild(key)
			test(setting and setting.Visible and setting:FindFirstChild('Symbol'),'visible window setting: '..key)
		end
		local transparency=userPage.Appearance.Background.Rows.GuiTransparency
		test(transparency and transparency.Control and transparency.Control.Value,'GUI transparency control exists')
		local transparencyValue=transparency.Control.Value
		test(transparencyValue.Text=='0%' and controlsJSON.preferences.GuiTransparency==nil,'transparency defaults to zero and stays out of controls')
		local pageShown,appearanceShown=userPage.Visible,userPage.Appearance.Visible
		userPage.Visible,userPage.Appearance.Visible=true,true
		task.wait()
		do
			local function set(row,value)
				local box=row.Control.Value
				box:CaptureFocus(); box.Text=tostring(value); box:ReleaseFocus(true); task.wait()
			end
			set(background.WindowOpacity,65)
			test(math.abs(frame.GroupTransparency-.35)<.001 and frame.Backdrop.GroupTransparency==0,'window opacity is independent of GUI transparency')
			set(background.WindowOpacity,100)
			set(background.PanelOpacity,0)
			test(top.BackgroundTransparency==1 and top.SelectionBubble.BackgroundTransparency==1 and top.SelectionBubble.Tint.BackgroundTransparency==1,'zero panel opacity clears Settings tab fills')
			test(tabs.BackgroundTransparency==1 and tabs.SelectionBubble.BackgroundTransparency==1 and userPage.CopyActions.CopyUsername.BackgroundTransparency==1,'zero panel opacity clears profile controls')
			set(background.PanelOpacity,10)
			test(math.abs(top.BackgroundTransparency-topTransparency)<.002,'restoring panel opacity restores the Settings bar')
			set(background.PanelDepth,125)
			test(userPage.Appearance.Customization.Rows.LayoutOptions.PanelDepth.Control.Value.Text=='125%' and math.abs(background.Depth.BlurRadius.Offset-3.75)<1,'panel depth synchronizes both controls')
			set(background.PanelDepth,115)
			test(background.PanelDepth.Control.Value.Text=='115%' and userPage.Appearance.Customization.Rows.LayoutOptions.PanelDepth.Control.Value.Text=='115%','both panel depth fields show whole percentages')
			set(background.PanelDepth,200)
			local adjust=background.Adjustments
			adjust.Visible=true; task.wait()
			set(adjust.BackgroundZoom,175); set(adjust.BackgroundX,0); set(adjust.BackgroundY,100)
			local art=frame.Backdrop.Artwork
			test(art.Size==UDim2.fromScale(1.75,1.75) and art.Position==UDim2.fromScale(0,-.75),'position and zoom keep the wallpaper covering the window')
			set(adjust.BackgroundZoom,100); set(adjust.BackgroundX,50); set(adjust.BackgroundY,50)
			adjust.Visible=false
		end
		transparencyValue:CaptureFocus(); transparencyValue.Text='45'; transparencyValue:ReleaseFocus(true); task.wait()
		test(math.abs(frame.BackgroundTransparency-.45)<.02 and math.abs(frame.Backdrop.GroupTransparency-.45)<.02,'GUI transparency fades window and artwork')
		test(math.abs(top.BackgroundTransparency-(1-(1-topTransparency)*.55))<.002 and math.abs(tabs.SelectionBubble.BackgroundTransparency-(1-(1-subtabTransparency)*.55))<.002,'GUI transparency combines with tab opacity')
		transparencyValue:CaptureFocus(); transparencyValue.Text='100'; transparencyValue:ReleaseFocus(true); task.wait()
		for _,row in {top,tabs} do
			local bubble=row.SelectionBubble
			test(row.BackgroundTransparency==1 and bubble.BackgroundTransparency==1 and bubble.Tint.BackgroundTransparency==1 and bubble.UIStroke.Transparency==1,'no residual tab fill at full transparency: '..row.Name)
		end
		test(top.UIShadow.Transparency==1 and top.Middle.TextLabel.TextTransparency==0 and top.Middle.Symbol.Visible,'tab shadow fades while text and icons remain')
		local contrast=top.Middle.TextLabel:FindFirstChildOfClass('UIStroke')
		test(contrast and contrast.Transparency<.5,'tab text keeps a contrasting edge over the world')
		transparencyValue:CaptureFocus(); transparencyValue.Text='0'; transparencyValue:ReleaseFocus(true); task.wait()
		test(math.abs(frame.BackgroundTransparency)<.02 and math.abs(frame.Backdrop.GroupTransparency)<.02,'GUI transparency restores window and artwork')
		test(math.abs(top.BackgroundTransparency-topTransparency)<.002 and top.UIShadow.Transparency<1 and tabs.SelectionBubble.Tint.BackgroundTransparency<1,'restoring transparency restores tab styling')
		test(contrast.Transparency==1,'opaque GUI restores plain tab labels')
		userPage.Appearance.Visible,userPage.Visible=appearanceShown,pageShown
		local privacy=window.Rows.ShowAccountProfile
		test(privacy.Label.Text=='Hide account profile' and privacy.SwitchTrack.Thumb.Position.X.Scale==1,'Hide account profile starts on')
		test(not title:FindFirstChild('AccountProfile') and footer.Visible,'profile is anchored in the sidebar')
		test(footer:GetAttribute('HideIdentity')~=false and footer.DisplayName.Text=='Private' and footer.Greeting.Text=='User info' and footer.Avatar.Image=='' and footer.Avatar.PrivateIcon.Visible and not footer.Avatar.Initial.Visible,'private profile uses a lock and hides account details by default')
		local avatar=footer.Avatar
		local anchor=avatar.AbsolutePosition
		footer:SetAttribute('HideIdentity',false)
		task.wait()
		local revealed=not avatar.PrivateIcon.Visible and avatar.Image==userPage.UserInfo.Avatar.Image and avatar.Initial.Visible==(avatar.Image=='')
		local stationary=avatar.AbsolutePosition==anchor
		footer:SetAttribute('HideIdentity',true)
		task.wait()
		test(revealed,'revealed profile shows either the preloaded avatar or its fallback initial')
		test(stationary and avatar.AbsolutePosition==anchor and avatar.PrivateIcon.Visible and avatar.Image=='' and not avatar.Initial.Visible,'hiding again restores the lock in place and clears the avatar')
		test(userPage.UserInfo.Username.Text=='@'..game.Players.LocalPlayer.Name,'full username stays in User Info')
		local exported=userPage.CodeEditor.Viewport.JSON.Text
		test(game.HttpService:JSONDecode(exported).preferences.ShowAccountProfile==false,'profile visibility is opt-in in exported settings')
		test(exported:find('\n    "MusicVolume":',1,true),'control preferences have separate JSON lines')
		local transfer=userPage.Appearance.SavedThemes.Rows.Transfer
		local editor=transfer:FindFirstChild('CodeEditor')
		test(editor and editor.Gutter and editor.Viewport.Syntax.RichText,'theme editor shows line numbers and colored JSON')
		test(editor.Viewport.JSON.TextEditable and editor.Viewport.JSON.MultiLine and editor.Viewport.JSON~=userPage.CodeEditor.Viewport.JSON,'theme edits are separate from config edits')
		test(transfer.Actions.SelectAll and transfer.Actions.Apply and transfer.Actions.KeepDraft,'theme editor can keep a draft without saving it')
		local picker=userPage.Parent.Parent:FindFirstChild('ColorPopover')
		test(picker and not picker.Visible and picker.Panel.Hue.UIGradient.Rotation==0 and picker.Panel.Saturation.Point,'swatch picker starts closed with a horizontal hue bar')
		test(picker.Panel.R.Value and picker.Panel.G.Value and picker.Panel.B.Value and picker.Panel.Sample and picker.Panel.Apply,'swatch picker supports RGB, sampling and apply')
		test(picker.Panel:FindFirstChild('Format') and picker.Panel.Format.Text=='HSL' and picker.Panel.G.Value.Text:find('%%'),'swatch picker shows HSL channels')
		test(picker.Panel.R.TextLabel.Visible and picker.Panel.R.TextLabel.Text=='H' and picker.Panel.G.TextLabel.Text=='S' and picker.Panel.B.TextLabel.Text=='L','channel labels line up below the numeric fields')
		test(themeRows.ColorPicker.Format.Text=='HSL' and themeRows.ColorPicker.B.Value.Text:find('%%'),'accent picker offers the same HSL mode')
		for _,panel in {picker.Panel,themeRows.ColorPicker} do
			local hex=panel:FindFirstChild('Hex')
			test(hex and hex:IsA('TextBox') and not hex.Visible and hex.AbsoluteSize.X>panel.R.AbsoluteSize.X*.9,'wide HEX field is available alongside channel editing')
		end
		do
			local panel=picker.Panel
			local function edit(box,value)
				box:CaptureFocus(); task.wait(); box.Text=value; box:ReleaseFocus(true); task.wait()
			end
			picker.Visible=true
			for _,lightness in {'0','100'} do
				edit(panel.B.Value,lightness); edit(panel.R.Value,'120'); edit(panel.G.Value,'100')
				test(panel.G.Value.Text=='100%','saturation is editable at lightness '..lightness)
				edit(panel.B.Value,'50')
				test(panel.Preview.BackgroundColor3:ToHex():upper()=='00FF00','green from lightness '..lightness)
				test(panel.Hex.Text=='#00FF00','HEX follows the selected color')
			end
			picker.Visible=false
		end
		local interface=userPage.Appearance.Interface.Rows
		test(interface:FindFirstChild('AppFont') and interface:FindFirstChild('FontOptions'),'app font strip is in Interface')
		local fonts=interface.FontOptions
		test(fonts.Add:IsA('GuiButton') and fonts.Gotham.Checkmark and fonts.Ubuntu.Font==Enum.Font.Ubuntu,'font picker includes add, selection and real font previews')
		local typography=userPage.Appearance.Customization.Rows.TypographyOptions
		test(typography:FindFirstChild('SearchFonts') and typography:FindFirstChild('MoreFonts'),'searchable Roblox fonts')
		local familyCount=tonumber(typography.Results.Text:match('^%d+'))
		test(familyCount and familyCount>=#Enum.Font:GetEnumItems()-1,'all named Roblox fonts are available')
		local search=typography.SearchFonts
		local old=search.Text
		search.Text='SourceSansItalic'; task.wait()
		test(typography.MoreFonts:FindFirstChild('SourceSansItalic')~=nil,'search includes italic variants')
		search.Text=old; task.wait()
		test(not userPage.Parent.Parent:FindFirstChild('CustomizationReference'),'no Docs dialog')
		local creator=userPage.Parent.Parent:FindFirstChild('ThemeEditor')
		test(creator and not creator.Visible and palette.Create:IsA('GuiButton'),'new theme entry and editor')
		test(creator.Panel.Add and creator.Panel.Cancel and creator.Panel.Basic and creator.Panel.Advanced,'theme actions and modes')
		test(creator.Panel:FindFirstChild('LivePreview') and creator.Panel.LivePreview:FindFirstChild('Track',true) and creator.Panel.LivePreview:FindFirstChild('SwitchTrack',true),'theme preview includes a slider and switch')
		test(creator.Panel:FindFirstChild('Palettes') and creator.Panel.Palettes:FindFirstChild('Midnight'),'starter palette controls')
		local custom=userPage.Appearance.Customization.Rows
		test(custom:FindFirstChild('Layout') and custom.Colors.Count.Text=='9' and custom.Typography.Count.Text=='1' and custom.Layout.Count.Text=='5','basic customization counts')
		test(not custom.Motion.Visible and not custom:FindFirstChild('CustomCSS') and not custom:FindFirstChild('CustomCSSOptions'),'basic settings omit motion and the stylesheet editor')
		local advanced=custom.Tools.Advanced
		test(advanced.Symbol.Visible and advanced.Symbol:FindFirstChild('Slash') and advanced.Symbol.Slash.Visible,'advanced off shows the crossed-out eye')
		test(not custom.Tools:FindFirstChild('Docs'),'customization omits Docs')
		for _,action in {advanced,custom.Tools.ResetAll} do
			local icon,label=action.Symbol,action.Label
			if icon.Visible and label.TextBounds.X>0 then
				local gap=label.AbsolutePosition.X+(label.AbsoluteSize.X-label.TextBounds.X)/2-icon.AbsolutePosition.X-icon.AbsoluteSize.X
				local stacked=icon.AbsolutePosition.Y+icon.AbsoluteSize.Y<=label.AbsolutePosition.Y and math.abs(icon.AbsolutePosition.X+icon.AbsoluteSize.X/2-label.AbsolutePosition.X-label.AbsoluteSize.X/2)<=1
				test(stacked or (gap>=4 and gap<=9 and math.abs(icon.AbsolutePosition.Y+icon.AbsoluteSize.Y/2-label.AbsolutePosition.Y-label.AbsoluteSize.Y/2)<=1),'aligned action icon: '..action.Name)
			end
		end
		local layout=custom.LayoutOptions
		local function rowCounts(group)
			local shown,total=0,0
			for _,r in group:GetChildren() do
				if r:IsA('GuiObject') then total+=1; if r.Visible then shown+=1 end end
			end
			return shown,total
		end
		local shown,total=rowCounts(layout)
		test(shown==5 and total==11 and custom.Motion.Count.Text=='5','five basic layout controls plus six advanced and five motion controls')
		shown,total=rowCounts(custom.ColorsOptions)
		test(shown==9 and total==17,'nine basic and eight advanced colors')
		for _,key in {'WindowCornerRadius','WindowBorderThickness','PanelDepth','WindowBorderColor','RainbowBorder','ControlHeightSmall','ControlHeightMedium','ControlHeightLarge','RadiusSmall','RadiusMedium','RadiusLarge'} do
			local r=layout:FindFirstChild(key)
			test(r and r:FindFirstChild('Reset',true),'layout reset: '..key)
		end
		for _,key in {'FastDuration','BaseDuration','SlowDuration','StandardEasing','SoftEasing'} do
			test(custom.MotionOptions[key].Control:FindFirstChild('Reset'),'motion reset: '..key)
		end
		for key,default in {ControlHeightSmall='28px',ControlHeightMedium='34px',ControlHeightLarge='40px',RadiusSmall='8px',RadiusMedium='10px',RadiusLarge='14px',FastDuration='120ms',BaseDuration='180ms',SlowDuration='280ms'} do
			local setting=custom:FindFirstChild(key,true)
			test(setting and setting.Control.Value.Text==default,'advanced default: '..key)
		end
		test(custom.MotionOptions.StandardEasing.Control.Curve and custom.MotionOptions.SoftEasing.Control.Curve,'both easing controls')
		test(title:FindFirstChild('Back') and title:FindFirstChild('Forward'),'title navigation')
		for _,name in {'Background','Animations','Customization','Navigation','SavedThemes','BackgroundStrength','PanelOpacity','GuiTransparency','BackgroundBlur','BackgroundSaturation','WindowCornerRadius','WindowBorderThickness','WindowBorderColor','RainbowBorder','PanelDepth','AppFont','IconColorShift','AnimationSpeed','AnimationStyle','EnableAnimations','ButtonSound','ColorfulIcons','InterfaceGrid','ShowNavigationArrows','NavigationStyle','TopBarStyle'} do
			test(userPage:FindFirstChild(name,true),'appearance control: '..name)
		end
		test(tabs.SelectionBubble.Position.X.Scale==0 and friends and not friends.Visible, 'Profile selected on entry')
		test(friends:FindFirstChild('Status') and friends.Status:IsA('TextLabel'), 'friend list loading and empty states')
		test(friends:FindFirstChild('LoadMore') and not friends.LoadMore.Visible and friends.LoadMore.Size.Y.Offset>=48, 'paging waits for a result and fits touch')
		test(not friends:FindFirstChild('Friend'), 'no friend rows before first open')
		local detail = userPage:FindFirstChild('FriendDetails')
		test(detail and not detail.Visible and detail:FindFirstChild('Activity') and detail:FindFirstChild('AccountAge'),'friend detail card')
		test(detail:FindFirstChild('DisplayName') and detail:FindFirstChild('Username') and detail:FindFirstChild('UserId'),'friend identity')
		test(detail.Back:IsA('GuiButton') and detail.Back.Size.Y.Offset>=48,'return to friends on touch')
		test(detail:FindFirstChild('ActivityIcon') and detail:FindFirstChild('AgeIcon'),'friend detail symbols')
		local info=userPage.UserInfo
		local banner=info:FindFirstChild('MidnightPeaks')
		test(banner and banner.ImageContent.Object and banner.ImageContent.Object.Size==Vector2.new(816,664),'all four profile scenes are available offline')
		local greeting=info:FindFirstChild('Greeting')
		local messages={'Good morning','Good afternoon','Good evening','Good night'}
		local hour=DateTime.now():ToLocalTime().Hour
		local slot=if hour<5 or hour>=21 then 4 elseif hour>=17 then 3 elseif hour>=12 then 2 else 1
		test(greeting and greeting.Text==messages[slot] and greeting.TextFits,'the profile greets the player in local time')
		test(banner.ImageRectSize==Vector2.new(816,166) and banner.ImageRectOffset==Vector2.new(0,(slot-1)*166),'profile artwork matches the greeting')
		local portrait=info.Avatar
		local edge=banner.AbsolutePosition.Y+banner.AbsoluteSize.Y
		test(greeting.AbsolutePosition.Y>=portrait.AbsolutePosition.Y+portrait.AbsoluteSize.Y and greeting.AbsolutePosition.Y+greeting.AbsoluteSize.Y<=info.DisplayName.AbsolutePosition.Y,'greeting fits between avatar and name')
		test(math.abs(portrait.AbsolutePosition.X+portrait.AbsoluteSize.X/2-info.AbsolutePosition.X-info.AbsoluteSize.X/2)<1 and portrait.AbsolutePosition.Y<edge and portrait.AbsolutePosition.Y+portrait.AbsoluteSize.Y>edge,'centered avatar crosses the banner edge')
		test(info.DisplayName.TextXAlignment==Enum.TextXAlignment.Center and info.DisplayName.AbsolutePosition.Y>=portrait.AbsolutePosition.Y+portrait.AbsoluteSize.Y,'display name clears the portrait')
		test(info.UserId.Text=='User ID: '..game.Players.LocalPlayer.UserId and info.UserId.TextFits and info.Username.TextFits,'profile shows the current player ID and username')
		for _,button in {userPage.CopyActions.CopyUsername,userPage.CopyActions.CopyUserId} do
			test(button.AbsoluteSize.Y>=44 and button.TextLabel.TextFits,'readable profile copy action: '..button.Name)
		end
		test(banner.ImageColor3.B==1 and banner.ImageColor3.R>.75 and banner.ImageColor3.R<.84 and banner.ImageColor3.G>.68 and banner.ImageColor3.G<.76,'profile banner starts with the Violet tint')
	end
	local function watch(obj, group)
		local methods = covered[group] or {}
		covered[group] = methods
		local proxy = {}
		for name, fn in pairs(obj) do
			if type(fn) == 'function' then
				if methods[name] == nil then methods[name] = false end
				proxy[name] = function(_, ...)
					methods[name] = true
					return fn(obj, ...)
				end
			end
		end
		return setmetatable(proxy, {__index=obj})
	end
	local L = watch(lib, 'Library')
	do
		local cursors=lib.CursorLib
		test(cursors and cursors.Effects.Glow.Order==6 and cursors.Effects.Blurred3D.Name=='Blurred 3D','cursor effects catalog')
		local first=cursors.new():Glow({Order=0,Color=Color3.fromRGB(255,85,127)}):Outline({Transparency=.5,Order=1}):Blurred3D()
		local second=cursors.new({cursors:Glitch({Visible=false})})
		test(not first.Active and not second.Active and first.Effects[2].Transparency==.5 and not second.Effects[1].Visible,'chain and table effects start inactive')
		first.Effects[2]:Destroy()
		test(#first.Effects==2 and first.Effects[2].Name=='Blurred 3D','effect removal keeps order')
		first.Transparency=.1
		second.Size,second.Centered,second.Color,second.Blurry=30,true,Color3.fromRGB(255,170,0),false
		second.Image='rbxassetid://316279304'
		cursors:SetActive(first); cursors:SetActive(second)
		test(cursors:GetActive()==second and first.Active,'last active cursor wins ties')
		first.Priority=2
		test(cursors:GetActive()==first,'changing priority updates the active cursor')
		first.Priority=0; cursors:SetActive(first)
		test(cursors:GetActive()==first,'reactivate a previous cursor')
		first:Destroy(); first:Destroy()
		test(cursors:GetActive()==second and first.Destroyed,'destroying the current cursor reveals the previous cursor')
		cursors:SetActive(second,false); cursors:SetActive(first)
		test(not cursors:GetActive() and not second.Active,'destroyed cursor cannot replace the system pointer')
		second:Destroy()
	end
	L:SetMotion(false,1,'Smooth')
	test(L:MotionInfo(0.2).Time==0,'animation opt-out')
	L:SetMotion(true,2,'Smooth')
	test(L:MotionInfo(0.2).Time<=0.101,'speed changes UI timing')
	local timing={FastDuration=80,BaseDuration=180,SlowDuration=420,StandardEasing='linear',SoftEasing='cubic-bezier(0.22, 1, 0.36, 1)'}
	L:SetMotion(true,1,'Smooth',timing)
	local reducedMotion=game:GetService('GuiService').ReducedMotionEnabled
	for _,kind in {'Fast','Base','Slow'} do
		test(math.abs(L:MotionInfo(kind).Time-(reducedMotion and 0 or timing[kind..'Duration']/1000))<.001,kind..' motion duration')
	end
	test(L.UI.Curve('ease-out') and not L.UI.Curve('cubic-bezier(2,1,1,1)') and not L.UI.Curve('garbage'),'curve syntax and control points')
	test(math.abs(L.UI.Curve('linear')(.5)-.5)<.001 and L.UI.Curve(timing.SoftEasing)(.5)>.9,'standard and soft easing have separate shapes')
	local gear=Instance.new('Frame',gui)
	timing.SlowDuration=0
	L:SetMotion(true,1,'Smooth',timing)
	L.UI.Tween(gear,'Base',{Rotation=24})
	task.wait()
	L.UI.Tween(gear,'Slow',{Rotation=135})
	task.wait(.1)
	test(gear.Rotation==135,'instant rotation replaces an active hover tween')
	gear:Destroy()
	L:SetMotion(true,1,'Smooth')
	local toast=L:Notify({Title='Saved',Content='Settings updated',Duration=0.65})
	local reduced=game:GetService('GuiService').ReducedMotionEnabled
	test(reduced and toast.Position.X.Offset==-12 or not reduced and toast.Position.X.Offset>0,'notification entrance respects reduced motion')
	test(toast.Title.Text=='Saved' and toast.Content.Text=='Settings updated','notification content')
	local second=L:Notify({Title='Next',Content='Dismiss me'})
	task.wait(0.4)
	test(second.Position.X.Offset==-12,'notification settles at right margin')
	if gui.AbsoluteSize.Y < 184 then
		test(not toast.Parent and second.Parent==gui,'short screen keeps newest notification')
	else
		test(toast.Position.Y.Offset<second.Position.Y.Offset,'notifications stack')
	end
	second:Destroy(); task.wait(0.6)
	test(not toast.Parent and not second.Parent,'notification dismissal and expiry')
	local custom=L:ThemeColors().ACCENT
	local prompt=L:Notify({Title='Continue?',Icon='rbxassetid://123456789',Color=custom,OnYes=function() end,OnNo=function() end})
	test(prompt.Yes.Text=='Yes' and prompt.No.Text=='No' and prompt.Yes.Size.Y.Offset>=48,'notification choices')
	test(prompt.CustomIcon.Image=='rbxassetid://123456789','notification image ID')
	local original=L:GetTheme()
	L:SetTheme(original=='Ocean' and 'Violet' or 'Ocean')
	test(prompt.Yes.BackgroundColor3==custom and prompt.Progress.BackgroundColor3==custom,'custom notification accent survives theme switch')
	L:SetTheme(original)
	prompt:Destroy()
	local inFlight=L:Notify({Title='Stop motion',Duration=5})
	L:SetMotion(false,1,'Smooth')
	local stopped=inFlight.Progress.Size
	task.wait(.12)
	test(inFlight.Progress.Size==stopped and inFlight.Parent==gui,'opting out stops countdown motion without dismissing the notification')
	inFlight:Destroy()
	L:SetMotion(true,1,'Smooth')
	local launcher=Instance.new('TextButton')
    launcher.Text='Open Arod'
    L:SetReopenIcon(launcher,'prism')
    test(launcher.ReopenIcon:GetAttribute('Icon')=='prism' and launcher.TextTransparency==1,'named reopen icon')
    L:SetReopenIcon(launcher,'')
    test(not launcher:FindFirstChild('ReopenIcon') and launcher.TextTransparency==0 and launcher.Text=='Open Arod','blank text fallback')
    L:SetReopenIcon(launcher,'invalid')
    test(not launcher:FindFirstChild('ReopenIcon') and launcher.TextTransparency==0,'invalid text fallback')
    L:SetReopenIcon(launcher,'rbxassetid://123456789')
    test(launcher.ReopenIcon.Image=='rbxassetid://123456789' and (launcher.ReopenIcon.IsLoaded or launcher.TextTransparency==0),'image placeholder')
    L:SetReopenIcon(launcher,nil)
    test(launcher.TextTransparency==0 and not launcher:FindFirstChild('ReopenIcon'),'remove image')
    launcher:Destroy()
	do
		local icon=Instance.new('ImageButton',gui)
		L:SetReopenIcon(icon,'rbxassetid://123456789')
		test(icon.Image=='rbxassetid://123456789' and icon.ReopenIcon.Visible==not icon.IsLoaded,'a missing image has an orbit fallback')
		L:SetReopenIcon(icon,'prism')
		test(icon.Image=='' and icon.ReopenIcon.Visible and icon.ReopenIcon:GetAttribute('Icon')=='prism','switching to a named icon clears the image')
		L:SetReopenIcon(icon,'https://example.org/unavailable.png')
		test(icon.Image=='' and icon.ReopenIcon:GetAttribute('Icon')=='orbit','unavailable links fall back to the built-in orbit')
		icon:Destroy()
	end
	local initial = L:GetTheme()
	local white=Color3.new(1,1,1)
	L:SetTheme('Violet',{ACCENT=white,TEXT=white})
	local shared=L:ThemeColors()
	test(shared.ACCENT:ToHex()=='ffffff' and shared.TEXT:ToHex()=='ffffff','duplicate whites stay white')
	local paint=Instance.new('TextLabel',gui)
	local image=Instance.new('ImageLabel',gui)
	image.ImageColor3=white
	paint.BackgroundColor3,paint.TextColor3=shared.ACCENT,shared.TEXT
	L:SetTheme('Ocean')
	test(paint.BackgroundColor3==L:ThemeColors().ACCENT and paint.TextColor3==L:ThemeColors().TEXT,'matching colors repaint independently')
	test(image.ImageColor3==white,'white accents never recolor untinted images')
	image:Destroy()
	paint:Destroy()
	test(L:SetTheme('#31D7AB') and L:ThemeColors().ACCENT==Color3.fromHex('31D7AB'),'custom hex theme')
	test(not L:SetTheme('#1234ZZ') and L:GetTheme()=='#31D7AB','invalid hex keeps prior theme')
	for _,name in ipairs(L:Themes()) do
		test(L:SetTheme(name) and L:GetTheme()==name and L:ThemeColors(name)~=nil, name)
	end
	test(L:AddTheme('Test',{ACCENT=Color3.fromRGB(83,184,225)}),'custom theme')
	test(not L:AddTheme('Test',{}),'duplicate theme')
	test(not L:SetTheme('Invalid'),'unknown theme')
	test(L:SetRainbowSpeed(9) and L:GetRainbowSpeed()==9 and not L:SetRainbowSpeed(0),'rainbow speed')
	L:SetTheme(initial)
	local names = {'orbit','prism','pulse','spark'}
	local function noOp() end
	local function controls(target)
		local label = watch(target:Label('Before'),'Label')
		label:Set('After')
		local section=target:Section('Section')
		local changedByUser=0
		local nested=section:AddToggle('Nested','On or off',false,function() changedByUser+=1 end)
		test(not nested:Get() and nested.Row.Parent==section.Rows,'section owns its toggle')
		nested:Set(true)
		section:SetCollapsed(true,true)
		local headerHeight=section.Rows.Parent.Heading.Size.Y.Offset
		test(section.Rows.Parent.Heading.Arrow.Rotation==-90,'collapsed section points right')
		test(not section.Rows.Visible and section.Rows.Parent.Size.Y.Offset==headerHeight,'collapsed section keeps only its header')
		local late=section:AddControl(target:Toggle('Late',false,noOp))
		test(not section.Rows.Visible and section.Rows.Parent.Size.Y.Offset==headerHeight and late.Row.Parent==section.Rows,'late controls stay hidden in a collapsed section')
		section:SetCollapsed(false,true)
		test(section.Rows.Visible and nested:Get() and not late:Get() and changedByUser==0,'opening the section preserves controls silently')
		test(target:Button('Button',noOp):IsA('TextButton'),'button')
		local calls=0
		local function changed() calls+=1 end
		local toggle=watch(target:Toggle('Toggle',false,changed),'Toggle')
		toggle:Set(true); test(toggle:Get(),'toggle')
		local slider=watch(section:AddControl(target:Slider('Volume',0,100,25,changed)),'Slider')
		test(slider.Row.Parent==section.Rows,'section owns the slider row')
		slider:Set(140); test(slider:Get()==100,'high clamp')
		slider:Set(-1); test(slider:Get()==0,'low clamp')
		local fixed=section:AddControl(target:Slider('Fixed',5,5,5,changed))
		fixed:Set(10); test(fixed:Get()==5,'fixed range')
		local text=watch(section:AddControl(target:TextBox('Text','','Type',changed)),'TextBox')
		test(text.Row.Parent==section.Rows,'section owns the text row')
		text:Set('sample'); test(text:Get()=='sample','textbox')
		local long=string.rep('overflow',40)
		text:Set(long)
		test(text.Box.Parent.ClipsDescendants and text.Box.ClipsDescendants and text:Get()==long,'long input stays inside field without loss')
		test(text.Box.TextSize>=13 and not text.Box.TextScaled,'fixed input size')
		text.Box.Text='live input'
		test(text:Get()=='live input','read before focus loss')
		text:Set(''); test(text:Get()=='','reset input')
		local key=watch(section:AddControl(target:Keybind('Key',nil,changed)),'Keybind')
		test(key.Row.Parent==section.Rows,'section owns the keybind row')
		key:Set(Enum.KeyCode.K); test(key:Get()==Enum.KeyCode.K,'key')
		key:Set(nil); test(key:Get()==nil,'clear key')
		for _,multi in ipairs({false,true}) do
			local d=watch(section:AddControl(target:Dropdown('Choices',{'A','B','C'},changed,nil,multi,2)),'Dropdown')
			test(d.Row.Parent==section.Rows and d.List.Parent==section.Rows,'section owns the dropdown and its options')
			local function checked()
				local values={}
				for _,row in d.List:GetChildren() do
					if row.Name=='DropOption' and row:GetAttribute('Checked') then
						table.insert(values,row.Label.Text)
					end
				end
				table.sort(values)
				return table.concat(values)
			end
			test(checked()=='','empty checklist')
			d:Set(multi and {'B','A'} or 'B')
			test(if multi then table.concat(d:Get())=='BA' else d:Get()=='B','dropdown set')
			test(checked()==(multi and 'AB' or 'B'),'checked values')
			local bubble=d.List:FindFirstChild('SelectionBubble')
			if multi then
				test(not bubble,'multi uses independent checks')
				for _,row in d.List:GetChildren() do
					if row.Name=='DropOption' then test(row.Checkbox.Check.Visible==(row.Label.Text~='C'),'checkbox matches option') end
				end
			else
				test(bubble and bubble.Visible and bubble.Check.Visible,'single check follows the bubble')
				local second=bubble.Position.Y.Offset
				d:Set('A')
				test(bubble.Position.Y.Offset==4 and second>4,'single bubble moves to the chosen option')
			end
			if multi then
				d:Set({'B','B','C','A'})
				test(checked()=='BC' and #d:Get()==2,'unique and capped')
			else
				d:Set('A'); test(checked()=='A','single replaces previous mark')
			end
			d:Clear(); test(if multi then #d:Get()==0 else d:Get()=='Select...','dropdown clear')
			test(checked()=='' and (not bubble or not bubble.Visible),'clear removes all marks')
		end
		local below=target:Section('Below')
		below:AddToggle('Below toggle',nil,false,noOp)
		task.wait()
		local belowGroup=below.Rows.Parent
		local openY=belowGroup.AbsolutePosition.Y
		section:SetCollapsed(true,true)
		task.wait()
		local closedY=belowGroup.AbsolutePosition.Y
		test(closedY<openY,'collapsing a section moves the next section up')
		section:SetCollapsed(false,true)
		task.wait()
		test(belowGroup.AbsolutePosition.Y>closedY,'opening a section moves the next section down')
		if not reducedMotion then
			section:SetCollapsed(true,true)
			section:SetCollapsed(false)
			section:AddControl(target:Toggle('During expansion',false,noOp))
			task.wait(.1)
			local fullHeight=headerHeight+section.Rows:FindFirstChildOfClass('UIListLayout').AbsoluteContentSize.Y
			test(section.Rows.Parent.Size.Y.Offset<fullHeight,'adding content during expansion retargets instead of jumping')
			task.wait(.5)
			test(section.Rows.Parent.Size.Y.Offset==fullHeight,'retargeted expansion settles at the new content height')
		end
		test(calls==0,'programmatic setters are silent')
		local picker=watch(target:ThemePicker('Theme'),'ThemePicker')
		picker:Set('Ocean'); test(picker:Get()=='Ocean','theme picker')
		local list=watch(target:ConfigList('Configs',{'A'},{onRefresh=function() return {'B'} end}),'ConfigList')
		list:SetItems({'C'}); test(list:Set('C') and list:Get()=='C','list select')
		list:Refresh(); test(list:Set('B') and not list:Set('C'),'list refresh')
		list:Status('Ready','ok'); list:Close()
		local input=watch(target:InputRow('Name','Create',noOp),'InputRow')
		input:Set('Hi'); test(input:Get()=='Hi','input')
		input:Clear(); test(input:Get()=='','input clear')
		local buttons=target:ButtonRow('Left',noOp,'Right',noOp)
		test(buttons.Left~=buttons.Right and buttons.Left.Parent==buttons.Right.Parent,'button row')
		local row=buttons.Left.Parent
		test(not row:FindFirstChild('SelectionBubble'),'ordinary actions are unchanged')
		buttons:Select(buttons.Left)
		local bubble=row.SelectionBubble
		test(bubble.Position.X.Scale==0 and bubble.Size.X.Scale==0.5,'starts on left')
		buttons:Select(buttons.Right)
		buttons:Select(buttons.Left)
		buttons:Select(buttons.Right)
		task.wait(0.32)
		test(row.SelectionBubble==bubble and bubble.Position.X.Scale==0.5,'one highlight follows latest selection')
		return slider
	end
	local windows={}
	local current
	for _,style in ipairs({'Modern','Minimize'}) do
		local win=watch(L:CreateWindow(style,style,'random'),'Window')
		local frame=gui:GetChildren()[#gui:GetChildren()]
		local function icon() return frame.TitleBar.Symbol:GetAttribute('Icon') end
		test(table.find(names,icon()),style..' random title')
		for _,name in ipairs(names) do
			win:SetTitle('Title',name); test(icon()==name,'explicit '..name)
		end
		win:SetTitle(style); test(icon()=='spark','title keeps icon')
		win:SetTitle(style,'random'); test(table.find(names,icon()),'reroll')
		current=controls(win)
		local folder=watch(win:CreateFolder('More','random'),'Folder')
		controls(folder)
		local editor=watch(folder:CodeEditor(), 'CodeEditor')
		editor:Set('{\n  "name": "test"\n}')
		test(editor.Box.MultiLine and editor.Numbers.Text=='1\n2\n3','line numbers')
		test(editor:Get()==editor.Box.Text and not editor.Box.TextWrapped,'raw text without wrapping')
		local longLine='  "name": "'..string.rep('x',120)..'"'
		editor:Set('{\n'..longLine..'\n}')
		local view=editor.Box.Parent
		local widest=game:GetService('TextService'):GetTextSize(longLine,15,Enum.Font.Code,Vector2.new(1000000,1000000)).X
		test(view.AbsoluteCanvasSize.X>=widest+12,'horizontal canvas fits longest line')
		view.CanvasPosition=Vector2.new(view.AbsoluteCanvasSize.X-view.AbsoluteWindowSize.X,0)
		test(view.CanvasPosition.X>0 and view.CanvasPosition.X+view.AbsoluteWindowSize.X>=widest+8,'right edge of long line is reachable')
		local gutter=view.Parent.Gutter
		local corners=gutter:FindFirstChildOfClass('UICorner')
		test(corners and corners.TopLeftRadius==view.Parent.UICorner.TopLeftRadius and corners.BottomLeftRadius==view.Parent.UICorner.BottomLeftRadius,'gutter matches both editor corners')
		test(corners.TopRightRadius==UDim.new() and corners.BottomRightRadius==UDim.new(),'gutter has a straight inside edge')
		local numbers=editor.Numbers
		test(numbers.TextXAlignment==Enum.TextXAlignment.Center and numbers.Size.X==UDim.new(1,0),'numbers centered in gutter')
		editor:Set('{'..string.rep('\n',25)..longLine..'\n}')
		-- Hidden scrolling frames can defer their children's absolute positions.
		local function rowOffset()
			return numbers.Parent.Position.Y.Offset+numbers.Position.Y.Offset-view.Position.Y.Offset
		end
		view.CanvasPosition=Vector2.new(30,37); task.wait()
		test(rowOffset()==editor.Box.Position.Y.Offset-view.CanvasPosition.Y and numbers.Position.X==UDim.new(),'numbers follow vertical scroll only')
		view.CanvasPosition=view.AbsoluteCanvasSize; task.wait()
		local endGap=view.AbsoluteWindowSize.Y-rowOffset()-numbers.TextBounds.Y
		test(math.abs(endGap)<=1 and rowOffset()==view.Syntax.Position.Y.Offset-view.CanvasPosition.Y,'last number lines up with last code row')
		local sample = game:GetService('HttpService'):JSONEncode({['<tag>&']='a'..string.char(92,34)..'c',v=-1.2e3,enabled=true})
		editor:Set(sample)
		test(view.CanvasPosition.X==0,'new document starts at left edge')
		local syntax = editor.Box.Parent:FindFirstChild('Syntax')
		test(syntax and syntax.RichText,'syntax layer')
		test(editor:Get()==sample and syntax.ContentText==sample,'plain JSON preserved')
		test(not syntax.Text:find('<tag>',1,true),'markup escaped')
		local colors={}
		for hex in syntax.Text:gmatch('#%x%x%x%x%x%x') do colors[hex]=true end
		local total=0
		for _ in pairs(colors) do total+=1 end
		test(total>=4,'distinct syntax colors')
		local originalBackground=view.Parent.BackgroundColor3
		view.Parent.BackgroundColor3=Color3.fromHex('EFF2F7'); task.wait()
		test(syntax.Text:find('#165594',1,true) and syntax.ContentText==sample,'dark syntax colors on a light editor')
		view.Parent.BackgroundColor3=originalBackground
		editor:Set(''); test(editor.Numbers.Text=='1','empty document')
		local tabs=folder:ButtonRow('Profiles',noOp,'JSON editor',noOp,'Appearance',noOp)
		tabs:Select(tabs.Middle)
		local bar=tabs.Left.Parent.SelectionBubble
		test(math.abs(bar.Position.X.Scale-1/3)<0.001,'appearance tab position')
		test(math.abs(bar.Size.X.Scale-1/3)<0.001,'three tab widths')
		tabs:Select(tabs.Right); task.wait(0.32)
		test(math.abs(bar.Position.X.Scale-2/3)<0.001,'editor tab position')
		local custom=watch(folder:CustomIcon(),'CustomIcon')
        local link='https://create.roblox.com/store/asset/10723407389/Home'
        test(custom:Add(link) and custom:Get()==link,'add Roblox link')
        test(frame.TitleBar.CustomImage.Image=='rbxassetid://10723407389','title URL normalized')
        test(custom:Add('10723407389') and #custom.Saved:Get()==1,'same id not duplicated')
        test(not custom:Add('javascript:bad') and custom:Get()==link,'invalid source preserved')
        test(custom:Add('https://example.org/test.png') and #custom.Saved:Get()==2,'save external link')
        local iconCfg=watch(L:CreateConfig('Icons'..style,'Test'),'Config')
        iconCfg:Register('icon',custom,''); iconCfg:Register('savedIcons',custom.Saved,{})
        custom:Set(link); iconCfg:Save(); custom:Set(''); custom.Saved:Set({}); iconCfg:Load()
        test(custom:Get()==link and #custom.Saved:Get()==2,'icon list restored')
        test(iconCfg:SaveIcons('Test','orbit',{}),'save icons to selected profile')
        iconCfg:Load(); test(custom:Get()=='orbit' and #custom.Saved:Get()==0,'profile icon updated')
        local picker=watch(folder:IconPicker('Window icon'),'IconPicker')
		picker:Set('orbit'); test(picker:Get()=='orbit' and icon()=='orbit','icon selection')
		local shortcut=folder:Keybind('Clear test',Enum.KeyCode.K,noOp)
		local cfg=L:CreateConfig('Test'..style,'Test')
		cfg:Register('shortcut',shortcut,Enum.KeyCode.K)
		cfg:Register('icon',picker,'house')
		shortcut:Set(nil); cfg:Save(); shortcut:Set(Enum.KeyCode.J); picker:Set('prism'); cfg:Load()
		test(shortcut:Get()==nil and icon()=='orbit','restore cleared key and icon')
		local search=watch(win:SearchBox('Find'),'SearchBox')
		search:Set('Volume'); test(search:Get()=='Volume','query')
		search:Clear(); test(search:Get()=='','clear search')
		table.insert(windows,{win=win,frame=frame})
	end
	local legacy=L:CreateWindow('Legacy','house')
	test(legacy.CreateFolder~=nil,'legacy two-argument call')
	test(L:CreateSearch()==L:CreateSearch(),'search singleton')
	local cfg=watch(L:CreateConfig('ArodTests','one.json'),'Config')
	cfg:Register('volume',current,25)
	current:Set(63); cfg:Save(); current:Set(5); cfg:Load()
	test(current:Get()==63 and cfg:Current()=='one','save/load')
	local exported=cfg:ExportCode()
	test(exported and game:GetService('HttpService'):JSONDecode(exported).volume==63,'editor exports current settings')
	local settings={Background='None',PanelOpacity=30}
	local ref={Get=function() return settings end,Set=function(_,data) settings=data end,
		Validate=function(_,data) return type(data)=='table' and type(data.PanelOpacity)=='number' and data.PanelOpacity<=100 end}
	cfg:Register('appearance',ref,{Background='None',PanelOpacity=10})
	test(game.HttpService:JSONDecode(cfg:ExportCode()).appearance.PanelOpacity==30,'appearance settings round trip as an object')
	test(not cfg:ImportCode('{"name":"Test","notifications":false,"volume":41,"quality":"High","alerts":[],"theme":"Violet","appearance":{"PanelOpacity":999}}') and #cfg:List()==1,'invalid appearance rejected before applying')
	test(not cfg:ImportCode('{') and cfg:Current()=='one' and #cfg:List()==1,'invalid JSON leaves profiles intact')
	local imported,name=cfg:ImportCode('{"name":"Test","notifications":false,"volume":41,"quality":"High","alerts":[],"theme":"Violet"}')
	test(imported and name~='one' and current:Get()==41 and #cfg:List()==2,'import loads a new profile')
	test(settings.PanelOpacity==10,'older profiles get default appearance')
	local originalCode=cfg:ReadCode(name)
	test(not cfg:SaveCode(name,'{',originalCode) and cfg:ReadCode(name)==originalCode,'invalid save preserves profile')
	local edited=originalCode:gsub('41','42'):gsub('Violet','#31D7AB')
	test(cfg:SaveCode(name,edited,originalCode) and current:Get()==42 and #cfg:List()==2,'save updates selected profile')
	test(not cfg:SaveCode(name,originalCode,originalCode) and current:Get()==42,'stale draft cannot overwrite a newer save')
	test(cfg:Delete(name) and cfg:LoadFrom('one') and current:Get()==63,'import keeps original settings')
	test(cfg:SaveAs('two') and #cfg:List()==2,'save as/list')
	test(cfg:Rename('two','renamed') and cfg:Current()=='renamed','rename')
	test(cfg:SetAutoLoad(true) and cfg:GetAutoLoad(),'autoload')
	test(L:CreateConfig('ArodTests','other'):Current()=='renamed','autoload restore')
	test(cfg:SetAutoLoad(false),'disable autoload')
	current:Set(8); test(cfg:LoadFrom('renamed') and current:Get()==63,'load from')
	test(not cfg:LoadFrom('missing'),'missing file')
	test(cfg:Delete('renamed') and #cfg:Refresh()==1 and cfg:Current()==nil,'delete')
	cfg:SetCurrent('one'); cfg:Reset(); test(current:Get()==25 and #cfg:List()==0,'reset')
	local sum=0
	local function add(v) sum+=v end
	local bind=cfg:Bind('v',25,add); cfg:Link('v',current)
	local auto=cfg:AutoSave(current,'a',25,add)
	current:Set(30); bind(1); auto(2); task.wait()
	test(sum==3 and #cfg:List()==1,'Bind Link AutoSave')
	test(cfg:CreateManager(legacy,{icons=false})~=nil,'manager')
	L:Start(); task.wait(0.45)
	local modern = windows[1].frame
	test(modern.BackgroundTransparency==0,'modern window starts opaque')
	local switches=0
	for _,track in gui:GetDescendants() do
		if track.Name=='SwitchTrack' then
			switches+=1
			test(track.Size.X.Offset>=36 and track.Thumb.Size.X.Offset>=14,'readable switch')
			if game:GetService('UserInputService').PreferredInput==Enum.PreferredInput.Touch then
				test(track.Parent.Size.Y.Offset>=48,'touch toggle height')
			end
		end
	end
	test(switches>=2,'window and folder switches')
	local nav = modern.Sidebar.ScrollingFrame
	local function checkTabColors()
		local colors=L:ThemeColors()
		local home=nav.Home
		test(home:FindFirstChildOfClass('TextLabel').TextColor3==colors.ACCENT,'active tab text')
		test(nav.More:FindFirstChildOfClass('TextLabel').TextColor3==colors.TEXT,'inactive tab text')
		local bubble=modern.Sidebar:FindFirstChild('SelectionBubble',true)
		test(bubble and bubble.Visible and bubble.Selection.Size.Y.Offset==20,'shared selection bubble')
		test(not home:FindFirstChild('Selection') and not nav.More:FindFirstChild('Selection'),'no per-tab markers')
		test(bubble.Position.Y.Offset==0 and bubble.Size.Y.Offset==home.Size.Y.Offset,'aligned with active tab')
		for _,part in home.Symbol:GetDescendants() do
			if part:IsA('Frame') and part.BackgroundTransparency<1 then test(part.BackgroundColor3==colors.ACCENT,'active icon color') end
		end
	end
	checkTabColors()
	L:SetTheme('Violet'); checkTabColors()
	-- Completed color tweens may end a few float bits away from the palette.
	L:SetTheme('Emerald')
	local probe=watch(L:CreateWindow('Theme probe','Modern','prism'),'Window')
	do
		local anchor=Instance.new('TextButton',gui)
		anchor.Visible,anchor.Size,anchor.Position=false,UDim2.fromOffset(56,56),UDim2.fromOffset(12,12)
		local window=watch(L:CreateWindow('Motion','Modern',{icon='orbit',hideOnClose=true,motionAnchor=function() return anchor end}),'Window')
		local frame=gui:FindFirstChildOfClass('CanvasGroup')
		test(frame:IsA('CanvasGroup') and frame.Visible and frame.TitleBar.Symbol:GetAttribute('Icon')=='orbit','reusable window opens with its title icon')
		task.wait(.55)
		test(not gui:FindFirstChild('OrbitFlight'),'the entrance leaves no idle animation')
		local custom=window:CreateFolder('Personalize'):CustomIcon()
		custom:Set('prism')
		test(frame.TitleBar.Symbol:GetAttribute('Icon')=='prism','a custom title replaces the orbit')
		custom:Set('')
		test(frame.TitleBar.Symbol:GetAttribute('Icon')=='orbit' and custom:Get()=='','clearing an icon restores the orbit without writing a profile value')
		window:SetPosition(12,10)
		window:SetOpacity(.65)
		local rest,size=frame.Position,frame.AbsoluteSize
		local side=frame.Sidebar
		local width=side.AbsoluteSize.X
		window:SetSidebarCollapsed(true); task.wait()
		test(side.AbsoluteSize.X<width and side.SearchButton.Visible and not side.TextBox.Visible,'sidebar collapse replaces the input with a search icon')
		window:SetSidebarCollapsed(false); task.wait()
		test(side.AbsoluteSize.X==width and side.TextBox.Visible and not side.SearchButton.Visible,'expanded sidebar recovers its width and search field')
		frame.BackgroundTransparency=.47
		window:Close(); window:Close()
		test(frame.Visible~=reduced,'close waits for the exit animation only when motion is enabled')
		local flight=gui:FindFirstChild('OrbitFlight')
		test(reduced and not flight or flight and flight:FindFirstChild('Satellite') and not flight.Active and not anchor.Visible,'satellite travels toward the launcher while the window fades')
		task.wait(.5)
		test(not gui:FindFirstChild('OrbitFlight'),'the exit removes the trail')
		test(not frame.Visible and frame.Parent==gui and frame.Position==rest and frame.AbsoluteSize==size,'closing preserves window geometry')
		window:Show()
		test(frame.Visible and (reduced or frame.GroupTransparency>0) and frame.AbsoluteSize==size,'reopen fades without resizing the layout')
		window:Close(); task.wait(.5)
		test(not frame.Visible and frame.Position==rest and not gui:FindFirstChild('OrbitFlight'),'interrupted entrance leaves no trail or position drift')
		L:SetMotion(false,1,'Smooth')
		window:Show()
		test(frame.Visible and frame.Position==rest and math.abs(frame.GroupTransparency-.35)<.001 and math.abs(frame.BackgroundTransparency-.47)<.001,'instant reopen retains both opacity settings')
		window:Close()
		test(not frame.Visible and frame.Position==rest and not gui:FindFirstChild('OrbitFlight'),'instant close skips orbit motion')
		L:SetMotion(true,1,'Smooth')
		frame:SetAttribute('HideOnClose',false)
		window:Close()
		test(frame.Parent==nil,'ordinary close destroys the window')
		anchor:Destroy()
	end
	local orbit=Instance.new('Path2D',gui)
	orbit.Color3=L:ThemeColors().ACCENT
	local settings=probe:CreateFolder('Settings','settings')
	local pair=settings:ButtonRow('Profiles',noOp,'JSON editor',noOp)
	pair:Select(pair.Left); pair:Select(pair.Right)
	local tab=pair.Right:FindFirstAncestorOfClass('ScrollingFrame').Parent.Sidebar.ScrollingFrame.Settings
	local function verifySelection(name)
		local accent=L:ThemeColors(name).ACCENT
		test(orbit.Color3==accent,'profile line icons follow theme: '..name)
		test(tab:FindFirstChildOfClass('TextLabel').TextColor3==accent,'Settings text: '..name)
		test(pair.Right:FindFirstChildOfClass('TextLabel').TextColor3==accent,'JSON tab: '..name)
		test(pair.Right.Parent.SelectionBubble.UIStroke.Color==accent,'sliding border: '..name)
		for _,part in tab.Symbol:GetDescendants() do
			if part:IsA('Frame') then test(part.BackgroundColor3==accent,'Settings icon: '..name) end
		end
	end
	task.wait(0.35)
	L:SetTheme('Violet'); verifySelection('Violet')
	pair:Select(pair.Left); pair:Select(pair.Right)
	task.wait(0.04); L:SetTheme('Ocean'); task.wait(0.3); verifySelection('Ocean')
	L:SetTheme('Violet')
	local pinned=probe:CreateFolder('Preferences','gear',true)
	local footer=pinned.Footer
	test(footer and footer.Profile and footer.Settings,'profile and gear in footer')
	local sidebar=footer.Parent
	for _,edge in {'Top','Bottom','Right','Left'} do
		test(probe:SetNavbarPosition(edge),'navbar accepts '..edge)
		task.wait()
		local horizontal=edge=='Top' or edge=='Bottom'
		local list=sidebar.ScrollingFrame
		test(list.UIListLayout.FillDirection==(horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical),'navbar layout: '..edge)
		test(sidebar.SelectionClip.Size==list.Size and sidebar.SelectionClip.Position==list.Position,'aligned navbar highlight: '..edge)
		local size=sidebar.AbsoluteSize
		local pos=sidebar.AbsolutePosition-sidebar.Parent.AbsolutePosition
		local body=pair.Left:FindFirstAncestorOfClass('ScrollingFrame')
		local start=body.AbsolutePosition-sidebar.Parent.AbsolutePosition
		local stop=start+body.AbsoluteSize
		test((edge=='Left' and pos.X==0 and start.X>=size.X) or (edge=='Right' and pos.X>=stop.X) or (edge=='Top' and start.Y>=pos.Y+size.Y) or (edge=='Bottom' and pos.Y>=stop.Y),'navbar clears content: '..edge)
	end
	test(not probe:SetNavbarPosition('Center') and sidebar.Position.X==UDim.new(),'invalid position keeps the current edge')
	test(not sidebar.ScrollingFrame:FindFirstChild('Preferences') and footer.Settings.Symbol:GetAttribute('Icon')=='gear','gear replaces navigation row')
	test(sidebar.ScrollingFrame.Size==sidebar.SelectionClip.Size and sidebar.ScrollingFrame.Position.Y.Offset+sidebar.ScrollingFrame.Size.Y.Offset<=footer.Position.Y.Offset,'navigation ends above footer')
	local four=pinned:ButtonRow('Config',noOp,'User Info',noOp,'Appearance',noOp,'JSON Editor',noOp)
	four:SetIcons({'configs','palette','code','user'})
	four.Left.TextLabel.FontFace=Font.fromName('BuilderMono',Enum.FontWeight.Bold)
	task.wait(.1)
	local label=four.Left.TextLabel
	if four.Left.AbsoluteSize.X>=92 and label.TextBounds.X>0 then
		local gap=label.AbsolutePosition.X+(label.AbsoluteSize.X-label.TextBounds.X)/2-four.Left.Symbol.AbsolutePosition.X-four.Left.Symbol.AbsoluteSize.X
		test(gap>=4 and gap<=10,'custom font stays next to the tab icon')
	end
	four:Select(four.Left); four:Select(four.Right)
	L:SetMotion(false,1,'Smooth')
	test(four.Right.Parent.SelectionBubble.Position.X.Scale==.75,'opting out settles active tab immediately')
	L:SetMotion(true,1,'Smooth')
	for index,button in ipairs({four.Left,four.Middle,four.MiddleRight,four.Right}) do
		four:Select(button); task.wait(0.3)
		local bubble=button.Parent.SelectionBubble
		test(button.Size.X.Scale==0.25 and bubble.Size.X.Scale==0.25 and bubble.Position.X.Scale==(index-1)/4,'settings selection '..index)
		test(button.Symbol:GetAttribute('Selected') and button.Symbol.UIScale.Scale>0.8,'icon settles on selected tab')
	end
	local expected = math.clamp(gui.AbsoluteSize.Y - 16,46,408)
	test(modern.AbsoluteSize.Y == expected,'Modern height with long content')
	local short=L:CreateWindow('Short','Modern','random')
	short:Label('Short page')
	task.wait(0.45)
	local shortFrame=gui:GetChildren()[#gui:GetChildren()]
	test(shortFrame.AbsoluteSize.Y == expected,'Modern height with short content')
	test(shortFrame.AbsoluteSize.X == math.min(600,gui.AbsoluteSize.X-24),'Modern width')
	local arrow=shortFrame.TitleBar.Collapse.Arrow
	test(arrow.Rotation==90,'expanded title bar has a rotating minimize arrow')
	test(arrow.Visible and (arrow.ImageTransparency<1)~=arrow.Symbol.Visible,'minimize selects exactly one arrow')
	if game:GetService('ContentProvider'):GetAssetFetchStatus(arrow.Image)==Enum.AssetFetchStatus.Success then
		test(arrow.ImageTransparency==0 and not arrow.Symbol.Visible,'a fetched minimize arrow replaces the fallback even in a hidden GUI')
	end
	test(shortFrame.TitleBar.Close.Visible and shortFrame.TitleBar.Close.Symbol.Position==UDim2.fromScale(.5,.5),'close icon stays centered as the button resizes')
	test(shortFrame.TitleBar.Symbol.Visible and shortFrame.TitleBar.Symbol.Position.X.Offset==16,'title icon is present at full size')
	local grip=shortFrame:FindFirstChild('ResizeGrip')
	test(grip and grip.Visible and grip:FindFirstChildOfClass('UIDragDetector'),'Modern window can resize')
	test(grip.AbsolutePosition+grip.AbsoluteSize==shortFrame.AbsolutePosition+shortFrame.AbsoluteSize,'resize grip stays at bottom right')
	local function checkGripClearance(frame)
		local handle=frame.ResizeGrip
		local center=handle.AbsolutePosition.Y+handle.AbsoluteSize.Y/2
		for _,page in frame:GetChildren() do
			if page:IsA('ScrollingFrame') then
				test(page.AbsolutePosition.Y+page.AbsoluteSize.Y<center,'resize grip center below page')
				test(handle.ZIndex<page.ZIndex,'page buttons take priority over resize grip')
			end
		end
	end
	checkGripClearance(shortFrame)
	checkGripClearance(modern)
	test(not windows[2].frame:FindFirstChild('ResizeGrip'),'Minimize keeps automatic sizing')
	for _,pair in ipairs(windows) do
		local win,f=pair.win,pair.frame
		win:SetPosition(-800,-400); task.wait()
		test(f.AbsolutePosition.X>=0 and f.AbsolutePosition.Y>=0,'upper bound')
		win:SetPosition(9000,9000); task.wait(0.3)
		local corner=f.AbsolutePosition+f.AbsoluteSize
		test(corner.X<=gui.AbsoluteSize.X+1 and corner.Y<=gui.AbsoluteSize.Y+1,'lower bound')
	end
	local groups,total={},0
	for group,methods in pairs(covered) do
		local n=0
		for key,called in pairs(methods) do assert(called,group..':'..key..' untested'); n+=1 end
		total+=n; table.insert(groups,group..'='..n)
	end
	table.sort(groups)
	return {methods=total,assertions=checks,coverage=table.concat(groups,', ')}
end
