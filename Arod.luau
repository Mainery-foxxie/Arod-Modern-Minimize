local files,folders={},{}
local function isfile(n) return files[n]~=nil end
local function isfolder(n) return folders[n]==true end
local function makefolder(n) folders[n]=true end
local function readfile(n) return assert(files[n]) end
local function writefile(n,s) files[n]=s end
local function delfile(n) files[n]=nil end
local function listfiles(folder)
	local list={}
	for n in pairs(files) do
		if n:sub(1,#folder+1)==folder..'/' then table.insert(list,n) end
	end
	return list
end
local TweenService: TweenService = game:GetService("TweenService")
local UIS: UserInputService      = game:GetService("UserInputService")
local Players: Players           = game:GetService("Players")
local RunService: RunService     = game:GetService("RunService")
local TextService = game:GetService("TextService") :: TextService
local ContentProvider = game:GetService("ContentProvider") :: ContentProvider
local player: Player             = Players.LocalPlayer

local Lib = {}
Lib.__index = Lib
local Icons = {
 ["lucide-home"]="rbxassetid://10723407389",
 ["lucide-check"]="rbxassetid://10709790644",
 ["lucide-chevron-down"]="rbxassetid://10709790948",
 ["lucide-chevron-up"]="rbxassetid://10709791523",
 ["lucide-minus"]="rbxassetid://10734896206",
 ["lucide-palette"]="rbxassetid://10734910430",
 ["lucide-plus"]="rbxassetid://10734924532",
 ["lucide-search"]="rbxassetid://10734943674",
 ["lucide-settings"]="rbxassetid://10734950309",
 ["lucide-x"]="rbxassetid://10747384394",
}
local function _icon(name: string?): string?
	if not name or name == "" then return nil end
	local key = name:find("^lucide%-") and name or ("lucide-" .. name)
	return Icons[key] or (key == "lucide-house" and Icons["lucide-home"] or nil)
end

local T = {
	BG         = Color3.fromRGB(19, 20, 24),
	SURFACE    = Color3.fromRGB(32, 34, 40),
	SURFACE2   = Color3.fromRGB(44, 47, 55),
	BORDER     = Color3.fromRGB(65, 69, 80),
	ACCENT     = Color3.fromRGB(255, 108, 134),
	ACCENT_DIM = Color3.fromRGB(100, 10,  28),
	TEXT       = Color3.fromRGB(240, 240, 245),
	TEXT_DIM   = Color3.fromRGB(175, 181, 196),
	DANGER     = Color3.fromRGB(255, 104, 119),
	WARNING    = Color3.fromRGB(255, 189, 90),
	SUCCESS    = Color3.fromRGB(88, 215, 160),
	TITLE_H    = 36,
	WIN_W      = 200,   -- the widest a window gets
	WIN_MIN_W  = 160,   -- the narrowest: when more windows than this fit are open, they stack instead of shrinking more
	WIN_GAP    = 8,     -- the least space between two windows side by side
	WIN_MAR    = 12,
	WIN_Y      = 8,
}

-- Tweens that are still running. A theme change finishes them first (see _finishRunningTweens), so a fade
-- that was heading for the old accent cannot land on it after the switch.
-- A fade toward the accent remembers that: the Rainbow theme moves the accent while the fade runs, so the fade
-- ends on the accent as it is when the fade ends, not on the one it started with.
local _tweenSeq = 0
local _running = setmetatable({}, { __mode = "k" })   -- tween -> { obj, props, seq, toAccent }
-- TweenService can leave a channel a few float bits off its target.
local function sameColor(a, b)
	return a == b or (math.abs(a.R-b.R) < 1e-6 and math.abs(a.G-b.G) < 1e-6 and math.abs(a.B-b.B) < 1e-6)
end

local motionEnabled, speed, motionStyle = true, 1, 'Smooth'
local durations = {Fast=.12, Base=.22, Slow=.35}
local standardCurve, softCurve
local easingNames = {
	linear={0,0,1,1}, ease={.25,.1,.25,1}, ['ease-in']={.42,0,1,1},
	['ease-out']={0,0,.58,1}, ['ease-in-out']={.42,0,.58,1},
}
local function curveFor(value)
	if type(value)~='string' or #value>96 then return nil end
	local p=easingNames[value]
	if not p then
		local args=value:match('^cubic%-bezier%(([^()]+)%)$')
		if not args then return nil end
		p=string.split(args,',')
		if #p~=4 then return nil end
		for i,n in p do
			if not n:match('^%s*[+-]?%d*%.?%d+%s*$') then return nil end
			p[i]=tonumber(n)
			if not p[i] or math.abs(p[i])>4 or (i%2==1 and (p[i]<0 or p[i]>1)) then return nil end
		end
	end
	local function cubic(t,a,b) return t*(3*(1-t)*((1-t)*a+t*b)+t*t) end
	return function(x)
		if x<=0 or x>=1 or value=='linear' then return x end
		local low,high=0,1
		for _=1,14 do
			local t=(low+high)/2
			if cubic(t,p[1],p[3])<x then low=t else high=t end
		end
		return cubic((low+high)/2,p[2],p[4])
	end
end
local function moving()
	return motionEnabled and not game:GetService('GuiService').ReducedMotionEnabled
end
function Lib:MotionInfo(seconds, easing, direction)
	seconds=durations[seconds] or seconds
	if not moving() then seconds = 0 end
	if motionStyle=='Minimal' then seconds *= 0.45; easing=Enum.EasingStyle.Quad
	elseif motionStyle=='Snappy' then seconds *= 0.75; easing=easing or Enum.EasingStyle.Exponential end
	return TweenInfo.new(seconds/speed,easing or Enum.EasingStyle.Quart,direction or Enum.EasingDirection.Out)
end
local function tw(obj, t, props)
	local timed = typeof(t)=='TweenInfo'
	local info=timed and t or Lib:MotionInfo(t)
	local curve=durations[t] and (t=='Slow' and softCurve or standardCurve)
	local tween,driver
	-- A curve tweens its own NumberValue, so Roblox cannot cancel it when the next change is instant.
	for other,entry in _running do
		if entry.obj~=obj then continue end
		for key in props do
			if entry.props[key]~=nil then _running[other]=nil; other:Cancel(); break end
		end
	end
	if curve and info.Time>0 then
		-- TweenInfo does not accept cubic-bezier points. Drive just these transitions with linear time.
		local from={}
		for key in props do from[key]=obj[key] end
		driver=Instance.new('NumberValue')
		tween=TweenService:Create(driver,TweenInfo.new(info.Time,Enum.EasingStyle.Linear),{Value=1})
		driver.Changed:Connect(function(x)
			if not _running[tween] or not obj.Parent then return end
			local a=curve(x)
			for k,goal in props do
				local start=from[k]
				if x>=1 then obj[k]=goal
				elseif type(goal)=='number' then obj[k]=start+(goal-start)*a
				else obj[k]=start:Lerp(goal,a) end
			end
		end)
	else
		tween=TweenService:Create(obj,info,props)
	end
	_tweenSeq += 1
	local toAccent = nil   -- the props this fade takes to the accent of this moment
	for prop, goal in pairs(props) do
		if goal == T.ACCENT then
			toAccent = toAccent or {}
			toAccent[prop] = true
		end
	end
	_running[tween] = { obj = obj, props = props, seq = _tweenSeq, toAccent = toAccent, timed = timed }
	tween.Completed:Once(function(status)
		if driver then
			driver:Destroy()
			if status==Enum.PlaybackState.Completed and _running[tween] and obj.Parent then
				for k,v in props do obj[k]=v end
			end
		end
		_running[tween] = nil
		if status~=Enum.PlaybackState.Completed then return end
		if toAccent then
			local now = T.ACCENT
			for prop in pairs(toAccent) do
				local goal = props[prop]
				if goal ~= now then
					-- only if the fade got there: a fade that was cancelled, or overridden, left something else
					pcall(function() if sameColor(obj[prop], goal) then obj[prop] = now end end)
				end
			end
		end
	end)
	tween:Play()
	return tween
end
local function twFast(obj, props) tw(obj, 'Fast', props) end
local function twMed(obj, props)  tw(obj, 'Base', props) end
local function twSlow(obj, props) tw(obj, 'Slow', props) end

local _gui = script and script:FindFirstAncestorOfClass("ScreenGui")
if not _gui then
	assert(player, 'Require Arod from a LocalScript on the client')
	_gui = Instance.new('ScreenGui')
	_gui.Name, _gui.ResetOnSpawn, _gui.DisplayOrder = 'ArodUI', false, 50
	_gui.Parent = player:WaitForChild('PlayerGui')
end
_gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Lib.Gui = _gui

local WIN_W   = T.WIN_W
local WIN_MAR = T.WIN_MAR
local WIN_Y   = T.WIN_Y
local _windows: {any}          = {}
local _loaded: boolean         = false
local _pendingShow: {() -> ()} = {}
local _zTop: number            = 9   -- the ZIndex of the window in front (the first window gets 10)
local _layoutAvail: number     = 0   -- the screen width the windows were last placed for

local function _corner(obj: GuiObject, r: number?)
	local c = Instance.new("UICorner", obj)
	c.CornerRadius = UDim.new(0, r or 8)
end

local function _stroke(obj: GuiObject, color: Color3?, thickness: number?)
	local s: UIStroke = Instance.new("UIStroke", obj)
	s.Color           = color or T.BORDER
	if not color or color == T.BORDER then s.Transparency = 0.45 end
	s.Thickness       = thickness or 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
end

local function _style(obj: GuiObject)
	_corner(obj)
	_stroke(obj)
end

local function _accentLine(parent: Frame)
	local line: Frame = Instance.new("Frame")
	line.Size             = UDim2.new(1, 0, 0, 2)
	line.Position         = UDim2.new(0, 0, 1, -2)
	line.BackgroundColor3 = T.ACCENT
	line.BorderSizePixel  = 0
	line.Parent           = parent
end

local function _makeIcon(parent: Instance, iconId: string, size: number?, color: Color3?): ImageLabel
	local img: ImageLabel = Instance.new("ImageLabel")
	img.Size                  = UDim2.new(0, size or 16, 0, size or 16)
	img.BackgroundTransparency = 1
	img.Image                 = iconId
	img.ImageColor3           = color or T.TEXT_DIM
	img.ScaleType             = Enum.ScaleType.Fit
	img.Parent                = parent
	return img
end

-- ============================================================
-- THEMES
--   Lib:SetTheme("Ocean")    switch: everything that exists is recolored, everything built later reads T
--   Lib:GetTheme()           name of the theme in use
--   Lib:Themes()             names of all themes, in order
--   Lib:AddTheme(name, {})   your own theme: any of BG SURFACE SURFACE2 BORDER ACCENT ACCENT_DIM TEXT TEXT_DIM
--                            (colors you leave out come from Crimson; every color must be different)
--   Lib:ThemeColors(name?)   a copy of a theme's colors (the colors in use right now when no name is given)
--   Lib:SetRainbowSpeed(s)   seconds for one trip round the Rainbow colors, 2 to 120 (12 to start with)
--   Lib:GetRainbowSpeed()
--   Window:ThemePicker()     a dropdown that switches the theme (also on folders); register it with a
--                            config and the theme is saved and loaded with it:
--                                Cfg:Register("theme", Window:ThemePicker(), "Crimson")
--
-- Built in: Crimson, Ocean, Emerald, Violet, Sunset and Rose (the dark base, one accent each), Colorful (the
-- whole base tinted indigo, with a pink accent) and Rainbow (the dark base, with an accent that goes round the
-- colors for as long as the theme is in use; ThemeColors("Rainbow") is the color it starts on).
-- ============================================================
local _PALETTE = { "ACCENT", "BG", "SURFACE", "SURFACE2", "BORDER", "ACCENT_DIM", "TEXT", "TEXT_DIM", "DANGER", "WARNING", "SUCCESS" }

local function _copyPalette(p: any): any
	local out = {}
	for _, k in ipairs(_PALETTE) do out[k] = p[k] end
	return out
end

local _themes: any     = {}   -- name -> palette
local _themeNames: any = {}   -- in the order they were added
local _theme: string   = "Crimson"
local _pickers: any    = {}   -- the dropdowns ThemePicker made, so they can show the theme in use

local function _defineTheme(name: string, palette: any)
	_themes[name] = palette
	table.insert(_themeNames, name)
end

-- the built-in themes keep the dark base and differ in the accent
local _BASE = _copyPalette(T)   -- Crimson: the look the library started with
local function _preset(name: string, accent: Color3, dim: Color3)
	local p = _copyPalette(_BASE)
	p.ACCENT, p.ACCENT_DIM = accent, dim
	_defineTheme(name, p)
end
_defineTheme("Crimson", _copyPalette(_BASE))
_preset("Ocean",   Color3.fromRGB(107, 185, 255), Color3.fromRGB(9, 54, 106))
_preset("Emerald", Color3.fromRGB(70, 217, 171), Color3.fromRGB(3, 68, 47))
_preset("Violet",  Color3.fromRGB(183, 156, 255), Color3.fromRGB(63, 42, 111))
_preset("Sunset",  Color3.fromRGB(255, 166, 94), Color3.fromRGB(98, 43, 5))
_preset("Rose",    Color3.fromRGB(225, 60, 140), Color3.fromRGB(101, 27, 63))

-- Colorful: the base is tinted as well (indigo surfaces, a violet border, lavender text) with a pink accent
_defineTheme("Colorful", {
	DANGER = T.DANGER, WARNING = T.WARNING, SUCCESS = T.SUCCESS,
	BG         = Color3.fromRGB(24,  16,  48),
	SURFACE    = Color3.fromRGB(36,  26,  72),
	SURFACE2   = Color3.fromRGB(50,  36,  96),
	BORDER     = Color3.fromRGB(92,  72,  160),
	ACCENT     = Color3.fromRGB(240, 70,  150),
	ACCENT_DIM = Color3.fromRGB(100, 26,  72),
	TEXT       = Color3.fromRGB(250, 242, 255),
	TEXT_DIM   = Color3.fromRGB(170, 150, 210),
})

-- Rainbow: the dark base, with an accent that goes round the colors while the theme is in use.
-- The 60 colors are points round a ring of colors that are all equally bright (the same light text and the same
-- dark surfaces read well on every one of them). Between two points the color is blended, and always rounded to
-- whole RGB values: the repaint finds colors by exact match, so every color has to be one fromRGB can make again.
local _RAINBOW = "Rainbow"
local _RAINBOW_ANCHORS = {
	{221, 94, 89}, {220, 96, 76}, {219, 98, 62}, {216, 101, 47}, {214, 103, 28}, {208, 108, 4},
	{200, 113, 4}, {191, 118, 4}, {184, 122, 7}, {177, 125, 8}, {170, 128, 8}, {163, 131, 4},
	{156, 134, 0}, {149, 136, 1}, {140, 139, 7}, {131, 142, 6}, {120, 145, 5}, {106, 148, 6},
	{90, 150, 28}, {73, 152, 47}, {51, 154, 62}, {9, 155, 75}, {1, 155, 94}, {5, 154, 107},
	{8, 153, 118}, {3, 152, 127}, {11, 152, 134}, {1, 151, 141}, {4, 151, 148}, {12, 150, 154},
	{1, 149, 161}, {1, 148, 168}, {10, 148, 174}, {2, 147, 182}, {6, 145, 190}, {3, 144, 199},
	{8, 142, 210}, {13, 140, 224}, {50, 137, 228}, {71, 134, 230}, {88, 131, 232}, {102, 128, 233},
	{115, 125, 232}, {127, 122, 231}, {138, 119, 228}, {148, 116, 225}, {157, 113, 220}, {165, 110, 214},
	{174, 107, 208}, {181, 105, 201}, {188, 102, 193}, {194, 100, 185}, {200, 98, 176}, {205, 96, 166},
	{209, 95, 156}, {213, 93, 146}, {216, 92, 135}, {218, 92, 124}, {220, 92, 113}, {221, 93, 101},
}
local _RAINBOW_MIN, _RAINBOW_MAX = 2, 120   -- the seconds one trip may take
local _rainbowSeconds = 12                  -- seconds for one trip round the colors

-- the accent and the dim accent for a place on the ring: 0 to 1, and 1 is the same place as 0
local function _rainbowAt(phase: number)
	local n = #_RAINBOW_ANCHORS
	local pos = (phase % 1) * n
	local i = math.floor(pos)
	local f = pos - i
	local a = _RAINBOW_ANCHORS[i % n + 1]
	local b = _RAINBOW_ANCHORS[(i + 1) % n + 1]
	local r  = math.floor(a[1] + (b[1] - a[1]) * f + 0.5)
	local g  = math.floor(a[2] + (b[2] - a[2]) * f + 0.5)
	local bl = math.floor(a[3] + (b[3] - a[3]) * f + 0.5)
	return Color3.fromRGB(r, g, bl),
		Color3.fromRGB(math.floor(r * 0.45 + 0.5), math.floor(g * 0.45 + 0.5), math.floor(bl * 0.45 + 0.5))
end

do   -- the theme as ThemeColors("Rainbow") gives it: the color it starts on
	local p = _copyPalette(_BASE)
	p.ACCENT, p.ACCENT_DIM = _rainbowAt(0)
	_defineTheme(_RAINBOW, p)
end

-- which properties carry palette colors, per class (reading a property a class does not have is an error)
local _THEME_PROPS = {
	Frame          = { "BackgroundColor3" },
	CanvasGroup    = { "BackgroundColor3" },
	TextLabel      = { "BackgroundColor3", "TextColor3" },
	TextButton     = { "BackgroundColor3", "TextColor3" },
	TextBox        = { "BackgroundColor3", "TextColor3", "PlaceholderColor3" },
	ImageLabel     = { "BackgroundColor3", "ImageColor3" },
	ImageButton    = { "BackgroundColor3", "ImageColor3" },
	ScrollingFrame = { "BackgroundColor3", "ScrollBarImageColor3" },
	UIStroke       = { "Color" },
	UIShadow       = { "Color" },
	VideoFrame     = { "BackgroundColor3" },
	Path2D         = { "Color3" },
}

-- Finish the tweens that are running: they were started with colors of the theme that is going away and
-- would end on them. Finished now, their colors get repainted like all the others.
local function _finishRunningTweens(all)
	local list = {}
	-- A palette change must leave timed effects such as the notification countdown alone.
	for tween, e in pairs(_running) do
		if all or not e.timed then table.insert(list, { tween = tween, e = e }) end
	end
	table.sort(list, function(a, b) return a.e.seq < b.e.seq end)   -- when two fight over a property, the newer wins
	for _, it in ipairs(list) do
		_running[it.tween] = nil
		pcall(function() it.tween:Cancel() end)
		for prop, goal in pairs(it.e.props) do
			-- a fade toward the accent ends on the accent of this moment (Rainbow moves it), which the repaint
			-- that follows knows as the old accent
			local toAccent = it.e.toAccent and it.e.toAccent[prop]
			pcall(function() it.e.obj[prop] = toAccent and T.ACCENT or goal end)
		end
	end
end

local function finishIfReduced()
	if not moving() then _finishRunningTweens(true) end
end
local reduceConnection=game:GetService('GuiService'):GetPropertyChangedSignal('ReducedMotionEnabled'):Connect(finishIfReduced)
_gui.Destroying:Once(function() reduceConnection:Disconnect() end)

local function refreshMotionSettings()
	local percent = math.round(speed * 100)
	for _, w in ipairs(_windows) do
		if w.motionToggle and w.motionToggle:Get() ~= motionEnabled then w.motionToggle:Set(motionEnabled) end
		if w.speedSlider and w.speedSlider:Get() ~= percent then w.speedSlider:Set(percent) end
	end
end

function Lib:SetMotion(enabled, rate, style, options)
	motionEnabled, speed, motionStyle = enabled ~= false, math.clamp(tonumber(rate) or 1,0.5,2), style or 'Smooth'
	options=options or {}
	for key,ms in {Fast=120,Base=220,Slow=350} do durations[key]=math.clamp(tonumber(options[key..'Duration']) or ms,0,1000)/1000 end
	standardCurve,softCurve=curveFor(options.StandardEasing),curveFor(options.SoftEasing)
	refreshMotionSettings()
	finishIfReduced()
end

local function _readProp(obj: any, prop: string): any
	return obj[prop]
end

-- Give every color of the old theme the matching color of the new one. One pass: each color is read once and
-- written once, so a theme whose colors are the old ones moved over (BG becomes what SURFACE was) is safe.
-- Only the colors that change are looked for (Rainbow changes two of the eight, many times a second).
local function _repaint(old: any, new: any)
	local from, to, n = {}, {}, 0
	for _, k in ipairs(_PALETTE) do
		if new[k] ~= old[k] then
			n += 1
			from[n], to[n] = old[k], new[k]
		end
	end
	if n == 0 then return end
	for _, obj in ipairs(_gui:GetDescendants()) do
		local props = _THEME_PROPS[obj.ClassName]
		local fixed=props and obj:GetAttribute('FixedColor')
		if props and fixed~='*' then
			for _, prop in ipairs(props) do
				local ok, cur = pcall(_readProp, obj, prop)
				if ok and cur ~= nil and fixed ~= prop then
					for i = 1, n do
						if sameColor(cur, from[i]) then
							obj[prop] = to[i]
							break
						end
					end
				end
			end
		end
	end
end

-- Rainbow runs on RunService.Heartbeat, and only while the theme is in use. The colors do not change on every
-- frame, because every change repaints the whole UI: they change about every 2.5 degrees of hue (12 times a
-- second on the 12 second loop, never more than 30 or fewer than 5 times a second). How far they have gone round
-- comes from the time that passed, so a slow frame rate makes the steps bigger, not the loop longer.
local _rainbowConn = nil
local _glowOverride
local _rainbowPhase = 0   -- where on the ring the colors are now: 0 to 1
local _rainbowSince = 0   -- seconds that passed since the colors last changed

local function _rainbowStop()
	if _rainbowConn then
		_rainbowConn:Disconnect()
		_rainbowConn = nil
	end
end

local function _rainbowStep(dt: number)
	if _gui.Parent == nil then _rainbowStop(); return end
	if not moving() then return end
	_rainbowSince += dt
	if _rainbowSince < math.clamp(_rainbowSeconds * 2.5 / 360, 1 / 30, 0.2) then return end
	_rainbowPhase = (_rainbowPhase + _rainbowSince / _rainbowSeconds) % 1
	_rainbowSince = 0
	local old = _copyPalette(T)
	T.ACCENT, T.ACCENT_DIM = _rainbowAt(_rainbowPhase)
	T.ACCENT_DIM = _glowOverride or T.ACCENT_DIM
	_repaint(old, T)
end

local function _rainbowStart()
	_rainbowStop()
	_rainbowPhase, _rainbowSince = 0, 0
	_rainbowConn = RunService.Heartbeat:Connect(_rainbowStep)
end

function Lib:GetTheme(): string
	return _theme
end

function Lib:Themes()
	local out = {}
	for i, n in ipairs(_themeNames) do out[i] = n end
	return out
end

-- Repaint identifies roles by color. Separate duplicates below one 8-bit step so their hex values stay intact.
local function separateColors(p)
	local counts = {['ffffff']=1,['000000']=1} -- Reserve neutral image tints and shadows.
	for _,key in _PALETTE do
		local hex=p[key]:ToHex()
		local n=counts[hex] or 0
		if n>0 then
			local c=Color3.fromHex(hex)
			p[key]=Color3.new(c.R,c.G,c.B+(c.B>.5 and -n or n)/65536)
		end
		counts[hex]=n+1
	end
	return p
end

-- With no name: the colors in use right now (for Rainbow, the color it has at this moment).
-- With a name: the theme as it is defined (for Rainbow, the color it starts on).
function Lib:ThemeColors(name: string?): any
	if name == nil then return _copyPalette(T) end
	local p = _themes[name]
	if p then return _copyPalette(p) end
	if type(name)~='string' or not name:match('^#%x%x%x%x%x%x$') then return nil end
	p = _copyPalette(_BASE)
	p.ACCENT = Color3.fromHex(name:sub(2))
	p.ACCENT_DIM = Color3.fromHex(p.BG:Lerp(p.ACCENT,0.35):ToHex())
	return separateColors(p)
end

-- Returns true, name  or  false, reason
function Lib:SetTheme(name: string, overrides: any?)
	local new = name and self:ThemeColors(name)
	if not new then return false, "Unknown theme '" .. tostring(name) .. "'" end
	if overrides then
		for k,v in overrides do
			if not new[k] or typeof(v)~='Color3' then return false, 'Invalid theme color' end
			new[k]=v
		end
	end
	separateColors(new)
	if name ~= _theme or overrides or not _rainbowConn then
		_finishRunningTweens()
		_rainbowStop()
		_glowOverride=overrides and overrides.ACCENT_DIM and new.ACCENT_DIM
		local old = _copyPalette(T)
		for _, k in ipairs(_PALETTE) do T[k] = new[k] end
		_theme = name
		_repaint(old, new)
		if name == _RAINBOW and not (overrides and overrides.ACCENT) then _rainbowStart() end
	end
	for dd in pairs(_pickers) do pcall(function() dd:Set(name) end) end
	return true, name
end

-- Seconds for one trip round the Rainbow colors, 2 to 120. Works whether or not Rainbow is in use.
-- Returns true, seconds  or  false, reason
function Lib:SetRainbowSpeed(seconds: number)
	if type(seconds) ~= "number" or seconds ~= seconds or seconds < _RAINBOW_MIN or seconds > _RAINBOW_MAX then
		return false, "The speed is the seconds for one trip round the colors: a number from " .. _RAINBOW_MIN .. " to " .. _RAINBOW_MAX
	end
	if _rainbowConn then
		-- the time since the colors last changed passed at the old speed; count it that way, so they do not jump
		_rainbowPhase = (_rainbowPhase + _rainbowSince / _rainbowSeconds) % 1
		_rainbowSince = 0
	end
	_rainbowSeconds = seconds
	return true, seconds
end

function Lib:GetRainbowSpeed(): number
	return _rainbowSeconds
end

-- Returns true  or  false, reason
function Lib:AddTheme(name: string, colors: any)
	if type(name) ~= "string" or name == "" then return false, "A theme needs a name" end
	if _themes[name] then return false, "There is already a theme called '" .. name .. "'" end
	if type(colors) ~= "table" then return false, "AddTheme needs a table of colors" end
	local isKey = {}
	for _, k in ipairs(_PALETTE) do isKey[k] = true end
	local p = _copyPalette(_BASE)
	for k, v in pairs(colors) do
		if not isKey[k] then
			return false, "'" .. tostring(k) .. "' is not a color of the palette (" .. table.concat(_PALETTE, ", ") .. ")"
		end
		if typeof(v) ~= "Color3" then return false, k .. " must be a Color3" end
		p[k] = v
	end
	for i = 1, #_PALETTE do
		for j = i + 1, #_PALETTE do
			if p[_PALETTE[i]] == p[_PALETTE[j]] then
				return false, _PALETTE[i] .. " and " .. _PALETTE[j] .. " are the same color; every color needs to be different"
			end
		end
	end
	_defineTheme(name, p)
	return true
end

-- a dropdown (on a window or a folder) that lists the themes and switches to the one picked
local function _makeThemePicker(target: any, headerText: string?, icon: any): any
	local dd = target:Dropdown(headerText or "Theme", Lib:Themes(), function(v: string) Lib:SetTheme(v) end, icon)
	dd:Set(_theme)
	_pickers[dd] = true
	dd.List.Destroying:Once(function() _pickers[dd] = nil end)
	local P = {}
	function P:Get(): string return _theme end
	function P:Set(name: string) Lib:SetTheme(name) end
	return P
end

-- ============================================================
-- WINDOW PLACES  (side by side while they fit; stacked like a staircase when they do not)
-- ============================================================
-- #region winlayout
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
--   n     : how many windows are shown
--   avail : width of the usable screen
--   o     : { maxW, minW, margin, gap } = the widest and narrowest a window gets, the space at the screen's
--           edges, and the least space between two windows
-- Returns one { x, w } per window, left to right, in whole pixels. The windows are as wide as the screen
-- allows (never wider than maxW, never narrower than minW). The first starts at the left margin and the last
-- ends at the right margin. At minW the gaps are used up and the windows overlap: each one shows its left
-- part and the next one covers the rest, like a staircase.
local function _layoutWindows(n, avail, o)
	local slots = {}
	if n < 1 then return slots end   -- nothing to place (and nothing to divide by)
	local inner = avail - o.margin * 2
	local fit = math.floor((inner - (n - 1) * o.gap) / n)   -- the widest they could all be, with the least gap between
	local w = math.min(o.maxW, math.max(fit, o.minW))
	local step = n > 1 and (inner - w) / (n - 1) or 0         -- from the left edge of one window to the next one's
	for i = 1, n do
		local x = math.floor(o.margin + (i - 1) * step + 0.5)
		slots[i] = { x = math.max(0, math.min(x, avail - w)), w = w }
	end
	return slots
end
-- #endregion winlayout
local _WIN_LAYOUT = { maxW = WIN_W, minW = T.WIN_MIN_W, margin = WIN_MAR, gap = T.WIN_GAP }

-- The width of the usable screen: the ScreenGui's own (it leaves out the notch and rounded corners of a
-- phone), or the camera's until the ScreenGui has been measured. 0 when neither is known yet.
local function _screenWidth(): number
	local size = _gui.AbsoluteSize
	if size and size.X > 0 then return size.X end
	local camera = workspace.CurrentCamera
	return camera and camera.ViewportSize.X or 0
end

local function _reposition()
	local vis: {any} = {}
	local wide = {}
	for _, w in ipairs(_windows) do
		if w.shown then table.insert(w.modern and wide or vis, w) end
	end
	local avail = _screenWidth()
	if avail <= 0 then return end   -- no screen size at all yet: the windows stay where they are until there is one
	_layoutAvail = avail
	local slots = _layoutWindows(#vis, avail, _WIN_LAYOUT)
	for i, w in ipairs(vis) do
		w.place(slots[i].x, slots[i].w)
	end
	for i, w in ipairs(wide) do
		local width = w.userSize and math.min(w.userSize.X, avail) or math.min(600, math.max(1, avail - WIN_MAR * 2))
		local x = math.floor((avail - width) * i / (#wide + 1))
		w.place(x, width)
	end
end

-- The screen getting wider or narrower (rotating the phone, resizing the game) places the windows again.
-- A change of height alone does not: each window refits itself for that.
_gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if _screenWidth() ~= _layoutAvail then _reposition() end
end)

-- ============================================================
-- CONFIG LIST  (state for the list dropdown with rename / delete / refresh)
-- ============================================================
-- #region listmodel
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
-- Holds what the list knows: items, selection, which row is being renamed or
-- armed for delete, and the status line. The GUI only draws it and calls these.
local function _newListModel(handlers)
	handlers = handlers or {}
	local m = {
		items = {}, selected = nil,
		mode = "idle", target = nil, armToken = 0,   -- idle | rename | armed
		status = nil, statusToken = 0,
		onChange = nil,
	}

	local function changed() if m.onChange then m.onChange() end end
	local function idle() m.mode = "idle"; m.target = nil end

	local function indexOf(name)
		for i, v in ipairs(m.items) do
			if v == name then return i end
		end
		return nil
	end

	local function sortItems()
		table.sort(m.items, function(a, b)
			local la, lb = a:lower(), b:lower()
			if la == lb then return a < b end
			return la < lb
		end)
	end

	-- runs a handler safely; always returns success, result
	local function run(fn, fallback, ...)
		if not fn then return false, fallback end
		local called, success, result = pcall(fn, ...)
		if not called then return false, tostring(success) end
		return success, result
	end

	function m.setStatus(text, kind)
		m.status = { text = text, kind = kind }
		m.statusToken = m.statusToken + 1
		changed()
	end

	-- with a token: only clears if no newer status has replaced it
	function m.clearStatus(token)
		if token ~= nil and token ~= m.statusToken then return end
		m.status = nil
		changed()
	end

	function m.setItems(list)
		m.items = {}
		for _, v in ipairs(list or {}) do m.items[#m.items + 1] = v end
		sortItems()
		if m.selected and not indexOf(m.selected) then m.selected = nil end
		idle()
		changed()
	end

	function m.get() return m.selected end

	function m.select(name)
		if not indexOf(name) then return false end
		m.selected = name
		idle()
		if handlers.onSelect then pcall(handlers.onSelect, name) end
		changed()
		return true
	end

	-- like select, but silent (no onSelect)
	function m.set(name)
		if not indexOf(name) then return false end
		m.selected = name
		changed()
		return true
	end

	function m.beginRename(name)
		if not indexOf(name) then return false end
		m.mode = "rename"; m.target = name
		changed()
		return true
	end

	function m.cancel() idle(); changed() end

	function m.commitRename(newName)
		local old = m.target
		if m.mode ~= "rename" or not old then return false end
		if newName == old then idle(); changed(); return true end
		local ok, result = run(handlers.onRename, "Rename isn't available", old, newName)
		if not ok then
			m.setStatus(result or "Couldn't rename", "error")
			return false
		end
		local finalName = type(result) == "string" and result or newName
		local i = indexOf(old)
		if i then m.items[i] = finalName end
		sortItems()
		if m.selected == old then m.selected = finalName end
		idle()
		m.setStatus("Renamed to " .. finalName, "ok")
		return true
	end

	-- first press arms the row, a second press on the same row deletes it
	function m.pressDelete(name)
		if not indexOf(name) then return false end
		if m.mode == "armed" and m.target == name then
			local ok, result = run(handlers.onDelete, "Delete isn't available", name)
			idle()
			if not ok then
				m.setStatus(result or "Couldn't delete", "error")
				return false
			end
			table.remove(m.items, indexOf(name))
			if m.selected == name then m.selected = nil end
			m.setStatus("Deleted " .. name, "ok")
			return true
		end
		m.mode = "armed"; m.target = name
		m.armToken = m.armToken + 1
		changed()
		return true
	end

	-- the GUI calls this a few seconds after arming; stale tokens are ignored
	function m.disarm(token)
		if m.mode ~= "armed" or token ~= m.armToken then return end
		idle()
		changed()
	end

	function m.refresh()
		local called, list = pcall(handlers.onRefresh or function() return m.items end)
		if called and type(list) == "table" then
			m.setItems(list)
			m.setStatus("Refreshed", "ok")
		else
			m.setStatus("Couldn't refresh", "error")
		end
	end

	return m
end
-- #endregion listmodel

-- ============================================================
-- TEXT FITTING  (a name fits the place it is put in: one size, a long name wraps and its row grows)
-- ============================================================
-- #region textfit
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
--   text    : what is written
--   width   : the room for it, in pixels
--   steps   : the sizes to try, best first, each { size, lines } (a step lets the text take that many lines)
--   measure : measure(text, size, width) = how high the text is at that size when it wraps at that width
-- Gives size, height (of the text as it is drawn), cut (the end does not fit and is cut off) and lines (the step's).
-- The first step the text fits in wins; when none fits, the last one is used and the end is cut.
local function _fitText(text, width, steps, measure)
	width = math.max(width, 10)
	local last = #steps
	for i, step in ipairs(steps) do
		local line = measure("Ag", step.size, 10000)   -- the height of one line at this size
		local most = line * step.lines
		local h = text == "" and line or measure(text, step.size, width)
		if h <= most + 0.5 or i == last then
			return step.size, math.min(h, most), h > most + 0.5, step.lines
		end
	end
	error('Text fitting needs at least one size')
end

-- the height of a row that holds a text that high: never less than minH, with pad around the text
local function _rowHeight(textH, minH, pad)
	return math.max(minH, math.ceil(textH + pad))
end
-- #endregion textfit

-- The sizes of the text. A name in a row is always 12 and may take 4 lines; the others are smaller (and a title,
-- which cannot grow, tries sizes on one line and then two smaller lines).
local _STEPS = {
	row    = { { size = 14, lines = 4 } },     -- the name of a button, toggle, keybind, slider, text box, folder
	note   = { { size = 11, lines = 4 } },     -- a Label: the dim line of information
	header = { { size = 10, lines = 2 } },     -- a Section header
	head   = { { size = 10, lines = 3 } },     -- the small name above the value of a dropdown
	path   = { { size = 10, lines = 2 } },     -- where a search result is: "Window › Folder"
	title  = { { size = 15, lines = 1 }, { size = 14, lines = 1 }, { size = 13, lines = 1 }, { size = 12, lines = 2 }, { size = 10, lines = 2 } },
}
local _FIT_SLACK  = 4    -- pixels left out of the room when measuring, so the real label never needs one line more
local _ROW_PAD    = 12   -- space above and below the text in a row
local _SCROLL_PAD = 5    -- the padding on each side of a window's rows: a row is the window's width minus twice this
local _FOLDER_PAD = 4    -- the padding on the left of a folder's rows: they are this much narrower than the window's

-- the height of a text (wrapped at that width): TextService measures it; without it, it is worked out from the letters
local function _measureText(text: string, size: number, font: Enum.Font, width: number): number
	local ok, v = pcall(function()
		return TextService:GetTextSize(text, size, font, Vector2.new(width, 10000))
	end)
	if ok and v then return v.Y end
	local perLine = math.max(1, math.floor(width / (size * 0.58)))
	return math.max(1, math.ceil(#text / perLine)) * size * 1.2
end

-- Fit a label to the room it has: its size, wrapping and cutting are set, and the height its text takes is given back.
local function _fitLabel(lbl: TextLabel, width: number, steps: any): number
	local font = lbl.Font
	local size, h, _, lines = _fitText(lbl.Text, width - _FIT_SLACK, steps, function(text, s, w)
		return _measureText(text, s, font, w)
	end)
	lbl.TextSize     = size
	lbl.TextWrapped  = lines > 1
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	return h
end

-- A label that is one size on one line, with ... where it is too long (values, options, config names).
-- #region fixedtext
-- Plain Lua on purpose (no type annotations) so the list view can be tested on its own.
local function _fixedText(lbl, size)
	lbl.TextSize     = size
	lbl.TextWrapped  = false
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
end
-- #endregion fixedtext

-- #region listview
-- Draws a list model (_newListModel) as a dropdown: a header, rows and a status line.
-- Plain Lua on purpose (no type annotations) so a fake GUI can drive it in tests.
-- Window lists and folder lists differ only in size, so sizes come in as a table.
local _LIST_DIMS = {
	window = { head = 44, row = 28, ico = 14, headText = 10, selText = 12, rowText = 12, radius = 6, btn = 20 },
	folder = { head = 44, row = 34, ico = 12, headText = 11, selText = 13, rowText = 12, radius = 7, btn = 28 },
}


-- parent: where the list goes, nextOrder: gives the next LayoutOrder, handlers: see _newListModel
-- (plus handlers.emptyText), onResize: called after the list opens or closes
local modernIcon
local function _buildConfigList(parent, nextOrder, dims, headerText, iconName, items, handlers, onResize)
	handlers = handlers or {}
	local model = _newListModel(handlers)
	local open = false
	local lastShape = nil
	local emptyH = dims.row + 12

	-- header -----------------------------------------------------------------
	local header = Instance.new("Frame",parent)
	header.Name = handlers.headerName or "ProfileHeader"
	header.LayoutOrder = nextOrder()
	header.BackgroundTransparency = 1
	header.Size = UDim2.new(1,0,0,dims.head)
	local head = Instance.new("TextButton",header)
	head.Name,head.Text,head.BackgroundColor3 = "Head","",T.SURFACE
	head.Size = UDim2.new(1,-88,1,0)
	_corner(head, dims.radius); _stroke(head)

	local textLeft = 8
	local iconId = _icon(iconName)
	if iconId then
		local ico = _makeIcon(head, iconId, dims.ico, T.ACCENT)
		ico.Name     = "Icon"
		ico.Position = UDim2.new(0, 6, 0.5, -dims.ico / 2)
		ico.ZIndex   = head.ZIndex + 1
		textLeft = 6 + dims.ico + 6
	end
	local rightSpace = 32

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name                   = "Title"
	titleLbl.Size                   = UDim2.new(1, -(textLeft + rightSpace), 0, 12)
	titleLbl.Position               = UDim2.new(0, textLeft, 0, 4)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text                   = headerText or "Config list"
	titleLbl.TextColor3             = T.TEXT_DIM
	titleLbl.Font                   = Enum.Font.Gotham
	titleLbl.TextXAlignment         = Enum.TextXAlignment.Left
	titleLbl.ZIndex                 = head.ZIndex + 1
	titleLbl.Parent                 = head
	_fixedText(titleLbl, dims.headText)

	local valueLbl = Instance.new("TextLabel")
	valueLbl.Name                   = "Value"
	valueLbl.Size                   = UDim2.new(1, -(textLeft + rightSpace), 0, 16)
	valueLbl.Position               = UDim2.new(0, textLeft, 0, dims.head - 22)
	valueLbl.BackgroundTransparency = 1
	valueLbl.Text                   = ""
	valueLbl.TextColor3             = T.TEXT
	valueLbl.Font                   = Enum.Font.GothamBold
	valueLbl.TextXAlignment         = Enum.TextXAlignment.Left
	valueLbl.ZIndex                 = head.ZIndex + 1
	valueLbl.Parent                 = head
	_fixedText(valueLbl, dims.selText)

    local arrow=modernIcon(head,"chevron",0,T.TEXT)
    arrow.Position=UDim2.new(1,-26,0.5,-9)
    local function setArrow(isOpen)
        twFast(arrow,{Rotation=isOpen and 180 or 0})
    end

	head.MouseEnter:Connect(function() twFast(head, { BackgroundColor3 = T.SURFACE2 }) end)
	head.MouseLeave:Connect(function() twFast(head, { BackgroundColor3 = T.SURFACE }) end)

	-- the list ---------------------------------------------------------------
	local list = Instance.new("Frame")
	list.Name             = "List"
	list.Size             = UDim2.new(1, 0, 0, 0)
	list.BackgroundColor3 = T.SURFACE2
	list.ClipsDescendants = true
	list.Visible          = false   -- closed: a 0-height frame would still draw its outline and take a gap in the layout
	list.LayoutOrder      = nextOrder()
	list.Parent           = parent
	_corner(list, dims.radius+4); _stroke(list)
	Instance.new("UIListLayout", list).SortOrder = Enum.SortOrder.LayoutOrder
	local listPad = Instance.new("UIPadding", list)
	listPad.PaddingTop, listPad.PaddingBottom = UDim.new(0,4), UDim.new(0,4)
	listPad.PaddingLeft, listPad.PaddingRight = UDim.new(0,4), UDim.new(0,4)

	local function listHeight()
		return (#model.items == 0 and emptyH or #model.items * dims.row) + 8
	end

	local function setOpen(v)
		open = v
		setArrow(v)
		if v then list.Visible = true end
		twMed(list, { Size = UDim2.new(1, 0, 0, v and listHeight() or 0) })
		if not v then
			-- hide it when the closing slide is over, unless it was opened again meanwhile
			task.delay(Lib:MotionInfo('Base').Time, function() if not open then list.Visible = false end end)
		end
		if onResize then task.delay(Lib:MotionInfo('Base').Time, onResize) end
	end

	local function buildEmpty()
		local box = Instance.new("Frame")
		box.Name                   = "Empty"
		box.Size                   = UDim2.new(1, 0, 0, emptyH)
		box.BackgroundTransparency = 1
		box.BorderSizePixel        = 0
		box.Parent                 = list
		local l = Instance.new("TextLabel")
		l.Size                   = UDim2.new(1, -20, 1, -8)
		l.Position               = UDim2.new(0, 10, 0, 4)
		l.BackgroundTransparency = 1
		l.Text                   = handlers.emptyText or "No configs yet"
		l.Font                   = Enum.Font.Gotham
		l.TextSize               = dims.rowText - 2
		l.TextWrapped            = true
		l.TextColor3             = T.TEXT_DIM
		l.TextXAlignment         = Enum.TextXAlignment.Left
		l.ZIndex                 = box.ZIndex + 2
		l.Parent                 = box
	end

	local function nameLabel(row, text, rightSpace, bold)
		local l = Instance.new("TextLabel")
		l.Name                   = "Label"
		l.Size                   = UDim2.new(1, -(36 + rightSpace), 1, -4)
		l.Position               = UDim2.new(0, 32, 0, 2)
		l.BackgroundTransparency = 1
		l.Text                   = text
		l.Font                   = bold and Enum.Font.GothamBold or Enum.Font.Gotham
		l.TextColor3             = T.TEXT
		l.TextXAlignment         = Enum.TextXAlignment.Left
		l.ZIndex                 = row.ZIndex + 2
		l.Parent                 = row
		_fixedText(l, dims.rowText)
		return l
	end

	-- a small button on the right side of a row: an icon if it loaded, a text glyph if not
	-- colorKey is the name of a palette color ("TEXT_DIM", "ACCENT"), read from T every time it is needed
	local function iconButton(row, name, rightOffset, iconName, fallback, colorKey, onClick)
		local b = Instance.new("TextButton")
		b.Name                   = name
		b.Size                   = UDim2.new(0, dims.btn, 0, dims.btn)
		b.AnchorPoint            = Vector2.new(1, 0.5)
		b.Position               = UDim2.new(1, -rightOffset, 0.5, 0)
		b.BackgroundTransparency = 1
		b.Text                   = ""
		b.ZIndex                 = row.ZIndex + 3
		b.Parent                 = row
        local glyph=modernIcon(b,iconName=="x" and "close" or (iconName=="pencil" and "edit" or iconName),0,T.TEXT)
        glyph.Position=UDim2.new(0.5,-9,0.5,-9)
        b.BackgroundColor3=T.BORDER
        _corner(b,5)
        b.MouseEnter:Connect(function() twFast(b,{BackgroundTransparency=0}) end)
        b.MouseLeave:Connect(function() twFast(b,{BackgroundTransparency=1}) end)
		b.MouseButton1Click:Connect(function() onClick(glyph) end)
		return b, glyph
	end

	local refresh = Instance.new("TextButton",header)
	refresh.Name,refresh.Text = "Refresh","Refresh"
	refresh.Font,refresh.TextSize = Enum.Font.GothamBold,12
	refresh.TextColor3,refresh.BackgroundColor3 = T.TEXT,T.SURFACE2
	_corner(refresh,dims.radius); _stroke(refresh)
	local function fitHeader()
		local narrow = header.AbsoluteSize.X < 265
		header.Size = UDim2.new(1,0,0,dims.head+(narrow and 44 or 0))
		head.Size = UDim2.new(1,narrow and 0 or -88,0,dims.head)
		refresh.Size = narrow and UDim2.new(1,0,0,36) or UDim2.fromOffset(80,dims.head)
		refresh.Position = narrow and UDim2.fromOffset(0,dims.head+8) or UDim2.new(1,-80,0,0)
	end
	header:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHeader)
	fitHeader()
	refresh.Activated:Connect(model.refresh)

	local function buildRow(index, name)
		local selected = model.selected == name
		local armed    = model.mode == "armed" and model.target == name
		local renaming = model.mode == "rename" and model.target == name

		local row = Instance.new("Frame")
		row.Name             = "Row"
		row.Size             = UDim2.new(1, 0, 0, dims.row)
		row.BackgroundColor3 = selected and T.ACCENT or T.BORDER
		row.BackgroundTransparency = selected and .84 or 1
		row.BorderSizePixel  = 0
		row.LayoutOrder      = index
		row.Parent           = list
		_corner(row, dims.radius)

		if selected and not renaming then
			local mark = modernIcon(row,'check',8,T.ACCENT)
			mark.Name = 'Mark'
			mark:SetAttribute('KeepColor',true)
		end

		if renaming then
			-- the row turns into a text box: Enter or the check saves, the cross or Escape cancels
			local box = Instance.new("TextBox")
			box.Name              = "Editor"
			box.Size              = UDim2.new(1, -(12 + dims.btn * 2 + 10), 1, -8)
			box.Position          = UDim2.new(0, 8, 0, 4)
			box.BackgroundColor3  = T.BG
			box.Text              = name
			box.PlaceholderText   = "New name"
			box.TextColor3        = T.TEXT
			box.PlaceholderColor3 = T.TEXT_DIM
			box.Font              = Enum.Font.GothamBold
			box.TextSize          = dims.rowText
			box.TextXAlignment    = Enum.TextXAlignment.Left
			box.ClearTextOnFocus  = false
			box.ZIndex            = row.ZIndex + 2
			box.Parent            = row
			_corner(box, 4); _stroke(box, T.ACCENT)
			Instance.new("UIPadding", box).PaddingLeft = UDim.new(0, 6)
			-- losing focus any other way (a tap on the check button, say) must not close the editor
			box.FocusLost:Connect(function(enter, input)
				if enter then
					model.commitRename(box.Text)
				elseif input and input.KeyCode == Enum.KeyCode.Escape then
					model.cancel()
				end
			end)
			iconButton(row, "Cancel", 4, "x", "✕", "TEXT_DIM", function() model.cancel() end)
			iconButton(row, "Save", 4 + dims.btn + 2, "check", "✓", "ACCENT", function() model.commitRename(box.Text) end)
			task.defer(function() box:CaptureFocus() end)
			return
		end

		-- clicking the row picks it
		local pick = Instance.new("TextButton")
		pick.Name                   = "Pick"
		pick.Size                   = UDim2.new(1, 0, 1, 0)
		pick.BackgroundTransparency = 1
		pick.Text                   = ""
		pick.ZIndex                 = row.ZIndex + 1
		pick.Parent                 = row
		pick.MouseEnter:Connect(function() if not selected then twFast(row, { BackgroundTransparency = .55 }) end end)
		pick.MouseLeave:Connect(function() if not selected then twFast(row, { BackgroundTransparency = 1 }) end end)
		pick.MouseButton1Click:Connect(function()
			model.select(name)
			setOpen(false)
		end)

		if handlers.selectOnly then
			nameLabel(row,name,8,selected)
		elseif armed then
			-- the X turned into a "Delete?" pill: one more press deletes, or it wears off
			nameLabel(row, name, 62, selected)
			local sure = Instance.new("TextButton")
			sure.Name             = "Confirm"
			sure.Size             = UDim2.new(0, 56, 0, dims.btn - 2)
			sure.AnchorPoint      = Vector2.new(1, 0.5)
			sure.Position         = UDim2.new(1, -4, 0.5, 0)
			sure.BackgroundColor3 = T.DANGER
			sure.AutoButtonColor  = false
			sure.Text             = "Delete?"
			sure.TextColor3       = T.TEXT
			sure.Font             = Enum.Font.GothamBold
			sure.TextSize         = dims.rowText - 2
			sure.ZIndex           = row.ZIndex + 3
			sure.Parent           = row
			_corner(sure, 4)
			sure.MouseButton1Click:Connect(function() model.pressDelete(name) end)
		else
			nameLabel(row, name, dims.btn * 2 + 10, selected)
			iconButton(row, "Delete", 4, "x", "✕", "TEXT_DIM", function()
				model.pressDelete(name)
				local token = model.armToken
				task.delay(3, function() model.disarm(token) end)   -- the confirm wears off
			end)
			iconButton(row, "Rename", 4 + dims.btn + 2, "pencil", "Aa", "TEXT_DIM", function()
				model.beginRename(name)
			end)
		end
	end

	-- drawing ----------------------------------------------------------------
	local function renderHeader()
		local st = model.status
		if st then
			valueLbl.Text       = st.text
			valueLbl.TextColor3 = st.kind == "error" and T.DANGER or T.SUCCESS
		elseif model.selected then
			valueLbl.Text       = model.selected
			valueLbl.TextColor3 = T.TEXT
		else
			valueLbl.Text       = #model.items == 0 and "No configs yet" or "Select a config"
			valueLbl.TextColor3 = T.TEXT_DIM
		end
	end

	local function renderRows()
		-- only redraw when the rows would look different, so a status message does not rebuild an open editor
		local shape = table.concat(model.items, "\n") .. "|" .. tostring(model.selected)
			.. "|" .. model.mode .. "|" .. tostring(model.target)
		if shape == lastShape then return end
		lastShape = shape
		for _, child in ipairs(list:GetChildren()) do
			if child:IsA("GuiObject") then child:Destroy() end
		end
		if #model.items == 0 then
			buildEmpty()
		else
			for i, name in ipairs(model.items) do buildRow(i, name) end
		end
		if open then twMed(list, { Size = UDim2.new(1, 0, 0, listHeight()) }) end
	end

	local lastStatus = 0
	model.onChange = function()
		if model.status and model.statusToken ~= lastStatus then
			lastStatus = model.statusToken
			local token = model.statusToken
			task.delay(2.5, function() model.clearStatus(token) end)   -- messages fade after a moment
		end
		renderHeader()
		renderRows()
	end

	head.MouseButton1Click:Connect(function() setOpen(not open) end)
	model.setItems(items or {})

	-- what the caller gets back
	local L = { Model = model }
	function L:Get() return model.get() end
	function L:Set(name) return model.set(name) end   -- select without calling onSelect
	function L:SetItems(newItems) model.setItems(newItems) end
	function L:Refresh() model.refresh() end
	function L:Status(text, kind) model.setStatus(text, kind) end   -- kind: "ok" or "error"
	function L:Close() if open then setOpen(false) end end
	return L, head
end
-- #endregion listview

-- ============================================================
-- COMPACT ROWS  (two controls on one row: a text box + a button, or two buttons)
-- ============================================================
local function actionHeight(desktop)
	return UIS.PreferredInput == Enum.PreferredInput.Touch and math.max(48,desktop) or desktop
end
local _ROW_DIMS = {
	window = { h = actionHeight(36), radius = 8, btnW = 92 },
	folder = { h = actionHeight(36), radius = 8, btnW = 92 },
}
local _ROW_GAP = 4

-- one button inside a row: the look and feel of the Button element, text only
local function _rowButton(row: Frame, name: string, pos: UDim2, size: UDim2, text: string, dims: any, callback: (() -> ())?): TextButton
	local btn: TextButton = Instance.new("TextButton")
	btn.Name             = name
	btn.Position         = pos
	btn.Size             = size
	btn.BackgroundColor3 = T.SURFACE
	btn.Text             = ""
	btn.Parent           = row
	_corner(btn, dims.radius); _stroke(btn)

	local lbl: TextLabel = Instance.new("TextLabel")
	lbl.Size                   = UDim2.new(1, -8, 1, -6)
	lbl.Position               = UDim2.new(0, 4, 0, 3)
	lbl.BackgroundTransparency = 1
	lbl.Text                   = text
	lbl.Font                   = Enum.Font.GothamBold
	lbl.TextScaled             = true
	lbl.TextColor3             = T.TEXT
	lbl.ZIndex                 = btn.ZIndex + 1
	lbl.Parent                 = btn
	local sc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", lbl)
	sc.MinTextSize = 8
	sc.MaxTextSize = 12

	btn.MouseEnter:Connect(function()       twFast(btn, { BackgroundColor3 = T.SURFACE2 }) end)
	btn.MouseLeave:Connect(function()       twFast(btn, { BackgroundColor3 = T.SURFACE })  end)
	btn.MouseButton1Down:Connect(function() twFast(btn, { BackgroundColor3 = T.ACCENT })   end)
	btn.MouseButton1Up:Connect(function()
		task.delay(0.12, function() twFast(btn, { BackgroundColor3 = T.SURFACE }) end)
	end)
	btn.MouseButton1Click:Connect(function()
		if callback then pcall(callback) end
	end)
	return btn
end

-- a text box and a button side by side; callback(text) runs when the button is pressed
local function _buildInputRow(parent: Instance, nextOrder: () -> number, dims: any, placeholder: string, buttonText: string, callback: ((string) -> ())?): any
	local row: Frame = Instance.new("Frame")
	row.Name                   = "InputRow"
	row.Size                   = UDim2.new(1, 0, 0, dims.h)
	row.BackgroundTransparency = 1
	row.LayoutOrder            = nextOrder()
	row.Parent                 = parent

	local boxBg: Frame = Instance.new("Frame")
	boxBg.Name             = "InputBg"
	boxBg.ClipsDescendants = true
	boxBg.Size             = UDim2.new(1, -(dims.btnW + _ROW_GAP), 1, 0)
	boxBg.BackgroundColor3 = T.BG
	boxBg.Parent           = row
	_corner(boxBg, dims.radius); _stroke(boxBg, T.BORDER, 1)

	local tb: TextBox = Instance.new("TextBox")
	tb.Name                   = "Input"
	tb.ClipsDescendants = true
	tb.TextTruncate = Enum.TextTruncate.AtEnd
	tb.Focused:Connect(function() tb.TextTruncate=Enum.TextTruncate.None end)
	tb.FocusLost:Connect(function() tb.TextTruncate=Enum.TextTruncate.AtEnd end)
	tb.Size                   = UDim2.new(1, -16, 1, -4)
	tb.Position               = UDim2.new(0, 8, 0, 2)
	tb.BackgroundTransparency = 1
	tb.Text                   = ""
	tb.PlaceholderText        = placeholder or "Type here..."
	tb.PlaceholderColor3      = T.TEXT_DIM
	tb.Font                   = Enum.Font.Gotham
	tb.TextScaled = false
	tb.TextSize = 13
	tb.TextColor3             = T.TEXT
	tb.ClearTextOnFocus       = false
	tb.TextXAlignment         = Enum.TextXAlignment.Left
	tb.ZIndex                 = boxBg.ZIndex + 1
	tb.Parent                 = boxBg
	local tsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", tb)
	tsc.MinTextSize = 8
	tsc.MaxTextSize = 13

	tb.Focused:Connect(function()
		twFast(boxBg, { BackgroundColor3 = T.SURFACE2 })
		local s = boxBg:FindFirstChildOfClass("UIStroke")
		if s then s.Color = T.ACCENT end
	end)
	tb.FocusLost:Connect(function()
		twFast(boxBg, { BackgroundColor3 = T.BG })
		local s = boxBg:FindFirstChildOfClass("UIStroke")
		if s then s.Color = T.BORDER end
	end)

	local btn = _rowButton(row, "Action", UDim2.new(1, -dims.btnW, 0, 0), UDim2.new(0, dims.btnW, 1, 0),
		buttonText, dims, function() if callback then callback(tb.Text) end end)

	local IR: any = { Box = tb, Button = btn }
	function IR:Get(): string return tb.Text end
	function IR:Set(v: string) tb.Text = v or "" end
	function IR:Clear() tb.Text = "" end
	return IR, row
end

-- Optional middle buttons keep the original Left/Right action order.
local function tintIcon(symbol, color, fixed)
	for _,part in symbol:GetDescendants() do
		local prop = if part:IsA('Frame') then 'BackgroundColor3' elseif part:IsA('UIStroke') then 'Color' elseif part:IsA('ImageLabel') then 'ImageColor3' elseif part:IsA('Path2D') then 'Color3' else nil
		if prop then
			part:SetAttribute('FixedColor',fixed and prop or nil)
			part[prop]=color
		end
	end
end

local function _buildButtonRow(parent: Instance, nextOrder: () -> number, dims: any, leftText: string, leftCallback: (() -> ())?, rightText: string, rightCallback: (() -> ())?, middleText: string?, middleCallback: (() -> ())?, middleRightText: string?, middleRightCallback: (() -> ())?): any
	local row: Frame = Instance.new("Frame")
	row.Name                   = "ButtonRow"
	row.Size                   = UDim2.new(1, 0, 0, dims.h)
	row.BackgroundTransparency = 1
	row.LayoutOrder            = nextOrder()
	row.Parent                 = parent
	local half = _ROW_GAP / 2
	local width = middleRightText and 0.25 or middleText and 1/3 or 0.5
	local left  = _rowButton(row, "Left",  UDim2.new(0, 0, 0, 0),      UDim2.new(width, -half, 1, 0), leftText,  dims, leftCallback)
	local right = _rowButton(row, "Right", UDim2.new(1-width, half, 0, 0), UDim2.new(width, -half, 1, 0), rightText, dims, rightCallback)
	local pair = { Left = left, Right = right }
	local items = {left,right}
	if middleText then
		pair.Middle = _rowButton(row, "Middle", UDim2.fromScale(width,0), UDim2.new(width,0,1,0), middleText, dims, middleCallback)
		table.insert(items,2,pair.Middle)
	end
	if middleRightText then
		row.Size = UDim2.new(1,0,0, UIS.PreferredInput == Enum.PreferredInput.Touch and 48 or 36)
		pair.MiddleRight = _rowButton(row, "MiddleRight", UDim2.fromScale(2*width,0), UDim2.new(width,0,1,0), middleRightText, dims, middleRightCallback)
		table.insert(items,3,pair.MiddleRight)
	end
	local bubble, selected, slide
	function pair:SetIcons(names)
		for i,item in items do
			local label=item.TextLabel
			local symbol=modernIcon(item,names[i],0,label.TextColor3)
			symbol:SetAttribute('KeepColor',true)
			label.AnchorPoint,symbol.AnchorPoint=Vector2.new(.5,.5),Vector2.new(.5,.5)
			label.UITextSizeConstraint.MinTextSize,label.UITextSizeConstraint.MaxTextSize=10,13
			local scale=Instance.new('UIScale',symbol)
			scale.Scale=.84
			local function fit()
				local stacked=item.AbsoluteSize.X<96 and item.AbsoluteSize.Y>=36
				label.Size=UDim2.new(1,stacked and -8 or -32,0,16)
				label.Position=stacked and UDim2.new(.5,0,.5,9) or UDim2.new(.5,11,.5,0)
				-- TextBounds measures the rendered FontFace, including fonts without an Enum.Font value.
				local shift=math.round(label.TextBounds.X/2)+3
				symbol.Position=UDim2.new(.5,label.Visible and not stacked and -shift or 0,.5,label.Visible and stacked and -8 or 0)
			end
			for _,prop in {'TextBounds','Visible'} do label:GetPropertyChangedSignal(prop):Connect(fit) end
			item:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
			label:GetPropertyChangedSignal('TextColor3'):Connect(function()
				tintIcon(symbol,label.TextColor3)
			end)
			item.MouseEnter:Connect(function() if moving() then twFast(scale,{Scale=1}) end end)
			item.MouseLeave:Connect(function() twFast(scale,{Scale=item==selected and .92 or .84}) end)
			fit()
		end
	end
	function pair:Select(button)
		local index = table.find(items,button)
		assert(index, "Select expects a button from this row")
		if button == selected then return end
		local animate = selected ~= nil and moving()
		if not bubble then
			row.Name = "TabRow"
			row.BackgroundColor3, row.BackgroundTransparency = T.SURFACE, 0
			_corner(row, 8)
			bubble = Instance.new("Frame", row)
			bubble.Name, bubble.Active = "SelectionBubble", false
			bubble.BackgroundColor3, bubble.BorderSizePixel = T.SURFACE2, 0
			bubble.Size = UDim2.new(width,-4,1,-4)
			_corner(bubble, 7)
			_stroke(bubble, T.ACCENT, 1)
			if button:FindFirstChild('Symbol') then
				bubble.UIStroke.Transparency=.65
				local tint=Instance.new('Frame',bubble)
				tint.Name,tint.Size,tint.BackgroundTransparency,tint.BackgroundColor3='Tint',UDim2.fromScale(1,1),.9,T.ACCENT
				_corner(tint,7)
			end
			for _, item in ipairs(items) do
				item.BackgroundTransparency, item.AutoButtonColor = 1, false
				item.ZIndex = bubble.ZIndex + 1
				item:FindFirstChildOfClass("UIStroke").Enabled = false
			end
		end
		selected = button
		local target = UDim2.new((index-1)*width,2,0,2)
		if slide then slide:Cancel(); slide = nil end
		if animate then
			slide = tw(bubble, 'Base', {Position=target})
		else
			bubble.Position = target
		end
		for _, item in ipairs(items) do
			local label = item:FindFirstChildOfClass("TextLabel")
			local symbol=item:FindFirstChild('Symbol')
			local color = item == button and T.ACCENT or (symbol and T.TEXT_DIM or T.TEXT)
			if symbol then
				symbol:SetAttribute('Selected',item==button)
				if item==button and animate and motionStyle~='Minimal' then
					symbol.UIScale.Scale=.62
					tw(symbol.UIScale,Lib:MotionInfo(.26,Enum.EasingStyle.Back),{Scale=.92})
				else twFast(symbol.UIScale,{Scale=item==button and .92 or .84}) end
			end
			label.Font = item == button and Enum.Font.GothamBold or Enum.Font.GothamMedium
			if animate then twFast(label,{TextColor3=color}) else label.TextColor3 = color end
		end
	end
	return pair, row
end

-- ============================================================
-- WINDOW HEIGHT  (as tall as its content, but never off the bottom of the screen)
-- ============================================================
-- #region winfit
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
--   content : height of everything inside the window (the list layout's AbsoluteContentSize.Y)
--   top     : the window's top edge (Position.Y.Offset)
--   room    : height of the usable screen; nil or 0 while it has not been measured yet
--   o       : { titleH, pad, margin, minH, maxH }
local function _fitWindowHeight(content, top, room, o)
	local cap = o.maxH
	if room and room > 0 then
		cap = math.min(cap, room - top - o.margin)
	end
	cap = math.max(cap, o.minH)
	return math.max(o.minH, math.min(content + o.titleH + o.pad, cap))
end
-- #endregion winfit
local _WIN_FIT = { titleH = T.TITLE_H, pad = 8, margin = WIN_Y, minH = 70, maxH = 380 }

-- ============================================================
-- SEARCH  (finding a window, a folder or a control by its name, from a search window)
-- ============================================================
-- #region search
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.

-- The items (each { name = "Fly speed", more = "Movement > Fly" }) that every word of the query is found in, best first.
-- A word is found in the name or, less well, in `more`. Points per word: 0 at the start of the name, 1 at the start of a
-- later word, 2 inside a word, 3 only in `more`; the points of the words add up (fewer is better), and a name that is
-- exactly the query comes before all of them. What matches equally keeps the order it came in. limit: how many to give.
local function _searchFilter(query, items, limit)
	local words = {}
	for w in string.gmatch(string.lower(tostring(query or "")), "%S+") do words[#words + 1] = w end
	if #words == 0 then return {} end
	local whole = table.concat(words, " ")
	local scored = {}
	for i, it in ipairs(items) do
		local name = string.lower(tostring(it.name or ""))
		local more = string.lower(tostring(it.more or ""))
		local total = 0
		for _, w in ipairs(words) do
			local best
			local from = 1
			while true do
				local pos = string.find(name, w, from, true)
				if not pos then break end
				local s = 2
				if pos == 1 then
					s = 0
				elseif not string.find(string.sub(name, pos - 1, pos - 1), "[%w\128-\255]") then
					s = 1
				end
				if not best or s < best then best = s end
				if best == 0 then break end
				from = pos + 1
			end
			if not best then
				if not string.find(more, w, 1, true) then total = nil; break end
				best = 3
			end
			total = total + best
		end
		if total then
			if name == whole then total = -1 end
			scored[#scored + 1] = { item = it, score = total, order = i }
		end
	end
	table.sort(scored, function(a, b)
		if a.score ~= b.score then return a.score < b.score end
		return a.order < b.order
	end)
	local out = {}
	for i, s in ipairs(scored) do
		if limit and i > limit then break end
		out[i] = s.item
	end
	return out
end

-- Where a scrolling list has to be scrolled to (its CanvasPosition.Y) for a row to be seen: where it is already when the
-- row is in view with the margin to spare, else the top of the row (less the margin) at the top of the view. Never past
-- either end. rowTop is measured from the top of the list's content.
local function _scrollTarget(rowTop, rowH, viewTop, viewH, canvasH, margin)
	local maxTop = canvasH - viewH   -- (below 0 for a short list: the results below are clamped to 0)
	if rowTop - margin >= viewTop and rowTop + rowH + margin <= viewTop + viewH then
		return math.max(0, math.min(viewTop, maxTop))
	end
	return math.max(0, math.min(rowTop - margin, maxTop))
end
-- #endregion search

-- ============================================================
-- SEARCH WINDOW  (what a search box lists, and the jump to a result)
-- ============================================================
local _SEARCH_LIMIT = 30         -- results listed at most; a note says how many more there are
local _SEARCH_SEP   = " › "     -- between a window and a folder, when a result says where it is
local _searchViews: {any} = {}  -- the search boxes that are open: each has changed(), which lists again
local _searchWin: any     = nil -- the window Lib:CreateSearch made, while it is open

-- Something was added, renamed or closed: every open search box lists again (once, however many changes come together).
local function _searchChanged()
	for _, v in ipairs(_searchViews) do v.changed() end
end

-- Everything that can be found, in the order of the windows and then of what was made in them. A window that hides
-- itself (the search window) is not in it. `path` is what a result shows as where it is; `more` is what the words of
-- a search are also looked for in (that, and other words the thing can be found by).
local function _searchItems()
	local items = {}
	for _, w in ipairs(_windows) do
		if not w.hidden then
			items[#items + 1] = { name = w.title, path = "Window", more = "Window", win = w, entry = w.entry }
			for _, e in ipairs(w.items) do
				local path = e.folder and (w.title .. _SEARCH_SEP .. e.folder.name) or w.title
				items[#items + 1] = {
					name = e.name, path = path, more = e.extra and (path .. " " .. e.extra) or path, win = w, entry = e,
				}
			end
		end
	end
	return items
end

-- A row blinks in the accent color twice and ends in the color it has at rest (a palette key, or a function that gives
-- one). The key is looked up when the blink ends, so a theme that changed on the way ends it in the new colors; a newer
-- blink of the same row stops an older one.
local _flashing = setmetatable({}, { __mode = "k" })
local function _flash(obj: GuiObject, rest: any)
	if not moving() then return end
	local id = (_flashing[obj] or 0) + 1
	_flashing[obj] = id
	local function paint(atRest: boolean)
		if _flashing[obj] ~= id then return end
		local goal = T.ACCENT
		if atRest then
			local key = rest
			if type(rest) == "function" then key = rest() end
			goal = T[key] or T.SURFACE
		end
		twFast(obj, { BackgroundColor3 = goal })
	end
	paint(false)
	task.delay(0.25, function() paint(true) end)
	task.delay(0.4,  function() paint(false) end)
	task.delay(0.7,  function() paint(true) end)
end

-- Scrolls a window's list so a row can be seen, with a little room around it. Without the sizes Roblox works out
-- (a window that is not shown yet) the list stays where it is.
local function _scrollToRow(scroll: ScrollingFrame, row: GuiObject)
	local sp, ss, rp, rs = scroll.AbsolutePosition, scroll.AbsoluteSize, row.AbsolutePosition, row.AbsoluteSize
	if not (sp and ss and rp and rs) then return end
	local viewTop = scroll.CanvasPosition.Y
	local y = _scrollTarget(rp.Y - sp.Y + viewTop, rs.Y, viewTop, ss.Y, scroll.CanvasSize.Y.Offset, 6)
	if y ~= viewTop then twMed(scroll, { CanvasPosition = Vector2.new(0, y) }) end
end

local sections = {}
local function revealSection(row)
	local node = row
	while node and node ~= _gui do
		local section = sections[node]
		if section then section:SetCollapsed(false, true); return true end
		node = node.Parent
	end
	return false
end

-- Go to a result: its window comes to the front and opens if it was collapsed, the folder it is in opens, the list
-- scrolls to it and it flashes. Nothing is pressed. A window or folder that has to open is given a moment to do it
-- before the list scrolls (the rows have not moved to where they will be until then).
local function _searchJump(w: any, e: any)
	if w.closed then return end
	if w.resizing then w.pendingJump=e; return end
	w.front()
	local opening = false
	if w.isCollapsed() then w.expand(); opening = true end
	if w.showPage and not e.window then
		w.showPage(e.folder or w.home)
		opening = true
	end
	if e.folder and not e.folder.isOpen() then e.folder.open(); opening = true end
	if revealSection(e.row) then opening = true end
	local function arrive()
		if w.closed then return end
		if not e.window and e.row:IsDescendantOf(w.scroll) then _scrollToRow(w.scroll, e.row) end
		_flash(e.glow or e.row, e.rest)
	end
	if opening then task.delay(0.3, arrive) else arrive() end
end

local function bindSlider(bar, fill, knob, box, min, max, val, callback, step, format, scroller)
	step=step or 1
	local slider = {}
	function slider:Get() return val end
	function slider:Set(value)
		val = math.clamp(value, min, max)
		local ratio = max == min and 0 or (val - min) / (max - min)
		fill.Size = UDim2.new(ratio, 0, 1, 0)
		knob.Position = UDim2.new(ratio, 0, 0.5, 0)
		box.Text = format and format(val) or tostring(val)
	end
	slider:Set(val)
	box.FocusLost:Connect(function(enter)
		local value = enter and tonumber(format and box.Text:match('^%s*(%d+%.?%d*)') or box.Text)
		if value and math.abs(value) < math.huge then
			slider:Set(format and math.round(value/step)*step or value)
			if callback then pcall(callback, val) end
		else
			box.Text = format and format(val) or tostring(val)
		end
	end)

	local hit = Instance.new("Frame")
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.new(1, 12, 0, 28)
	hit.Position = UDim2.new(0, -6, 0.5, -14)
	hit.Parent = bar
	local function drag(input)
		local width = bar.AbsoluteSize.X
		if width <= 0 then return end
		local ratio = math.clamp((input.Position.X - bar.AbsolutePosition.X) / width, 0, 1)
		slider:Set(format and min + math.round(ratio * (max - min)/step)*step or math.floor(min+ratio*(max-min)))
		if callback then pcall(callback, val) end
	end
	local move, ended, blurred
	local function stop()
		if not move then return end
		move:Disconnect()
		ended:Disconnect()
		blurred:Disconnect()
		move, ended, blurred = nil, nil, nil
		if scroller and scroller.Parent then scroller.ScrollingEnabled=true end
	end
	hit.Destroying:Connect(stop)
	hit.InputBegan:Connect(function(first)
		local mouse = first.UserInputType == Enum.UserInputType.MouseButton1
		if move or (not mouse and first.UserInputType ~= Enum.UserInputType.Touch) then return end
		if scroller then scroller.ScrollingEnabled=false end
		move = UIS.InputChanged:Connect(function(input)
			if input == first or (mouse and input.UserInputType == Enum.UserInputType.MouseMovement) then
				drag(input)
			end
		end)
		ended = UIS.InputEnded:Connect(function(input)
			if input == first or (mouse and input.UserInputType == Enum.UserInputType.MouseButton1) then stop() end
		end)
		blurred = UIS.WindowFocusReleased:Connect(stop)
		drag(first)
	end)
	return slider
end

local customIcons = {"orbit", "prism", "pulse", "spark"}
local iconRandom = Random.new()
local function assetId(source)
    if type(source) ~= 'string' or #source > 256 then return nil end
    local s = source:lower():match('^%s*(.-)%s*$')
    local id = s:match('^%d+$') or s:match('^rbxassetid://(%d+)$')
    if not id then
        local host,path = s:match('^https://([^/]+)(/[^%s]*)$')
        if not host then return nil end
        local route = path:match('^[^?#]+')
        if host == 'create.roblox.com' then
            id = (route..'/'):match('^/store/asset/(%d+)/')
        elseif host == 'www.roblox.com' or host == 'roblox.com' then
            id = (route..'/'):match('^/library/(%d+)/') or (route..'/'):match('^/catalog/(%d+)/')
        end
        if (host == 'www.roblox.com' or host == 'roblox.com' or host == 'assetdelivery.roblox.com')
            and (route == '/asset' or route == '/asset/' or route == '/v1/asset' or route == '/v1/asset/') then
            id = (path..'&'):match('[?&]id=(%d+)[&#]')
        end
    end
    if not id then return nil end
    id = id:gsub('^0+', '')
    if id == '' or #id > 19 or (#id == 19 and id > '9223372036854775807') then return nil end
    return id
end

-- Keep media files separate from the session-only config store above.
local env=getfenv()
local webMedia=type(env.request)=='function' and type(env.getcustomasset)=='function'
    and type(env.writefile)=='function' and type(env.crypt)=='table' and type(env.crypt.hash)=='function'
local function copyText(text)
    if type(env.setclipboard)~='function' or type(text)~='string' or text=='' then return false end
    local ok,result=pcall(env.setclipboard,text)
    return ok and result~=false
end

local assetRoot='https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/assets/'
local artwork=assetRoot..'images/'
local originals={}
for name,hash in {
    ['ThemeBanners.png']='32da66206a37ea0b1d2358ca42d39888985c2b7b653c7a71c2d4931ce4180931',
    ['Ember.png']='6e5cbdeb4f4c311fa2df4f2818a2349ee2021d179d2092105208ac51fc157fe8',
    ['Lanterns.gif']='5609c4118a0df94b3b0f17023ebc1383bead476591d820ee03e740b0770447ec',
    ['Lanterns-Wallpaper.gif']='2aeae91a66c01c7927820be15490a0e10ff51964c6a62b630ef0507af194242f',
} do
    -- Saved themes may still use the original URLs.
    originals[artwork..name],originals[assetRoot..name]=hash,hash
end
local formats={png='Image',jpg='Image',jpeg='Image',webp='Image',gif='GIF',webm='Video',mp4='Video',
    ogg='Audio',mp3='Audio',wav='Audio'}
local function mediaId(value,kind)
    if type(value)~='string' or #value>1024 or value:find('%c') then return nil end
    local id=assetId(value)
    if id then return id end
    if not webMedia then return nil end
    local url=value:match('^%s*(.-)%s*$')
    if url:find('[%s\\#]') then return nil end
    local host,path=url:lower():match('^https://([%w%.%-]+)(/[^?]*)')
    if not path or path:find('..',1,true) then return nil end
    local ext=path:match('%.(%w+)$')
    if not ext or not formats[ext] or formats[ext]~=kind then return nil end
    if host=='cdn.discordapp.com' or host=='media.discordapp.net' then
        if not path:match('^/attachments/%d+/%d+/[%w_%.%%%-]+$') then return nil end
    elseif host~='raw.githubusercontent.com' and host~='i.imgur.com'
        and not host:match('^media%d*%.giphy%.com$') and not host:match('^media%d*%.tenor%.com$') then return nil end
    return url,ext
end

local function matchesFormat(data,ext)
    if ext=='png' then return data:sub(1,8)=='\137PNG\r\n\26\n' end
    if ext=='jpg' or ext=='jpeg' then return data:sub(1,3)=='\255\216\255' end
    if ext=='gif' then return data:match('^GIF8[79]a')~=nil end
    if ext=='webp' or ext=='wav' then return data:sub(1,4)=='RIFF' and data:sub(9,12)==(ext=='wav' and 'WAVE' or 'WEBP') end
    if ext=='webm' then return data:sub(1,4)=='\26\69\223\163' end
    if ext=='mp4' then return data:sub(5,8)=='ftyp' end
    if ext=='ogg' then return data:sub(1,4)=='OggS' end
    return ext=='mp3' and (data:sub(1,3)=='ID3' or (data:byte(1)==255 and (data:byte(2) or 0)>=224))
end

-- Real adds two long directory names to the published path. Keep the filename short.
local function mediaPath(hash,ext)
    return 'Arod/media/'..hash:sub(1,16)..'.'..ext
end

local function download(url,ext)
    local digest=originals[url]
    local file=digest and mediaPath(digest,ext)
    if file and env.isfile and env.readfile and env.isfile(file) then
        local data=env.readfile(file)
        if env.crypt.hash(data,'sha256')==digest then return file,data end
    end
    local response=env.request({Url=url,Method='GET'})
    local data=response.Body
    local limit=ext=='gif' and 5 or formats[ext]=='Image' and 8 or 24
    if response.StatusCode~=200 or type(data)~='string' or #data>limit*1024*1024 or not matchesFormat(data,ext) then return nil end
    local hash=env.crypt.hash(data,'sha256')
    if digest and hash~=digest then return nil end
    file=mediaPath(hash,ext)
    env.writefile(file,data)
    return file,data,hash
end

-- Only the media digest crosses the local conversion queue. Cached loops also work offline.
local function videoLoop(value,active)
    local url,ext=mediaId(value,'Video')
    if not ext or not env.isfile or not env.readfile then return nil end
    local stem='Arod/loops/'..env.crypt.hash(url,'sha256')
    local loop,job=stem..'.gif',stem..'.request'
    if not env.isfile(loop) then
        if not active() then return nil end
        local _,_,hash=download(url,ext)
        if not hash or not active() then return nil,'Video unavailable. Check the URL or 24 MiB limit.' end
        env.writefile(job,hash..'.'..ext)
        local deadline=os.clock()+24
        repeat
            task.wait(.25)
            if not active() then return nil end
            if os.clock()>=deadline then return nil,'Run arod_video.py on this PC, then tap Video again.' end
        until env.isfile(loop) or not env.isfile(job)
        if not env.isfile(loop) then return nil,'Conversion failed. Try a smaller MP4, WebM or GIF.' end
    end
    local data=env.readfile(loop)
    if #data<=5*1024*1024 and matchesFormat(data,'gif') then return data end
    return nil,'Invalid cached video loop.'
end

local resolved,pending={},{}
local function resolveMedia(value,kind)
    local url,ext=mediaId(value,kind)
    if not url then return nil end
    if not ext then return 'rbxassetid://'..url end
    if resolved[url] then return resolved[url] end
    if pending[url] then return pending[url].Event:Wait() end
    local signal=Instance.new('BindableEvent')
    pending[url]=signal
    local ok,result=pcall(function()
        local path,data=download(url,ext)
        if not path then return nil end
        -- GIF animation needs the original frame timings and bytes.
        if kind=='GIF' then return data end
        local uri=env.getcustomasset(path)
        if type(uri)=='string' and uri:match('^rbxasset://') then return uri end
        return nil
    end)
    if not ok then result=nil end
    if kind~='GIF' then resolved[url]=result end
    pending[url]=nil
    signal:Fire(result)
    signal:Destroy()
    return result
end

-- Cursor layers use the supplied art when it loads. A missing asset must never hide the only pointer.
do
	local catalog = {
		GlitchyGlow={1,'109237646553064','Glitchy Glow',true,true},
		Glitch={2,'137064778284738','Glitch',true},
		GlitchyOutline={3,'100747681027577','Inside Glitchy Outline',true},
		SmallGlitch={4,'115837731276292','Small Glitch',true},
		Glow={6,'111303583666486','Glow',false,true},
		CenteredGlow={7,'117156608404145','Centered Glow'},
		InsideGlow={8,'82284124866450','Inside Glow'},
		Outline={10,'137779358107707','Outline',false,true},
		CenteredOutline={11,'107008327010804','Centered Outline'},
		InsideOutline={12,'89472362438218','Inside Outline'},
		GradientTop={14,'125702466733350','Top Gradient'},
		GradientBottom={15,'78860595216966','Bottom Gradient'},
		Normal3D={17,'105926903515772','3D'},
		Blurred3D={18,'110410299371403','Blurred 3D'},
		Metallic3D={19,'136384212097552','Metallic 3D'},
	}
	local api, methods, active = {Effects={}}, {}, {}
	local guiService=game:GetService('GuiService')
	local white=Color3.new(1,1,1)
	local center=Vector2.new(.5,.5)
	local function layer(parent,name,scale)
		local obj=Instance.new('ImageLabel')
		obj.Name,obj.BackgroundTransparency,obj.AnchorPoint=name,1,center
		obj.Size,obj.Position=UDim2.fromScale(scale,scale),UDim2.fromScale(.5,.5)
		obj.Parent=parent
		return obj
	end
	local function attach(self,effect)
		if self.Destroyed or effect.Destroyed then return self end
		assert(not effect.Cursor,'An effect belongs to one cursor')
		effect.Cursor=self
		effect.Effect.Parent=effect.PutBehind and self.Frame.Behind or self.Frame.Infront
		table.insert(self.Effects,effect)
		return self
	end
	-- Built-in artwork keeps the pointer usable in places without access to the uploaded textures.
	local arrow='rbxasset://textures/ArrowFarCursor.png'
	local function localEffect(img,key,scale)
		local copy=layer(img,'LocalEffect',1/scale)
		copy.Image=arrow
		copy.ImageRectOffset,copy.ImageRectSize=Vector2.new(32,32),Vector2.new(24,24)
		local glow=key:find('Glow')
		local outline=key:find('Outline')
		local shift=key:find('Glitch') and 2 or 0
		copy.Position=UDim2.new(.5,shift,.5,key:find('3D') and 2 or 0)
		if glow or outline then
			local factor=glow and 1.45 or 1.13
			copy.Size=UDim2.fromScale(factor/scale,factor/scale)
		elseif key:find('Gradient') or key:find('3D') then
			local gradient=Instance.new('UIGradient',copy)
			gradient.Rotation=key=='GradientBottom' and -90 or 90
			gradient.Transparency=NumberSequence.new(.12,1)
			if key:find('3D') then gradient.Color=ColorSequence.new(white,Color3.new()) end
		end
		return copy
	end
	for key,def in catalog do
		api.Effects[key]=table.freeze({Order=def[1],Name=def[3]})
		api[key]=function(_,options)
			options=options or {}
			local img=layer(nil,def[3],def[5] and 1.5 or 127/128)
			local backup
			img.Image='rbxassetid://'..def[2]
			img.ResampleMode=def[4] and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
			local effect={NameShort=key,Name=def[3],Effect=img,PutBehind=def[5]==true,Destroyed=false,
				Color=options.Color or ((key=='Outline' or key=='InsideOutline') and Color3.new() or white),
				Order=options.Order or 0,Transparency=options.Transparency or 0,Visible=options.Visible~=false}
			function effect:Refresh()
				if self.Destroyed then return end
				img.Visible,img.ZIndex=self.Visible,self.Order
				img.ImageColor3,img.ImageTransparency=self.Color,math.clamp(self.Transparency,0,1)
				if self.Cursor and self.Visible and not img.IsLoaded and not backup then backup=localEffect(img,key,img.Size.X.Scale) end
				if backup then
					backup.Visible=not img.IsLoaded
					backup.ImageColor3=self.Color
					backup.ImageTransparency=1-(1-img.ImageTransparency)*(key:find('Glow') and .4 or .8)
				end
			end
			function effect:Destroy()
				if self.Destroyed then return end
				self.Destroyed=true
				if self.Cursor then
					local list=self.Cursor.Effects
					local index=table.find(list,self)
					if index then table.remove(list,index) end
					self.Cursor=nil
				end
				img:Destroy()
			end
			effect:Refresh()
			return effect
		end
		methods[key]=function(self,opts) return attach(self,api[key](api,opts)) end
	end
	local overlay,holder,render,focused,lost,previous
	local inFocus=true
	local function restore(loading)
		-- Invisible ancestors prevent ImageLabel.IsLoaded from ever becoming true.
		if holder then holder.Visible=loading==true; holder.GroupTransparency=1 end
		if previous~=nil then UIS.MouseIconEnabled=previous; previous=nil end
	end
	function api:GetActive()
		local best
		for _,item in active do
			if not best or item.Priority>=best.Priority then best=item end
		end
		return best
	end
	local function draw()
		local item=api:GetActive()
		local pt=UIS:GetMouseLocation()
		local bounds=overlay.AbsoluteSize
		if not item or not _gui.Enabled or not _gui.Parent or not inFocus or guiService.MenuIsOpen
			or UIS.PreferredInput~=Enum.PreferredInput.KeyboardAndMouse or not UIS.MouseEnabled
			or pt.X<0 or pt.Y<0 or pt.X>=bounds.X or pt.Y>=bounds.Y then restore(); return end
		local frame,img=item.Frame,item.CursorImage
		if frame.Parent~=holder then
			for _,old in holder:GetChildren() do old.Parent=nil end
			frame.Parent=holder
		end
		local custom=item.Image:match('%S')~=nil
		local id=if custom then assetId(item.Image) else '111611945515467'
		local uri=id and 'rbxassetid://'..id or resolved[item.Image]
		if not uri then restore(); return end
		if img.Image~=uri then img.Image=uri end
		local size=math.clamp(item.Size,1,256)*2
		holder.Position,holder.Size=UDim2.fromOffset(pt.X,pt.Y),UDim2.fromOffset(size,size)
		holder.AnchorPoint=item.Centered and center or Vector2.new(.25,.25)
		img.ResampleMode=custom and not item.Blurry and Enum.ResamplerMode.Pixelated or Enum.ResamplerMode.Default
		img.ImageColor3=item.Color
		local fallback=frame.Fallback
		local cross=id=='316279304'
		if not img.IsLoaded and custom and not cross then restore(true); return end
		fallback.Visible=not img.IsLoaded
		if fallback.Visible then
			fallback.Image=cross and 'rbxasset://textures/Cursors/CrossMouseIcon.png' or arrow
			fallback.ImageRectOffset=cross and Vector2.new(25,25) or Vector2.new(32,32)
			fallback.ImageRectSize=cross and Vector2.new(14,14) or Vector2.new(24,24)
			fallback.ImageColor3,fallback.ResampleMode=item.Color,img.ResampleMode
			if not fallback.IsLoaded then restore(true); return end
		end
		frame.Behind.Visible,frame.Infront.Visible=not custom,not custom
		if not custom then for _,effect in item.Effects do effect:Refresh() end end
		holder.GroupTransparency=math.clamp(item.Transparency,0,1)
		if holder.GroupTransparency==1 then restore(); return end
		if previous==nil then previous=UIS.MouseIconEnabled; UIS.MouseIconEnabled=false end
		holder.Visible=true
	end
	local function stop()
		restore()
		if render then
			render:Disconnect(); focused:Disconnect(); lost:Disconnect()
			render=nil
		end
		if overlay then
			for _,old in holder:GetChildren() do old.Parent=nil end
			overlay:Destroy(); overlay,holder=nil,nil
		end
	end
	function api:SetActive(item,on)
		if item.Destroyed then return item end
		local index=table.find(active,item)
		if index then table.remove(active,index) end
		item._active=on~=false
		if item._active then table.insert(active,item) end
		if #active==0 then stop(); return item end
		if not render then
			overlay=Instance.new('ScreenGui')
			overlay.Name,overlay.ResetOnSpawn,overlay.DisplayOrder='ArodCursor',false,_gui.DisplayOrder+1
			overlay.ScreenInsets,overlay.ZIndexBehavior=Enum.ScreenInsets.None,Enum.ZIndexBehavior.Sibling
			overlay.Parent=player:WaitForChild('PlayerGui')
			holder=Instance.new('CanvasGroup',overlay)
			holder.Name,holder.BackgroundTransparency,holder.Visible='Pointer',1,false
			inFocus=true
			focused=UIS.WindowFocused:Connect(function() inFocus=true end)
			lost=UIS.WindowFocusReleased:Connect(function() inFocus=false; restore() end)
			render=RunService.PreRender:Connect(draw)
		end
		draw()
		return item
	end
	function methods:Destroy()
		if self.Destroyed then return end
		api:SetActive(self,false)
		self.Destroyed=true
		for i=#self.Effects,1,-1 do self.Effects[i]:Destroy() end
		self.Frame:Destroy()
	end
	local mt={
		__index=function(self,key) return if key=='Active' then self._active else methods[key] end,
		__newindex=function(self,key,value) if key=='Active' then api:SetActive(self,value) else rawset(self,key,value) end end,
	}
	function api.new(effects)
		local frame=Instance.new('Frame')
		frame.Name,frame.BackgroundTransparency,frame.AnchorPoint='Cursor',1,center
		frame.Position,frame.Size=UDim2.fromScale(.5,.5),UDim2.fromScale(.5,.5)
		for index,name in {'Behind','Infront'} do
			local group=Instance.new('Frame',frame)
			group.Name,group.BackgroundTransparency,group.Size,group.ZIndex=name,1,UDim2.fromScale(1,1),index*2-2
		end
		local img=layer(frame,'CursorImage',1)
		layer(frame,'Fallback',1).Visible=false
		local item=setmetatable({Frame=frame,CursorImage=img,Effects={},Size=20,Color=white,Transparency=0,
			Priority=0,Image='',Blurry=false,Centered=false,_active=false,Destroyed=false},mt)
		for _,effect in effects or {} do attach(item,effect) end
		return item
	end
	_gui.Destroying:Once(function()
		stop()
		for _,item in active do item._active=false end
		table.clear(active)
	end)
	table.freeze(api.Effects)
	Lib.CursorLib=table.freeze(api)
end

local function iconSource(value)
    if type(value) ~= 'string' or #value > 1024 then return nil end
    local source = value:match('^%s*(.-)%s*$')
    if assetId(source) then return source end
    -- Keep existing text-only links portable across runtimes.
    if source:match('^https://[%w%.%-]+/[^%s%z]+$') and not source:find('%c') then return source end
    return nil
end

local function customName(name)
	if name == "random" then return customIcons[iconRandom:NextInteger(1,#customIcons)] end
	return if table.find(customIcons,name) then name else nil
end

-- These strokes stay visible when Roblox cannot serve image assets.
modernIcon = function(parent, name, x, color)
	local root = Instance.new("Frame")
	root.Name = "Symbol"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromOffset(18,18)
	root.Position = UDim2.new(0,x,0.5,-9)
	root.ZIndex = parent.ZIndex + 1
	root.Parent = parent
	local function line(cx,cy,w,h,angle,round)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5,0.5)
		f.Position = UDim2.fromOffset(cx,cy)
		f.Size = UDim2.fromOffset(w,h)
		f.BackgroundColor3, f.BorderSizePixel = color, 0
		f.Rotation, f.Parent = angle or 0, root
		_corner(f,round or 1)
		return f
	end
	local function ring(cx,cy,size)
		local circle = line(cx,cy,size,size,0,size)
		circle.BackgroundTransparency = 1
		_stroke(circle,color,1.6)
		return circle
	end
	local kind = customName(name) or (name or ""):gsub("^lucide%-", "")
	root:SetAttribute("Icon",kind)
	local function curve(points)
		local path=Instance.new('Path2D',root)
		path.Color3,path.Thickness=color,1.55
		local controls={}
		for i,p in points do
			controls[i]=Path2DControlPoint.new(UDim2.fromOffset(p[1],p[2]),
				UDim2.fromOffset(p[3] or 0,p[4] or 0),UDim2.fromOffset(p[5] or 0,p[6] or 0))
		end
		path:SetControlPoints(controls)
	end
	if kind=='cursor' then
		curve({{2,2},{16,8},{10,10},{8,16},{2,2}}); line(13,13,8,1.6,45)
	elseif kind=='eye' then
		curve({{1,9,0,0,4,-7},{17,9,-4,-7,-4,7},{1,9,4,7}})
		ring(9,9,4).Name='Pupil'
	elseif kind=='book' then
		curve({{9,5,0,0,-2,-2},{1.5,3,-0.5,0},{1.5,14,0,0,3,-.5},{9,16,-2,-2,2,-2},{16.5,14,-3,-.5},{16.5,3,0,0,-3,-.5},{9,5,2,-2},{9,16}})
	elseif kind=='copy' then
		local sheet=line(11,11,10,11,0,2)
		sheet.BackgroundTransparency=1; _stroke(sheet,color,1.4)
		curve({{4,12},{2,12},{2,2},{12,2},{12,4}})
	elseif kind=='user' or kind=='friends' then
		local x=kind=='user' and 9 or 6
		ring(x,5,6)
		curve({{x-5,16},{x-5,14},{x-3,11},{x+3,11},{x+5,14},{x+5,16}})
		if kind=='friends' then curve({{12,2},{14,3},{15,5},{14,7},{12,8}}); curve({{13,11},{16,13},{17,16}}) end
	elseif kind=='profile' then
		ring(9,9,16); ring(9,7,5); curve({{4,15},{5,13},{7,12},{11,12},{13,13},{14,15}})
	elseif kind=='badge' then
		local card=line(9,9,16,13,0,3); card.BackgroundTransparency=1; _stroke(card,color,1.5)
		ring(6,7,3); curve({{3,13},{4,11},{8,11},{9,13}}); line(13,7,4,1.5); line(13,10,4,1.5)
	elseif kind=='palette' then
		curve({{9,17},{5,16},{2,13},{1,9},{2,5},{5,2},{10,1},{14,3},{17,7},{16,11},{11,11},{10,13},{12,16},{9,17}})
		for _,p in {{5,9},{7,5},{12,6}} do line(p[1],p[2],2.6,2.6,0,2) end
	elseif kind=='grid' then
		for _,x in {5,13} do for _,y in {5,13} do local cell=line(x,y,5,5); cell.BackgroundTransparency=1; _stroke(cell,color,1.4) end end
	elseif kind=='sun' then
		ring(9,9,7)
		for i=0,7 do local a=i*math.pi/4; line(9+7*math.cos(a),9+7*math.sin(a),3,1.6,i*45) end
	elseif kind=='photo' then
		local frame=line(9,9,16,14,0,3); frame.BackgroundTransparency=1; _stroke(frame,color,1.5)
		line(6,6,3,3,0,2); curve({{2,14},{6,10},{8,12},{12,8},{17,13}})
	elseif kind=='sound' then
		curve({{9,2},{4,6},{1,6},{1,12},{4,12},{9,16},{9,2}}); curve({{12,6},{14,9},{12,12}});curve({{14,3},{17,9},{14,15}})
	elseif kind=='music' then
		curve({{6,13},{6,5},{15,3},{15,11}});ring(4,13,4);ring(13,11,4)
	elseif kind=='save' then
		curve({{2,2},{13,2},{16,5},{16,16},{2,16},{2,2}});curve({{6,2},{6,7},{12,7},{12,2}});curve({{6,16},{6,11},{12,11},{12,16}})
	elseif kind=='import' or kind=='export' then
		curve({{2,12},{2,16},{16,16},{16,12}});line(9,7,1.7,11)
		if kind=='import' then curve({{5,8},{9,12},{13,8}}) else curve({{5,6},{9,2},{13,6}}) end
	elseif kind=='reset' then
		curve({{2.5,7,0,0,1,-3},{9,2.5,-3.5,0,3.6,0},{15.5,9,0,-3.6,0,3.6},{9,15.5,3.6,0,-2.6,0},{3,12,1,2}})
		line(2,5,1.6,6); line(4.5,7.25,6,1.6)
	elseif kind=='navbar' then
		local box=line(9,9,14,12,0,3)
		box.BackgroundTransparency=1; _stroke(box,color,1.5)
		line(5,9,2,8).Name='Edge'
	elseif kind=='focus' then
		for _,x in {2,16} do for _,y in {2,16} do
			line(x,y==2 and 4 or 14,1.6,5)
			line(x==2 and 4 or 14,y,5,1.6)
		end end
		ring(9,9,6)
	elseif kind=='layers' then
		curve({{1,6},{9,2},{17,6},{9,10},{1,6}})
		curve({{1,9},{9,13},{17,9}}); curve({{1,12},{9,16},{17,12}})
	elseif kind=='lock' then
		local shackle=line(9,5.5,7,7,0,3)
		shackle.BackgroundTransparency=1; _stroke(shackle,color,1.5)
		shackle.UICorner.BottomLeftRadius,shackle.UICorner.BottomRightRadius=UDim.new(),UDim.new()
		local body=line(9,12.5,12,7,0,2)
		body.BackgroundTransparency=1; _stroke(body,color,1.5)
		line(9,12.5,1.6,2.5)
	elseif kind=='add' then line(9,9,12,1.6);line(9,9,1.6,12)
	elseif kind == "bell" then
		local dome=line(9,8,11,11,0,5)
		dome.BackgroundTransparency=1
		dome.UICorner.BottomLeftRadius,dome.UICorner.BottomRightRadius=UDim.new(),UDim.new()
		_stroke(dome,color,1.5); line(9,14,15,1.5); line(9,17,4,1.5)
	elseif kind == "monitor" then
		local screen=line(9,7,16,11,0,2)
		screen.BackgroundTransparency=1; _stroke(screen,color,1.5)
		line(9,14,1.5,4); line(9,16,8,1.5)
	elseif kind == "keyboard" then
        local outline=line(9,9,17,12,0,3)
        outline.BackgroundTransparency=1; _stroke(outline,color,1.4)
        for _,y in ipairs({6,9}) do for x=4,14,5 do line(x,y,2,1.5) end end
        line(9,12,8,1.5)
    elseif kind == "edit" then
        line(10,8,14,4,-45); line(4,14,3,3,0,1); line(13,15,8,2)
    elseif kind == "dice" then
        local outline=line(9,9,16,16,0,4)
        outline.BackgroundTransparency=1; _stroke(outline,color,1.5)
        for _,i in ipairs({5,9,13}) do line(i,i,3,3,0,2) end
    elseif kind == "check" then
        line(5,11,7,2,45); line(12,9,12,2,-45)
    elseif kind == "orbit" then
		ring(9,9,11)
		curve({{3,9,0,0,-4,4},{1,14,-1,-1,3,3},{17,4,3,2,-1,-1},{15,4}})
		line(14,4,4,4,0,2)
	elseif kind == "prism" then
		local diamond = line(9,9,11,11,45,2)
		diamond.BackgroundTransparency = 1
		_stroke(diamond,color,2); line(9,9,5,5,45)
	elseif kind == "pulse" then
		for i,h in ipairs({5,11,18,9,4}) do line(4*i-3,9,2,h) end
	elseif kind == "spark" then
		line(9,9,18,2); line(9,9,2,18); line(9,9,13,2,45); line(9,9,13,2,-45)
	elseif kind == "close" then
		line(9,9,15,2,45); line(9,9,15,2,-45)
	elseif kind == "collapse" then
		line(9,9,13,2)
		local vertical = line(9,9,2,13)
		vertical.Visible = false
		return vertical
	elseif kind == "chevron" then
		line(6,9,9,2,40); line(12,9,9,2,-40)
	elseif kind == "search" then
		ring(7,7,10); line(14,14,7,2,45)
	elseif kind == "configs" then
        line(6,4,8,3); line(13,6,8,2); line(2,10,2,12); line(16,11,2,11); line(9,16,15,2); line(9,8,14,2)
    elseif kind == "code" then
        line(3,7,7,2,-45); line(3,11,7,2,45); line(9,9,15,2,-72); line(15,7,7,2,45); line(15,11,7,2,-45)
    elseif kind == "gear" then
		ring(9,9,12); ring(9,9,4)
		for i=0,7 do
			local angle = i * math.pi/4
			line(9+7.4*math.cos(angle),9+7.4*math.sin(angle),3.2,2.6,i*45)
		end
    elseif kind == "settings" then
		for i,at in ipairs({6,12,7}) do
			line(9,i*5-1,16,2); line(at,i*5-1,5,5,0,3)
		end
	elseif kind == "home" or kind == "house" then
		line(5,5,11,2,-38); line(13,5,11,2,38)
		line(3,12,2,9); line(15,12,2,9); line(9,16,14,2); line(9,14,3,6)
	else
		local tiles = {line(5,5,6,6,0,2),line(13,5,6,6,0,2),line(5,13,6,6,0,2),line(13,13,6,6,0,2)}
		local id = _icon(name)
		if id then
			local image = _makeIcon(root,id,18,color)
			local function refresh()
				for _,tile in ipairs(tiles) do tile.Visible = not image.IsLoaded end
			end
			image:GetPropertyChangedSignal("IsLoaded"):Connect(refresh)
			refresh()
		end
	end
	return root
end

-- Library:Notify({Title="Saved", Content="Your settings are ready.", Duration=4})
local notices = {}
local function arrangeNotices()
	local bottom = 12
	for i=#notices,1,-1 do
		local notice = notices[i]
		local height = notice.Size.Y.Offset
		if i<#notices and (#notices-i>=3 or bottom+height+12>_gui.AbsoluteSize.Y) then
			table.remove(notices,i)
			notice:Destroy()
		else
			local target = UDim2.new(1,-12,1,-bottom)
			if not notice.Parent or not moving() then
				notice.Position = target
			elseif notice.Position ~= target then
				tw(notice,0.2,{Position=target})
			end
			bottom += height+8
		end
	end
end
_gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(arrangeNotices)

function Lib:Notify(options)
	options = options or {}
	local confirm = type(options.OnYes)=='function' or type(options.OnNo)=='function'
	local duration = math.clamp(tonumber(options.Duration) or (confirm and 12 or 4),0.1,60)
	local fixed = typeof(options.Color)=='Color3'
	local accent = fixed and options.Color or T.ACCENT
	local height = confirm and 132 or 76
	local notice = Instance.new(confirm and 'Frame' or 'TextButton')
	notice.Name,notice.BackgroundColor3 = 'Notification',T.SURFACE
	notice.AnchorPoint,notice.Size = Vector2.one,UDim2.new(1,-24,0,height)
	notice.ZIndex,notice.ClipsDescendants = 10000,true
	Instance.new('UISizeConstraint',notice).MaxSize = Vector2.new(330,height)
	_corner(notice,11); _stroke(notice)
	local source = tostring(options.Icon or 'bell')
	local id = assetId(source)
	local icon = modernIcon(notice,id and 'bell' or source,14,accent)
	icon:SetAttribute('KeepColor',true)
	icon.Position = UDim2.fromOffset(14,13)
	if fixed then
		for _,part in icon:GetDescendants() do
			part:SetAttribute('FixedColor',part:IsA('UIStroke') and 'Color' or 'BackgroundColor3')
		end
	end
	if id then
		local image = Instance.new('ImageLabel',notice)
		image.Name,image.BackgroundTransparency,image.ScaleType = 'CustomIcon',1,Enum.ScaleType.Fit
		image.Position,image.Size = UDim2.fromOffset(10,9),UDim2.fromOffset(26,26)
		local function refresh() icon.Visible = not image.IsLoaded end
		image:GetPropertyChangedSignal('IsLoaded'):Connect(refresh)
		image.Image = 'rbxassetid://'..id
		refresh()
	end
	local function unstack()
		local index = table.find(notices,notice)
		if index then table.remove(notices,index); arrangeNotices() end
	end
	local closing = false
	local function dismiss(callback)
		if closing or not notice.Parent then return end
		closing = true
		unstack()
		if not moving() then
			notice:Destroy()
		else
			local exit = tw(notice,Lib:MotionInfo(0.15,Enum.EasingStyle.Quad,Enum.EasingDirection.In),{
				Position=UDim2.new(1,350,1,notice.Position.Y.Offset),BackgroundTransparency=0.5,
			})
			exit.Completed:Once(function() notice:Destroy() end)
		end
		if type(callback)=='function' then task.spawn(callback) end
	end
	if confirm then
		notice.Active = true
		local close = Instance.new('TextButton',notice)
		close.Name,close.Text,close.BackgroundTransparency = 'Close','',1
		close.Position,close.Size = UDim2.new(1,-48,0,0),UDim2.fromOffset(48,48)
		modernIcon(close,'close',15,T.TEXT_DIM)
		close.Activated:Connect(function() dismiss() end)
		for _,name in {'No','Yes'} do
			local yes = name=='Yes'
			local button = Instance.new('TextButton',notice)
			button.Name,button.Text,button.Font,button.TextSize = name,name,Enum.Font.GothamBold,14
			button.Position = yes and UDim2.new(0.5,4,0,72) or UDim2.fromOffset(12,72)
			button.Size = UDim2.new(0.5,-16,0,48)
			button.BackgroundColor3 = yes and accent or T.SURFACE2
			button.TextColor3 = T.TEXT
			if yes then
				local brightness = accent.R*0.299 + accent.G*0.587 + accent.B*0.114
				button.TextColor3 = brightness>0.5 and Color3.new() or Color3.new(1,1,1)
				if fixed then button:SetAttribute('FixedColor','BackgroundColor3') end
			end
			_corner(button,8)
			button.Activated:Connect(function() dismiss(options['On'..name]) end)
		end
	else
		notice.Text = ''
		modernIcon(notice,'close',0,T.TEXT_DIM).Position = UDim2.new(1,-29,0,13)
		notice.Activated:Connect(function() dismiss() end)
	end
	local function text(name,value,y,height,size,font,color)
		local label = Instance.new('TextLabel',notice)
		label.Name,label.Text,label.BackgroundTransparency = name,tostring(value),1
		label.Position,label.Size = UDim2.fromOffset(43,y),UDim2.new(1,-80,0,height)
		label.Font,label.TextColor3,label.TextXAlignment = font,color,Enum.TextXAlignment.Left
		_fixedText(label,size)
		return label
	end
	text('Title',options.Title or 'Arod',11,21,15,Enum.Font.GothamBold,T.TEXT)
	local body = text('Content',options.Content or '',33,34,13,Enum.Font.GothamMedium,T.TEXT_DIM)
	body.TextWrapped,body.TextYAlignment = true,Enum.TextYAlignment.Top
	local line = Instance.new('Frame',notice)
	line.Position,line.Size = UDim2.new(0,12,1,-4),UDim2.new(1,-24,0,2)
	line.Name,line.BackgroundColor3,line.BorderSizePixel = 'Progress',accent,0
	if fixed then line:SetAttribute('FixedColor','BackgroundColor3') end
	table.insert(notices,notice)
	arrangeNotices()
	notice.Parent = _gui
	notice.Destroying:Once(unstack)
	if moving() then
		local target = notice.Position
		local scale = Instance.new('UIScale',notice)
		scale.Scale = motionStyle=='Minimal' and 1 or 0.86
		notice.Position = UDim2.new(1,motionStyle=='Minimal' and 4 or 350,1,target.Y.Offset)
		tw(notice,math.min(0.24,duration*0.6),{Position=target})
		tw(scale,Lib:MotionInfo(0.32,Enum.EasingStyle.Back),{Scale=1})
		notice.BackgroundTransparency = 0.35
		twFast(notice,{BackgroundTransparency=0})
		tw(line,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Size=UDim2.fromOffset(0,2)})
	end
	task.delay(duration,dismiss)
	return notice
end

-- IsLoaded can change without a signal. Ignore results for a previous selection.
local imageRequests=setmetatable({},{__mode='k'})
local function iconImage(image,value,display)
    imageRequests[image]=value
    local remote=value:match('^https://')
    image.Image=remote and '' or value
    if value=='' or (not remote and image.IsLoaded) then
        if display then display(value~='') end
        return
    end
    task.defer(function()
        local uri=remote and resolveMedia(value,'Image') or (not remote and value)
        if not image.Parent or imageRequests[image]~=value then return end
        if not uri then if display then display(false) end; return end
        image.Image=uri
        if not display then return end
        local loaded=false
        local ok=pcall(function()
            -- A hidden preview can keep PreloadAsync waiting even after the file has loaded.
            if ContentProvider:GetAssetFetchStatus(uri)==Enum.AssetFetchStatus.Success then loaded=true; return end
            ContentProvider:PreloadAsync({uri},function(_,status)
                loaded=status==Enum.AssetFetchStatus.Success
            end)
        end)
        if image.Parent and imageRequests[image]==value and image.Image==uri then display(image.IsLoaded or (ok and loaded)) end
    end)
end

-- The launcher stays image-only. Saved icon tiles keep their labels while loading.
function Lib:SetReopenIcon(button: TextButton | ImageButton, value: string?)
    local old = button:FindFirstChild("ReopenIcon")
    if old then old:Destroy() end
    local name = (value or ""):lower():match("^%s*(.-)%s*$")
    local id = mediaId(value,'Image')
    local uri = id and (id:match('^%d+$') and 'rbxassetid://'..id or id) or ''
    local named = table.find(customIcons,name) or name=='house' or name=='random'
    local caption = if button:IsA('TextButton') then button else nil
    if caption then caption.TextTransparency = 0
    elseif not named then name='orbit' end
    if id and caption then
        local image = Instance.new("ImageLabel")
        image.Name, image.BackgroundTransparency = "ReopenIcon", 1
        image.Size, image.Position = UDim2.new(1,-12,1,-12), UDim2.fromOffset(6,6)
        image.ScaleType = Enum.ScaleType.Fit
        image.Parent = button
        iconImage(image,uri,function(loaded)
            caption.TextTransparency = loaded and 1 or 0
        end)
    elseif named or not caption then
        local symbol = modernIcon(button,name,0,T.ACCENT)
        symbol.Name = "ReopenIcon"
        symbol.AnchorPoint, symbol.Position = Vector2.new(0.5,0.5), UDim2.fromScale(0.5,0.5)
        Instance.new("UIScale",symbol).Scale = 1.65
        if caption then caption.TextTransparency = 1
        else
            symbol:SetAttribute('KeepColor',true)
            iconImage(button,uri,function(loaded)
                if symbol.Parent then symbol.Visible=not loaded end
            end)
        end
    end
end

local function switchTrack(row, initial)
	local track = Instance.new('Frame',row)
	track.Name,track.Size = 'SwitchTrack',UDim2.fromOffset(38,20)
	track.AnchorPoint,track.Position = Vector2.new(1,0.5),UDim2.new(1,-11,0.5,0)
	track.ZIndex = row.ZIndex+1
	_corner(track,10)
	local thumb = Instance.new('Frame',track)
	thumb.Name,thumb.Size = 'Thumb',UDim2.fromOffset(14,14)
	thumb.AnchorPoint,thumb.ZIndex = Vector2.new(0.5,0.5),track.ZIndex+1
	_corner(thumb,7)
	local function paint(on,animate)
		local fill = on and T.ACCENT or T.BORDER
		local ink = on and T.BG or T.TEXT
		local position = UDim2.new(on and 1 or 0,on and -10 or 10,0.5,0)
		if animate then
			twFast(track,{BackgroundColor3=fill})
			twMed(thumb,{BackgroundColor3=ink,Position=position})
		else
			track.BackgroundColor3,thumb.BackgroundColor3,thumb.Position = fill,ink,position
		end
	end
	paint(initial,false)
	return paint
end

-- Share one overlay across rows, and track the pointer only while a hint is open.
local tooltip, owner, follow
local guiService = game:GetService('GuiService')
local function fadeTip(alpha)
	local info=TweenInfo.new(moving() and .4/speed or 0,Enum.EasingStyle.Sine,Enum.EasingDirection.Out)
	tw(tooltip.UIStroke,info,{Transparency=alpha})
	return tw(tooltip,info,{BackgroundTransparency=alpha,TextTransparency=alpha})
end
local function hideTooltip(row)
	if not owner or (row and owner~=row) then return end
	owner=nil
	follow:Disconnect(); follow=nil
	if not tooltip.Parent then return end
	local fade=fadeTip(1)
	local function finish()
		if not owner and tooltip.Parent then tooltip.Visible=false end
	end
	if not moving() then finish() else fade.Completed:Once(finish) end
end
local function tooltipFollow()
	local node=owner
	while node and node~=_gui do
		if node:IsA('GuiObject') and (not node.Visible or not node.Interactable) then hideTooltip(); return end
		node=node.Parent
	end
	if not node or not _gui.Enabled then hideTooltip(); return end
	local mouse=UIS:GetMouseLocation()
	if not _gui.IgnoreGuiInset then mouse-=guiService:GetGuiInset() end
	if guiService.SelectedObject==owner then mouse=owner.AbsolutePosition+owner.AbsoluteSize/2 end
	local bounds, size=_gui.AbsoluteSize,tooltip.AbsoluteSize
	local x,y=mouse.X+20,mouse.Y+30
	if x+size.X>bounds.X-4 then x=mouse.X-size.X-12 end
	if y+size.Y>bounds.Y-4 then y=mouse.Y-size.Y-12 end
	tooltip.Position=UDim2.fromOffset(math.max(4,x),math.max(4,y))
end
local function showTooltip(row,text)
	if type(text)~='string' or text=='' or not row.Parent then return end
	if not tooltip then
		tooltip=Instance.new('TextLabel')
		tooltip.Name,tooltip.ZIndex,tooltip.Visible='ToolTip',10001,false
		tooltip.Font,tooltip.TextSize,tooltip.TextWrapped=Enum.Font.GothamMedium,13,true
		tooltip.BackgroundColor3,tooltip.TextColor3=T.SURFACE,T.TEXT
		tooltip.BackgroundTransparency,tooltip.TextTransparency=1,1
		tooltip:SetAttribute('PreviewFont',true)
		_corner(tooltip,7); _stroke(tooltip)
		tooltip.UIStroke.Transparency=1
		tooltip.Parent=_gui
	end
	local width=math.clamp(_gui.AbsoluteSize.X-40,1,280)
	local bounds=TextService:GetTextSize(text,13,Enum.Font.GothamMedium,Vector2.new(width,10000))
	tooltip.Size=UDim2.fromOffset(math.min(width,bounds.X)+20,math.min(math.max(14,_gui.AbsoluteSize.Y-22),bounds.Y)+14)
	tooltip.Text,tooltip.Visible,owner=text,true,row
	if not follow then follow=RunService.RenderStepped:Connect(tooltipFollow) end
	tooltipFollow()
	if owner==row then fadeTip(.2) end
end
local function bindTooltip(row,text)
	if type(text)~='string' or text=='' then return end
	local function enter() showTooltip(row,text) end
	local function leave() hideTooltip(row) end
	row.MouseEnter:Connect(enter)
	row.MouseLeave:Connect(leave)
	row.SelectionGained:Connect(enter)
	row.SelectionLost:Connect(leave)
	row.Destroying:Once(leave)
end
local blurTip=UIS.WindowFocusReleased:Connect(function() hideTooltip() end)
_gui.Destroying:Once(function()
	blurTip:Disconnect()
	if follow then follow:Disconnect(); follow=nil end
	owner=nil
end)

local function collapseArrow(parent)
	local arrow=_makeIcon(parent,'rbxassetid://6031094670',20,T.TEXT)
	arrow.Name,arrow.ZIndex,arrow.Rotation='Arrow',parent.ZIndex+1,90
	arrow.AnchorPoint,arrow.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
	local fallback=modernIcon(arrow,'chevron',1,T.TEXT)
	fallback.Rotation=-90
	iconImage(arrow,arrow.Image,function(loaded) fallback.Visible=not loaded end)
	return arrow
end

local function buildSection(parent,name,caption,order,target)
	local group=Instance.new('Frame')
	group.Name,group.LayoutOrder,group.BackgroundTransparency=name,order,1
	group.Size,group.Parent=UDim2.new(1,0,0,30),parent
	local heading=Instance.new('TextButton',group)
	heading.Name,heading.Text,heading.BackgroundTransparency='Heading',caption,1
	heading.Size,heading.Font,heading.TextSize=UDim2.new(1,0,0,30),Enum.Font.GothamBold,11
	heading.TextXAlignment,heading.TextColor3,heading.TextTruncate=Enum.TextXAlignment.Left,T.TEXT_DIM,Enum.TextTruncate.AtEnd
	local pad=Instance.new('UIPadding',heading)
	pad.PaddingLeft,pad.PaddingRight=UDim.new(0,4),UDim.new(0,32)
	local arrow=collapseArrow(heading)
	arrow.Position=UDim2.new(1,16,.5,0)
	local rows=Instance.new('Frame',group)
	rows.Name,rows.Position,rows.Size,rows.BackgroundTransparency='Rows',UDim2.fromOffset(0,30),UDim2.new(1,0,0,0),1
	local layout=Instance.new('UIListLayout',rows)
	layout.SortOrder=Enum.SortOrder.LayoutOrder
	if target then layout.Padding=UDim.new(0,5) end
	local section={Rows=rows}
	local collapsed,resize=false,nil
	local function fit(animate)
		local height=layout.AbsoluteContentSize.Y
		rows.Size=UDim2.new(1,0,0,height)
		local goal=UDim2.new(1,0,0,30+(collapsed and 0 or height))
		if resize then resize:Cancel(); resize=nil end
		local function settle()
			rows.Visible=not collapsed
			group.ClipsDescendants=collapsed
		end
		if not animate or not moving() then group.Size=goal; settle(); return end
		group.ClipsDescendants=true
		local tween=tw(group,TweenInfo.new(.5/speed,Enum.EasingStyle.Quint,Enum.EasingDirection.Out),{Size=goal})
		resize=tween
		tween.Completed:Once(function()
			if resize==tween and group.Parent then resize=nil; settle() end
		end)
	end
	function section:SetCollapsed(value,instant)
		if collapsed==value and not (instant and resize) then return end
		collapsed=value
		rows.Interactable=not value
		if not value then rows.Visible=true end
		local info=TweenInfo.new(not instant and moving() and .5/speed or 0,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
		tw(arrow,info,{Rotation=value and 270 or 90})
		fit(not instant)
	end
	if target then
		function section:AddToggle(label,help,default,callback,icon)
			local control=target:Toggle(label,default,callback,icon)
			control.Row:SetAttribute('Panel',true)
			control.Row.Parent=rows
			bindTooltip(control.Row,help)
			return control
		end
	end
	local function toggleSection() section:SetCollapsed(not collapsed) end
	heading.Activated:Connect(toggleSection)
	layout:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
		if not collapsed and rows.Size.Y.Offset~=layout.AbsoluteContentSize.Y then fit(false) end
	end)
	sections[group]=section
	group.Destroying:Once(function() sections[group]=nil end)
	return section
end

Lib.UI = {Icon=modernIcon, IconImage=iconImage, Tint=tintIcon, Switch=switchTrack, Slider=bindSlider, AssetId=assetId, Colors=T, Tween=tw, Curve=curveFor,
	Section=buildSection, RevealSection=revealSection, Tooltip=bindTooltip,
	WebMedia=webMedia, Artwork=artwork, MediaId=mediaId, ResolveMedia=resolveMedia, VideoLoop=videoLoop, CanCopy=type(env.setclipboard)=='function', Copy=copyText,
	SearchItems=_searchItems, SearchFilter=_searchFilter}

local function fieldRow(parent, order, title, icon, width, track, isKey, modern)
    local row = Instance.new("Frame")
    row.Name = isKey and "Keybind" or "TextField"
    row.LayoutOrder, row.BackgroundColor3, row.Parent = order, T.SURFACE, parent
    _corner(row, 9); _stroke(row)
    local symbol = modernIcon(row, icon or (isKey and "keyboard" or "edit"), 10, T.TEXT)
    local label = Instance.new("TextLabel",row)
    label.BackgroundTransparency, label.TextColor3 = 1, T.TEXT
    label.Text, label.Font = title, Enum.Font.GothamMedium
    label.TextXAlignment = Enum.TextXAlignment.Left
    local field = Instance.new(isKey and "TextButton" or "Frame", row)
    field.Name,field.BackgroundColor3 = isKey and "Bind" or "Field", T.BG
    _corner(field,8); _stroke(field)
    local clear = Instance.new("TextButton",row)
    clear.Name,clear.Text,clear.AutoButtonColor = "Clear","",false
    clear.Size,clear.BackgroundColor3 = UDim2.fromOffset(32,32),T.SURFACE2
    _corner(clear,7)
    modernIcon(clear,"close",7,T.TEXT)
    clear.MouseEnter:Connect(function() twFast(clear,{BackgroundColor3=T.ACCENT}) end)
    clear.MouseLeave:Connect(function() twFast(clear,{BackgroundColor3=T.SURFACE2}) end)
    track(function(w)
        local space=width(w)
        local stacked=space<295
        local fw=stacked and space-56 or (isKey and 106 or math.floor(space*0.51))
        local lw=stacked and space-44 or space-fw-90
        local h=math.max(20,math.ceil(_fitLabel(label,lw,_STEPS.row)))
        local height=stacked and h+48 or math.max(actionHeight(46),h+12)
        local y=stacked and h+8 or math.floor((height-32)/2)
        row.Size=UDim2.new(1,0,0,height)
        symbol.Position=UDim2.fromOffset(10,stacked and 5 or math.floor(height/2)-9)
        label.Position=UDim2.fromOffset(35,stacked and 4 or math.floor((height-h)/2))
        label.Size=UDim2.fromOffset(lw,h)
        field.Size=UDim2.fromOffset(math.max(34,fw),32)
        field.Position=UDim2.new(1,-fw-48,0,y)
        clear.Position=UDim2.new(1,-40,0,y)
    end)
    return row,field,clear
end

local function textField(row,field,clear,default,placeholder,callback)
    field.ClipsDescendants=true
    local box=Instance.new("TextBox",field)
    box.ClipsDescendants=true
    box.TextTruncate=Enum.TextTruncate.AtEnd
    box.Focused:Connect(function() box.TextTruncate=Enum.TextTruncate.None end)
    box.FocusLost:Connect(function() box.TextTruncate=Enum.TextTruncate.AtEnd end)
    box.Name,box.BackgroundTransparency="Input",1
    box.Size,box.Position=UDim2.new(1,-18,1,0),UDim2.fromOffset(9,0)
    box.Font,box.TextSize,box.TextColor3=Enum.Font.GothamMedium,13,T.TEXT
    box.TextXAlignment,box.ClearTextOnFocus=Enum.TextXAlignment.Left,false
    box.PlaceholderText,box.PlaceholderColor3=placeholder or "Type here",T.TEXT_DIM
    box.Text=default or ""
    local stroke=field:FindFirstChildOfClass("UIStroke")
    local committed=box.Text
    local function commit()
        if committed==box.Text then return end
        committed=box.Text
        if callback then pcall(callback,committed) end
    end
    box.Focused:Connect(function()
        twFast(field,{BackgroundColor3=T.SURFACE2}); stroke.Color=T.ACCENT
    end)
    box.FocusLost:Connect(function(_,input)
        twFast(field,{BackgroundColor3=T.BG}); stroke.Color=T.BORDER
        if input and input.KeyCode==Enum.KeyCode.Escape then box.Text=committed; return end
        commit()
    end)
    clear.Activated:Connect(function() box.Text=""; commit() end)
    local ref={Box=box}
    function ref:Get() return box.Text end
    function ref:Set(v) committed=v or ""; box.Text=committed end
    return ref
end

local cancelCapture
local function keyField(row,field,clear,default,callback)
    local bound,conn=default,nil
    field.AutoButtonColor=false
    field.Font,field.TextColor3,field.TextScaled=Enum.Font.GothamBold,T.TEXT,true
    local limits=Instance.new("UITextSizeConstraint",field)
    limits.MinTextSize,limits.MaxTextSize=9,13
    local pad=Instance.new("UIPadding",field)
    pad.PaddingLeft,pad.PaddingRight=UDim.new(0,5),UDim.new(0,5)
    local stroke=field:FindFirstChildOfClass("UIStroke")
    local function stop()
        if conn then conn:Disconnect(); conn=nil end
        if cancelCapture==stop then cancelCapture=nil end
        field.Text=bound and bound.Name or "Unbound"
        field.TextColor3,stroke.Color=T.TEXT,T.BORDER
    end
    local function choose(key)
        bound=key; stop()
        if callback then pcall(callback,bound) end
    end
    field.Activated:Connect(function()
        if conn then stop(); return end
        if cancelCapture then cancelCapture() end
        cancelCapture=stop
        field.Text,field.TextColor3,stroke.Color="Press key",T.ACCENT,T.ACCENT
        conn=UIS.InputBegan:Connect(function(input,processed)
            if input.UserInputType~=Enum.UserInputType.Keyboard then stop(); return end
            if input.KeyCode==Enum.KeyCode.Escape then stop(); return end
            if not processed and input.KeyCode~=Enum.KeyCode.Unknown then choose(input.KeyCode) end
        end)
    end)
    clear.Activated:Connect(function() choose(nil) end)
    row.Destroying:Connect(stop)
    stop()
    local ref={_keybind=true}
    function ref:Get() return bound end
    function ref:Set(v) bound=v; stop() end
    return ref
end

-- Only the display layer contains RichText. The TextBox always holds plain JSON.
local function colorJSON(text, light)
	local out, i, n = {}, 1, #text
	local function emit(first, last, color)
		local token = text:sub(first,last):gsub('&','&amp;'):gsub('<','&lt;'):gsub('>','&gt;')
		if color then token = '<font color="'..color..'">'..token..'</font>' end
		out[#out+1] = token
	end
	while i <= n do
		local start, c, color = i, text:sub(i,i), nil
		if c == '"' then
			i += 1
			while i <= n do
				local v = text:sub(i,i)
				i += 1
				if v == '\\' then i += 1
				elseif v == '"' or v == '\n' then break end
			end
			local nextChar = text:find('%S',i)
			local key=nextChar and text:sub(nextChar,nextChar)==':'
			color = key and (light and '#165594' or '#8ED5FF') or (light and '#16623B' or '#ACE5AC')
		elseif c:match('[%d%-]') then
			local _, last = text:find('^[%d%.%+eE%-]+',i)
			i = (last or i)+1
			color = light and '#8D4300' or '#FFC17D'
		elseif c:match('%a') then
			local _, last = text:find('^%a+',i)
			i = last+1
			local word = text:sub(start,last)
			local literal=word=='true' or word=='false' or word=='null'
			color = literal and (light and '#67349C' or '#D7A7FF') or (light and '#A52234' or '#FF8995')
		else
			i += 1
		end
		emit(start,i-1,color)
	end
	return table.concat(out)
end

local function windowArgs(styleOrIcon: string?, iconOrOptions: any)
	local style = string.lower(styleOrIcon or "")
	if style == 'modern' and type(iconOrOptions)=='table' and iconOrOptions.hideOnClose then
		return true, iconOrOptions.icon, iconOrOptions
	end
	if type(iconOrOptions) ~= "table" and (style == "modern" or style == "minimize") then
		return style == "modern", iconOrOptions, nil
	end
	return false, styleOrIcon, iconOrOptions
end

-- Draw the satellite outside both fading groups. Only the trail moves, never the text layout.
local function orbitFlight(anchor, title, hide)
	local badge = anchor.AbsolutePosition + anchor.AbsoluteSize*.5 - _gui.AbsolutePosition
	local radius = anchor.AbsoluteSize.X*.46
	local lift = math.min(64,(title-badge).Magnitude*.22)
	if math.min(badge.Y,title.Y)<lift+12 then lift=-lift end
	local function point(t)
		local bend = Vector2.new(0,-4*lift*t*(1-t))
		if hide then return title:Lerp(badge,t)+bend end
		local angle = math.rad(-35-130*math.min(1,t/.25))
		local rim = badge + Vector2.new(math.cos(angle),math.sin(angle))*radius
		if t<.25 then return rim end
		t=(t-.25)/.75
		return rim:Lerp(title,t)+Vector2.new(0,-4*lift*t*(1-t))
	end
	local layer=Instance.new('Frame')
	layer.Name,layer.Size,layer.BackgroundTransparency='OrbitFlight',UDim2.fromScale(1,1),1
	layer.Interactable,layer.ZIndex=false,9001
	local function shape(name,w,h,color,z)
		local part=Instance.new('Frame',layer)
		part.Name,part.Size,part.AnchorPoint=name,UDim2.fromOffset(w,h),Vector2.new(.5,.5)
		part.BackgroundColor3,part.BorderSizePixel,part.ZIndex=color,0,z
		_corner(part,99)
		return part
	end
	local trail={}
	for i=1,8 do trail[i]=shape('Trail',1,2,T.ACCENT,1) end
	local head=shape('Satellite',7,7,T.ACCENT:Lerp(Color3.new(1,1,1),.85),2)
	_stroke(head,T.ACCENT,2)
	local ring=shape('Ripple',1,1,T.ACCENT,1)
	ring.BackgroundTransparency=1
	_stroke(ring,T.ACCENT,1.6)
	local progress=Instance.new('NumberValue',layer)
	local function draw(t)
		local u=math.min(1,t/.76)
		local p=point(u)
		head.Position=UDim2.fromOffset(p.X,p.Y)
		local fade=math.clamp((t-.76)/.24,0,1)
		head.BackgroundTransparency,head.UIStroke.Transparency=fade,fade
		local diameter=10+fade*(hide and 58 or 32)
		ring.Position,ring.Size=head.Position,UDim2.fromOffset(diameter,diameter)
		ring.UIStroke.Transparency=if fade>0 then fade else 1
		for i,line in trail do
			local q=point(math.clamp((t-i*.023)/.76,0,1))
			local delta=p-q
			line.Visible=delta.Magnitude>.5
			line.Position=UDim2.fromOffset((p.X+q.X)/2,(p.Y+q.Y)/2)
			line.Rotation=math.deg(math.atan2(delta.Y,delta.X))
			line.Size=UDim2.fromOffset(delta.Magnitude+1,if i<4 then 3 else 2)
			line.BackgroundTransparency=math.min(1,i*.105+fade)
			p=q
		end
	end
	draw(0)
	layer.Parent=_gui
	progress.Changed:Connect(draw)
	local flight=tw(progress,Lib:MotionInfo(hide and .32 or .44,Enum.EasingStyle.Linear),{Value=1})
	flight.Completed:Once(function() layer:Destroy() end)
	return flight
end

local function addSettings(window, winData)
	local panel = window:CreateFolder('Settings', 'gear', true)
	local caption = panel.Footer.Profile
	caption.Text, caption.TextColor3, caption.Font = 'Settings', T.TEXT, Enum.Font.GothamMedium
	_fixedText(caption, 13)
	panel.Theme = panel:ThemePicker('Theme', 'palette')
	winData.motionToggle = panel:Toggle('Animations', motionEnabled, function(enabled)
		motionEnabled = enabled
		refreshMotionSettings()
		finishIfReduced()
	end)
	winData.speedSlider = panel:Slider('Animation speed (%)', 50, 200, math.round(speed * 100), function(percent)
		speed = percent / 100
		refreshMotionSettings()
	end)
	panel:Dropdown('Navigation', {'Left', 'Right', 'Top', 'Bottom'}, function(position)
		window:SetNavbarPosition(position)
	end):Set('Left')
	return panel
end

type WindowOptions = {Title: string?, Icon: string?, Settings: boolean?}

-- The table form creates a Modern window. Keep the positional API for existing projects.
function Lib:CreateWindow(title: string | WindowOptions, styleOrIcon: string?, iconOrOptions: any?)
	local withSettings = false
	if type(title) == 'table' then
		local options = title
		assert(options.Title == nil or type(options.Title) == 'string', 'Title must be a string')
		assert(options.Icon == nil or type(options.Icon) == 'string', 'Icon must be a string')
		assert(options.Settings == nil or type(options.Settings) == 'boolean', 'Settings must be a boolean')
		withSettings = options.Settings == true
		title, styleOrIcon, iconOrOptions = options.Title or 'Arod', 'Modern', options.Icon or 'orbit'
	end
	local modern, titleIcon, _opts = windowArgs(styleOrIcon, iconOrOptions)
	local reusable = modern and _opts and _opts.hideOnClose
	local titleH = modern and 46 or T.TITLE_H
	local compactH=27
	local compactRight=56 -- two 25 px actions and their spacing
	local collapsed=false
	local fullSize
	local function motion(obj, props)
		if not moving() then
			for k,v in pairs(props) do obj[k] = v end
		else twMed(obj,props) end
	end
	local edge, horizontal, barHeight = 'Left', false, 52
	local folded=false
	local function sidebarWidth(w)
		if folded and not horizontal then return 64 end
		return modern and not horizontal and math.clamp(math.floor(w * 0.29), 96, 166) or 0
	end
	-- w: the width it has at the moment; top: where its top edge is (or is sliding to), for how tall it can be;
	-- fits: what has to fit its text again when the width changes (see track);
	-- title, items: what the search knows of it (see findable), hidden: it is not listed by the search;
	-- closers: what lets go when it is closed. The search window also sets hidden and onClose in _opts.
	local winData: {[string]: any} = {
		shown = false, modern = modern, w = modern and 600 or WIN_W, top = WIN_Y, fits = {}, closers = {}, closed = false,
		title = title or "Window", items = {}, hidden = _opts ~= nil and _opts.hidden == true,
	}
	table.insert(_windows, winData)

	-- Everything whose text depends on the width of the window (the rows, the title) adds a fit(w) here: it runs at
	-- once, and again each time the window is given another width.
	local function track(fit: (number) -> ())
		table.insert(winData.fits, fit)
		fit(winData.w)
	end
	-- a row is as wide as the window minus the padding of its scroll area
	local function rowWidth(w: number): number
		return w - sidebarWidth(w) - (modern and 16 or 0) - _SCROLL_PAD * 2
	end

	_zTop += 1   -- a newer window is in front of the older ones
	-- Fading one group keeps the layout and text at their final size throughout the slide.
	local frame = if reusable then Instance.new('CanvasGroup') else Instance.new('Frame')
	if reusable then
		frame.Name = 'Frame'
		frame:SetAttribute('HideOnClose',true)
	end
	frame.Size             = UDim2.new(0, WIN_W, 0, 100)
	frame.Position         = UDim2.new(0, WIN_MAR, 0, WIN_Y)
	frame.BackgroundColor3 = T.BG
	frame.BackgroundTransparency = 0.055
	frame.ClipsDescendants = true
	frame.Active           = true
	frame.Visible          = false
	frame.ZIndex           = _zTop
	frame.Parent           = _gui
	_corner(frame, modern and 15 or 10)
	_stroke(frame)

	winData.frame = frame

	local titleBar: Frame = Instance.new("Frame")
	titleBar.Name             = "TitleBar"
	titleBar.Size             = UDim2.new(1, 0, 0, titleH)
	if modern then titleBar.BackgroundTransparency = 1 end
	titleBar.BackgroundColor3 = T.BG
	titleBar.BorderSizePixel  = 0
	titleBar.ZIndex           = 11
	titleBar.Active           = true
	titleBar.Parent           = frame
	if not modern then _accentLine(titleBar) end
	-- how the search jumps to this window: its title bar flashes (a window is not scrolled to)
	winData.entry = { window = true, row = titleBar, rest = "BG" }

	local titleGraphic, titleTextX
	local function setTitleIcon(name)
		if titleGraphic then titleGraphic:Destroy(); titleGraphic = nil end
		if reusable and name=='' then name=titleIcon or '' end
		titleTextX = 10
		local custom = customName(name)
		local id = mediaId(name,'Image')
        if id then
            titleGraphic = _makeIcon(titleBar, '', 20, Color3.new(1,1,1))
            iconImage(titleGraphic,id:match('^%d+$') and 'rbxassetid://'..id or id)
            titleGraphic.Name = 'CustomImage'
            titleGraphic.Position = UDim2.new(0,modern and 14 or 6,0.5,-10)
            titleGraphic.ZIndex = 12
            titleTextX = modern and 44 or 30
        elseif name == '' then return
		elseif modern or custom then
			titleGraphic = modernIcon(titleBar,custom or name,modern and 16 or 8,T.ACCENT)
			if reusable and name=='orbit' then titleGraphic:SetAttribute('KeepColor',true) end
			titleTextX = modern and 44 or 30
		else
			local iconId = _icon(name)
			if not iconId then return end
			titleGraphic = _makeIcon(titleBar,iconId,16,T.ACCENT)
			titleGraphic.Position = UDim2.new(0,8,0.5,-8)
			titleGraphic.ZIndex = 12
			titleTextX = 30
		end
	end
	setTitleIcon(titleIcon)

	local titleLbl: TextLabel = Instance.new("TextLabel")
	titleLbl.Size             = UDim2.new(1, -(titleTextX + 64), 1, -4)
	titleLbl.Position         = UDim2.new(0, titleTextX, 0, 2)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text             = modern and winData.title or string.upper(winData.title)
	titleLbl.Font             = Enum.Font.GothamBold
	titleLbl.TextColor3       = T.TEXT
	titleLbl.TextXAlignment   = Enum.TextXAlignment.Left
	titleLbl.ZIndex           = 12
	titleLbl.Parent           = titleBar
	-- the title cannot make its bar taller: it takes the biggest size that fits on one line, then two smaller lines
	local function fitTitle(w: number)
		local small=modern and titleBar.Size.Y.Offset==compactH
		if modern and titleGraphic then
			local image=titleGraphic:IsA('ImageLabel')
			local x=if small then (image and 6 or 7) else (image and 14 or 16)
			titleGraphic.Position=UDim2.new(0,x,.5,image and -10 or -9)
		end
		if small then
			local left=titleGraphic and 29 or 12
			titleLbl.Position,titleLbl.Size=UDim2.fromOffset(left,2),UDim2.new(1,-left-compactRight,1,-4)
			return
		end
		titleLbl.Position = UDim2.new(0,titleTextX,0,2)
		titleLbl.Size = UDim2.new(1,-titleTextX-64,1,-4)
		if modern then
			titleLbl.Size = UDim2.new(1,-titleTextX-88,1,-4)
			_fixedText(titleLbl,18)
		else _fitLabel(titleLbl, w - (titleTextX + 64), _STEPS.title) end
	end
	track(fitTitle)

	local closeBtn: TextButton = Instance.new("TextButton")
	closeBtn.Size               = UDim2.new(0, 24, 0, 24)
	closeBtn.AnchorPoint        = Vector2.new(1, 0.5)
	closeBtn.Position           = UDim2.new(1, -6, 0.5, 0)
	closeBtn.Text               = ""
	closeBtn.BackgroundColor3   = T.SURFACE2
	closeBtn.ZIndex             = 12
	closeBtn.Parent             = titleBar
	_corner(closeBtn, 8)

	local closeIconId = _icon("x")
	if modern then
		closeBtn.Name = "Close"
		closeBtn.Size, closeBtn.Position = UDim2.fromOffset(32,32), UDim2.new(1,-9,0.5,0)
		local cross=modernIcon(closeBtn,"close",7,T.TEXT)
		cross.AnchorPoint,cross.Position=Vector2.new(.5,.5),UDim2.fromScale(.5,.5)
	elseif closeIconId then
		local img = _makeIcon(closeBtn, closeIconId, 14, T.TEXT_DIM)
		img.Position = UDim2.new(0.5, -7, 0.5, -7)
		img.ZIndex   = closeBtn.ZIndex + 1
	else
		closeBtn.Text = "✕"
		closeBtn.TextScaled = true
		closeBtn.Font = Enum.Font.GothamBold
		closeBtn.TextColor3 = T.TEXT_DIM
	end

	closeBtn.MouseEnter:Connect(function()
		twFast(closeBtn, { BackgroundColor3 = T.ACCENT })
		if closeBtn:FindFirstChildOfClass("ImageLabel") then
			twFast(closeBtn:FindFirstChildOfClass("ImageLabel"), { ImageColor3 = T.TEXT })
		else
			closeBtn.TextColor3 = T.TEXT
		end
	end)
	closeBtn.MouseLeave:Connect(function()
		twFast(closeBtn, { BackgroundColor3 = T.SURFACE2 })
		if closeBtn:FindFirstChildOfClass("ImageLabel") then
			twFast(closeBtn:FindFirstChildOfClass("ImageLabel"), { ImageColor3 = T.TEXT_DIM })
		else
			closeBtn.TextColor3 = T.TEXT_DIM
		end
	end)
	local slide = UDim2.fromOffset(0,12)
	local transition, restPosition, flight
	local closing = false
	local restingTransparency = 0
	local function settle(completed)
		if not transition or (completed and transition~=completed) then return end
		local active = transition
		transition = nil
		if not completed then active:Cancel() end
		if closing then frame.Visible = false end
		frame.Position, frame.GroupTransparency = restPosition, restingTransparency
		closing = false
	end
	local function animateWindow(hide)
		if flight then flight:Cancel(); flight=nil end
		if not reusable or not moving() then
			settle()
			frame.Visible = not hide
			return
		end
		if not transition then restPosition = frame.Position end
		if _opts.motionAnchor then
			local anchor=_opts.motionAnchor(hide)
			if anchor and anchor.Parent then
				local title=Vector2.new(restPosition.X.Offset+25,restPosition.Y.Offset+titleH/2)
				flight=orbitFlight(anchor,title,hide)
			end
		end
		closing = hide
		local timing, goal
		if hide then
			timing = Lib:MotionInfo(.18,Enum.EasingStyle.Quad,Enum.EasingDirection.In)
			goal = {Position=restPosition+slide,GroupTransparency=1}
		else
			frame.Position, frame.GroupTransparency = restPosition + slide, 1
			frame.Visible = true
			timing = Lib:MotionInfo(.28,Enum.EasingStyle.Cubic)
			goal = {Position=restPosition,GroupTransparency=restingTransparency}
		end
		local tween = tw(frame,timing,goal)
		transition = tween
		-- Motion opt-out finishes pending properties after cancelling their tweens.
		tween.Completed:Once(function() task.defer(settle,tween) end)
	end
	local function requestClose()
		if winData.closed or closing then return end
		if frame:GetAttribute('HideOnClose') then
			if not frame.Visible then return end
			if winData.closeList then winData.closeList() end
			animateWindow(true)
			return
		end
		if winData.screenConn then winData.screenConn:Disconnect() end
		winData.closed = true
		for _, fn in ipairs(winData.closers) do pcall(fn) end   -- a search box in it stops listening
		frame:Destroy()
		for i, w in ipairs(_windows) do
			if w == winData then
				table.remove(_windows, i)
				break
			end
		end
		_reposition()
		_searchChanged()   -- what it held cannot be found any more
		if _opts and _opts.onClose then pcall(_opts.onClose) end
	end
	closeBtn.Activated:Connect(requestClose)

	local colBtn: TextButton = Instance.new("TextButton")
	colBtn.Size               = UDim2.new(0, 24, 0, 24)
	colBtn.AnchorPoint        = Vector2.new(1, 0.5)
	colBtn.Position           = UDim2.new(1, -34, 0.5, 0)
	colBtn.Text               = ""
	colBtn.BackgroundColor3   = T.SURFACE2
	colBtn.ZIndex             = 12
	colBtn.Parent             = titleBar
	_corner(colBtn, 8)

	local colImage
	if modern then
		colBtn.Name = "Collapse"
		colBtn.Size, colBtn.Position = UDim2.fromOffset(32,32), UDim2.new(1,-46,0.5,0)
		colImage=collapseArrow(colBtn)
	else
		colImage = _makeIcon(colBtn, _icon("minus") or "", 14, T.TEXT_DIM)
		colImage.Position = UDim2.new(0.5, -7, 0.5, -7)
		colImage.ZIndex   = colBtn.ZIndex + 1
	end

	colBtn.MouseEnter:Connect(function()
		twFast(colBtn, { BackgroundColor3 = T.ACCENT })
		if colImage then twFast(colImage, { ImageColor3 = T.TEXT }) end
	end)
	colBtn.MouseLeave:Connect(function()
		twFast(colBtn, { BackgroundColor3 = T.SURFACE2 })
		if colImage then twFast(colImage, { ImageColor3 = modern and collapsed and T.TEXT or T.TEXT_DIM }) end
	end)

	local scroll: ScrollingFrame = Instance.new("ScrollingFrame")
	scroll.Size                   = UDim2.new(1, 0, 1, -T.TITLE_H)
	scroll.Position               = UDim2.new(0, 0, 0, T.TITLE_H)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness     = 3
	scroll.ScrollBarImageColor3   = T.ACCENT
	scroll.CanvasSize             = UDim2.new(0, 0, 0, 0)
	scroll.Parent                 = frame
	winData.scroll                = scroll

	local layout: UIListLayout = Instance.new("UIListLayout")
	layout.Padding   = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent    = scroll

	local pad: UIPadding = Instance.new("UIPadding")
	pad.PaddingTop    = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingLeft   = UDim.new(0, _SCROLL_PAD)
	pad.PaddingRight  = UDim.new(0, _SCROLL_PAD)
	pad.Parent        = scroll

	local function minimizedSize()
		local width=titleLbl.TextBounds.X
		if titleLbl.Font~=Enum.Font.Unknown then
			width=TextService:GetTextSize(titleLbl.Text,titleLbl.TextSize,titleLbl.Font,Vector2.new(1000,compactH)).X
		end
		return UDim2.fromOffset(math.min(winData.w,math.ceil(width)+32+compactRight),compactH)
	end
	local function compactTitle(small)
		titleBar.Size=UDim2.new(1,0,0,small and compactH or titleH)
		titleBar.BackgroundTransparency=small and .35 or 1
		local size=small and UDim2.fromOffset(25,25) or UDim2.fromOffset(32,32)
		colBtn.Size,closeBtn.Size=size,size
		colBtn.Position=UDim2.new(1,small and -30 or -46,.5,0)
		closeBtn.Position=UDim2.new(1,small and -2 or -9,.5,0)
		colBtn.BackgroundTransparency=small and .16 or 0
		closeBtn.BackgroundTransparency=colBtn.BackgroundTransparency
		colImage.ImageColor3=small and T.TEXT or T.TEXT_DIM
		fitTitle(winData.w)
	end
	-- as tall as the content, but never off the bottom of the screen (the content scrolls inside)
	local function fitHeight(top: number?): number
		local screen = _gui.AbsoluteSize
		if modern then
			if winData.userSize then
				return math.max(titleH, math.min(winData.userSize.Y, screen.Y - (top or winData.top) - WIN_Y))
			end
			return math.clamp(screen.Y - WIN_Y * 2, titleH, 408)
		end
		return _fitWindowHeight(layout.AbsoluteContentSize.Y, winData.top, screen and screen.Y or 0, _WIN_FIT)
	end
	local function refit()
		if not collapsed and not winData.resizing and not winData.closed then
			local goal = UDim2.new(0, winData.w, 0, fitHeight())
			if modern and winData.shown then
				if goal ~= winData.target then motion(frame,{Size=goal}) end
				winData.target = goal
			else frame.Size = goal end
		end
	end
	local function fitWidth(w, force)
		if w == winData.w and not force then return end
		winData.w = w
		for _, fit in ipairs(winData.fits) do fit(w) end
	end
	function winData.place(x: number, w: number)
		settle()
		winData.top = WIN_Y
		fitWidth(w)
		local goal = UDim2.new(0, w, 0, collapsed and titleH or fitHeight())
		if modern then
			if collapsed then
				fullSize=UDim2.fromOffset(w,fitHeight())
				goal=minimizedSize()
			end
			winData.target = goal
			frame.Position = UDim2.new(0,x,0,WIN_Y)
			if winData.resizing then return end
			if winData.openOnPlace then
				winData.openOnPlace = nil
				frame.Size = goal
				animateWindow(false)
			else motion(frame,{Size=goal}) end
		else
			frame.Size = goal
			twSlow(frame, { Position = UDim2.new(0, x, 0, WIN_Y) })
		end
	end
	local function updateCanvas()
		task.defer(function()
			scroll.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
			refit()
		end)
	end
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)
	-- the screen changing size (rotating the phone, resizing the game) refits the window
	local function moveWindow(x,y)
		settle()
		local room = _gui.AbsoluteSize
		local compact=modern and collapsed and not winData.resizing
		if room.X > 0 then x = math.clamp(x,0,math.max(0,room.X-(compact and frame.AbsoluteSize.X or winData.w))) end
		if room.Y > 0 then
			local h = compact and compactH or modern and fitHeight(0) or (collapsed and titleH or math.max(titleH,frame.AbsoluteSize.Y))
			y = math.clamp(y,0,math.max(0,room.Y-h-WIN_Y))
		end
		frame.Position = UDim2.fromOffset(x,y)
		winData.top = y
		refit()
	end
	winData.screenConn = _gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		moveWindow(frame.Position.X.Offset,winData.top)
	end)

	local function setCollapsed(value: boolean)
		if winData.resizing or collapsed==value or winData.closed then return end
		collapsed = value
		if modern then
			winData.resizing=true
			local function resize(size)
				if not moving() then frame.Size=size; return end
				local timing=TweenInfo.new(.5/speed,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
				tw(frame,timing,{Size=size}).Completed:Wait()
			end
			if value then
				if winData.closeList then winData.closeList() end
				fullSize=frame.Size
				compactTitle(true)
				winData.target=minimizedSize()
			else
				moveWindow(frame.Position.X.Offset,frame.Position.Y.Offset)
				winData.target=UDim2.fromOffset(math.min(fullSize.X.Offset,winData.w),math.min(fullSize.Y.Offset,fitHeight()))
			end
			winData.syncContent()
			local timing=TweenInfo.new(moving() and .5/speed or 0,Enum.EasingStyle.Quint,Enum.EasingDirection.Out)
			tw(colImage,timing,{Rotation=value and 270 or 90})
			resize(UDim2.new(fullSize.X.Scale,fullSize.X.Offset,0,compactH))
			if not frame.Parent then return end
			if not value then compactTitle(false) end
			resize(winData.target)
			if not frame.Parent then return end
			if not value and winData.target.Y.Offset>fitHeight() then
				winData.target=UDim2.fromOffset(winData.target.X.Offset,fitHeight())
			end
			frame.Size=winData.target
			winData.resizing=false
			winData.syncContent()
			if winData.pendingJump then
				task.defer(_searchJump,winData,winData.pendingJump)
				winData.pendingJump=nil
			end
			return
		end
		if collapsed then
			colImage.Image = _icon("plus") or ""
			twMed(frame, { Size = UDim2.new(0, winData.w, 0, T.TITLE_H) })
		else
			colImage.Image = _icon("minus") or ""
			twMed(frame, { Size = UDim2.new(0, winData.w, 0, fitHeight()) })
		end
	end
	colBtn.Activated:Connect(function() setCollapsed(not collapsed) end)
	winData.isCollapsed = function() return collapsed end
	winData.expand      = function() setCollapsed(false) end

	local dragging = nil
	local dragStart = Vector3.zero
	local startPos  = UDim2.new()

	-- pressing a window (its title or anywhere else on it) brings it in front of the others
	local function bringToFront()
		if frame.ZIndex == _zTop then return end
		_zTop += 1
		frame.ZIndex = _zTop
	end
	winData.front = bringToFront
	frame.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch
		then
			bringToFront()
		end
	end)

	titleBar.InputBegan:Connect(function(i: InputObject)
		if i.UserInputType == Enum.UserInputType.MouseButton1
			or i.UserInputType == Enum.UserInputType.Touch
		then
			bringToFront()
			if dragging or closing or winData.resizing then return end
			settle()
			dragging  = i
			dragStart = i.Position
			startPos  = frame.Position
		end
	end)
	local mouse = Enum.UserInputType.MouseButton1
	local released = UIS.InputEnded:Connect(function(i)
		if dragging and (i == dragging or (dragging.UserInputType == mouse and i.UserInputType == mouse)) then dragging = nil end
	end)
	local blurred = UIS.WindowFocusReleased:Connect(function() dragging = nil end)
	local moved = UIS.InputChanged:Connect(function(i: InputObject)
		if not dragging then return end
		if i == dragging or (dragging.UserInputType == mouse and i.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = i.Position - dragStart
			moveWindow(startPos.X.Offset + delta.X,startPos.Y.Offset + delta.Y)
		end
	end)
	frame.Destroying:Connect(function()
		if flight then flight:Cancel() end
		released:Disconnect(); blurred:Disconnect(); moved:Disconnect()
		winData.screenConn:Disconnect()
	end)

	local function reveal()
		winData.shown = true
		if reusable then winData.openOnPlace=true; return end
		frame.Visible = true
		local target=tonumber(frame:GetAttribute('GuiBackdropTransparency')) or 0.055
		frame.BackgroundTransparency = math.min(1,target+.125)
		motion(frame,{BackgroundTransparency=target})
	end
	if _loaded then reveal(); _reposition() else table.insert(_pendingShow,reveal) end

	local Win    = {}
	local _order = 0
	local function nxt()
		_order += 1
		if modern and _order == 1 then winData.filterPages() end
		return _order
	end

	if modern then
		local sidebar = Instance.new(reusable and 'ScrollingFrame' or 'Frame')
		if reusable then
			sidebar.ScrollingDirection,sidebar.ScrollBarThickness=Enum.ScrollingDirection.Y,2
			sidebar.ElasticBehavior=Enum.ElasticBehavior.Never
		end
		sidebar.Name = "Sidebar"
		sidebar.BackgroundColor3, sidebar.BackgroundTransparency = T.BG, 0.28
		_corner(sidebar,15)
		sidebar.UICorner.TopRightRadius,sidebar.UICorner.TopLeftRadius = UDim.new(),UDim.new()
		sidebar.UICorner.BottomRightRadius = UDim.new()
		sidebar.Position = UDim2.new(0, 0, 0, titleH)
		sidebar.Parent = frame
		local rule = Instance.new("Frame",sidebar)
		rule.Size,rule.Position = UDim2.new(0,1,1,-14), UDim2.new(1,-1,0,0)
		rule.BackgroundColor3,rule.BorderSizePixel = T.BORDER,0
		local filter = Instance.new("TextBox")
		filter.Size = UDim2.new(1, -20, 0, 32)
		filter.Position = UDim2.new(0, 10, 0, 1)
		filter.BackgroundColor3 = T.SURFACE
		filter.Text, filter.PlaceholderText = "", "Search"
		filter.TextColor3, filter.PlaceholderColor3 = T.TEXT, T.TEXT_DIM
		filter.TextSize, filter.Font = 13, Enum.Font.GothamMedium
		filter.ClearTextOnFocus = false
		filter.Parent = sidebar
		_corner(filter); _stroke(filter)
		local glass = modernIcon(sidebar,"search",18,T.TEXT_DIM)
		glass.Position = UDim2.fromOffset(18,8)
		local function searchIcon() glass.Visible = filter.Visible and filter.Text == "" and winData.w >= 420 end
		filter:GetPropertyChangedSignal("Text"):Connect(searchIcon)
		local nav = Instance.new("ScrollingFrame")
		nav.Size = UDim2.new(1, -20, 1, -54)
		nav.Position = UDim2.new(0, 10, 0, 42)
		nav.BackgroundTransparency = 1
		nav.ScrollBarThickness, nav.ScrollBarImageColor3 = 2, T.ACCENT
		nav.CanvasSize, nav.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
		nav.Parent = sidebar
		local list = Instance.new("UIListLayout", nav)
		list.Padding, list.SortOrder = UDim.new(0, 4), Enum.SortOrder.LayoutOrder
		local heading = Instance.new("TextLabel")
		if reusable then heading.Name='PageHeading' end
		heading.BackgroundTransparency, heading.TextColor3 = 1, T.TEXT
		heading.TextXAlignment = Enum.TextXAlignment.Left
		heading.Font = Enum.Font.GothamBold
		_fixedText(heading, 19)
		heading.Parent = frame
		_corner(heading, 8)
		local pages, current = {}, nil
		local fold, searchButton, tip
		local function compact() return folded and not horizontal end
		local function help(button,label)
			local function show()
				if not tip or (button~=fold and not compact()) then return end
				tip.Text=if button==fold then (compact() and 'Expand sidebar' or 'Collapse sidebar') else label
				local pos=button.AbsolutePosition-frame.AbsolutePosition
				local x=if edge=='Right' then pos.X-138 else pos.X+button.AbsoluteSize.X+6
				tip.Position=UDim2.fromOffset(x,math.clamp(pos.Y+(button.AbsoluteSize.Y-28)/2,2,math.max(2,frame.AbsoluteSize.Y-30)))
				tip.Visible=true
			end
			local function hide() tip.Visible=false end
			button.MouseEnter:Connect(show); button.MouseLeave:Connect(hide)
			button.SelectionGained:Connect(show); button.SelectionLost:Connect(hide)
			button.Activated:Connect(hide)
		end
		if reusable then
			tip=Instance.new('TextLabel',frame)
			tip.Name,tip.Visible,tip.ZIndex='SidebarHint',false,22
			tip.Size,tip.BackgroundColor3,tip.TextColor3=UDim2.fromOffset(132,28),T.SURFACE2,T.TEXT
			tip.Font,tip.TextSize=Enum.Font.GothamMedium,12
			_corner(tip,7); _stroke(tip)
			local function tool(name,icon,label)
				local b=Instance.new('TextButton',sidebar)
				b.Name,b.Text,b.BackgroundTransparency=name,'',1
				b.Size,b.ZIndex=UDim2.fromOffset(44,44),3
				modernIcon(b,icon,13,T.TEXT):SetAttribute('KeepColor',true)
				help(b,label)
				return b
			end
			fold=tool('SidebarToggle','chevron','')
			searchButton=tool('SearchButton','search','Search')
			searchButton.Position=UDim2.fromOffset(10,44)
			function Win:SetSidebarCollapsed(value)
				if horizontal or folded==value then return end
				folded=value
				if folded then filter:ReleaseFocus(); filter.Text='' end
				sidebar.CanvasPosition=Vector2.zero
				nav.CanvasPosition=Vector2.zero
				fitWidth(winData.w,true)
			end
			fold.Activated:Connect(function() Win:SetSidebarCollapsed(not folded) end)
			searchButton.Activated:Connect(function()
				Win:SetSidebarCollapsed(false)
				filter:CaptureFocus()
			end)
			frame:GetPropertyChangedSignal('Visible'):Connect(function() tip.Visible=false end)
			sidebar:GetPropertyChangedSignal('CanvasPosition'):Connect(function() tip.Visible=false end)
			nav:GetPropertyChangedSignal('CanvasPosition'):Connect(function() tip.Visible=false end)
		end
		local grip = Instance.new("Frame",frame)
		local hit = UIS.PreferredInput == Enum.PreferredInput.Touch and 48 or 24
		-- Leave the center of the grip exposed and give overlapping controls first input.
		local bottomInset = hit/2 + 2
		grip.Name, grip.Active, grip.BackgroundTransparency, grip.ZIndex = "ResizeGrip", true, 1, 0
		grip.AnchorPoint, grip.Position, grip.Size = Vector2.one, UDim2.fromScale(1,1), UDim2.fromOffset(hit,hit)
		local marks = {}
		for i=1,2 do
			local mark = Instance.new("Frame",grip)
			local inset = 4 + i*3
			mark.AnchorPoint, mark.Position = Vector2.new(0.5,0.5), UDim2.new(1,-inset,1,-inset)
			mark.Size, mark.Rotation = UDim2.fromOffset(i==1 and 6 or 14,2), -45
			mark.BackgroundColor3, mark.BorderSizePixel = T.TEXT_DIM, 0
			_corner(mark,1)
			marks[i] = mark
		end
		local resize = Instance.new("UIDragDetector",grip)
		resize.ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset
		local offset
		resize.DragStart:Connect(function(point)
			bringToFront()
			offset = frame.AbsoluteSize - point
			for _, mark in marks do mark.BackgroundColor3 = T.ACCENT end
		end)
		resize.DragContinue:Connect(function(point)
			if collapsed or winData.resizing or not offset then return end
			local room = _gui.AbsoluteSize - frame.AbsolutePosition
			local size = point + offset
			local w = math.min(math.max(420,math.round(size.X)),math.max(1,room.X))
			local h = math.min(math.max(216,math.round(size.Y)),math.max(titleH,room.Y-WIN_Y))
			if w == winData.w and h == frame.Size.Y.Offset then return end
			winData.userSize = Vector2.new(w,h)
			fitWidth(w)
			winData.target = UDim2.fromOffset(w,h)
			frame.Size = winData.target
		end)
		resize.DragEnd:Connect(function()
			offset = nil
			for _, mark in marks do mark.BackgroundColor3 = T.TEXT_DIM end
		end)
		-- Negative page heights can draw back over the title during a resize.
		function winData.syncContent()
			local show = not collapsed and frame.Size.Y.Offset > titleH + 46
			grip.Visible = show and not winData.resizing and frame.Size == winData.target
			sidebar.Visible, heading.Visible = show, show
			if current then current.body.Visible = show end
		end
		frame:GetPropertyChangedSignal("Size"):Connect(winData.syncContent)
		-- Keep the moving highlight outside UIListLayout, behind the scrolling buttons.
		local clip = Instance.new("Frame", sidebar)
		clip.Name, clip.BackgroundTransparency, clip.ClipsDescendants = "SelectionClip", 1, true
		clip.Position, clip.Size, clip.ZIndex = nav.Position, nav.Size, 0
		local trackFrame = Instance.new("Frame", clip)
		trackFrame.BackgroundTransparency, trackFrame.Size = 1, UDim2.fromScale(1,1)
		local function syncScroll()
			trackFrame.Position = UDim2.fromOffset(-nav.CanvasPosition.X, -nav.CanvasPosition.Y)
		end
		nav:GetPropertyChangedSignal("CanvasPosition"):Connect(syncScroll)
		local bubble = Instance.new("Frame", trackFrame)
		bubble.Name, bubble.BackgroundColor3, bubble.Visible = "SelectionBubble", T.SURFACE2, false
		_corner(bubble, 8)
		local tint = Instance.new('Frame',bubble)
		tint.Name,tint.Size,tint.BackgroundColor3,tint.BackgroundTransparency='Tint',UDim2.fromScale(1,1),T.ACCENT,0.89
		_corner(tint,8)
		local marker = Instance.new("Frame", bubble)
		marker.Name, marker.AnchorPoint = "Selection", Vector2.new(0,0.5)
		marker.Size, marker.Position = UDim2.fromOffset(3,20), UDim2.new(0,0,0.5,0)
		marker.BackgroundColor3 = T.ACCENT
		_corner(marker, 2)
		local slide
		local function alignBubble(animate)
			if slide then slide:Cancel(); slide = nil end
			if not current or current.footer or not current.button.Visible then bubble.Visible = false; return end
			local distance = 0
			for _, item in ipairs(pages) do
				if item == current then break end
				local size=item.button.Size
				if item.button.Visible then distance += (horizontal and size.X.Offset or size.Y.Offset) + list.Padding.Offset end
			end
			local position = horizontal and UDim2.fromOffset(distance,0) or UDim2.fromOffset(0,distance)
			local size = current.button.Size
			if animate and bubble.Visible and moving() then
				slide = tw(bubble, 'Base', {Position=position, Size=size})
			else
				bubble.Position, bubble.Size = position, size
			end
			bubble.Visible = true
		end
		local function layoutBar(w)
			local side=sidebarWidth(w)
			local right,bottom=edge=='Right',edge=='Bottom'
			local foot=sidebar:FindFirstChild('Footer')
			local rail=compact()
			if fold then
				tip.Visible=false
				fold.Visible,searchButton.Visible=not horizontal,rail
				fold.Position=rail and UDim2.fromOffset(10,0) or UDim2.new(1,-46,0,0)
				fold.Symbol.Rotation=if right==rail then 90 else -90
				filter.Visible=not rail
				if foot then
					foot.Profile.Visible=not rail
					foot.Settings.Position=rail and UDim2.new(.5,-24,0,6) or UDim2.new(1,-48,0,6)
				end
				if horizontal then sidebar.CanvasSize=UDim2.new() end
			end
			local radius=frame.UICorner.CornerRadius
			sidebar.UICorner.BottomLeftRadius=(edge=='Left' or bottom) and radius or UDim.new()
			sidebar.UICorner.BottomRightRadius=(right or bottom) and radius or UDim.new()
			heading.Position=UDim2.fromOffset(edge=='Left' and side+14 or 14,titleH+(edge=='Top' and barHeight or 0))
			heading.Size=UDim2.new(1,-side-26,0,32)
			searchIcon()
			list.FillDirection=horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
			nav.ScrollingDirection=horizontal and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
			nav.AutomaticCanvasSize=horizontal and Enum.AutomaticSize.X or Enum.AutomaticSize.Y
			if horizontal then
				local searchW=math.clamp(math.floor(w*.24),86,146)
				local endPad=bottom and bottomInset or 6
				local footW=foot and (foot.Profile.Visible and math.clamp(math.floor(w*.28),104,166) or 48) or 0
				sidebar.Position=bottom and UDim2.new(0,0,1,-barHeight) or UDim2.fromOffset(0,titleH)
				sidebar.Size=UDim2.new(1,0,0,barHeight)
				rule.Position,rule.Size=UDim2.new(0,10,bottom and 0 or 1,bottom and 0 or -1),UDim2.new(1,-20,0,1)
				filter.Position,filter.Size=UDim2.fromOffset(10,9),UDim2.fromOffset(searchW,34)
				glass.Position=UDim2.fromOffset(18,17)
				nav.Position,nav.Size=UDim2.fromOffset(searchW+18,2),UDim2.new(1,-searchW-24-footW-endPad,0,48)
				if foot then
					foot.Position,foot.Size=UDim2.new(1,-footW-endPad,.5,-30),UDim2.fromOffset(footW,60)
					foot.Frame.Visible=false
				end
			else
				sidebar.Position=UDim2.new(right and 1 or 0,right and -side or 0,0,titleH)
				sidebar.Size=UDim2.new(0,side,1,-titleH)
				rule.Position,rule.Size=UDim2.new(right and 0 or 1,right and 0 or -1,0,0),UDim2.new(0,1,1,-14)
				local top=fold and 44 or 1
				filter.Position,filter.Size=UDim2.fromOffset(10,top),UDim2.new(1,-20,0,fold and 40 or 32)
				glass.Position=UDim2.fromOffset(18,top+(fold and 11 or 7))
				local inset=right and bottomInset or 2
				local y=fold and 90 or 42
				local reserved=y+(foot and 64+inset or 12)
				-- A short window scrolls the sidebar so Main and the footer stay reachable.
				if fold then sidebar.CanvasSize=UDim2.fromOffset(0,reserved+actionHeight(40)) end
				nav.Position,nav.Size=UDim2.fromOffset(10,y),UDim2.new(1,-20,1,-reserved)
				if foot then
					foot.Position,foot.Size=UDim2.new(0,0,1,-60-inset),UDim2.new(1,0,0,60)
					foot.Frame.Visible=true
				end
			end
			clip.Position,clip.Size=nav.Position,nav.Size
		end
		track(layoutBar)
		frame.UICorner:GetPropertyChangedSignal('CornerRadius'):Connect(function() layoutBar(winData.w) end)
		function Win:SetNavbarPosition(value)
			if value~='Left' and value~='Right' and value~='Top' and value~='Bottom' then return false end
			if edge==value then return true end
			edge,horizontal=value,value=='Top' or value=='Bottom'
			nav.CanvasPosition=Vector2.zero
			fitWidth(winData.w,true)
			alignBubble(false)
			return true
		end
		local function filterPages()
			local query = filter:GetAttribute('SearchAll') and '' or filter.Text:lower()
			for _, page in ipairs(pages) do
				page.button.Visible = (page ~= winData.home or _order > 0 or #pages == 1)
					and page.name:lower():find(query, 1, true) ~= nil
			end
			alignBubble(false)
		end
		winData.filterPages = filterPages
		filter:GetPropertyChangedSignal("Text"):Connect(filterPages)
		local function selectTab(page, active)
			local color = active and T.ACCENT or T.TEXT
			page.body.Visible = active
			page.label.Font = active and Enum.Font.GothamBold or Enum.Font.GothamMedium
			motion(page.button, {BackgroundTransparency = 1})
			motion(page.label, {TextColor3 = color})
			page.symbol:SetAttribute('Selected',active)
			if page.symbol:GetAttribute('Tint') then return end
			for _, part in ipairs(page.symbol:GetDescendants()) do
				if part:IsA("Frame") and part.BackgroundTransparency < 1 then
					motion(part, {BackgroundColor3 = color})
				elseif part:IsA("UIStroke") then
					motion(part, {Color = color})
				elseif part:IsA("ImageLabel") then
					motion(part, {ImageColor3 = color})
				end
			end
		end
		function winData.showPage(page)
			if current == page then return end
			if winData.closeList then winData.closeList() end
			if current then selectTab(current, false) end
			current = page
			heading.Text = page.name
			selectTab(page, true)
			alignBubble(true)
			winData.scroll = page.body
			winData.syncContent()
		end
		function winData.addPage(name, icon, body, pinned)
			local button = Instance.new("TextButton")
			button.Name = name
			button.Size = UDim2.new(1, 0, 0, 38)
			button.LayoutOrder, button.Text = #pages, ""
			button.BackgroundColor3, button.BackgroundTransparency = T.SURFACE2, 1
			button.Parent = nav
			_corner(button)
			local symbol = modernIcon(button,icon,pinned and 15 or 9,T.TEXT)
			button.AutoButtonColor = false
			local label = Instance.new("TextLabel")
			local left = 34
			label.Position, label.Size = UDim2.new(0, left, 0, 0), UDim2.new(1, -left - 4, 1, 0)
			label.Text, label.Font = name, Enum.Font.GothamMedium
			label.TextColor3, label.BackgroundTransparency = T.TEXT, 1
			label.TextXAlignment = Enum.TextXAlignment.Left
			_fixedText(label, 13)
			label.Parent = button
			body.Visible = false
			track(function(w)
				local side = sidebarWidth(w)
				body.Position = UDim2.fromOffset(edge=='Left' and side+8 or 8,titleH+32+(edge=='Top' and barHeight or 0))
				body.Size = UDim2.new(1,-side-16,1,-titleH-32-bottomInset-(horizontal and barHeight or 0))
				if pinned then return end
				if horizontal then
					_fixedText(label,13)
					button.Size=UDim2.fromOffset(math.clamp(#name*8+48,90,158),48)
				else
					local h = _fitLabel(label,math.max(40,side-left-24),_STEPS.row)
					button.Size = UDim2.new(1,0,0,math.max(actionHeight(40),h+12))
				end
				label.Visible=not compact()
				symbol.Position=compact() and UDim2.new(.5,-9,.5,-9) or UDim2.new(0,9,.5,-9)
				alignBubble(false)
			end)
			local page = {name = name, button = button, label = label, body = body, symbol=symbol}
			if fold then help(button,name) end
			button.MouseEnter:Connect(function() if current ~= page then motion(button,{BackgroundTransparency=0.45}) end end)
			button.MouseLeave:Connect(function() if current ~= page then motion(button,{BackgroundTransparency=1}) end end)
			function page.isOpen() return current == page end
			function page.open() winData.showPage(page) end
			button.Activated:Connect(page.open)
			if pinned then
				local footer = Instance.new('Frame',sidebar)
				footer.Name, footer.BackgroundTransparency = 'Footer', 1
				footer.Size, footer.Position = UDim2.new(1,0,0,60), UDim2.new(0,0,1,-62)
				local divider = Instance.new('Frame',footer)
				divider.Size, divider.Position = UDim2.new(1,-20,0,1), UDim2.fromOffset(10,0)
				divider.BackgroundColor3, divider.BorderSizePixel = T.BORDER, 0
				local profile = Instance.new('TextButton',footer)
				profile.Name, profile.Text, profile.BackgroundTransparency = 'Profile', '', 1
				profile.Size, profile.Position = UDim2.new(1,-48,0,48), UDim2.fromOffset(0,6)
				profile.Activated:Connect(page.open)
				button.Name, button.Parent, label.Visible = 'Settings', footer, false
				button.Position, button.Size = UDim2.new(1,-48,0,6), UDim2.fromOffset(48,48)
				if symbol:GetAttribute('Icon')=='gear' then
					button.MouseEnter:Connect(function() if moving() then twMed(symbol,{Rotation=24}) end end)
					button.MouseLeave:Connect(function() twMed(symbol,{Rotation=0}) end)
					button.Activated:Connect(function()
						if not moving() then return end
						symbol.Rotation=symbol.Rotation%45
						twSlow(symbol,{Rotation=135})
					end)
				end
				page.footer = footer
				profile:GetPropertyChangedSignal('Visible'):Connect(function() layoutBar(winData.w) end)
				layoutBar(winData.w)
				return page
			end
			table.insert(pages, page)
			filterPages()
			if #pages == 1 or (#pages == 2 and _order == 0) then page.open() end
			return page
		end
		winData.home = winData.addPage("Home", "house", scroll)
	end

	-- A control tells the search about itself: its name, the row to scroll to, the palette key that row has at rest (or a
	-- function that gives it: the tab of a folder changes with the folder being open), the folder it is in, other words it
	-- can be found by, and what flashes when that is not the row itself (the button of a row of two controls).
	local function findable(name: string?, row: any, rest: any, folder: any?, extra: string?, glow: any?)
		table.insert(winData.items, {
			name = tostring(name or ""), row = row, rest = rest or "SURFACE", folder = folder, extra = extra, glow = glow,
		})
		_searchChanged()
	end

	function Win:SetTitle(text: string, icon: string?)
		if icon ~= nil then setTitleIcon(icon) end
		winData.title = text or "Window"
		titleLbl.Text = modern and winData.title or string.upper(winData.title)
		fitTitle(winData.w)
		if modern and collapsed then
			winData.target=minimizedSize()
			if not winData.resizing then
				frame.Size=winData.target
				moveWindow(frame.Position.X.Offset,frame.Position.Y.Offset)
			end
		end
		_searchChanged()   -- it is listed by its new name, and what it holds says it is in it
	end
	function Win:SetPosition(x: number, y: number)
		moveWindow(x,y)
	end
	function Win:Show()
		if winData.shown and not winData.closed and not frame.Visible then animateWindow(false) end
	end
	if reusable then
		function Win:SetOpacity(opacity: number)
			restingTransparency = 1-math.clamp(opacity,0,1)
			if not transition then frame.GroupTransparency=restingTransparency end
		end
	end
	function Win:Close()
		requestClose()
	end

	function Win:Label(text: string)
		local lbl: TextLabel = Instance.new("TextLabel")
		lbl.Size                  = UDim2.new(1, 0, 0, 22)
		lbl.BackgroundTransparency = 1
		lbl.Text                  = text or "Label"
		lbl.Font                  = Enum.Font.GothamMedium
		lbl.TextColor3            = T.TEXT_DIM
		lbl.TextXAlignment        = Enum.TextXAlignment.Center
		lbl.LayoutOrder           = nxt()
		lbl.Parent                = scroll
		local function fit(w: number)
			local th = _fitLabel(lbl, rowWidth(w), _STEPS.note)
			lbl.Size = UDim2.new(1, 0, 0, _rowHeight(th, 22, 6))
		end
		track(fit)
		updateCanvas()
		local L = {}
		function L:Set(v: string) lbl.Text = v or ""; fit(winData.w) end
		return L
	end

	function Win:Section(text: string)
		return buildSection(scroll,'Section',string.upper(text or ''),nxt(),Win)
	end

	function Win:Button(text: string, callback: () -> (), icon: string?)
		local btn: TextButton = Instance.new("TextButton")
		btn.Size             = UDim2.new(1, 0, 0, 34)
		btn.BackgroundColor3 = T.SURFACE
		btn.Text             = ""
		btn.LayoutOrder      = nxt()
		btn.Parent           = scroll
		_style(btn)

		local textOffsetL = 10
		local iconId = _icon(icon)
		if iconId then
			local ico = _makeIcon(btn, iconId, 14, T.ACCENT)
			ico.Position  = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex    = btn.ZIndex + 1
			textOffsetL   = 28
		end

		local lblFrame: Frame = Instance.new("Frame")
		lblFrame.Size                  = UDim2.new(1, -(textOffsetL + 24), 1, -6)
		lblFrame.Position              = UDim2.new(0, textOffsetL, 0, 3)
		lblFrame.BackgroundTransparency = 1
		lblFrame.ZIndex                = btn.ZIndex + 1
		lblFrame.Parent                = btn

		local lbl: TextLabel = Instance.new("TextLabel")
		lbl.Size                  = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text                  = text or "Button"
		lbl.Font                  = Enum.Font.GothamBold
		lbl.TextColor3            = T.TEXT
		lbl.TextXAlignment        = Enum.TextXAlignment.Left
		lbl.ZIndex                = btn.ZIndex + 1
		lbl.Parent                = lblFrame
		-- the name keeps its size and wraps; the row is as tall as the lines need
		local function fit(w: number)
			local th = _fitLabel(lbl, rowWidth(w) - (textOffsetL + 24), _STEPS.row)
		btn.Size = UDim2.new(1, 0, 0, _rowHeight(th, actionHeight(38), _ROW_PAD))
		end
		track(fit)

		local arr: TextLabel = Instance.new("TextLabel")
		arr.Size               = UDim2.new(0, 16, 1, 0)
		arr.AnchorPoint        = Vector2.new(1, 0.5)
		arr.Position           = UDim2.new(1, -6, 0.5, 0)
		arr.BackgroundTransparency = 1
		arr.Text               = "›"
		arr.Font               = Enum.Font.GothamBold
		arr.TextScaled         = true
		arr.TextColor3         = T.ACCENT
		arr.ZIndex             = btn.ZIndex + 1
		arr.Parent             = btn
		local asc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", arr)
		asc.MinTextSize = 8
		asc.MaxTextSize = 18

		btn.MouseEnter:Connect(function()     twFast(btn, { BackgroundColor3 = T.SURFACE2 }) end)
		btn.MouseLeave:Connect(function()     twFast(btn, { BackgroundColor3 = T.SURFACE })  end)
		btn.MouseButton1Down:Connect(function() twFast(btn, { BackgroundColor3 = T.ACCENT }) end)
		btn.MouseButton1Up:Connect(function()
			task.delay(0.12, function() twFast(btn, { BackgroundColor3 = T.SURFACE }) end)
		end)
		btn.MouseButton1Click:Connect(function()
			if callback then pcall(callback) end
		end)

		findable(text or "Button", btn)
		updateCanvas()
		return btn
	end

	function Win:Toggle(text: string, default: boolean, callback: (boolean) -> (), icon: string?)
		local state: boolean = default or false

		local row: TextButton = Instance.new("TextButton")
		row.Size             = UDim2.new(1, 0, 0, 34)
		row.BackgroundColor3 = T.SURFACE
		row.Text             = ""
		row.LayoutOrder      = nxt()
		row.Parent           = scroll
		_style(row)

		local textOffsetL = 10
		local iconId = _icon(icon)
		if iconId then
			local ico = _makeIcon(row, iconId, 14, T.TEXT_DIM)
			ico.Position = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex   = row.ZIndex + 1
			textOffsetL  = 28
		end

		local lblFrame: Frame = Instance.new("Frame")
		lblFrame.Size                  = UDim2.new(1, -(textOffsetL + 56), 1, -6)
		lblFrame.Position              = UDim2.new(0, textOffsetL, 0, 3)
		lblFrame.BackgroundTransparency = 1
		lblFrame.ZIndex                = row.ZIndex + 1
		lblFrame.Parent                = row

		local lbl: TextLabel = Instance.new("TextLabel")
		lbl.Size                  = UDim2.new(1, 0, 1, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text                  = text or "Toggle"
		lbl.Font                  = Enum.Font.GothamBold
		lbl.TextColor3            = T.TEXT
		lbl.TextXAlignment        = Enum.TextXAlignment.Left
		lbl.ZIndex                = row.ZIndex + 1
		lbl.Parent                = lblFrame
		local function fit(w: number)
			local th = _fitLabel(lbl, rowWidth(w) - (textOffsetL + 56), _STEPS.row)
			row.Size = UDim2.new(1, 0, 0, _rowHeight(th, actionHeight(38), _ROW_PAD))
		end
		track(fit)

		local paint = switchTrack(row,state)
		local function applyState() paint(state,true) end

		row.MouseEnter:Connect(function()     twFast(row, { BackgroundColor3 = T.SURFACE2 }) end)
		row.MouseLeave:Connect(function()     twFast(row, { BackgroundColor3 = T.SURFACE })  end)
		row.Activated:Connect(function()
			state = not state
			applyState()
			if callback then pcall(callback, state) end
		end)

		findable(text or "Toggle", row)
		updateCanvas()
		local Tv = {Row=row}
		function Tv:Set(v: boolean) state = v; applyState() end
		function Tv:Get(): boolean  return state end
		return Tv
	end

	function Win:Slider(text: string, min: number, max: number, default: number, callback: (number) -> ())
		min = min or 0; max = max or 100
		local val = math.clamp(default or min, min, max)

		local cont: Frame = Instance.new("Frame")
		cont.Size             = UDim2.new(1, 0, 0, 60)
		cont.BackgroundColor3 = T.SURFACE
		cont.LayoutOrder      = nxt()
		cont.Parent           = scroll
		_style(cont)

		local lblFrame: Frame = Instance.new("Frame")
		lblFrame.Size                  = UDim2.new(1, -60, 0, 20)
		lblFrame.Position              = UDim2.new(0, 10, 0, 5)
		lblFrame.BackgroundTransparency = 1
		lblFrame.Parent                = cont

		local tLbl: TextLabel = Instance.new("TextLabel")
		tLbl.Size               = UDim2.new(1, 0, 1, 0)
		tLbl.BackgroundTransparency = 1
		tLbl.Text               = text or "Slider"
		tLbl.Font               = Enum.Font.GothamBold
		tLbl.TextColor3         = T.TEXT
		tLbl.TextXAlignment     = Enum.TextXAlignment.Left
		tLbl.Parent             = lblFrame

		local numBox: Frame = Instance.new("Frame")
		numBox.Size             = UDim2.new(0, 36, 0, 20)
		numBox.AnchorPoint      = Vector2.new(1, 0)
		numBox.Position         = UDim2.new(1, -8, 0, 5)
		numBox.BackgroundColor3 = T.SURFACE2
		numBox.BorderSizePixel  = 0
		numBox.Parent           = cont
		_corner(numBox, 7)

		local valTxt: TextBox = Instance.new("TextBox")
		valTxt.Size               = UDim2.new(1, -4, 1, -4)
		valTxt.Position           = UDim2.new(0, 2, 0, 2)
		valTxt.BackgroundTransparency = 1
		valTxt.Text               = tostring(val)
		valTxt.Font               = Enum.Font.GothamBold
		valTxt.TextScaled         = true
		valTxt.TextColor3         = T.ACCENT
		valTxt.ClearTextOnFocus   = false
		valTxt.TextXAlignment     = Enum.TextXAlignment.Center
		valTxt.TextYAlignment     = Enum.TextYAlignment.Center
		valTxt.Parent             = numBox
		local vtsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", valTxt)
		vtsc.MinTextSize = 8
		vtsc.MaxTextSize = 12

		local bar: Frame = Instance.new("Frame")
		bar.Size             = UDim2.new(1, -18, 0, 5)
		bar.Position         = UDim2.new(0, 9, 0, 42)
		bar.BackgroundColor3 = T.BORDER
		bar.Parent           = cont
		_corner(bar, 3)

		-- the title wraps and keeps its size: the room for it grows, and the bar and the row move down with it
		local function fit(w: number)
			local th = _fitLabel(tLbl, rowWidth(w) - 60, _STEPS.row)
			local h = _rowHeight(th, 20, 2)
			lblFrame.Size = UDim2.new(1, -60, 0, h)
			bar.Position  = UDim2.new(0, 9, 0, 22 + h)
			cont.Size     = UDim2.new(1, 0, 0, 40 + h)
		end
		track(fit)

		local fill: Frame = Instance.new("Frame")
		fill.BackgroundColor3 = T.ACCENT
		fill.Parent           = bar
		_corner(fill, 3)

		local knob: Frame = Instance.new("Frame")
		knob.Size             = UDim2.new(0, 12, 0, 12)
		knob.AnchorPoint      = Vector2.new(0.5, 0.5)
		knob.BackgroundColor3 = T.TEXT
		knob.ZIndex           = bar.ZIndex + 1
		knob.Parent           = bar
		_corner(knob, 6)
		_stroke(knob, T.ACCENT, 2)

		findable(text or "Slider", cont)
		updateCanvas()
		return bindSlider(bar, fill, knob, valTxt, min, max, val, callback)
	end

	-- Dropdown signature (backward compat):
	-- single: Win:Dropdown(header, options, callback, icon?)
	-- multi:  Win:Dropdown(header, options, callback, icon?, true, maxPick?)
	-- multi arg4 can also be skipped: Win:Dropdown(header, options, callback, nil, true, 3)
	local function dropdown(parent, order, available, find, closers, title, options, callback, icon, multi, maximum)
		if type(icon)=='boolean' then maximum,multi,icon=multi,icon,nil end
		local choices,allowed={},{}
		for _,v in ipairs(options or {}) do
			if type(v)=='string' and not allowed[v] then
				allowed[v]=true
				table.insert(choices,v)
			end
		end
		local limit=type(maximum)=='number' and math.clamp(math.floor(maximum),0,#choices) or #choices
		local button=Instance.new('TextButton')
		button.Name,button.Text,button.LayoutOrder='DropButton','',order()
		button.BackgroundColor3,button.AutoButtonColor,button.Parent=T.SURFACE,false,parent
		_corner(button,9); _stroke(button)
		local left=12
		if icon and icon~='' then modernIcon(button,icon,8,T.ACCENT); left=32 end
		local arrow=modernIcon(button,'chevron',0,T.TEXT)
		arrow.Position=UDim2.new(1,-26,0.5,-9)
		local heading=Instance.new('TextLabel',button)
		heading.Name,heading.Text,heading.Font='Title',title or 'Dropdown',Enum.Font.GothamMedium
		heading.BackgroundTransparency,heading.TextXAlignment,heading.TextColor3=1,Enum.TextXAlignment.Left,T.TEXT_DIM
		heading.Position=UDim2.fromOffset(left,4)
		local value=Instance.new('TextLabel',button)
		value.Name,value.Font,value.TextColor3='DropValue',Enum.Font.GothamBold,T.TEXT
		value.BackgroundTransparency,value.TextXAlignment=1,Enum.TextXAlignment.Left
		_fixedText(value,modern and 13 or 12)
		local room=left+(multi and 73 or 32)
		local badge
		if multi then
			badge=Instance.new('TextLabel',button)
			badge.Name,badge.Font,badge.TextSize='DropBadge',Enum.Font.GothamBold,11
			badge.Position,badge.Size=UDim2.new(1,-69,0.5,-10),UDim2.fromOffset(36,20)
			badge.BackgroundColor3,badge.TextColor3=T.SURFACE2,T.TEXT
			_corner(badge,6)
		end
		track(function(w)
			local width=math.max(12,available(w)-room)
			local inline=width>=230
			local labelWidth=inline and math.floor(width*0.47) or width
			local h=math.ceil(_fitLabel(heading,labelWidth,_STEPS.row))
			local height=math.max(actionHeight(44),h+(inline and 12 or 28))
			heading.Position=UDim2.fromOffset(left,inline and 0 or 4)
			heading.Size=UDim2.fromOffset(labelWidth,inline and height or h)
			heading.TextColor3=inline and T.TEXT or T.TEXT_DIM
			value.TextXAlignment=inline and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
			value.Position=inline and UDim2.fromOffset(left+labelWidth+8,0) or UDim2.fromOffset(left,4+h)
			value.Size=inline and UDim2.fromOffset(width-labelWidth-8,height) or UDim2.fromOffset(width,18)
			button.Size=UDim2.new(1,0,0,height)
		end)
		local list=Instance.new('Frame')
		list.Name,list.Visible,list.ClipsDescendants='DropList',false,true
		list.LayoutOrder,list.BackgroundColor3,list.Size=order(),T.SURFACE,UDim2.new(1,0,0,0)
		list.Parent=parent
		_corner(list,9); _stroke(list)
		local rows,picked,chosen={}, {},nil
		local rowH=actionHeight(modern and 36 or 32)
		local opened=false
		local ref={List=list}
		local bubble, slide
		if not multi then
			bubble=Instance.new('Frame',list)
			bubble.Name,bubble.Visible,bubble.BackgroundColor3='SelectionBubble',false,T.SURFACE2
			bubble.Size=UDim2.new(1,-8,0,rowH-2)
			_corner(bubble,7)
			local line=Instance.new('Frame',bubble)
			line.Name,line.BackgroundColor3='Selection',T.ACCENT
			line.Size,line.Position=UDim2.fromOffset(3,18),UDim2.new(0,0,0.5,-9)
			_corner(line,2)
			local check=modernIcon(bubble,'check',0,T.ACCENT)
			check.Name,check.Position='Check',UDim2.new(1,-27,0.5,-9)
		end
		local function render(animate)
			if slide then slide:Cancel(); slide=nil end
			if bubble and not chosen then bubble.Visible=false end
			local count=#picked
			value.Text=chosen or 'Select...'
			if multi then
				value.Text=count==0 and 'Select...' or (count<=2 and table.concat(picked,', ') or picked[1]..', +'..(count-1))
				badge.Text=count..'/'..limit
			end
			for _,row in ipairs(rows) do
				local on=chosen==row.option or (multi and table.find(picked,row.option)~=nil) or false
				local blocked=multi and not on and count>=limit
				local color=on and T.ACCENT or (blocked and T.TEXT_DIM or T.TEXT)
				if animate then motion(row.label,{TextColor3=color}) else row.label.TextColor3=color end
				row.label.Font=on and Enum.Font.GothamBold or Enum.Font.GothamMedium
				row.button.BackgroundTransparency=multi and on and 0 or 1
				row.button.BackgroundColor3=T.SURFACE2
				if multi then
					row.tick.Visible=on
				elseif on then
					local target=row.button.Position
					if animate and bubble.Visible and bubble.Position~=target then
						slide=tw(bubble,'Base',{Position=target})
					else bubble.Position=target end
					bubble.Visible=true
				end
				row.button:SetAttribute('Checked',on)
				if row.square then
					row.square.BackgroundColor3=on and T.ACCENT or T.BG
					row.square.UIStroke.Color=on and T.ACCENT or T.TEXT_DIM
				end
			end
		end
		local function close()
			if not opened then return end
			opened=false
			if winData.closeList==close then winData.closeList=nil end
			list.Visible=false
			motion(arrow,{Rotation=0})
			updateCanvas()
		end
		if closers then table.insert(closers,close) end
		button:GetPropertyChangedSignal('Visible'):Connect(function()
			if not button.Visible then close() end
		end)
		function ref:Get()
			return multi and table.clone(picked) or chosen or 'Select...'
		end
		function ref:Set(v)
			if multi then
				table.clear(picked)
				if type(v)=='table' then
					for _,item in ipairs(v) do
						if #picked>=limit then break end
						if allowed[item] and not table.find(picked,item) then table.insert(picked,item) end
					end
				end
			else chosen=allowed[v] and v or nil end
			render()
		end
		function ref:Clear() self:Set(nil) end
		for i,option in ipairs(choices) do
			local opt=Instance.new('TextButton',list)
			opt.Name,opt.Text,opt.AutoButtonColor='DropOption','',false
			opt.Position,opt.Size=UDim2.fromOffset(4,4+(i-1)*rowH),UDim2.new(1,-8,0,rowH-2)
			_corner(opt,6)
			local label=Instance.new('TextLabel',opt)
			label.Name,label.Text,label.BackgroundTransparency='Label',option,1
			label.Position,label.Size=UDim2.fromOffset(9,0),UDim2.new(1,-45,1,0)
			label.TextXAlignment=Enum.TextXAlignment.Left
			_fixedText(label,modern and 13 or 12)
			local square
			if multi then
				square=Instance.new('Frame',opt)
				square.Name,square.Size,square.Position='Checkbox',UDim2.fromOffset(18,18),UDim2.new(1,-27,0.5,-9)
				_corner(square,5); _stroke(square)
			end
			opt.ZIndex=2
			local tick
			if square then
				tick=modernIcon(square,'check',0,T.TEXT)
				tick.Name='Check'
			end
			table.insert(rows,{option=option,button=opt,label=label,tick=tick,square=square})
			opt.MouseEnter:Connect(function()
				if not opt:GetAttribute('Checked') then opt.BackgroundTransparency=0.5 end
			end)
			opt.MouseLeave:Connect(function()
				opt.BackgroundTransparency=multi and opt:GetAttribute('Checked') and 0 or 1
			end)
			opt.Activated:Connect(function()
				if not opened then return end
				if multi then
					local index=table.find(picked,option)
					if index then table.remove(picked,index)
					elseif #picked<limit then table.insert(picked,option)
					else
						badge.TextColor3=T.WARNING
						task.delay(0.45,function() if badge.Parent then badge.TextColor3=T.TEXT end end)
						return
					end
				else chosen=option end
				local animate=moving()
				render(animate)
				if callback then pcall(callback,ref:Get()) end
			end)
		end
		button.Activated:Connect(function()
			if opened then close(); return end
			if #rows==0 then return end
			if winData.closeList then winData.closeList() end
			opened=true
			winData.closeList=close
			list.Visible=true
			list.Size=UDim2.new(1,0,0,#rows*rowH+6)
			motion(arrow,{Rotation=180})
			updateCanvas()
			task.delay(0.08,function()
				if opened and list.Parent then _scrollToRow(winData.scroll,list) end
			end)
		end)
		render()
		find(title or 'Dropdown',button)
		updateCanvas()
		return ref
	end

	function Win:Dropdown(headerText: string, options: {string}, callback: any, icon: any, multi: boolean?, maxPick: number?)
		return dropdown(scroll,nxt,rowWidth,findable,nil,headerText,options,callback,icon,multi,maxPick)
	end

	-- A dropdown that switches the theme (see THEMES above). Get() is the theme in use; Set(name) switches to it.
	function Win:ThemePicker(headerText: string?, icon: any)
		return _makeThemePicker(Win, headerText, icon)
	end

	-- Config list: a dropdown of saved configs. The pencil renames a row, the X deletes it (press twice),
	-- the arrows button in the header refreshes the list.
	-- handlers: onSelect(name), onRename(old, new) -> ok, nameOrError, onDelete(name) -> ok, error,
	--           onRefresh() -> {names}, emptyText
	function Win:ConfigList(headerText: string, items: {string}?, handlers: any, icon: string?)
		local L, head = _buildConfigList(scroll, nxt, _LIST_DIMS.window, headerText, icon, items, handlers, updateCanvas)
		findable(headerText or "Config list", head)
		updateCanvas()
		return L
	end

	-- Two controls on one row (about half the height of two separate elements):
	--   InputRow:  a text box and a button. callback(text) runs when the button is pressed.
	--              Returns an object with Get(), Set(text), Clear().
	--   ButtonRow: two buttons of equal width. Returns { Left = button, Right = button }.
	function Win:InputRow(placeholder: string, buttonText: string, callback: ((string) -> ())?)
		local IR, row = _buildInputRow(scroll, nxt, _ROW_DIMS.window, placeholder, buttonText, callback)
		findable(buttonText, row, "SURFACE", nil, placeholder, IR.Button)   -- found by its button, and by what its box says
		updateCanvas()
		return IR
	end

	function Win:ButtonRow(leftText: string, leftCallback: (() -> ())?, rightText: string, rightCallback: (() -> ())?)
		local BR, row = _buildButtonRow(scroll, nxt, _ROW_DIMS.window, leftText, leftCallback, rightText, rightCallback)
		findable(leftText, row, "SURFACE", nil, nil, BR.Left)
		findable(rightText, row, "SURFACE", nil, nil, BR.Right)
		updateCanvas()
		return BR
	end

	function Win:TextBox(labelText: string, default: string, placeholder: string, callback: (string) -> (), icon: string?)
		local name = labelText or "Input"
		local row,field,clear = fieldRow(scroll,nxt(),name,icon,rowWidth,track,false,modern)
		findable(name,row)
		updateCanvas()
		return textField(row,field,clear,default,placeholder,callback)
	end

	function Win:Keybind(labelText: string, default: Enum.KeyCode?, callback: (Enum.KeyCode?) -> (), icon: string?)
		local name = labelText or "Keybind"
		local row,field,clear = fieldRow(scroll,nxt(),name,icon,rowWidth,track,true,modern)
		findable(name,row)
		updateCanvas()
		return keyField(row,field,clear,default,callback)
	end

	function Win:SearchBox(placeholder: string?)
		local box: Frame = Instance.new("Frame")
		box.Name             = "SearchBox"
		box.Size             = UDim2.new(1, 0, 0, 34)
		box.BackgroundColor3 = T.BG
		box.LayoutOrder      = nxt()
		box.Parent           = scroll
		_corner(box, 6); _stroke(box, T.BORDER, 1)

		local left = 10
		local searchIconId = _icon("search")
		if searchIconId then
			local ico = _makeIcon(box, searchIconId, 14, T.ACCENT)
			ico.Position = UDim2.new(0, 8, 0.5, -7)
			ico.ZIndex   = box.ZIndex + 1
			left         = 28
		end

		local input: TextBox = Instance.new("TextBox")
		input.Name                   = "SearchInput"
		input.Size                   = UDim2.new(1, -(left + 28), 1, -6)
		input.Position               = UDim2.new(0, left, 0, 3)
		input.BackgroundTransparency = 1
		input.Text                   = ""
		input.PlaceholderText        = placeholder or "Search..."
		input.PlaceholderColor3      = T.TEXT_DIM
		input.Font                   = Enum.Font.Gotham
		input.TextScaled             = true
		input.TextColor3             = T.TEXT
		input.ClearTextOnFocus       = false
		input.TextXAlignment         = Enum.TextXAlignment.Left
		input.ZIndex                 = box.ZIndex + 1
		input.Parent                 = box
		local isc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", input)
		isc.MinTextSize = 8
		isc.MaxTextSize = 12

		-- the cross that empties the box: only there while the box has something in it
		local clear: TextButton = Instance.new("TextButton")
		clear.Name                   = "SearchClear"
		clear.Size                   = UDim2.new(0, 20, 0, 20)
		clear.AnchorPoint            = Vector2.new(1, 0.5)
		clear.Position               = UDim2.new(1, -4, 0.5, 0)
		clear.BackgroundTransparency = 1
		clear.Text                   = ""
		clear.Visible                = false
		clear.ZIndex                 = box.ZIndex + 2
		clear.Parent                 = box
		local clearIconId = _icon("x")
		local clearImg = if clearIconId then _makeIcon(clear, clearIconId, 10, T.TEXT_DIM) else nil
		if clearImg then
			clearImg.AnchorPoint = Vector2.new(0.5, 0.5)
			clearImg.Position    = UDim2.new(0.5, 0, 0.5, 0)
			clearImg.ZIndex      = clear.ZIndex + 1
		else
			clear.Text       = "✕"
			clear.Font       = Enum.Font.GothamBold
			clear.TextScaled = true
			clear.TextColor3 = T.TEXT_DIM
			local csc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", clear)
			csc.MinTextSize = 8
			csc.MaxTextSize = 10
		end

		input.Focused:Connect(function()
			twFast(box, { BackgroundColor3 = T.SURFACE2 })
			local s = box:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.ACCENT end
		end)
		input.FocusLost:Connect(function()
			twFast(box, { BackgroundColor3 = T.BG })
			local s = box:FindFirstChildOfClass("UIStroke")
			if s then s.Color = T.BORDER end
		end)
		clear.MouseEnter:Connect(function()
			if clearImg then twFast(clearImg, { ImageColor3 = T.ACCENT }) else clear.TextColor3 = T.ACCENT end
		end)
		clear.MouseLeave:Connect(function()
			if clearImg then twFast(clearImg, { ImageColor3 = T.TEXT_DIM }) else clear.TextColor3 = T.TEXT_DIM end
		end)
		clear.MouseButton1Click:Connect(function() input.Text = "" end)

		-- the line under the box: what to do, that nothing was found, or how many more there are than are listed
		local note: TextLabel = Instance.new("TextLabel")
		note.Name                   = "SearchNote"
		note.Size                   = UDim2.new(1, 0, 0, 22)
		note.BackgroundTransparency = 1
		note.Text                   = ""
		note.Font                   = Enum.Font.GothamMedium
		note.TextColor3             = T.TEXT_DIM
		note.TextXAlignment         = Enum.TextXAlignment.Center
		note.LayoutOrder            = nxt()
		note.Parent                 = scroll

		-- the results are rows of a list of their own, which is one row of the window's list
		local results: Frame = Instance.new("Frame")
		results.Name                   = "SearchResults"
		results.Size                   = UDim2.new(1, 0, 0, 0)
		results.BackgroundTransparency = 1
		results.Visible                = false
		results.LayoutOrder            = nxt()
		results.Parent                 = scroll
		local resultsLayout: UIListLayout = Instance.new("UIListLayout")
		resultsLayout.Padding   = UDim.new(0, 4)
		resultsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		resultsLayout.Parent    = results

		local rows: {any} = {}   -- one { row, nameL, pathL } for each result listed

		-- A result is as wide as a button. The name keeps its size and wraps (a few lines at most), the place it is in goes
		-- under it in a smaller size, and the row is as tall as the two need.
		local function fitRow(r: any, w: number)
			local room = rowWidth(w) - 34
			local nameH = math.ceil(_fitLabel(r.nameL, room, _STEPS.row))
			local pathH = math.ceil(_fitLabel(r.pathL, room, _STEPS.path))
			r.nameL.Size     = UDim2.new(1, -34, 0, nameH)
			r.pathL.Position = UDim2.new(0, 10, 0, 7 + nameH)
			r.pathL.Size     = UDim2.new(1, -34, 0, pathH)
			r.row.Size       = UDim2.new(1, 0, 0, 5 + nameH + 2 + pathH + 5)
		end
		local function fitAll(w: number)
			local th = _fitLabel(note, rowWidth(w), _STEPS.note)
			note.Size = UDim2.new(1, 0, 0, _rowHeight(th, 22, 6))
			local total = 0
			for i, r in ipairs(rows) do
				fitRow(r, w)
				total += r.row.Size.Y.Offset + (i > 1 and 4 or 0)
			end
			results.Size = UDim2.new(1, 0, 0, total)
		end
		track(fitAll)

		local function makeRow(i: number, item: any): any
			local row: TextButton = Instance.new("TextButton")
			row.Name             = "SearchResult"
			row.Size             = UDim2.new(1, 0, 0, 34)
			row.BackgroundColor3 = T.SURFACE
			row.Text             = ""
			row.LayoutOrder      = i
			row.Parent           = results
			_style(row)

			local nameL: TextLabel = Instance.new("TextLabel")
			nameL.Name                   = "ResultName"
			nameL.Position               = UDim2.new(0, 10, 0, 5)
			nameL.BackgroundTransparency = 1
			nameL.Text                   = item.name
			nameL.Font                   = Enum.Font.GothamBold
			nameL.TextColor3             = T.TEXT
			nameL.TextXAlignment         = Enum.TextXAlignment.Left
			nameL.TextYAlignment         = Enum.TextYAlignment.Top
			nameL.ZIndex                 = row.ZIndex + 1
			nameL.Parent                 = row

			local pathL: TextLabel = Instance.new("TextLabel")
			pathL.Name                   = "ResultPath"
			pathL.BackgroundTransparency = 1
			pathL.Text                   = item.path
			pathL.Font                   = Enum.Font.Gotham
			pathL.TextColor3             = T.TEXT_DIM
			pathL.TextXAlignment         = Enum.TextXAlignment.Left
			pathL.TextYAlignment         = Enum.TextYAlignment.Top
			pathL.ZIndex                 = row.ZIndex + 1
			pathL.Parent                 = row

			local arr: TextLabel = Instance.new("TextLabel")
			arr.Size               = UDim2.new(0, 16, 1, 0)
			arr.AnchorPoint        = Vector2.new(1, 0.5)
			arr.Position           = UDim2.new(1, -6, 0.5, 0)
			arr.BackgroundTransparency = 1
			arr.Text               = "›"
			arr.Font               = Enum.Font.GothamBold
			arr.TextScaled         = true
			arr.TextColor3         = T.ACCENT
			arr.ZIndex             = row.ZIndex + 1
			arr.Parent             = row
			local asc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", arr)
			asc.MinTextSize = 8
			asc.MaxTextSize = 18

			row.MouseEnter:Connect(function()       twFast(row, { BackgroundColor3 = T.SURFACE2 }) end)
			row.MouseLeave:Connect(function()       twFast(row, { BackgroundColor3 = T.SURFACE })  end)
			row.MouseButton1Down:Connect(function() twFast(row, { BackgroundColor3 = T.ACCENT })   end)
			row.MouseButton1Up:Connect(function()
				task.delay(0.12, function() twFast(row, { BackgroundColor3 = T.SURFACE }) end)
			end)
			row.MouseButton1Click:Connect(function() _searchJump(item.win, item.entry) end)
			return { row = row, nameL = nameL, pathL = pathL }
		end

		-- list again: what is typed decides what the rows are
		local function refresh()
			local text = input.Text
			clear.Visible = text ~= ""
			for _, r in ipairs(rows) do r.row:Destroy() end
			rows = {}
			local say: string? = nil
			if not string.find(text, "%S") then
				say = "Type to search"
			else
				local found = _searchFilter(text, _searchItems())
				if #found == 0 then
					say = "Nothing found"
				else
					if #found > _SEARCH_LIMIT then say = "+" .. (#found - _SEARCH_LIMIT) .. " more, type more letters" end
					for i = 1, math.min(#found, _SEARCH_LIMIT) do rows[i] = makeRow(i, found[i]) end
				end
			end
			if say then note.Text = say end
			note.Visible    = say ~= nil
			results.Visible = #rows > 0
			fitAll(winData.w)
			updateCanvas()
		end
		input:GetPropertyChangedSignal("Text"):Connect(refresh)

		-- what is found changes (a control added, a window closed or renamed): list again, once for a bunch of changes
		local view: any = { alive = true }
		local pending = false
		function view.changed()
			if not view.alive or pending then return end
			pending = true
			task.defer(function()
				pending = false
				if view.alive then refresh() end
			end)
		end
		table.insert(_searchViews, view)
		table.insert(winData.closers, function()
			view.alive = false
			for i, v in ipairs(_searchViews) do
				if v == view then
					table.remove(_searchViews, i)
					break
				end
			end
		end)

		refresh()
		local B = {}
		function B:Get(): string return input.Text end
		function B:Set(v: string) input.Text = v or "" end
		function B:Clear() input.Text = "" end
		return B
	end

	function Win:CreateFolder(folderName: string, folderIcon: string?, pinned: boolean?)
		local content, folderRec
		local dropClosers: {() -> ()} = {}
		if modern then
			content = Instance.new("ScrollingFrame")
			content.BackgroundTransparency = 1
			content.ScrollBarThickness, content.ScrollBarImageColor3 = 3, T.ACCENT
			content.CanvasSize = UDim2.new()
			content.Parent = frame
			local rows = Instance.new("UIListLayout", content)
			rows.Padding, rows.SortOrder = UDim.new(0, 6), Enum.SortOrder.LayoutOrder
			local inset = Instance.new("UIPadding", content)
			inset.PaddingLeft, inset.PaddingRight = pad.PaddingLeft, pad.PaddingRight
			inset.PaddingTop, inset.PaddingBottom = pad.PaddingTop, pad.PaddingBottom
			rows:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
				content.CanvasSize = UDim2.new(0, 0, 0, rows.AbsoluteContentSize.Y + 8)
			end)
			folderRec = winData.addPage(folderName or "Folder", folderIcon, content, pinned)
			findable(folderRec.name, folderRec.button, "SURFACE2", folderRec)
		else
		local tabBtn: TextButton = Instance.new("TextButton")
		tabBtn.Size             = UDim2.new(1, 0, 0, 30)
		tabBtn.BackgroundColor3 = T.SURFACE2
		tabBtn.Text             = ""
		tabBtn.LayoutOrder      = nxt()
		tabBtn.Parent           = scroll
		_style(tabBtn)

		local fTextOffL = 10
		local ficId = _icon(folderIcon)
		if customName(folderIcon) then
			modernIcon(tabBtn,folderIcon,6,T.TEXT)
			fTextOffL = 28
		elseif ficId then
			local ico = _makeIcon(tabBtn, ficId, 12, T.TEXT_DIM)
			ico.Position = UDim2.new(0, 8, 0.5, -6)
			ico.ZIndex   = tabBtn.ZIndex + 1
			fTextOffL    = 24
		end

		local tabLbl: TextLabel = Instance.new("TextLabel")
		tabLbl.Size               = UDim2.new(1, -(fTextOffL + 6), 1, -4)
		tabLbl.Position           = UDim2.new(0, fTextOffL, 0, 2)
		tabLbl.BackgroundTransparency = 1
		tabLbl.Text               = "▶  " .. (folderName or "Folder")
		tabLbl.Font               = Enum.Font.GothamBold
		tabLbl.TextColor3         = T.TEXT_DIM
		tabLbl.TextXAlignment     = Enum.TextXAlignment.Left
		tabLbl.ZIndex             = tabBtn.ZIndex + 1
		tabLbl.Parent             = tabBtn
		-- a long folder name wraps and the tab grows with it (also each time the arrow in front of it changes)
		local function fitTab(w: number)
			local th = _fitLabel(tabLbl, rowWidth(w) - (fTextOffL + 6), _STEPS.row)
			tabBtn.Size = UDim2.new(1, 0, 0, _rowHeight(th, 30, 10))
		end
		track(fitTab)

		-- "holder" is the clipped, animated shell around the folder body. It has NO
		-- layout of its own, so the accent bar can sit here without being treated as
		-- a list item. (The bar used to live inside the list layout: as soon as the
		-- folder opened it took a full-height row and pushed every button, slider,
		-- toggle, etc. out of view.)
		local holder: Frame = Instance.new("Frame")
		holder.Size                   = UDim2.new(1, 0, 0, 0)
		holder.BackgroundColor3       = T.BG
		holder.BackgroundTransparency = 0.4
		holder.ClipsDescendants       = true
		holder.LayoutOrder            = nxt()
		holder.Parent                 = scroll
		_corner(holder, 5)

		local fBar: Frame = Instance.new("Frame")
		fBar.Size             = UDim2.new(0, 2, 1, -8)
		fBar.Position         = UDim2.new(0, 0, 0, 4)
		fBar.BackgroundColor3 = T.ACCENT
		fBar.BorderSizePixel  = 0
		fBar.Visible          = false
		fBar.Parent           = holder
		_corner(fBar, 1)

		-- "content" holds the folder's elements and is the only thing with the list layout
		content = Instance.new("Frame")
		content.Size                   = UDim2.new(1, 0, 1, 0)
		content.BackgroundTransparency = 1
		content.BorderSizePixel        = 0
		content.Parent                 = holder

		local cLayout: UIListLayout = Instance.new("UIListLayout")
		cLayout.Padding   = UDim.new(0, 3)
		cLayout.SortOrder = Enum.SortOrder.LayoutOrder
		cLayout.Parent    = content

		local cPad: UIPadding = Instance.new("UIPadding")
		cPad.PaddingLeft   = UDim.new(0, 4)
		cPad.PaddingRight  = UDim.new(0, 0)
		cPad.PaddingTop    = UDim.new(0, 3)
		cPad.PaddingBottom = UDim.new(0, 3)
		cPad.Parent        = content

		local folderOpen = false
		local folderTween: Tween? = nil
		local targetH = 0

		-- height needed to show the whole list: content + top/bottom padding (3 + 3)
		local function openHeight(): number
			return cLayout.AbsoluteContentSize.Y + 6
		end

		local function setFolderHeight(h: number, animate: boolean)
			targetH = h
			if folderTween then folderTween:Cancel(); folderTween = nil end
			local goal = UDim2.new(1, 0, 0, h)
			if animate then
				folderTween = tw(holder,'Base',{Size=goal})
			else
				holder.Size = goal
			end
		end

		-- While open, the folder follows its content (a dropdown unfolding, elements
		-- added later, ...) so nothing is ever clipped. Width-only changes are ignored.
		cLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			if folderOpen and openHeight() ~= targetH then
				setFolderHeight(openHeight(), false)
			end
		end)

		tabBtn.MouseEnter:Connect(function()
			if not folderOpen then twFast(tabBtn, { BackgroundColor3 = T.BORDER }) end
		end)
		tabBtn.MouseLeave:Connect(function()
			if not folderOpen then twFast(tabBtn, { BackgroundColor3 = T.SURFACE2 }) end
		end)
		-- opens or closes the folder: a tap on its tab, or the search going to something inside it
		local function setOpen(open: boolean)
			folderOpen    = open
			tabLbl.Text   = (folderOpen and "▼  " or "▶  ") .. (folderName or "Folder")
			fitTab(winData.w)
			twFast(tabLbl, { TextColor3 = folderOpen and T.ACCENT or T.TEXT_DIM })
			twFast(tabBtn, { BackgroundColor3 = folderOpen and T.SURFACE or T.SURFACE2 })
			fBar.Visible  = folderOpen
			if folderOpen then
				setFolderHeight(openHeight(), true)
			else
				for _, collapse in ipairs(dropClosers) do collapse() end  -- reset open dropdowns
				setFolderHeight(0, true)
			end
			task.delay(0.25, updateCanvas)
		end
		tabBtn.MouseButton1Click:Connect(function() setOpen(not folderOpen) end)

		-- what the search knows of the folder: its name, whether it is open, how to open it. The folder itself is found in
		-- the window, and what is made in it is found in the folder (fFind).
		folderRec = {
			name = folderName or "Folder",
			isOpen = function() return folderOpen end,
			open = function() setOpen(true) end,
		}
		findable(folderRec.name, tabBtn, function() return folderOpen and "SURFACE" or "SURFACE2" end)
		end
		local function fFind(name: string?, row: any, glow: any?, extra: string?)
			findable(name, row, "SURFACE", folderRec, extra, glow)
		end

		local Folder = {Footer=folderRec.footer, Page=folderRec}
		local _fOrder = 0
		local function fnxt() _fOrder += 1; return _fOrder end
		-- a row in a folder is as wide as the window's rows, less the padding on the left of the folder's content
		local function fRowWidth(w: number): number return rowWidth(w) - (modern and 0 or _FOLDER_PAD) end

		local function _fStyle(obj: GuiObject)
			_corner(obj, 9)
			_stroke(obj)
		end

		function Folder:Button(text: string, callback: () -> (), icon: string?)
			local btn: TextButton = Instance.new("TextButton")
			btn.Size             = UDim2.new(1, 0, 0, 32)
			btn.BackgroundColor3 = T.SURFACE
			btn.Text             = ""
			btn.LayoutOrder      = fnxt()
			btn.Parent           = content
			_fStyle(btn)

			local tOffL = 8
			local bid = _icon(icon)
			if bid then
				local ico = _makeIcon(btn, bid, 12, T.ACCENT)
				ico.Position = UDim2.new(0, 6, 0.5, -6)
				ico.ZIndex   = btn.ZIndex + 1
				tOffL        = 22
			end

			local lblF: Frame = Instance.new("Frame")
			lblF.Size                  = UDim2.new(1, -(tOffL + 22), 1, -6)
			lblF.Position              = UDim2.new(0, tOffL, 0, 3)
			lblF.BackgroundTransparency = 1
			lblF.ZIndex                = btn.ZIndex + 1
			lblF.Parent                = btn

			local lbl: TextLabel = Instance.new("TextLabel")
			lbl.Size                  = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text                  = text or "Button"
			lbl.Font                  = Enum.Font.GothamBold
			lbl.TextColor3            = T.TEXT
			lbl.TextXAlignment        = Enum.TextXAlignment.Left
			lbl.ZIndex                = btn.ZIndex + 1
			lbl.Parent                = lblF
			local function fit(w: number)
				local th = _fitLabel(lbl, fRowWidth(w) - (tOffL + 22), _STEPS.row)
			btn.Size = UDim2.new(1, 0, 0, _rowHeight(th, actionHeight(modern and 42 or 36), _ROW_PAD))
			end
			track(fit)

			local arr: TextLabel = Instance.new("TextLabel")
			arr.Size               = UDim2.new(0, 14, 1, 0)
			arr.AnchorPoint        = Vector2.new(1, 0.5)
			arr.Position           = UDim2.new(1, -4, 0.5, 0)
			arr.BackgroundTransparency = 1
			arr.Text               = "›"
			arr.Font               = Enum.Font.GothamBold
			arr.TextScaled         = true
			arr.TextColor3         = T.ACCENT
			arr.ZIndex             = btn.ZIndex + 1
			arr.Parent             = btn
			local fasc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", arr)
			fasc.MinTextSize = 8
			fasc.MaxTextSize = 16

			btn.MouseEnter:Connect(function()      twFast(btn, { BackgroundColor3 = T.SURFACE2 }) end)
			btn.MouseLeave:Connect(function()      twFast(btn, { BackgroundColor3 = T.SURFACE })  end)
			btn.MouseButton1Down:Connect(function() twFast(btn, { BackgroundColor3 = T.ACCENT }) end)
			btn.MouseButton1Up:Connect(function()
				task.delay(0.12, function() twFast(btn, { BackgroundColor3 = T.SURFACE }) end)
			end)
			btn.MouseButton1Click:Connect(function()
				if callback then pcall(callback) end
			end)
			fFind(text or "Button", btn)
			updateCanvas(); return btn
		end

		function Folder:Toggle(text: string, default: boolean, callback: (boolean) -> (), icon: string?)
			local state = default or false
			local row: TextButton = Instance.new("TextButton")
			row.Size             = UDim2.new(1, 0, 0, 32)
			row.BackgroundColor3 = T.SURFACE
			row.Text             = ""
			row.LayoutOrder      = fnxt()
			row.Parent           = content
			_fStyle(row)

			local tOffL = 12
			local tid = _icon(icon)
			if icon == 'bell' then
				modernIcon(row,icon,10,T.TEXT)
				tOffL = 36
			elseif tid then
				local ico = _makeIcon(row, tid, 12, T.TEXT_DIM)
				ico.Position = UDim2.new(0, 6, 0.5, -6)
				ico.ZIndex   = row.ZIndex + 1
				tOffL        = 22
			end

			local lblF: Frame = Instance.new("Frame")
			lblF.Size                  = UDim2.new(1, -(tOffL + 56), 1, -6)
			lblF.Position              = UDim2.new(0, tOffL, 0, 3)
			lblF.BackgroundTransparency = 1
			lblF.ZIndex                = row.ZIndex + 1
			lblF.Parent                = row

			local lbl: TextLabel = Instance.new("TextLabel")
			lbl.Size                  = UDim2.new(1, 0, 1, 0)
			lbl.BackgroundTransparency = 1
			lbl.Text                  = text or "Toggle"
			lbl.Font                  = Enum.Font.GothamMedium
			lbl.TextColor3            = T.TEXT
			lbl.TextXAlignment        = Enum.TextXAlignment.Left
			lbl.ZIndex                = row.ZIndex + 1
			lbl.Parent                = lblF
			local function fit(w: number)
				local th = _fitLabel(lbl, fRowWidth(w) - (tOffL + 56), _STEPS.row)
				row.Size = UDim2.new(1, 0, 0, _rowHeight(th, actionHeight(modern and 44 or 38), _ROW_PAD))
			end
			track(fit)

			local paint = switchTrack(row,state)
			local function applyState() paint(state,true) end

			row.MouseEnter:Connect(function()    twFast(row, { BackgroundColor3 = T.SURFACE2 }) end)
			row.MouseLeave:Connect(function()    twFast(row, { BackgroundColor3 = T.SURFACE })  end)
			local function toggleValue()
				state = not state; applyState()
				if callback then pcall(callback, state) end
			end
			row.Activated:Connect(toggleValue)
			fFind(text or "Toggle", row)
			updateCanvas()
			local Tv = {Row=row}
			function Tv:Set(v) state = v; applyState() end
			function Tv:Get()  return state end
			return Tv
		end

		function Folder:Slider(text: string, min: number, max: number, default: number, callback: (number) -> ())
			min = min or 0; max = max or 100
			local val = math.clamp(default or min, min, max)

			local cont: Frame = Instance.new("Frame")
			cont.Size             = UDim2.new(1, 0, 0, 56)
			cont.BackgroundColor3 = T.SURFACE
			cont.LayoutOrder      = fnxt()
			cont.Parent           = content
			_fStyle(cont)

			local lblF: Frame = Instance.new("Frame")
			lblF.Size                  = UDim2.new(1, -56, 0, 18)
			lblF.Position              = UDim2.new(0, 12, 0, 7)
			lblF.BackgroundTransparency = 1
			lblF.Parent                = cont

			local tLbl: TextLabel = Instance.new("TextLabel")
			tLbl.Size                  = UDim2.new(1, 0, 1, 0)
			tLbl.BackgroundTransparency = 1
			tLbl.Text                  = text or "Slider"
			tLbl.Font                  = Enum.Font.GothamMedium
			tLbl.TextColor3            = T.TEXT
			tLbl.TextXAlignment        = Enum.TextXAlignment.Left
			tLbl.Parent                = lblF

			local numBox: Frame = Instance.new("Frame")
			numBox.Size             = UDim2.fromOffset(38,22)
			numBox.AnchorPoint      = Vector2.new(1, 0)
			numBox.Position         = UDim2.new(1, -8, 0, 5)
			numBox.BackgroundColor3 = T.SURFACE2
			numBox.BorderSizePixel  = 0
			numBox.Parent           = cont
			_corner(numBox, 7)

			local valTxt: TextBox = Instance.new("TextBox")
			valTxt.Size               = UDim2.new(1, -4, 1, -4)
			valTxt.Position           = UDim2.new(0, 2, 0, 2)
			valTxt.BackgroundTransparency = 1
			valTxt.Text               = tostring(val)
			valTxt.Font               = Enum.Font.GothamBold
			valTxt.TextScaled         = true
			valTxt.TextColor3         = T.ACCENT
			valTxt.ClearTextOnFocus   = false
			valTxt.TextXAlignment     = Enum.TextXAlignment.Center
			valTxt.TextYAlignment     = Enum.TextYAlignment.Center
			valTxt.Parent             = numBox
			local fvtsc: UITextSizeConstraint = Instance.new("UITextSizeConstraint", valTxt)
			fvtsc.MinTextSize = 8
			fvtsc.MaxTextSize = 13

			local bar: Frame = Instance.new("Frame")
			bar.Size             = UDim2.new(1, -26, 0, 5)
			bar.Position         = UDim2.new(0, 8, 0, 40)
			bar.BackgroundColor3 = T.BORDER
			bar.Parent           = cont
			_corner(bar, 3)

			-- the title wraps and keeps its size: the room for it grows, and the bar and the row move down with it
			local function fit(w: number)
				local th = _fitLabel(tLbl, fRowWidth(w) - 64, _STEPS.row)
				local h = _rowHeight(th, 18, 2)
				lblF.Size    = UDim2.new(1, -64, 0, h)
				bar.Position = UDim2.new(0, 13, 0, 22 + h)
				cont.Size    = UDim2.new(1, 0, 0, (modern and 44 or 38) + h)
			end
			track(fit)

			local fill: Frame = Instance.new("Frame")
			fill.BackgroundColor3 = T.ACCENT
			fill.Parent           = bar
			_corner(fill, 3)

			local knob: Frame = Instance.new("Frame")
			knob.Size             = UDim2.fromOffset(12,12)
			knob.AnchorPoint      = Vector2.new(0.5, 0.5)
			knob.BackgroundColor3 = T.TEXT
			knob.ZIndex           = bar.ZIndex + 1
			knob.Parent           = bar
			_corner(knob, 6)
			_stroke(knob, T.ACCENT, 2)

			fFind(text or "Slider", cont)
			updateCanvas()
			return bindSlider(bar, fill, knob, valTxt, min, max, val, callback)
		end

		function Folder:Label(text: string)
			local lbl: TextLabel = Instance.new("TextLabel")
			lbl.Size                  = UDim2.new(1, 0, 0, 20)
			lbl.BackgroundTransparency = 1
			lbl.Text                  = text or "Label"
			lbl.Font                  = Enum.Font.GothamMedium
			lbl.TextColor3            = T.TEXT_DIM
			lbl.TextXAlignment        = Enum.TextXAlignment.Center
			lbl.LayoutOrder           = fnxt()
			lbl.Parent                = content
			local function fit(w: number)
				local th = _fitLabel(lbl, fRowWidth(w), _STEPS.note)
				lbl.Size = UDim2.new(1, 0, 0, _rowHeight(th, 20, 6))
			end
			track(fit)
			updateCanvas()
			local L2 = {}
			function L2:Set(v: string) lbl.Text = v or ""; fit(winData.w) end
			return L2
		end

		function Folder:Section(text: string)
			return buildSection(content,'Section',modern and text or string.upper(text or ''),fnxt(),Folder)
		end

		function Folder:TextBox(labelText: string, default: string, placeholder: string, callback: (string) -> (), icon: string?)
			local name = labelText or "Input"
			local row,field,clear = fieldRow(content,fnxt(),name,icon,fRowWidth,track,false,modern)
			fFind(name,row)
			updateCanvas()
			return textField(row,field,clear,default,placeholder,callback)
		end

		function Folder:Keybind(labelText: string, default: Enum.KeyCode?, callback: (Enum.KeyCode?) -> (), icon: string?)
			local name = labelText or "Keybind"
			local row,field,clear = fieldRow(content,fnxt(),name,icon,fRowWidth,track,true,modern)
			fFind(name,row)
			updateCanvas()
			return keyField(row,field,clear,default,callback)
		end

		function Folder:CodeEditor(height: number?)
			local pad,bar=8,5
			local panel=Instance.new('Frame')
			panel.Name,panel.LayoutOrder,panel.BackgroundColor3='CodeEditor',fnxt(),T.BG
			panel.Size=UDim2.new(1,0,0,height or 205)
			panel.ClipsDescendants,panel.Parent=true,content
			_corner(panel,8); _stroke(panel)
			local gutter=Instance.new('Frame',panel)
			gutter.Name,gutter.Size,gutter.BackgroundColor3='Gutter',UDim2.new(0,40,1,0),T.SURFACE2
			_corner(gutter,8)
			gutter.UICorner.TopRightRadius,gutter.UICorner.BottomRightRadius=UDim.new(),UDim.new()
			local clip=Instance.new('Frame',gutter)
			clip.BackgroundTransparency,clip.ClipsDescendants=1,true
			clip.Position,clip.Size=UDim2.fromOffset(0,pad),UDim2.new(1,0,1,-2*pad)
			local numbers=Instance.new('TextLabel',clip)
			numbers.Name,numbers.TextXAlignment,numbers.TextColor3='LineNumbers',Enum.TextXAlignment.Center,T.TEXT_DIM
			local view=Instance.new('ScrollingFrame',panel)
			-- Reserve the scrollbars outside the text area so both columns show the same rows.
			view.Name,view.Position,view.Size='Viewport',UDim2.fromOffset(42,pad),UDim2.new(1,-42-pad+bar,1,-2*pad+bar)
			view.BackgroundTransparency,view.BorderSizePixel=1,0
			view.ScrollBarThickness,view.ScrollBarImageColor3=bar,T.ACCENT
			view.HorizontalScrollBarInset,view.VerticalScrollBarInset=Enum.ScrollBarInset.Always,Enum.ScrollBarInset.Always
			local box=Instance.new('TextBox',view)
			box.Name,box.MultiLine,box.ClearTextOnFocus='JSON',true,false
			box.Text,box.PlaceholderText,box.TextColor3='','Paste JSON here',T.TEXT
			box.PlaceholderColor3=T.TEXT_DIM
			box.TextXAlignment,box.Position=Enum.TextXAlignment.Left,UDim2.fromOffset(pad,0)
			local syntax=Instance.new('TextLabel',view)
			syntax.Name,syntax.RichText,syntax.Active='Syntax',true,false
			syntax.Position,syntax.TextXAlignment=box.Position,box.TextXAlignment
			syntax.ZIndex,syntax.TextColor3=box.ZIndex+1,T.TEXT
			for _,v in ipairs({box,numbers,syntax}) do
				v.BackgroundTransparency,v.Font,v.TextSize=1,Enum.Font.Code,15
				v.TextYAlignment,v.TextScaled,v.TextWrapped=Enum.TextYAlignment.Top,false,false
			end
			local function sync() numbers.Position=UDim2.fromOffset(0,-view.CanvasPosition.Y) end
			local function highlight()
				local bg=panel.BackgroundColor3
				local light=bg.R*.299+bg.G*.587+bg.B*.114>.57
				local colored = #box.Text>0 and #box.Text<=4096
				syntax.Text=colored and colorJSON(box.Text,light) or ''
				syntax.Visible=colored
				box.TextTransparency=colored and 1 or 0
			end
			panel:GetPropertyChangedSignal('BackgroundColor3'):Connect(highlight)
			local function layout()
				local _,breaks=box.Text:gsub('\n','')
				local lines=table.create(breaks+1)
				for i=1,breaks+1 do lines[i]=tostring(i) end
				numbers.Text=table.concat(lines,'\n')
				highlight()
				local widest=0
				for line in (box.Text..'\n'):gmatch('(.-)\n') do
					widest=math.max(widest,TextService:GetTextSize(line,15,Enum.Font.Code,Vector2.new(1000000,1000000)).X)
				end
				local w=math.max(view.AbsoluteSize.X-bar-2*pad,math.ceil(widest)+1)
				local bounds=TextService:GetTextSize(box.Text..' ',15,Enum.Font.Code,Vector2.new(1000000,1000000))
				local h=math.max(view.AbsoluteSize.Y-bar,math.ceil(bounds.Y))
				box.Size,numbers.Size=UDim2.fromOffset(w,h),UDim2.new(1,0,0,h)
				syntax.Size=box.Size
				view.CanvasSize=UDim2.fromOffset(w+2*pad,h)
				sync()
			end
			local function follow()
				if not box:IsFocused() or box.CursorPosition<1 then return end
				local part=box.Text:sub(1,box.CursorPosition-1)
				local last=part:match('[^\n]*$') or ''
				local size=Vector2.new(1000000,1000000)
				local x=TextService:GetTextSize(last,15,Enum.Font.Code,size).X
				local bottom=TextService:GetTextSize(part..' ',15,Enum.Font.Code,size).Y
				local p=view.CanvasPosition
				local width=math.max(0,view.AbsoluteSize.X-bar-2*pad)
				local height=math.max(box.TextSize,view.AbsoluteSize.Y-bar)
				local left=math.clamp(p.X,math.max(0,x-width),x)
				local top=math.clamp(p.Y,math.max(0,bottom-height),math.max(0,bottom-box.TextSize))
				view.CanvasPosition=Vector2.new(left,top)
			end
			box:GetPropertyChangedSignal('Text'):Connect(layout)
			box:GetPropertyChangedSignal('CursorPosition'):Connect(follow)
			view:GetPropertyChangedSignal('AbsoluteSize'):Connect(layout)
			view:GetPropertyChangedSignal('CanvasPosition'):Connect(sync)
			box.Focused:Connect(function() panel.UIStroke.Color=T.ACCENT end)
			box.FocusLost:Connect(function() panel.UIStroke.Color=T.BORDER end)
			local ref={Box=box,Numbers=numbers}
			function ref:Get() return box.Text end
			function ref:Set(text)
				box.Text=text or ''
				view.CanvasPosition=Vector2.zero
				layout()
			end
			ref:Set('')
			updateCanvas()
			return ref
		end

		function Folder:Dropdown(headerText: string, options: {string}, callback: any, icon: any, multi: boolean?, maxPick: number?)
			return dropdown(content,fnxt,fRowWidth,fFind,dropClosers,headerText,options,callback,icon,multi,maxPick)
		end

		-- same list as the window's, sized for a folder; it folds up when the folder closes
		function Folder:ConfigList(headerText: string, items: {string}?, handlers: any, icon: string?)
			local L, head = _buildConfigList(content, fnxt, _LIST_DIMS.folder, headerText, icon, items, handlers, updateCanvas)
			fFind(headerText or "Config list", head)
			table.insert(dropClosers, function() L:Close() end)
			updateCanvas()
			return L
		end

		-- the theme dropdown, as on the window
        function Folder:CustomIcon(save)
            local selected, sources = '', {}
            local ref = {}
            local panel = Instance.new('Frame', content)
            panel.Name, panel.LayoutOrder = 'CustomIcon', fnxt()
            panel.Size, panel.BackgroundColor3 = UDim2.new(1,0,0,60), T.SURFACE
            _corner(panel,8)
            local preview = Instance.new('TextButton',panel)
            preview.Name,preview.Size,preview.Position = 'Preview',UDim2.fromOffset(44,44),UDim2.fromOffset(8,8)
            preview.Text,preview.TextSize,preview.TextColor3 = '+',22,T.TEXT
            preview.AutoButtonColor,preview.BackgroundColor3 = false,T.SURFACE2
            _corner(preview,8)
            local function label(y,size,font)
                local l=Instance.new('TextLabel',panel)
                l.Position,l.Size=UDim2.fromOffset(62,y),UDim2.new(1,-70,0,20)
                l.BackgroundTransparency,l.TextXAlignment=1,Enum.TextXAlignment.Left
                l.Font,l.TextColor3=font,T.TEXT
                _fixedText(l,size)
                return l
            end
            label(9,14,Enum.Font.GothamBold).Text='Custom icon'
            local detail=label(30,12,Enum.Font.GothamMedium)
            detail.TextColor3=T.TEXT_DIM
            local input, strip, notice
            local function message(text) notice:Set(text) end
            local function draw()
                for _,item in strip:GetChildren() do if item:IsA('TextButton') then item:Destroy() end end
                for index,source in ipairs(sources) do
                    local tile=Instance.new('TextButton',strip)
                    tile.Name,tile.Text='SavedIcon',assetId(source) and tostring(index) or 'Link'
                    tile.Font,tile.TextSize,tile.TextColor3=Enum.Font.GothamBold,11,T.TEXT
                    tile.Position,tile.Size=UDim2.fromOffset(2+(index-1)*52,3),UDim2.fromOffset(44,44)
                    tile.BackgroundColor3=T.SURFACE2
                    _corner(tile,7); _stroke(tile,selected==source and T.ACCENT or T.BORDER,selected==source and 2 or 1)
                    Lib:SetReopenIcon(tile,source)
                    tile.Activated:Connect(function() ref:Set(source) end)
                end
                strip.CanvasSize=UDim2.fromOffset(#sources*52,0)
            end
            function ref:Get() return selected end
            function ref:Set(source)
                local raw=iconSource(source)
                if source~='' and not raw and not (type(source)=='string' and (table.find(customIcons,source) or source=='house' or source=='random')) then
                    message('Enter an image ID or an HTTPS link.'); return false
                end
                selected=raw or source
                local id=assetId(selected)
                local external=raw and not id
                local textOnly=external and not mediaId(selected,'Image')
                input:Set(selected)
                detail.Text=if id then 'Asset '..id elseif textOnly then 'Link saved as text' elseif external then 'Linked image' elseif selected=='' then 'No icon selected' else selected
                preview.Text=if external then 'Link' else '+'
                preview.TextSize=external and 12 or 22
                Lib:SetReopenIcon(preview,selected)
                Win:SetTitle(winData.title,textOnly and '' or selected)
                draw()
                message(textOnly and 'Use a Roblox ID or a supported direct image URL to display this icon.' or 'Used for the title and as the default reopen icon.')
                return true
            end
            function ref:Add(value)
                local source=iconSource(value)
                if not source then message('Enter an image ID or an HTTPS link.'); return false end
                local id=assetId(source)
                for _,prior in ipairs(sources) do
                    if prior==source or (id and assetId(prior)==id) then return self:Set(prior) end
                end
                if #sources>=8 then message('Remove an icon first. Maximum: 8.'); return false end
                table.insert(sources,source)
                self:Set(source)
                strip.CanvasPosition=Vector2.new(math.max(0,#sources*52-strip.AbsoluteSize.X),0)
                return true
            end
            ref.Saved={}
            function ref.Saved:Get() return table.clone(sources) end
            function ref.Saved:Set(values)
                if type(values)~='table' then return end
                table.clear(sources)
                for _,v in ipairs(values) do
                    local raw=iconSource(v)
                    if raw and not table.find(sources,raw) then table.insert(sources,raw) end
                    if #sources==8 then break end
                end
                draw()
            end
            input=Folder:InputRow('Asset ID or image link','Add icon',function(text) ref:Add(text) end)
            ref.Box=input.Box
            strip=Instance.new('ScrollingFrame',content)
            strip.Name,strip.LayoutOrder='SavedIcons',fnxt()
            strip.BackgroundTransparency,strip.BorderSizePixel=1,0
            strip.Size,strip.ScrollBarThickness=UDim2.new(1,0,0,52),3
            strip.ScrollingDirection,strip.ScrollBarImageColor3=Enum.ScrollingDirection.X,T.ACCENT
            notice=Folder:Label('')
            Folder:ButtonRow('Remove icon',function()
                local idx=table.find(sources,selected)
                if idx then table.remove(sources,idx) end
                ref:Set('')
                message('Icon removed. Save to update your profile.')
            end,'Save icon',function()
                if input:Get()~=selected and not ref:Add(input:Get()) then return end
                if not save then message('Use Profiles to save your icons.'); return end
                local ok,result=save(selected,ref.Saved:Get())
                message(ok and ('Saved to '..result) or result or 'Could not save icon.')
            end)
            preview.Activated:Connect(function() input.Box:CaptureFocus() end)
            ref:Set('')
            return ref
        end

        function Folder:IconPicker(title)
            local names={"orbit","prism","pulse","spark","house","random"}
            local group=Instance.new("Frame",content)
            group.Name,group.LayoutOrder,group.BackgroundTransparency="IconPicker",fnxt(),1
            local label=Instance.new("TextLabel",group)
            label.Text,label.TextColor3,label.BackgroundTransparency=title or "Window icon",T.TEXT,1
            label.Font,label.TextSize,label.TextXAlignment=Enum.Font.GothamBold,13,Enum.TextXAlignment.Left
            label.Size=UDim2.new(1,0,0,22)
            local tiles,selected={},nil
            local ref={}
            function ref:Get() return selected end
            function ref:Set(name)
                if not table.find(names,name) then return end
                if name=="random" then
                    local options=table.clone(customIcons)
                    local index=table.find(options,selected)
                    if index then table.remove(options,index) end
                    name=options[iconRandom:NextInteger(1,#options)]
                end
                selected=name
                Win:SetTitle(winData.title,name)
                for i,btn in ipairs(tiles) do
                    local active=names[i]==name
                    btn.UIStroke.Color=active and T.ACCENT or T.BORDER
                    btn.UIStroke.Thickness=active and 2 or 1
                    btn.BackgroundColor3=active and T.SURFACE2 or T.SURFACE
                    btn.Mark.Visible=active
                end
            end
            for i,name in ipairs(names) do
                local btn=Instance.new("TextButton",group)
                btn.Name,btn.Text,btn.AutoButtonColor=name,"",false
                _corner(btn,8); _stroke(btn)
                local pic=modernIcon(btn,name=="random" and "dice" or name,0,T.TEXT)
                pic.Position=UDim2.new(0.5,-9,0,9)
                local caption=Instance.new("TextLabel",btn)
                caption.Text=name=="random" and "Shuffle" or name:sub(1,1):upper()..name:sub(2)
                caption.BackgroundTransparency,caption.TextColor3=1,T.TEXT
                caption.Font,caption.TextSize=Enum.Font.GothamMedium,12
                caption.Position,caption.Size=UDim2.fromOffset(0,29),UDim2.new(1,0,0,20)
                local mark=Instance.new("Frame",btn)
                mark.Name,mark.BackgroundColor3="Mark",T.ACCENT
                mark.Size,mark.Position=UDim2.fromOffset(6,6),UDim2.new(1,-13,0,7)
                _corner(mark,3)
                btn.Activated:Connect(function() ref:Set(name) end)
                btn.MouseEnter:Connect(function() if selected~=name then btn.BackgroundColor3=T.SURFACE2 end end)
                btn.MouseLeave:Connect(function() if selected~=name then btn.BackgroundColor3=T.SURFACE end end)
                tiles[i]=btn
            end
            track(function(w)
                local width=fRowWidth(w)
                local n=width>=360 and 6 or (width>=184 and 3 or 2)
                group.Size=UDim2.new(1,0,0,24+math.ceil(#names/n)*62)
                for i,b in ipairs(tiles) do
                    b.Size=UDim2.new(1/n,-8,0,54)
                    b.Position=UDim2.new(((i-1)%n)/n,4,0,26+math.floor((i-1)/n)*62)
                end
            end)
            ref:Set("random")
            updateCanvas()
            return ref
        end

		function Folder:ThemePicker(headerText: string?, icon: any)
			return _makeThemePicker(Folder, headerText, icon)
		end

		-- the same two-controls-on-one-row elements as on the window
		function Folder:InputRow(placeholder: string, buttonText: string, callback: ((string) -> ())?)
			local IR, row = _buildInputRow(content, fnxt, _ROW_DIMS.folder, placeholder, buttonText, callback)
			fFind(buttonText, row, IR.Button, placeholder)
			updateCanvas()
			return IR
		end

		function Folder:ButtonRow(leftText: string, leftCallback: (() -> ())?, rightText: string, rightCallback: (() -> ())?, middleText: string?, middleCallback: (() -> ())?, middleRightText: string?, middleRightCallback: (() -> ())?)
			local BR, row = _buildButtonRow(content, fnxt, _ROW_DIMS.folder, leftText, leftCallback, rightText, rightCallback, middleText, middleCallback, middleRightText, middleRightCallback)
			fFind(leftText, row, BR.Left)
			fFind(rightText, row, BR.Right)
			if BR.Middle then fFind(middleText, row, BR.Middle) end
			if BR.MiddleRight then fFind(middleRightText, row, BR.MiddleRight) end
			updateCanvas()
			return BR
		end

		return Folder
	end

	if withSettings then Win.Settings = addSettings(Win, winData) end
	updateCanvas()
	return Win
end

-- The search window: a window with a search box that lists what the other windows hold and jumps to what is tapped.
-- There is one; asking again gives it back, until it is closed. title, icon and placeholder are optional.
function Lib:CreateSearch(title: string?, icon: string?, placeholder: string?)
	if _searchWin then return _searchWin end
	local win = Lib:CreateWindow(title or "Search", icon, { hidden = true, onClose = function() _searchWin = nil end })
	win:SearchBox(placeholder)   -- (the box has the default hint)
	_searchWin = win
	return win
end

-- ============================================================
-- CONFIG STORE  (file layer behind the config list)
-- ============================================================
-- #region store
-- Plain Lua on purpose (no type annotations) so it can be tested outside Roblox.
-- `fs` holds the executor's file functions; any of them may be nil.

-- letters, numbers, space, _ and -, trimmed, at most 32 characters
local function _cleanConfigName(raw)
	local n = tostring(raw or "")
	n = n:gsub("%.json$", "")
	n = n:gsub("[^%w _%-]", "")
	n = n:gsub("^%s+", "")
	n = n:sub(1, 32)
	n = n:gsub("%s+$", "")
	return n
end

local function _newConfigStore(folder, fs)
	fs = fs or {}
	local store = {}
	local known = {}  -- configs saved this session; the list falls back to these without listfiles

	-- names of the saved configs, sorted A-Z (no .json)
	function store.list()
		local names = {}
		if not fs.listfiles then
			for name in pairs(known) do names[#names + 1] = name end
		elseif fs.isfolder and fs.isfolder(folder) then
			local ok, files = pcall(fs.listfiles, folder)
			if ok and type(files) == "table" then
				for _, p in ipairs(files) do
					local base = tostring(p):match("([^/\\]+)$")
					local name = base and base:lower():sub(-5) == '.json' and base:sub(1,-6)
					if name and name~='' and _cleanConfigName(name)==name then
						names[#names + 1] = name
					end
				end
			end
		end
		table.sort(names, function(a, b)
			local la, lb = a:lower(), b:lower()
			if la == lb then return a < b end
			return la < lb
		end)
		return names
	end

	local function file(name) return folder .. "/" .. name .. ".json" end

	function store.exists(name)
		name = _cleanConfigName(name)
		if name == "" or not fs.isfile then return false end
		local ok, found = pcall(fs.isfile, file(name))
		return ok and found == true
	end

	-- saves text to <folder>/<name>.json. Returns true, cleanedName  or  false, reason
	function store.write(name, text)
		name = _cleanConfigName(name)
		if name == "" then return false, "Enter a name first" end
		if not (fs.writefile and fs.isfolder and fs.makefolder) then
			return false, "Your executor can't save files"
		end
		local ok, err = pcall(function()
			if not fs.isfolder(folder) then fs.makefolder(folder) end
			fs.writefile(file(name), text)
		end)
		if not ok then return false, "Couldn't save: " .. tostring(err) end
		known[name] = true
		return true, name
	end

	-- returns the saved text, or nil, reason
	function store.read(name)
		name = _cleanConfigName(name)
		if not store.exists(name) or not fs.readfile then return nil, "Config not found" end
		local ok, text = pcall(fs.readfile, file(name))
		if not ok then return nil, "Couldn't read: " .. tostring(text) end
		return text
	end

	function store.delete(name)
		name = _cleanConfigName(name)
		if not store.exists(name) then return false, "Config not found" end
		if not fs.delfile then return false, "Your executor can't delete files" end
		local ok, err = pcall(fs.delfile, file(name))
		if not ok then return false, "Couldn't delete: " .. tostring(err) end
		known[name] = nil
		return true
	end

	-- moves old -> new. Returns true, cleanedNewName  or  false, reason
	function store.rename(old, new)
		old, new = _cleanConfigName(old), _cleanConfigName(new)
		if new == "" then return false, "Enter a name first" end
		if not store.exists(old) then return false, "Config not found" end
		if old == new then return true, new end
		-- only the letter case changed: on Windows that is the same file
		local sameFile = old:lower() == new:lower()
		if not sameFile and store.exists(new) then return false, "Name already used" end
		if not fs.delfile then return false, "Your executor can't delete files" end
		local text, err = store.read(old)
		if not text then return false, err end
		if sameFile then
			local ok, derr = store.delete(old)
			if not ok then return false, derr end
			local wok, werr = store.write(new, text)
			if not wok then store.write(old, text); return false, werr end
		else
			local wok, werr = store.write(new, text)
			if not wok then return false, werr end
			local dok, derr = store.delete(old)
			if not dok then store.delete(new); return false, derr end
		end
		return true, new
	end

	-- AUTO LOAD SETTING: <folder>/autoload.txt holds "on" or "off", then the name of the config the
	-- next run starts with. A .txt on purpose: it never shows up in the list of configs.
	local function autoloadFile() return folder .. "/autoload.txt" end

	-- returns enabled (true / false), name (the config to start with, or nil)
	function store.readAutoload()
		if not (fs.isfile and fs.readfile) then return false, nil end
		local okFile, found = pcall(fs.isfile, autoloadFile())
		if not okFile or found ~= true then return false, nil end
		local okRead, text = pcall(fs.readfile, autoloadFile())
		if not okRead or type(text) ~= "string" then return false, nil end
		local state, rest = text:match("^%s*(%a*)%s*(.-)%s*$")
		if not state or state:lower() ~= "on" then return false, nil end
		local name = _cleanConfigName(rest:match("^[^\r\n]*"))
		return true, name ~= "" and name or nil
	end

	-- saves the setting (the name only matters when it is on). Returns true  or  false, reason
	function store.writeAutoload(enabled, name)
		if not (fs.writefile and fs.isfolder and fs.makefolder) then
			return false, "Your executor can't save files"
		end
		local text = enabled and ("on\n" .. _cleanConfigName(name)) or "off"
		local ok, err = pcall(function()
			if not fs.isfolder(folder) then fs.makefolder(folder) end
			fs.writefile(autoloadFile(), text)
		end)
		if not ok then return false, "Couldn't save: " .. tostring(err) end
		return true
	end

	return store
end
-- #endregion store

-- Only the two editor folders use Real's filesystem. Other library instances retain their session store.
local editorRoot='Arod UI'
local controlFolder=editorRoot..'/Configs'
local themeFolder=editorRoot..'/Themes'
local sessionFiles={isfolder=isfolder,makefolder=makefolder,isfile=isfile,readfile=readfile,
    writefile=writefile,listfiles=listfiles,delfile=delfile}
local persistent=true
for key in sessionFiles do
    if type(env[key])~='function' then persistent=false; break end
end
local function openStore(folder)
    if persistent and (folder==controlFolder or folder==themeFolder) then
        local ok=pcall(function() if not env.isfolder(folder) then env.makefolder(folder) end end)
        if not ok then warn('Arod could not open its workspace folder: '..folder) end
        return _newConfigStore(folder,env)
    end
    return _newConfigStore(folder,sessionFiles)
end
Lib.UI.ControlFolder,Lib.UI.Persistent=controlFolder,persistent
Lib.UI.ThemeStore=function() return openStore(themeFolder) end
Lib.UI.CleanName=_cleanConfigName

local function normalizeIcons(d)
    if d.icon==nil or d.icon=='' then d.icon=d.reopenIcon or '' end
    if not iconSource(d.icon) and not table.find({'','spark','pulse','prism','orbit','house','random'},d.icon) then return false,'Invalid icon' end
    if d.savedIcons==nil then d.savedIcons=iconSource(d.icon) and {d.icon} or {} end
    if type(d.savedIcons)~='table' or #d.savedIcons>8 then return false,'Invalid icon list' end
    for k,v in pairs(d.savedIcons) do
        if type(k)~='number' or k%1~=0 or k<1 or k>#d.savedIcons or not iconSource(v) then return false,'Invalid saved icon' end
    end
    d.reopenIcon=nil
    return true
end
Lib.UI.NormalizeIcons=normalizeIcons

-- ============================================================
-- CONFIG SYSTEM  (Rayfield-style)
--
-- Usage:
--   local Cfg = Lib:CreateConfig("hi", "hi.json")
--   -- Option A: manual register then load
--   Cfg:Register("MyToggle",   toggleRef,   false)
--   Cfg:Register("MyDropdown", dropdownRef, "Option1")
--   Cfg:Register("MySlider",   sliderRef,   50)
--   Cfg:Register("MyKeybind",  keybindRef,  Enum.KeyCode.F)
--   Cfg:Load()   -- call after all Register() calls
--
--   -- Option B: Attach() — registers + wraps callback + auto-saves
--   local myToggle = Win:Toggle("Godmode", false,
--       Cfg:Attach("Godmode", nil, false, function(v) ... end))
--   Cfg:Attach("Godmode", myToggle, false)  -- call after to link ref
--   Cfg:Load()
--
--   -- Option C: one-liner Bind()
--   local myToggle = Win:Toggle("Godmode", false,
--       Cfg:Bind("Godmode", false, function(v) ... end))
--   -- then after: Cfg:Link("Godmode", myToggle)
--   Cfg:Load()
-- ============================================================
function Lib:CreateConfig(folderName: string, fileName: string)
	local CFG_FOLDER = folderName or "455Hub_Configs"
	-- the config that Save() / Load() use (nil once it has been deleted from the list)
	local currentName = _cleanConfigName(fileName or "config.json")
	if currentName == "" then currentName = "config" end
	local store = openStore(CFG_FOLDER)
	local controlsOnly=CFG_FOLDER==controlFolder

	-- AUTO LOAD: while it is on, the config you load, save or create is remembered between runs, and the
	-- next run starts with it as the current config (so Config:Load() puts it on the controls)
	local autoLoad = false
	do
		local on, remembered = store.readAutoload()
		autoLoad = on
		if on and remembered and store.exists(remembered) then currentName = remembered end
	end
	-- every change of the current config goes through here, so auto load can remember it
	local function _setCurrent(name)
		currentName = name
		if autoLoad then store.writeAutoload(true, currentName) end
	end

	local _entries: {[string]: {ref: any, default: any}} = {}
	local HttpService = game:GetService("HttpService")

	local function _canUseFiles(): boolean
		return (writefile ~= nil) and (readfile ~= nil)
			and (isfile ~= nil) and (isfolder ~= nil) and (makefolder ~= nil)
	end

	local function _serialize(val: any): any
		local t = typeof(val)
		if t == "boolean" or t == "number" or t == "string" then
			return val
		elseif t == "EnumItem" then
			return { __type = "KeyCode", name = val.Name }
		elseif t == "table" then
			return table.clone(val)
		end
		return nil
	end

	local function _deserialize(raw: any): any
		if type(raw) == "table" and raw.__type == "KeyCode" then
			local ok, kc = pcall(function()
				return (Enum.KeyCode :: any)[raw.name]
			end)
			return ok and kc or nil
		end
		return raw
	end

	-- current value of every registered element, ready for JSON
	local function _collect()
		local data = {}
		for key, entry in pairs(_entries) do
			local ref = entry.ref
			if ref and ref.Get then
				local ok, val = pcall(function() return ref:Get() end)
				if ok then
					local s = _serialize(val)
					if val == nil and ref._keybind then s = {__type="Unbound"} end
					if s ~= nil then data[key] = s end
				end
			end
		end
		return data
	end

	local function _encode()
		local ok, text = pcall(function() return HttpService:JSONEncode(_collect()) end)
		if not ok then return nil, "Couldn't turn the settings into a file" end
		return text
	end

	-- put saved values on the elements; anything missing falls back to its default
	local function _apply(data)
		for key, entry in pairs(_entries) do
			local ref = entry.ref
			if ref and ref.Set then
				local saved = data[key]
				if ref._keybind and type(saved)=="table" and saved.__type=="Unbound" then
					ref:Set(nil)
				elseif saved ~= nil then
					pcall(function() ref:Set(_deserialize(saved)) end)
				elseif entry.default ~= nil then
					pcall(function() ref:Set(entry.default) end)
				end
			end
		end
	end

	local Config = {}

	-- Register an element ref + default value under key
	function Config:Register(key: string, ref: any, default: any)
		_entries[key] = { ref = ref, default = default }
	end

	-- Link a ref to an already-registered key (use after Bind/callback creation)
	function Config:Link(key: string, ref: any)
		if _entries[key] then
			_entries[key].ref = ref
		else
			_entries[key] = { ref = ref, default = nil }
		end
	end

	-- Save all registered values to the current config (inside CFG_FOLDER)
	function Config:Save()
		if not _canUseFiles() or not currentName then return end
		local text, err = _encode()
		if text then
			local ok, werr = store.write(currentName, text)
			if ok then return end
			err = werr
		end
		warn("[455Hub Config] Save failed:", err)
	end

	local validateCode
	-- Load saved values and apply to refs; falls back to defaults
	function Config:Load()
		if controlsOnly and currentName then return self:LoadFrom(currentName) end
		if not _canUseFiles() or not currentName then
			for _, entry in pairs(_entries) do
				if entry.ref and entry.ref.Set and entry.default ~= nil then
					pcall(function() entry.ref:Set(entry.default) end)
				end
			end
			return
		end

		local data = {}
		local text = store.read(currentName)  -- nil when there is no file yet
		if text then
			local ok, decoded = pcall(function() return HttpService:JSONDecode(text) end)
			if ok and type(decoded) == "table" then
				data = decoded
			else
				warn("[455Hub Config] Load failed:", decoded)
			end
		end
		_apply(data)
		return
	end

	-- Reset all to defaults and delete the saved file
	function Config:Reset()
		for _, entry in pairs(_entries) do
			if entry.ref and entry.ref.Set and entry.default ~= nil then
				pcall(function() entry.ref:Set(entry.default) end)
			end
		end
		if _canUseFiles() and currentName then
			store.delete(currentName)
		end
	end

	-- ---- config list: several named configs in the config folder ----

	-- name of the config Save() / Load() use right now (nil if none)
	function Config:Current() return currentName end

	function Config:SetCurrent(name)
		local n = _cleanConfigName(name)
		_setCurrent(n ~= "" and n or nil)
	end

	-- saved config names, A-Z
	function Config:List() return store.list() end

	-- same as List(); call it to pick up files added or removed outside the script
	function Config:Refresh() return store.list() end

	-- save the current values as <name>.json and make it the current config
	function Config:SaveAs(name)
		local text, err = _encode()
		if not text then return false, err end
		local ok, res = store.write(name, text)
		if not ok then return false, res end
		_setCurrent(res)
		return true, res
	end

	-- apply <name>.json to the elements and make it the current config
	function Config:LoadFrom(name)
		local text, err = store.read(name)
		if not text then return false, err end
		local ok,data
		if controlsOnly then
			ok,data=validateCode(text,true)
			if not ok then return false,data end
		else
			ok,data=pcall(function() return HttpService:JSONDecode(text) end)
		end
		if not ok or type(data) ~= "table" then return false, "Config file is damaged" end
		_apply(data)
		_setCurrent(_cleanConfigName(name))
		return true, currentName
	end

	function Config:Rename(old, new)
		local ok, res = store.rename(old, new)
		if not ok then return false, res end
		if currentName and _cleanConfigName(old) == currentName then _setCurrent(res) end
		return true, res
	end

	-- deleting the current config stops Save() from writing until you pick another one
	function Config:Delete(name)
		local ok, err = store.delete(name)
		if not ok then return false, err end
		if _cleanConfigName(name) == currentName then _setCurrent(nil) end
		return true
	end

	-- ---- auto load: start the next run with the config you were using ----

	-- is auto load on? (the manager's "Auto load config" toggle shows this)
	function Config:GetAutoLoad(): boolean return autoLoad end

	-- While it is on, the config you last loaded, saved or created is remembered (<folder>/autoload.txt)
	-- and the next run starts with it as the current config, so your script's Config:Load() applies it.
	-- Returns true  or  false, reason
	function Config:SetAutoLoad(on: boolean)
		on = on == true
		local ok, err = store.writeAutoload(on, currentName)
		if not ok then return false, err end
		autoLoad = on
		return true
	end

	--[[
		CreateManager: the config UI in one call, in four rows so the window stays short on a phone:
		a name box with a "Create config" button, the config list (pencil renames, X deletes, arrows
		refresh), "Load selected" | "Save to selected" side by side, and an "Auto load config" toggle.
		`target` is a window or a folder. Clicking a row only selects it; Load applies it.
		Auto load config: while it is on, the config you last loaded, saved or created is remembered and
		the next run of your script starts with it, so the Config:Load() in your script applies it.
		opts (optional): { title = "Configs", icon = "folder", icons = false }. icons = false leaves the
		list icon out (for a window that has none). Returns the list.

			local Cfg = Library:CreateConfig("MyHub", "default")
			-- ...create your elements and Cfg:Register / Cfg:Link them...
			Cfg:CreateManager(Window)
	]]
	function Config:CreateManager(target: any, opts: any)
		opts = opts or {}
		local useIcons = opts.icons ~= false
		local list: any = nil
		local function say(text: string, kind: string)
			if list then list:Status(text, kind) end
		end

		local nameRow: any = nil
		nameRow = target:InputRow("Name your config", "Create config", function(text: string)
			if store.exists(text) then say("Name already used. Select it to save.","error"); return end
			local ok, res = Config:SaveAs(text)
			if not ok then say(res or "Couldn't save", "error"); return end
			nameRow:Clear()
			list:SetItems(Config:List())
			list:Set(res)
			say("Created " .. res, "ok")
		end)

		list = target:ConfigList(opts.title or "Configs", Config:List(), {
			onSelect  = function() end,   -- picking a row does nothing until Load or Save is pressed
			onRename  = function(old, new) return Config:Rename(old, new) end,
			onDelete  = function(name) return Config:Delete(name) end,
			onRefresh = function() return Config:Refresh() end,
			emptyText = "No configs yet. Name one above and press Create.",
		}, useIcons and (opts.icon or "folder") or nil)
		if Config:Current() then list:Set(Config:Current()) end

		target:ButtonRow("Load selected", function()
			local name = list:Get()
			if not name then say("Pick a config first", "error"); return end
			local ok, err = Config:LoadFrom(name)
			if ok then say("Loaded " .. name, "ok") else say(err or "Couldn't load", "error") end
		end, "Save to selected", function()
			local name = list:Get()
			if not name then say("Pick a config first", "error"); return end
			local ok, err = Config:SaveAs(name)
			if ok then say("Saved " .. name, "ok") else say(err or "Couldn't save", "error") end
		end)

		if opts.autoLoad == false then return list end
		local autoRow: any = nil
		autoRow = target:Toggle("Auto load config", Config:GetAutoLoad(), function(on: boolean)
			local name = list:Get()
            if on and not name then autoRow:Set(false); say("Select a saved profile first", "error"); return end
            local previous = Config:Current()
            if on then Config:SetCurrent(name) end
            local ok, err = Config:SetAutoLoad(on)
            if not ok then Config:SetCurrent(previous) end
			if not ok then
				autoRow:Set(not on)   -- it could not be saved, so the toggle goes back
				say(err or "Couldn't change it", "error")
				return
			end
			if not on then say("Auto load off", "ok"); return end
			local current = Config:Current()
			say(current and ("Auto load on: " .. current) or "Auto load on. Load or save a config to pick it", "ok")
		end, useIcons and "zap" or nil)

		return list
	end

	--[[
		AutoSave — register ref+default+callback, return wrapped callback
		that auto-saves after every change. Legacy helper.

		local myTgl = Win:Toggle("X", false, Cfg:AutoSave(nil,"X",false, function(v) end))
		Cfg:Link("X", myTgl)
		Cfg:Load()
	]]
	function Config:AutoSave(ref: any, key: string, default: any, callback: any)
		self:Register(key, ref, default)
		return function(val: any)
			if callback then pcall(callback, val) end
			task.defer(function() self:Save() end)
		end
	end

	--[[
		Bind — NEW Rayfield-style helper.
		Returns a callback wrapper that auto-saves; link the ref afterward.

		Example (Toggle):
			local myTgl = Win:Toggle("ESP", false,
			    Cfg:Bind("ESP", false, function(v) espEnabled = v end))
			Cfg:Link("ESP", myTgl)

		Example (Dropdown):
			local myDrop = Win:Dropdown("Team", {"Red","Blue"},
			    Cfg:Bind("Team", "Red", function(v) team = v end))
			Cfg:Link("Team", myDrop)

		Then call Cfg:Load() once after all Bind/Link calls.
	]]
	function Config:Bind(key: string, default: any, callback: any)
		-- pre-register with no ref yet; Link() fills it in after element is created
		if not _entries[key] then
			_entries[key] = { ref = nil, default = default }
		else
			_entries[key].default = default
		end
		return function(val: any)
			if callback then pcall(callback, val) end
			task.defer(function() self:Save() end)
		end
	end

	function Config:SaveIcons(name,source,icons)
        if controlsOnly then return false,'Save icons in a theme.' end
        if not name then return false,'Select a profile first.' end
        local raw,err=store.read(name)
        if not raw then return false,err end
        local ok,data=pcall(function() return HttpService:JSONDecode(raw) end)
        if not ok or type(data)~='table' then return false,'Invalid profile.' end
        data.icon,data.savedIcons,data.reopenIcon=source,icons,nil
        return store.write(name,HttpService:JSONEncode(data))
    end
    function Config:ExportCode() return _encode() end
	function Config:ReadCode(name) return store.read(name) end
	validateCode=function(text,fromDisk)
		if type(text)~="string" or #text>(fromDisk and 32768 or 4096) then return false,"Invalid config code" end
		local ok,d=pcall(function() return HttpService:JSONDecode(text) end)
		if not ok or type(d)~="table" or type(d.notifications)~="boolean" or type(d.volume)~="number" or not (d.volume>=0 and d.volume<=100)
			or not table.find({"Low","Medium","High"},d.quality) or type(d.alerts)~="table" or #d.alerts>2
			or type(d.name)~="string" or #d.name>256 then return false,"Invalid config code" end
		if controlsOnly then
			-- A legacy export can be imported separately in either editor.
			local entry=_entries.preferences
			if entry and d.preferences==nil and type(d.appearance)=='table' then
				d.preferences=entry.ref:Extract(d.appearance)
			end
			for key in d do if not _entries[key] then d[key]=nil end end
		else
			if type(d.theme)~='string' or not Lib:ThemeColors(d.theme) then return false,'Invalid theme' end
			local valid,reason=normalizeIcons(d)
			if not valid then return false,reason end
		end
		for key,entry in _entries do
			if d[key]~=nil and entry.ref and entry.ref.Validate and not entry.ref:Validate(d[key]) then return false,'Invalid '..key end
		end
		local seen={}
		for k,v in pairs(d.alerts) do
			if type(k)~="number" or k%1~=0 or k<1 or k>#d.alerts or not table.find({"Friends","Messages","Events"},v) or seen[v] then return false,"Invalid alerts" end
			seen[v]=true
		end
        if d.shortcut~=nil and (type(d.shortcut)~="table" or (d.shortcut.__type~="Unbound" and typeof(_deserialize(d.shortcut))~="EnumItem")) then return false,"Invalid shortcut" end
		return true,fromDisk and d or HttpService:JSONEncode(d)
	end
	function Config:SaveCode(name,text,original)
		local ok,code=validateCode(text)
		if not ok then return false,code end
		local existing=store.read(name)
		if not existing or existing~=original then return false,'Profile changed or removed. Reopen it with Edit.' end
		local written,err=store.write(name,code)
		if not written then return false,err end
		return self:LoadFrom(name)
	end
	function Config:ImportCode(raw)
		local ok,text=validateCode(raw)
		if not ok then return false,text end
		local n=1
		while store.exists("Imported "..n) do n+=1 end
		local name="Imported "..n
		local written,err=store.write(name,text)
		if not written then return false,err end
		return self:LoadFrom(name)
	end
	return Config
end

function Lib:Start()
	_loaded = true
	for _, fn in ipairs(_pendingShow) do fn() end
	_pendingShow = {}
	_reposition()
end

return Lib
