local function validate(input,expected)
	if type(input)~='string' or type(expected)~='string' or expected=='' then return false end
	return input:match('^%s*(.-)%s*$')==expected
end

local offset=UDim2.fromOffset
local center=UDim2.fromScale(.5,.5)

local function round(obj,radius)
	Instance.new('UICorner',obj).CornerRadius=UDim.new(0,radius)
end

local function outline(obj,color)
	local edge=Instance.new('UIStroke',obj)
	edge.ApplyStrokeMode,edge.Color=Enum.ApplyStrokeMode.Border,color
	return edge
end

local function artwork(panel,colors,ui)
	local image=Instance.new('ImageLabel',panel)
	image.Name,image.BackgroundTransparency,image.Image='Ember',1,''
	image.Size,image.ScaleType=UDim2.fromScale(1,1),Enum.ScaleType.Crop
	image.ImageColor3=Color3.fromRGB(216,192,255)
	local wash=Instance.new('UIGradient',image)
	wash.Rotation=130
	wash.Transparency=NumberSequence.new({
		NumberSequenceKeypoint.new(0,.28),NumberSequenceKeypoint.new(.38,.79),NumberSequenceKeypoint.new(.74,1),NumberSequenceKeypoint.new(1,1),
	})
	if ui.WebMedia then
		ui.IconImage(image,ui.Artwork..'Ember.png')
		return
	end
	-- The lock screen must still open when Studio has no editable image memory left.
	local canvas
	local ok=pcall(function()
		local enc=game:GetService('EncodingService')
		local assets=game:GetService('AssetService')
		local ember=assert(script.Parent):FindFirstChild('Ember',true) :: StringValue
		local packed=enc:Base64Decode(buffer.fromstring(ember.Value))
		local pixels=enc:DecompressBuffer(packed,Enum.CompressionAlgorithm.Zstd)
		canvas=assert(assets:CreateEditableImage({Size=Vector2.new(384,264)}))
		canvas:WritePixelsBuffer(Vector2.zero,canvas.Size,pixels)
		image.ImageContent=Content.fromObject(canvas)
	end)
	if canvas then image.Destroying:Once(function() canvas:Destroy() end) end
	if not ok then image.BackgroundColor3,image.BackgroundTransparency=colors.ACCENT_DIM,0 end
end

local function show(parent,library,config,onUnlock,onCancel)
	local colors=library:ThemeColors('Violet')
	local ui=library.UI
	local root=Instance.new('TextButton')
	root.Name,root.Text,root.AutoButtonColor,root.Selectable='KeyPrompt','',false,false
	root.Size,root.ZIndex=UDim2.fromScale(1,1),9000
	root.BackgroundColor3,root.BackgroundTransparency=Color3.fromRGB(6,6,14),1
	root.Parent=parent
	local panel=Instance.new('CanvasGroup',root)
	panel.Name,panel.AnchorPoint,panel.Active='Panel',Vector2.new(.5,.5),true
	panel.Position,panel.GroupTransparency=UDim2.new(.5,0,.5,8),1
	panel.BackgroundColor3=colors.BG
	round(panel,18)
	outline(panel,colors.ACCENT).Transparency=.66
	artwork(panel,colors,ui)

	local function label(name,text,size,ink,bold)
		local l=Instance.new('TextLabel',panel)
		l.Name,l.Text,l.BackgroundTransparency=name,text,1
		l.Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
		l.TextColor3,l.TextSize,l.TextXAlignment=ink,size,Enum.TextXAlignment.Left
		l.TextTruncate=Enum.TextTruncate.AtEnd
		return l
	end
	local orbit=Instance.new('Frame',panel)
	orbit.Name,orbit.Size,orbit.BackgroundColor3='Orbit',offset(38,38),colors.ACCENT_DIM
	round(orbit,19)
	outline(orbit,colors.ACCENT).Transparency=.36
	local mark=ui.Icon(orbit,'orbit',10,colors.ACCENT)
	mark:SetAttribute('KeepColor',true)
	mark.AnchorPoint,mark.Position=Vector2.new(.5,.5),center
	Instance.new('UIScale',mark).Scale=1.48
	local light=Instance.new('UIGradient',orbit)
	light.Rotation=115
	light.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(135,113,185))
	local title=label('Title',config.Title or 'Unlock Arod',21,colors.TEXT,true)
	title.Size=UDim2.new(1,-128,0,42)
	local description=label('Description',config.Description or 'Enter your key to continue.',13,colors.TEXT,false)
	description.Size=UDim2.new(1,-40,0,24)
	description.TextTransparency=.16
	local close=Instance.new('TextButton',panel)
	close.Name,close.Text,close.BackgroundTransparency='Close','',1
	close.Position,close.Size=UDim2.new(1,-52,0,5),offset(44,44)
	ui.Icon(close,'close',13,colors.TEXT)

	local input=Instance.new('TextBox',panel)
	input.Name,input.Text,input.PlaceholderText,input.ClearTextOnFocus='KeyInput','','Enter your key',false
	input.Font,input.TextSize,input.TextXAlignment=Enum.Font.GothamMedium,14,Enum.TextXAlignment.Left
	input.TextColor3,input.PlaceholderColor3,input.BackgroundColor3=colors.TEXT,colors.TEXT_DIM,colors.SURFACE
	input.Size,input.ClipsDescendants=UDim2.new(1,-40,0,46),true
	round(input,10)
	local edge=outline(input,colors.BORDER)
	local pad=Instance.new('UIPadding',input)
	pad.PaddingLeft,pad.PaddingRight=UDim.new(0,41),UDim.new(0,12)
	local icon=ui.Icon(panel,config.Icon or 'lock',32,colors.ACCENT)
	icon.Name,icon.ZIndex='Icon',2
	local message=label('Message','',12,colors.TEXT_DIM,false)
	message.TextWrapped,message.TextTruncate=true,Enum.TextTruncate.None
	local function focus()
		edge.Color=input:IsFocused() and colors.ACCENT or colors.BORDER
	end
	input.Focused:Connect(focus)
	input:GetPropertyChangedSignal('Text'):Connect(function()
		message.Text=''
		focus()
	end)

	local function action(name,text,primary)
		local btn=Instance.new('TextButton',panel)
		btn.Name,btn.Text,btn.Size=name,text,UDim2.new(.5,-26,0,44)
		btn.BackgroundColor3=primary and colors.ACCENT or colors.SURFACE2
		btn.TextColor3=primary and colors.BG or colors.TEXT
		btn.Font,btn.TextSize=Enum.Font.GothamBold,14
		round(btn,10)
		return btn
	end
	local getKey=action('GetKey','Get Key',false)
	local unlock=action('Unlock','Unlock',true)
	local remember=Instance.new('TextButton',panel)
	remember.Name,remember.Text,remember.BackgroundTransparency='Remember','',1
	remember.Size=UDim2.new(1,-40,0,44)
	local box=Instance.new('Frame',remember)
	box.Name,box.Position,box.Size,box.BackgroundColor3='Box',offset(1,13),offset(18,18),colors.SURFACE
	round(box,5)
	local border=outline(box,colors.TEXT_DIM)
	local tick=ui.Icon(box,'check',0,colors.BG)
	tick.Name,tick.Visible='Check',false
	local caption=label('Caption','Remember this session',13,colors.TEXT_DIM,false)
	caption.Parent,caption.Position,caption.Size=remember,offset(29,0),UDim2.new(1,-29,1,0)

	local scale=Instance.new('UIScale',panel)
	local function fit()
		local size=root.AbsoluteSize
		local w,h=math.clamp(size.X-24,280,420),math.clamp(size.Y-20,248,300)
		scale.Scale=math.clamp(math.min((size.X-16)/w,(size.Y-16)/h),.01,1)
		panel.Size=offset(w,h)
		local space=h-248
		local y=78+math.floor(space*.55)
		local top=math.floor((y-66)/2)
		orbit.Position,title.Position=offset(20,top),offset(70,top-2)
		description.Position=offset(20,top+40)
		input.Position,icon.Position=offset(20,y),offset(33,y+14)
		local actions=y+74+math.floor(space*.18)
		message.Position,message.Size=offset(21,y+46),UDim2.new(1,-42,0,actions-y-46)
		getKey.Position,unlock.Position=offset(20,actions),UDim2.new(.5,6,0,actions)
		remember.Position=offset(20,actions+44+math.floor(space*.12))
	end
	root:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
	fit()
	ui.Tween(root,.18,{BackgroundTransparency=.39})
	ui.Tween(panel,.2,{Position=center,GroupTransparency=0})
	local turn=library:MotionInfo(.36,Enum.EasingStyle.Cubic)
	if turn.Time>0 then
		mark.Rotation=-95
		ui.Tween(mark,turn,{Rotation=0})
	end

	local closed=false
	remember.Activated:Connect(function()
		if closed then return end
		tick.Visible=not tick.Visible
		box.BackgroundColor3=tick.Visible and colors.ACCENT or colors.SURFACE
		border.Color=tick.Visible and colors.ACCENT or colors.TEXT_DIM
		caption.TextColor3=tick.Visible and colors.TEXT or colors.TEXT_DIM
	end)
	getKey.Activated:Connect(function()
		if closed then return end
		local key=tostring(config.Key)
		message.Text,message.TextColor3=(ui.Copy(key) and 'Copied: ' or 'Demo key: ')..key,colors.ACCENT
		focus()
	end)
	close.Activated:Connect(function()
		if closed then return end
		closed=true
		panel.Interactable=false
		local motion=library:MotionInfo(.15,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
		if motion.Time>0 then
			ui.Tween(root,motion,{BackgroundTransparency=1})
			ui.Tween(panel,motion,{Position=UDim2.new(.5,0,.5,8),GroupTransparency=1})
			task.wait(motion.Time)
		end
		if not root.Parent then return end
		root:Destroy()
		onCancel()
	end)
	local function submit()
		if closed then return end
		if not validate(input.Text,config.Key) then
			message.Text=input.Text:find('%S') and 'That key did not match. Try again.' or 'Enter a key or select Get Key.'
			message.TextColor3,edge.Color=colors.DANGER,colors.DANGER
			local motion=library:MotionInfo(.35,Enum.EasingStyle.Elastic)
			if motion.Time>0 then
				panel.Position=UDim2.new(.5,-7,.5,0)
				ui.Tween(panel,motion,{Position=center,GroupTransparency=0})
			end
			return
		end
		closed=true
		local selected=tick.Visible
		panel.Interactable=false
		unlock.Text,message.Text='Unlocked',''
		-- Keep the card in place until the editor is ready to start its entrance.
		onUnlock(selected)
		if not root.Parent then return end
		local motion=library:MotionInfo(.2)
		if motion.Time>0 then
			ui.Tween(root,motion,{BackgroundTransparency=1})
			ui.Tween(panel,motion,{Position=UDim2.new(.5,0,.5,-8),GroupTransparency=1})
			task.wait(motion.Time)
		end
		if root.Parent then root:Destroy() end
	end
	unlock.Activated:Connect(submit)
	input.FocusLost:Connect(function(enterPressed) focus(); if enterPressed then submit() end end)
	input.ReturnPressedFromOnScreenKeyboard:Connect(submit)
	if parent.Enabled and game:GetService('UserInputService').PreferredInput==Enum.PreferredInput.KeyboardAndMouse then
		task.defer(function() if not closed and input.Parent then input:CaptureFocus() end end)
	end
	return root
end

return {Validate=validate,Show=show}
