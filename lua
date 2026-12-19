--// Crimson Hub - Christmas Update (3-column UI)
--// RightShift = hide/show  |  API: _G.CrimsonHub
 
if _G.CrimsonHub and _G.CrimsonHub.Destroy then
	pcall(_G.CrimsonHub.Destroy)
end
 
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
 
local Player = Players.LocalPlayer
 
--------------------------------------------------------------------
-- CONFIG / STATE / THEME
--------------------------------------------------------------------
local Config = {
	Speed = 28,
	MinSpeed = 5,
	MaxSpeed = 80,
	Depth = 3.5,
	CollectRadius = 8,
	CoinTimeout = 4,
}
 
local State = {
	Running = false,
	RunId = 0,
	Coins = 0,
	StartTime = 0,
	ElapsedBeforePause = 0,
}
 
local Theme = {
	Bg = Color3.fromRGB(14, 10, 12),
	Card = Color3.fromRGB(24, 16, 19),
	CardLight = Color3.fromRGB(40, 26, 31),
	Accent = Color3.fromRGB(228, 34, 56),
	TabOn = Color3.fromRGB(105, 14, 30),
	Stroke = Color3.fromRGB(205, 35, 55),
	Gold = Color3.fromRGB(240, 195, 85),
	Text = Color3.fromRGB(255, 255, 255),
	SubText = Color3.fromRGB(178, 160, 166),
	Off = Color3.fromRGB(78, 62, 68),
	Candy = Color3.fromRGB(215, 30, 50),
}
 
local Connections = {}
local Destroyed = false
 
local function Connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(Connections, c)
	return c
end
 
local function Corner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = inst
	return c
end
 
local function Stroke(inst, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Stroke
	s.Thickness = thickness or 1.5
	s.Parent = inst
	return s
end
 
local OrderCounter = 0
local function N()
	OrderCounter += 1
	return OrderCounter
end
 
local function Label(parent, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = props.Font or Enum.Font.GothamMedium
	l.TextSize = props.Size or 14
	l.TextColor3 = props.Color or Theme.Text
	l.TextXAlignment = props.AlignX or Enum.TextXAlignment.Left
	l.TextYAlignment = props.AlignY or Enum.TextYAlignment.Center
	l.TextWrapped = props.Wrap or false
	l.Text = props.Text or ""
	l.Size = props.Dim or UDim2.new(1, 0, 1, 0)
	l.Position = props.Pos or UDim2.new()
	if props.Parent then l.Parent = props.Parent end
	return l
end
 
--------------------------------------------------------------------
-- ROOT GUI
--------------------------------------------------------------------
local function GetGuiParent()
	local ok, hui = pcall(function()
		return gethui and gethui()
	end)
	if ok and hui then return hui end
	return CoreGui
end
 
local Gui = Instance.new("ScreenGui")
Gui.Name = "CrimsonHub"
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 999999999
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.ResetOnSpawn = false
Gui.Parent = GetGuiParent()
 
--------------------------------------------------------------------
-- SNOW
--------------------------------------------------------------------
local SnowSystems = {}
 
local function CreateSnow(parent, count)
	local Holder = Instance.new("Frame")
	Holder.Name = "Snow"
	Holder.BackgroundTransparency = 1
	Holder.BorderSizePixel = 0
	Holder.Size = UDim2.new(1, 0, 1, 0)
	Holder.ClipsDescendants = true
	Holder.ZIndex = 20
	Holder.Parent = parent
 
	local flakes = {}
	for i = 1, count do
		local f
		local size = math.random(2, 5)
		if i % 6 == 0 then
			f = Instance.new("TextLabel")
			f.BackgroundTransparency = 1
			f.Text = "❄"
			f.TextSize = math.random(12, 22)
			f.TextColor3 = Color3.new(1, 1, 1)
			f.TextTransparency = math.random(35, 65) / 100
			f.Size = UDim2.new(0, 22, 0, 22)
			size = 5
		else
			f = Instance.new("Frame")
			f.Size = UDim2.new(0, size, 0, size)
			f.BackgroundColor3 = Color3.new(1, 1, 1)
			f.BackgroundTransparency = math.random(10, 45) / 100
			f.BorderSizePixel = 0
			Corner(f, size)
		end
		f.ZIndex = 20
		f.Parent = Holder
		flakes[i] = {
			Frame = f,
			X = math.random(),
			Y = math.random(),
			Speed = 0.06 + size * 0.025,
			Phase = math.random() * 6.28,
			Sway = 0.01 + math.random() * 0.02,
		}
	end
 
	table.insert(SnowSystems, { Holder = Holder, Flakes = flakes })
	return Holder
end
 
Connect(RunService.Heartbeat, function(dt)
	local t = os.clock()
	for i = #SnowSystems, 1, -1 do
		local sys = SnowSystems[i]
		if not sys.Holder.Parent then
			table.remove(SnowSystems, i)
		elseif sys.Holder.Visible then
			for _, fl in ipairs(sys.Flakes) do
				fl.Y += fl.Speed * dt
				if fl.Y > 1.02 then
					fl.Y = -0.04
					fl.X = math.random()
				end
				fl.Frame.Position = UDim2.new(fl.X + math.sin(t + fl.Phase) * fl.Sway, 0, fl.Y, 0)
			end
		end
	end
end)
 
--------------------------------------------------------------------
-- TOAST
--------------------------------------------------------------------
local Toast = Instance.new("TextLabel")
Toast.AnchorPoint = Vector2.new(0.5, 0)
Toast.Position = UDim2.new(0.5, 0, 0, -50)
Toast.Size = UDim2.new(0, 300, 0, 36)
Toast.BackgroundColor3 = Theme.Card
Toast.TextColor3 = Theme.Text
Toast.Font = Enum.Font.GothamMedium
Toast.TextSize = 14
Toast.Text = ""
Toast.ZIndex = 100
Toast.Parent = Gui
Corner(Toast, 8)
Stroke(Toast, Theme.Gold, 1.5)
 
local ToastId = 0
local function Notify(text)
	ToastId += 1
	local id = ToastId
	Toast.Text = text
	TweenService:Create(Toast, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Position = UDim2.new(0.5, 0, 0, 20) }):Play()
	task.delay(2.2, function()
		if ToastId == id and Toast.Parent then
			TweenService:Create(Toast, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, -50) }):Play()
		end
	end)
end
 
--------------------------------------------------------------------
-- MAIN WINDOW
--------------------------------------------------------------------
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.AnchorPoint = Vector2.new(0.5, 0.5)
Main.Position = UDim2.new(0.5, 0, 0.5, 0)
Main.Size = UDim2.new(0, 710, 0, 400)
Main.BackgroundColor3 = Theme.Bg
Main.BorderSizePixel = 0
Main.Active = true
Main.Visible = false
Main.Parent = Gui
Corner(Main, 12)
 
local Scale = Instance.new("UIScale", Main)
local function UpdateScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	Scale.Scale = math.clamp(math.min(vp.X / 840, vp.Y / 520), 0.45, 1)
end
UpdateScale()
if workspace.CurrentCamera then
	Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), UpdateScale)
end
 
-- Candy cane border (pula-puting guhit)
local Border = Instance.new("Frame")
Border.Name = "CandyBorder"
Border.BackgroundTransparency = 1
Border.Size = UDim2.new(1, 0, 1, 0)
Border.ClipsDescendants = true
Border.ZIndex = 2
Border.Parent = Main
Corner(Border, 12)
 
do
	local W, H, T, S = 710, 400, 5, 10
	local function block(x, y, w, h, idx)
		local b = Instance.new("Frame")
		b.BorderSizePixel = 0
		b.Position = UDim2.new(0, x, 0, y)
		b.Size = UDim2.new(0, w, 0, h)
		b.BackgroundColor3 = (idx % 2 == 0) and Theme.Candy or Color3.fromRGB(245, 245, 245)
		b.ZIndex = 2
		b.Parent = Border
	end
	for i = 0, math.ceil(W / S) do
		block(i * S, 0, S, T, i)
		block(i * S, H - T, S, T, i)
	end
	for i = 0, math.ceil(H / S) do
		block(0, i * S, T, S, i)
		block(W - T, i * S, T, S, i)
	end
end
 
-- Snow sa loob ng hub
local SnowHolder = CreateSnow(Main, 42)
 
-- Christmas lights sa taas
local LightColors = {
	Color3.fromRGB(255, 70, 70),
	Color3.fromRGB(70, 225, 110),
	Color3.fromRGB(255, 215, 90),
	Color3.fromRGB(95, 175, 255),
}
local Lights = {}
local LightRow = Instance.new("Frame")
LightRow.BackgroundTransparency = 1
LightRow.Size = UDim2.new(1, -30, 0, 10)
LightRow.Position = UDim2.new(0, 15, 0, 1)
LightRow.ZIndex = 12
LightRow.Parent = Main
for i = 1, 30 do
	local d = Instance.new("Frame")
	d.Size = UDim2.new(0, 7, 0, 7)
	d.Position = UDim2.new((i - 1) / 29, -3, 0, (i % 2) * 3)
	d.BackgroundColor3 = LightColors[(i - 1) % #LightColors + 1]
	d.BorderSizePixel = 0
	d.ZIndex = 12
	d.Parent = LightRow
	Corner(d, 4)
	Lights[i] = d
end
 
task.spawn(function()
	local phase = 0
	while not Destroyed do
		phase += 1
		if LightRow.Visible then
			for i, d in ipairs(Lights) do
				local on = ((i + phase) % 2 == 0)
				TweenService:Create(d, TweenInfo.new(0.3), { BackgroundTransparency = on and 0 or 0.65 }):Play()
			end
		end
		task.wait(0.6)
	end
end)
 
-- Banner: Christmas Update
local Banner = Instance.new("Frame")
Banner.Name = "Banner"
Banner.AnchorPoint = Vector2.new(0.5, 0)
Banner.Position = UDim2.new(0.5, 0, 0, -26)
Banner.Size = UDim2.new(0, 300, 0, 60)
Banner.BackgroundColor3 = Theme.Bg
Banner.BorderSizePixel = 0
Banner.ZIndex = 30
Banner.Active = true
Banner.Parent = Main
Corner(Banner, 14)
Stroke(Banner, Theme.Candy, 2)
 
local BannerTitle = Label(Banner, {
	Text = "Christmas Update",
	Font = Enum.Font.Fondamento,
	Size = 30,
	Color = Color3.fromRGB(235, 40, 60),
	AlignX = Enum.TextXAlignment.Center,
	Dim = UDim2.new(1, 0, 0, 36),
	Pos = UDim2.new(0, 0, 0, 4),
})
BannerTitle.ZIndex = 31
BannerTitle.TextStrokeColor3 = Color3.fromRGB(255, 255, 255)
BannerTitle.TextStrokeTransparency = 0.25
 
local BannerSub = Label(Banner, {
	Text = "🎄 New Holiday Features! ❄",
	Font = Enum.Font.GothamBold,
	Size = 14,
	AlignX = Enum.TextXAlignment.Center,
	Dim = UDim2.new(1, 0, 0, 18),
	Pos = UDim2.new(0, 0, 0, 38),
})
BannerSub.ZIndex = 31
 
--------------------------------------------------------------------
-- LAYOUT: Sidebar | Center | Right
--------------------------------------------------------------------
local function Panel(parent, pos, size)
	local f = Instance.new("Frame")
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = Theme.Card
	f.BorderSizePixel = 0
	f.ZIndex = 5
	f.Parent = parent
	Corner(f, 12)
	Stroke(f, Theme.Stroke, 1.5)
	return f
end
 
local Sidebar = Panel(Main, UDim2.new(0, 10, 0, 14), UDim2.new(0, 180, 0, 376))
local CenterHeader = Panel(Main, UDim2.new(0, 200, 0, 38), UDim2.new(0, 270, 0, 40))
local RightHeader = Panel(Main, UDim2.new(0, 480, 0, 38), UDim2.new(0, 220, 0, 40))
 
local CenterContent = Instance.new("Frame")
CenterContent.BackgroundTransparency = 1
CenterContent.Position = UDim2.new(0, 200, 0, 86)
CenterContent.Size = UDim2.new(0, 270, 0, 304)
CenterContent.ZIndex = 5
CenterContent.Parent = Main
 
local RightContent = Instance.new("Frame")
RightContent.BackgroundTransparency = 1
RightContent.Position = UDim2.new(0, 480, 0, 86)
RightContent.Size = UDim2.new(0, 220, 0, 304)
RightContent.ZIndex = 5
RightContent.Parent = Main
 
-- Sidebar header
local SideHeader = Instance.new("Frame")
SideHeader.BackgroundTransparency = 1
SideHeader.Size = UDim2.new(1, 0, 0, 58)
SideHeader.Active = true
SideHeader.ZIndex = 6
SideHeader.Parent = Sidebar
 
local Logo = Instance.new("TextLabel")
Logo.Size = UDim2.new(0, 36, 0, 36)
Logo.Position = UDim2.new(0, 12, 0, 12)
Logo.BackgroundColor3 = Theme.Accent
Logo.Font = Enum.Font.GothamBlack
Logo.TextSize = 22
Logo.TextColor3 = Theme.Text
Logo.Text = "C"
Logo.ZIndex = 6
Logo.Parent = SideHeader
Corner(Logo, 10)
 
local HubName = Label(SideHeader, {
	Text = "Crimson Hub",
	Font = Enum.Font.GothamBold,
	Size = 16,
	Dim = UDim2.new(0, 100, 0, 20),
	Pos = UDim2.new(0, 56, 0, 10),
})
HubName.ZIndex = 6
local HubSub = Label(SideHeader, {
	Text = "Christmas v2.0 🎁",
	Font = Enum.Font.Gotham,
	Size = 12,
	Color = Theme.SubText,
	Dim = UDim2.new(0, 110, 0, 16),
	Pos = UDim2.new(0, 56, 0, 30),
})
HubSub.ZIndex = 6
 
local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 22, 0, 22)
MinBtn.Position = UDim2.new(1, -30, 0, 6)
MinBtn.BackgroundColor3 = Theme.CardLight
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 14
MinBtn.TextColor3 = Theme.Text
MinBtn.Text = "-"
MinBtn.ZIndex = 7
MinBtn.Parent = SideHeader
Corner(MinBtn, 6)
 
-- Search
local SearchBox = Instance.new("TextBox")
SearchBox.Size = UDim2.new(1, -20, 0, 30)
SearchBox.Position = UDim2.new(0, 10, 0, 62)
SearchBox.BackgroundColor3 = Theme.CardLight
SearchBox.Font = Enum.Font.Gotham
SearchBox.TextSize = 14
SearchBox.TextColor3 = Theme.Text
SearchBox.PlaceholderText = "🔍  Search"
SearchBox.PlaceholderColor3 = Theme.SubText
SearchBox.Text = ""
SearchBox.ClearTextOnFocus = false
SearchBox.ZIndex = 6
SearchBox.Parent = Sidebar
Corner(SearchBox, 8)
 
-- Tab list
local TabList = Instance.new("ScrollingFrame")
TabList.BackgroundTransparency = 1
TabList.BorderSizePixel = 0
TabList.Position = UDim2.new(0, 8, 0, 100)
TabList.Size = UDim2.new(1, -16, 0, 220)
TabList.ScrollBarThickness = 2
TabList.ScrollBarImageColor3 = Theme.Accent
TabList.AutomaticCanvasSize = Enum.AutomaticSize.Y
TabList.CanvasSize = UDim2.new()
TabList.ZIndex = 6
TabList.Parent = Sidebar
local TabLayout = Instance.new("UIListLayout", TabList)
TabLayout.Padding = UDim.new(0, 4)
TabLayout.SortOrder = Enum.SortOrder.LayoutOrder
 
-- Bottom: Snow toggle
local SnowBar = Instance.new("Frame")
SnowBar.BackgroundColor3 = Theme.CardLight
SnowBar.Position = UDim2.new(0, 10, 1, -46)
SnowBar.Size = UDim2.new(1, -20, 0, 36)
SnowBar.ZIndex = 6
SnowBar.Parent = Sidebar
Corner(SnowBar, 10)
 
-- Center header
local CenterIcon = Label(CenterHeader, {
	Text = "⚙",
	Size = 20,
	Color = Theme.Accent,
	Dim = UDim2.new(0, 30, 1, 0),
	Pos = UDim2.new(0, 12, 0, 0),
})
CenterIcon.ZIndex = 6
local CenterTitle = Label(CenterHeader, {
	Text = "General",
	Font = Enum.Font.GothamBold,
	Size = 16,
	Dim = UDim2.new(1, -90, 1, 0),
	Pos = UDim2.new(0, 46, 0, 0),
})
CenterTitle.ZIndex = 6
local CenterSnow = Label(CenterHeader, {
	Text = "❄",
	Size = 16,
	Color = Color3.fromRGB(190, 220, 255),
	AlignX = Enum.TextXAlignment.Right,
	Dim = UDim2.new(0, 30, 1, 0),
	Pos = UDim2.new(1, -40, 0, 0),
})
CenterSnow.ZIndex = 6
 
-- Right header
local KeyLabel = Label(RightHeader, {
	Text = "⌨ RShift",
	Font = Enum.Font.GothamBold,
	Size = 13,
	Dim = UDim2.new(0, 70, 1, 0),
	Pos = UDim2.new(0, 12, 0, 0),
})
KeyLabel.ZIndex = 6
 
local VerChip = Instance.new("TextLabel")
VerChip.Size = UDim2.new(0, 52, 0, 24)
VerChip.Position = UDim2.new(0, 94, 0.5, -12)
VerChip.BackgroundColor3 = Theme.CardLight
VerChip.Font = Enum.Font.GothamBold
VerChip.TextSize = 13
VerChip.TextColor3 = Theme.Text
VerChip.Text = "v2.0"
VerChip.ZIndex = 6
VerChip.Parent = RightHeader
Corner(VerChip, 8)
 
local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 30, 0, 28)
CloseBtn.Position = UDim2.new(1, -40, 0.5, -14)
CloseBtn.BackgroundColor3 = Theme.TabOn
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 16
CloseBtn.TextColor3 = Theme.Text
CloseBtn.Text = "X"
CloseBtn.ZIndex = 7
CloseBtn.Parent = RightHeader
Corner(CloseBtn, 8)
Stroke(CloseBtn, Theme.Accent, 1.5)
 
-- Decorations (emoji)
local Decor = Instance.new("Frame")
Decor.Name = "Decor"
Decor.BackgroundTransparency = 1
Decor.Size = UDim2.new(1, 0, 1, 0)
Decor.ZIndex = 40
Decor.Parent = Main
 
local function Deco(text, size, pos, rot)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size
	l.Size = UDim2.new(0, size + 10, 0, size + 10)
	l.Position = pos
	l.Rotation = rot or 0
	l.ZIndex = 40
	l.Parent = Decor
	return l
end
 
Deco("🎅", 40, UDim2.new(0, -6, 0, -26), -18)
Deco("🎄", 38, UDim2.new(0.5, -166, 0, -38), -8)
Deco("🎅", 38, UDim2.new(0.5, 128, 0, -38), 14)
Deco("⛄", 72, UDim2.new(1, -56, 0, -42))
Deco("🎄", 74, UDim2.new(0, -52, 1, -80))
Deco("🎁", 54, UDim2.new(0, -20, 1, -48))
Deco("🎁", 56, UDim2.new(1, -44, 1, -50))
 
--------------------------------------------------------------------
-- OPEN BUTTON / VISIBILITY
--------------------------------------------------------------------
local OpenBtn = Instance.new("TextButton")
OpenBtn.Size = UDim2.new(0, 46, 0, 46)
OpenBtn.Position = UDim2.new(0, 14, 0.5, -23)
OpenBtn.BackgroundColor3 = Theme.Accent
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.TextSize = 22
OpenBtn.TextColor3 = Theme.Text
OpenBtn.Text = "🎄"
OpenBtn.Visible = false
OpenBtn.Parent = Gui
Corner(OpenBtn, 23)
Stroke(OpenBtn, Theme.Gold, 2)
 
local HubReady = false
local function SetHubVisible(v)
	if not HubReady then return end
	Main.Visible = v
	OpenBtn.Visible = not v
end
 
MinBtn.MouseButton1Click:Connect(function() SetHubVisible(false) end)
OpenBtn.MouseButton1Click:Connect(function() SetHubVisible(true) end)
 
--------------------------------------------------------------------
-- DRAG (window + sliders)
--------------------------------------------------------------------
local WindowDrag = { Active = false, Start = nil, StartPos = nil }
local ActiveSlider = nil
 
local function IsPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end
 
local function MakeDraggable(handle)
	handle.InputBegan:Connect(function(input)
		if IsPointer(input) then
			WindowDrag.Active = true
			WindowDrag.Start = input.Position
			WindowDrag.StartPos = Main.Position
		end
	end)
end
MakeDraggable(SideHeader)
MakeDraggable(Banner)
MakeDraggable(CenterHeader)
 
Connect(UserInputService.InputChanged, function(input)
	local moving = input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch
	if not moving then return end
	if WindowDrag.Active then
		local d = (input.Position - WindowDrag.Start) / math.max(Scale.Scale, 0.01)
		Main.Position = UDim2.new(
			WindowDrag.StartPos.X.Scale, WindowDrag.StartPos.X.Offset + d.X,
			WindowDrag.StartPos.Y.Scale, WindowDrag.StartPos.Y.Offset + d.Y
		)
	elseif ActiveSlider then
		ActiveSlider(input)
	end
end)
 
Connect(UserInputService.InputEnded, function(input)
	if IsPointer(input) then
		WindowDrag.Active = false
		ActiveSlider = nil
	end
end)
 
Connect(UserInputService.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		SetHubVisible(not Main.Visible)
	end
end)
 
--------------------------------------------------------------------
-- UI COMPONENTS
--------------------------------------------------------------------
local function CreatePage(parent)
	local Page = Instance.new("ScrollingFrame")
	Page.Size = UDim2.new(1, 0, 1, 0)
	Page.BackgroundTransparency = 1
	Page.BorderSizePixel = 0
	Page.ScrollBarThickness = 3
	Page.ScrollBarImageColor3 = Theme.Accent
	Page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	Page.CanvasSize = UDim2.new()
	Page.Visible = false
	Page.ZIndex = 5
	Page.Parent = parent
	local L = Instance.new("UIListLayout", Page)
	L.Padding = UDim.new(0, 8)
	L.SortOrder = Enum.SortOrder.LayoutOrder
	local P = Instance.new("UIPadding", Page)
	P.PaddingRight = UDim.new(0, 6)
	P.PaddingBottom = UDim.new(0, 6)
	return Page
end
 
local function CreateCard(parent, title)
	local Card = Instance.new("Frame")
	Card.Size = UDim2.new(1, 0, 0, 0)
	Card.AutomaticSize = Enum.AutomaticSize.Y
	Card.BackgroundColor3 = Theme.Card
	Card.BorderSizePixel = 0
	Card.LayoutOrder = N()
	Card.ZIndex = 5
	Card.Parent = parent
	Corner(Card, 12)
	Stroke(Card, Theme.Stroke, 1.5)
 
	local Pad = Instance.new("UIPadding", Card)
	Pad.PaddingTop = UDim.new(0, 10)
	Pad.PaddingBottom = UDim.new(0, 10)
	Pad.PaddingLeft = UDim.new(0, 12)
	Pad.PaddingRight = UDim.new(0, 12)
 
	local L = Instance.new("UIListLayout", Card)
	L.Padding = UDim.new(0, 4)
	L.SortOrder = Enum.SortOrder.LayoutOrder
 
	if title then
		local h = Label(Card, {
			Text = title,
			Font = Enum.Font.GothamBold,
			Size = 15,
			Dim = UDim2.new(1, 0, 0, 24),
		})
		h.LayoutOrder = N()
		h.ZIndex = 6
	end
	return Card
end
 
local function CreateText(parent, text, height)
	local l = Label(parent, {
		Text = text,
		Font = Enum.Font.Gotham,
		Size = 13,
		Color = Theme.SubText,
		Wrap = true,
		AlignY = Enum.TextYAlignment.Top,
		Dim = UDim2.new(1, 0, 0, height or 20),
	})
	l.LayoutOrder = N()
	l.ZIndex = 6
	return l
end
 
local function CreateStat(parent, name)
	local Row = Instance.new("Frame")
	Row.BackgroundTransparency = 1
	Row.Size = UDim2.new(1, 0, 0, 26)
	Row.LayoutOrder = N()
	Row.ZIndex = 6
	Row.Parent = parent
 
	local L = Label(Row, {
		Text = name,
		Font = Enum.Font.Gotham,
		Color = Theme.SubText,
		Dim = UDim2.new(0.6, 0, 1, 0),
	})
	L.ZIndex = 6
	local V = Label(Row, {
		Text = "0",
		Font = Enum.Font.GothamBold,
		Size = 15,
		AlignX = Enum.TextXAlignment.Right,
		Dim = UDim2.new(0.4, 0, 1, 0),
		Pos = UDim2.new(0.6, 0, 0, 0),
	})
	V.ZIndex = 6
	return V
end
 
local function CreateButton(parent, text, callback)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 32)
	b.BackgroundColor3 = Theme.CardLight
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = Theme.Text
	b.Text = text
	b.AutoButtonColor = true
	b.LayoutOrder = N()
	b.ZIndex = 6
	b.Parent = parent
	Corner(b, 8)
	Stroke(b, Theme.Stroke, 1)
	b.MouseButton1Click:Connect(function()
		local ok, err = pcall(callback)
		if not ok then warn("[CrimsonHub] " .. tostring(err)) end
	end)
	return b
end
 
local function CreateToggle(parent, text, default, callback)
	local Row = Instance.new("TextButton")
	Row.Size = UDim2.new(1, 0, 0, 34)
	Row.BackgroundTransparency = 1
	Row.Text = ""
	Row.AutoButtonColor = false
	Row.LayoutOrder = N()
	Row.ZIndex = 6
	Row.Parent = parent
 
	local L = Label(Row, {
		Text = text,
		Dim = UDim2.new(1, -56, 1, 0),
	})
	L.ZIndex = 6
 
	local Switch = Instance.new("Frame")
	Switch.Size = UDim2.new(0, 44, 0, 22)
	Switch.Position = UDim2.new(1, -44, 0.5, -11)
	Switch.BackgroundColor3 = Theme.Off
	Switch.BorderSizePixel = 0
	Switch.ZIndex = 6
	Switch.Parent = Row
	Corner(Switch, 11)
 
	local Dot = Instance.new("Frame")
	Dot.Size = UDim2.new(0, 16, 0, 16)
	Dot.Position = UDim2.new(0, 3, 0.5, -8)
	Dot.BackgroundColor3 = Theme.Text
	Dot.BorderSizePixel = 0
	Dot.ZIndex = 7
	Dot.Parent = Switch
	Corner(Dot, 8)
 
	local obj = { Value = false, Row = Row }
	function obj.Set(v, silent)
		obj.Value = v and true or false
		local info = TweenInfo.new(0.15, Enum.EasingStyle.Quad)
		TweenService:Create(Switch, info, { BackgroundColor3 = obj.Value and Theme.Accent or Theme.Off }):Play()
		TweenService:Create(Dot, info, {
			Position = obj.Value and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8),
		}):Play()
		if not silent and callback then
			task.spawn(function()
				local ok, err = pcall(callback, obj.Value)
				if not ok then warn("[CrimsonHub] " .. tostring(err)) end
			end)
		end
	end
	Row.MouseButton1Click:Connect(function() obj.Set(not obj.Value) end)
	obj.Set(default or false, true)
	return obj
end
 
local function CreateSlider(parent, text, min, max, default, step, callback)
	local Row = Instance.new("Frame")
	Row.Size = UDim2.new(1, 0, 0, 46)
	Row.BackgroundTransparency = 1
	Row.LayoutOrder = N()
	Row.ZIndex = 6
	Row.Parent = parent
 
	local L = Label(Row, {
		Text = text,
		Dim = UDim2.new(0.7, 0, 0, 22),
	})
	L.ZIndex = 6
	local V = Label(Row, {
		Text = "",
		Font = Enum.Font.GothamBold,
		AlignX = Enum.TextXAlignment.Right,
		Dim = UDim2.new(0.3, 0, 0, 22),
		Pos = UDim2.new(0.7, 0, 0, 0),
	})
	V.ZIndex = 6
 
	local Track = Instance.new("Frame")
	Track.Size = UDim2.new(1, 0, 0, 8)
	Track.Position = UDim2.new(0, 0, 0, 30)
	Track.BackgroundColor3 = Theme.Off
	Track.BorderSizePixel = 0
	Track.ZIndex = 6
	Track.Parent = Row
	Corner(Track, 4)
 
	local Fill = Instance.new("Frame")
	Fill.Size = UDim2.new(0, 0, 1, 0)
	Fill.BackgroundColor3 = Theme.Accent
	Fill.BorderSizePixel = 0
	Fill.ZIndex = 7
	Fill.Parent = Track
	Corner(Fill, 4)
 
	local Knob = Instance.new("Frame")
	Knob.Size = UDim2.new(0, 16, 0, 16)
	Knob.AnchorPoint = Vector2.new(0.5, 0.5)
	Knob.Position = UDim2.new(0, 0, 0.5, 0)
	Knob.BackgroundColor3 = Theme.Text
	Knob.BorderSizePixel = 0
	Knob.ZIndex = 8
	Knob.Parent = Track
	Corner(Knob, 8)
 
	local Hit = Instance.new("TextButton")
	Hit.BackgroundTransparency = 1
	Hit.Text = ""
	Hit.Size = UDim2.new(1, 0, 0, 30)
	Hit.Position = UDim2.new(0, 0, 0.5, -15)
	Hit.ZIndex = 9
	Hit.Parent = Track
 
	step = step or 1
	local obj = { Value = default }
 
	local function fmt(v)
		if step < 1 then return string.format("%.1f", v) end
		return tostring(math.floor(v + 0.5))
	end
 
	function obj.Set(v, silent)
		v = math.clamp(v, min, max)
		v = math.floor(v / step + 0.5) * step
		v = math.clamp(v, min, max)
		obj.Value = v
		local a = (v - min) / (max - min)
		Fill.Size = UDim2.new(a, 0, 1, 0)
		Knob.Position = UDim2.new(a, 0, 0.5, 0)
		V.Text = fmt(v)
		if not silent and callback then
			local ok, err = pcall(callback, v)
			if not ok then warn("[CrimsonHub] " .. tostring(err)) end
		end
	end
 
	local function fromInput(input)
		local rel = (input.Position.X - Track.AbsolutePosition.X) / math.max(Track.AbsoluteSize.X, 1)
		obj.Set(min + math.clamp(rel, 0, 1) * (max - min))
	end
 
	Hit.InputBegan:Connect(function(input)
		if IsPointer(input) then
			ActiveSlider = fromInput
			fromInput(input)
		end
	end)
 
	obj.Set(default, true)
	return obj
end
 
--------------------------------------------------------------------
-- TABS
--------------------------------------------------------------------
local Tabs = {}
local TabOrder = {}
 
local function SelectTab(name)
	for n, t in pairs(Tabs) do
		local on = (n == name)
		t.Center.Visible = on
		t.Right.Visible = on
		t.Button.BackgroundColor3 = on and Theme.TabOn or Theme.Card
		t.Stroke.Transparency = on and 0 or 1
		if on then
			CenterTitle.Text = n
			CenterIcon.Text = t.Icon
		end
	end
end
 
local function CreateTab(name, icon)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 38)
	b.BackgroundColor3 = Theme.Card
	b.Font = Enum.Font.GothamBold
	b.TextSize = 15
	b.TextColor3 = Theme.Text
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Text = icon .. "   " .. name
	b.AutoButtonColor = true
	b.LayoutOrder = N()
	b.ZIndex = 6
	b.Parent = TabList
	Corner(b, 10)
	local pad = Instance.new("UIPadding", b)
	pad.PaddingLeft = UDim.new(0, 12)
	local st = Stroke(b, Theme.Accent, 1.5)
	st.Transparency = 1
 
	local center = CreatePage(CenterContent)
	local right = CreatePage(RightContent)
 
	Tabs[name] = { Button = b, Stroke = st, Center = center, Right = right, Icon = icon }
	table.insert(TabOrder, name)
	b.MouseButton1Click:Connect(function() SelectTab(name) end)
	return center, right
end
 
SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(SearchBox.Text)
	for name, t in pairs(Tabs) do
		t.Button.Visible = (q == "") or (string.find(string.lower(name), q, 1, true) ~= nil)
	end
end)
 
--------------------------------------------------------------------
-- CHARACTER / MAP HELPERS
--------------------------------------------------------------------
local function GetParts()
	local Char = Player.Character
	if Char then
		local Root = Char:FindFirstChild("HumanoidRootPart")
		local Hum = Char:FindFirstChildOfClass("Humanoid")
		if Root and Hum then
			return Root, Hum
		end
	end
	return nil, nil
end
 
local function GetMap()
	for _, Obj in ipairs(workspace:GetChildren()) do
		if Obj:FindFirstChild("CoinContainer") then
			return Obj
		end
	end
	return nil
end
 
local function IsCollected(Coin)
	if not Coin or not Coin.Parent then return true end
	local Visual = Coin:FindFirstChild("CoinVisual")
	if Visual then
		return Visual:GetAttribute("Collected") == true or not Visual.Parent
	end
	return Coin:GetAttribute("Collected") == true
end
 
local function GetNearest(Root)
	if not Root then return nil end
	local Map = GetMap()
	if not Map then return nil end
	local Container = Map:FindFirstChild("CoinContainer")
	if not Container then return nil end
 
	local Closest, Dist = nil, math.huge
	for _, Coin in ipairs(Container:GetChildren()) do
		if Coin:IsA("BasePart") then
			local Visual = Coin:FindFirstChild("CoinVisual")
			local valid = false
			if Visual and not Visual:GetAttribute("Collected") then
				valid = true
			elseif Coin.Name == "Coin_Server" and not Coin:GetAttribute("Collected") then
				valid = true
			end
			if valid then
				local D = (Root.Position - Coin.Position).Magnitude
				if D < Dist then
					Closest, Dist = Coin, D
				end
			end
		end
	end
	return Closest
end
 
--------------------------------------------------------------------
-- NOCLIP (shared ng farm at manual noclip)
--------------------------------------------------------------------
local NoclipSources = {}
local ClipConn = nil
local ClipWas = {}
 
local function RefreshNoclip()
	local any = false
	for _, v in pairs(NoclipSources) do
		if v then any = true break end
	end
 
	if any then
		if ClipConn then return end
		ClipConn = RunService.Stepped:Connect(function()
			local Char = Player.Character
			if not Char then return end
			for _, part in ipairs(Char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					ClipWas[part] = true
					part.CanCollide = false
				end
			end
		end)
	else
		if ClipConn then
			ClipConn:Disconnect()
			ClipConn = nil
		end
		for part in pairs(ClipWas) do
			pcall(function()
				if part.Parent then part.CanCollide = true end
			end)
		end
		ClipWas = {}
	end
end
 
local function SetNoclip(source, on)
	NoclipSources[source] = on
	RefreshNoclip()
end
 
--------------------------------------------------------------------
-- FARM LOGIC
--------------------------------------------------------------------
local FarmToggle = nil
local StatLabels = {}
local StartFarming, StopFarming
local ActiveTween = nil
 
local function GetElapsed()
	if State.Running then
		return State.ElapsedBeforePause + (os.time() - State.StartTime)
	end
	return State.ElapsedBeforePause
end
 
local function UpdateStats()
	if not StatLabels.Coins then return end
	local e = GetElapsed()
	StatLabels.Coins.Text = tostring(State.Coins)
	StatLabels.Timer.Text = string.format("%02d:%02d", math.floor(e / 60), e % 60)
	StatLabels.Cph.Text = e > 0 and tostring(math.floor((State.Coins / e) * 3600)) or "0"
end
 
local function CancelTween()
	if ActiveTween then
		pcall(function() ActiveTween:Cancel() end)
		ActiveTween = nil
	end
end
 
local function SetUnder(on)
	local Char = Player.Character
	local Root, Hum = GetParts()
	local Upper = Char and (Char:FindFirstChild("UpperTorso") or Char:FindFirstChild("Torso") or Root)
	if not Root or not Hum or not Upper then return end
 
	local gyro = Upper:FindFirstChild("CrimsonGyro")
	local vel = Upper:FindFirstChild("CrimsonVelocity")
 
	if on then
		if gyro or vel then return end
		local underCF = CFrame.new(Root.CFrame.Position) * CFrame.Angles(math.pi / 2, 0, math.pi / 2)
 
		SetNoclip("farm", true)
 
		gyro = Instance.new("BodyGyro")
		gyro.Name = "CrimsonGyro"
		gyro.P = 90000
		gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
		gyro.CFrame = underCF
		gyro.Parent = Upper
 
		vel = Instance.new("BodyVelocity")
		vel.Name = "CrimsonVelocity"
		vel.Velocity = Vector3.zero
		vel.MaxForce = Vector3.new(9e9, 9e9, 9e9)
		vel.Parent = Upper
 
		Root.CFrame = underCF
		Hum.PlatformStand = true
	else
		local wasUnder = (gyro ~= nil) or (vel ~= nil)
		if gyro then gyro:Destroy() end
		if vel then vel:Destroy() end
		Hum.PlatformStand = false
		SetNoclip("farm", false)
 
		if wasUnder then
			Root.AssemblyLinearVelocity = Vector3.zero
			Root.CFrame = CFrame.new(Root.Position + Vector3.new(0, Config.Depth + 4, 0))
		end
	end
end
 
local function MoveToUnderground(Root, Target)
	CancelTween()
	SetUnder(true)
 
	local dist = (Root.Position - Target.Position).Magnitude
	local t = dist / Config.Speed
	if t > 15 then t = 3 end
	if t < 0.05 then t = 0.05 end
 
	Root.AssemblyLinearVelocity = Vector3.zero
	local goal = CFrame.new(Target.Position.X, Target.Position.Y - Config.Depth, Target.Position.Z)
		* CFrame.Angles(math.pi / 2, 0, math.pi / 2)
 
	ActiveTween = TweenService:Create(Root, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = goal })
	ActiveTween:Play()
	ActiveTween.Completed:Wait()
	Root.AssemblyLinearVelocity = Vector3.zero
end
 
local function SuckCoin(Root, Coin)
	if (Root.Position - Coin.Position).Magnitude <= Config.CollectRadius then
		pcall(function()
			Coin.CFrame = CFrame.new(
				Root.Position + Vector3.new(
					math.random(-80, 80) / 100,
					math.random(-50, 300) / 100,
					math.random(-80, 80) / 100
				)
			)
		end)
	end
end
 
local function FarmLoop(id)
	while State.Running and State.RunId == id do
		local Root, Hum = GetParts()
		if not Root or not Hum or not Player:GetAttribute("Alive") then
			CancelTween()
			SetUnder(false)
			task.wait(0.5)
			continue
		end
 
		local Target = GetNearest(Root)
		if not Target then
			CancelTween()
			SetUnder(false)
			task.wait(0.5)
			continue
		end
 
		MoveToUnderground(Root, Target)
		if not (State.Running and State.RunId == id) then break end
 
		local started = os.clock()
		while State.Running and State.RunId == id and Target.Parent and not IsCollected(Target) do
			if not Player:GetAttribute("Alive") then break end
			Root = GetParts()
			if not Root then break end
 
			local Next = GetNearest(Root)
			if Next and Next ~= Target then break end
 
			SuckCoin(Root, Target)
			if os.clock() - started > Config.CoinTimeout then break end
			task.wait()
		end
 
		if State.RunId == id and IsCollected(Target) then
			State.Coins += 1
			UpdateStats()
		end
	end
end
 
StopFarming = function()
	if not State.Running then return end
	State.ElapsedBeforePause = GetElapsed()
	State.Running = false
	State.RunId += 1
	CancelTween()
	SetUnder(false)
	if FarmToggle then FarmToggle.Set(false, true) end
	UpdateStats()
end
 
StartFarming = function()
	if State.Running then return end
	State.Running = true
	State.RunId += 1
	State.StartTime = os.time()
	local id = State.RunId
	if FarmToggle then FarmToggle.Set(true, true) end
 
	task.spawn(function()
		while State.Running and State.RunId == id do
			UpdateStats()
			task.wait(1)
		end
	end)
 
	task.spawn(function()
		while State.Running and State.RunId == id do
			local ok, err = pcall(FarmLoop, id)
			if not ok then
				warn("[CrimsonHub] Farming error: " .. tostring(err))
				CancelTween()
				SetUnder(false)
				task.wait(1)
			end
		end
	end)
end
 
local function ResetStats()
	State.Coins = 0
	State.ElapsedBeforePause = 0
	State.StartTime = os.time()
	UpdateStats()
end
 
--------------------------------------------------------------------
-- PLAYER FEATURES
--------------------------------------------------------------------
local Mods = { WalkSpeed = false, WalkValue = 24, Jump = false, JumpValue = 70, InfJump = false }
 
Connect(RunService.Heartbeat, function()
	local _, Hum = GetParts()
	if not Hum then return end
	if Mods.WalkSpeed then
		Hum.WalkSpeed = Mods.WalkValue
	end
	if Mods.Jump then
		Hum.UseJumpPower = true
		Hum.JumpPower = Mods.JumpValue
	end
end)
 
Connect(UserInputService.JumpRequest, function()
	if Mods.InfJump then
		local _, Hum = GetParts()
		if Hum then
			Hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end
	end
end)
 
--------------------------------------------------------------------
-- MISC / VISUAL FEATURES
--------------------------------------------------------------------
local AntiAfkConn = nil
local function SetAntiAfk(on)
	if on then
		if AntiAfkConn then return end
		AntiAfkConn = Player.Idled:Connect(function()
			pcall(function()
				local vu = game:GetService("VirtualUser")
				vu:CaptureController()
				vu:ClickButton2(Vector2.new())
			end)
		end)
	elseif AntiAfkConn then
		AntiAfkConn:Disconnect()
		AntiAfkConn = nil
	end
end
 
-- Lighting (Fullbright + Winter Night)
local LightBackup = nil
local Fullbright, WinterNight = false, false
 
local function ApplyLighting()
	if not Fullbright and not WinterNight then
		if LightBackup then
			for k, v in pairs(LightBackup) do
				pcall(function() Lighting[k] = v end)
			end
			LightBackup = nil
		end
		return
	end
 
	if not LightBackup then
		LightBackup = {
			Brightness = Lighting.Brightness,
			ClockTime = Lighting.ClockTime,
			GlobalShadows = Lighting.GlobalShadows,
			Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient,
			FogEnd = Lighting.FogEnd,
		}
	end
 
	if WinterNight then
		Lighting.ClockTime = 20
		Lighting.Ambient = Color3.fromRGB(70, 80, 130)
		Lighting.OutdoorAmbient = Color3.fromRGB(80, 90, 140)
	end
	if Fullbright then
		Lighting.Brightness = 2
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(180, 180, 180)
		Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
		Lighting.FogEnd = 1e6
	end
end
 
local function FpsBoost()
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	Lighting.GlobalShadows = false
	local n = 0
	for _, v in ipairs(workspace:GetDescendants()) do
		if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Smoke") or v:IsA("Fire") or v:IsA("Sparkles") then
			v.Enabled = false
			n += 1
		end
	end
	Notify("FPS Boost applied (" .. n .. " effects off)")
end
 
local Cheers = {
	"🎄 Merry Christmas!",
	"🎁 Happy Holidays!",
	"⛄ Stay warm and have fun!",
	"🎅 Ho ho ho!",
	"❄ Maligayang Pasko!",
}
 
--------------------------------------------------------------------
-- BUILD TABS / PAGES
--------------------------------------------------------------------
-- FARM
do
	local c, r = CreateTab("Farm", "🪙")
	local card = CreateCard(c, "Auto Farm 🪙")
	FarmToggle = CreateToggle(card, "Auto Farm Coins", false, function(v)
		if v then StartFarming() else StopFarming() end
	end)
	CreateSlider(card, "Farm Speed", Config.MinSpeed, Config.MaxSpeed, Config.Speed, 1, function(v)
		Config.Speed = v
	end)
	CreateSlider(card, "Farm Depth", 2, 10, Config.Depth, 0.5, function(v)
		Config.Depth = v
	end)
 
	local stats = CreateCard(r, "Stats 📊")
	StatLabels.Coins = CreateStat(stats, "Coins")
	StatLabels.Cph = CreateStat(stats, "Coins / Hour")
	StatLabels.Timer = CreateStat(stats, "Timer")
	StatLabels.Timer.Text = "00:00"
	CreateButton(stats, "Reset Stats", function()
		ResetStats()
		Notify("Stats reset")
	end)
end
 
-- PLAYER
do
	local c, r = CreateTab("Player", "🏃")
	local card = CreateCard(c, "Movement")
	CreateToggle(card, "WalkSpeed", false, function(v)
		Mods.WalkSpeed = v
		if not v then
			local _, Hum = GetParts()
			if Hum then Hum.WalkSpeed = 16 end
		end
	end)
	CreateSlider(card, "WalkSpeed Value", 16, 100, Mods.WalkValue, 1, function(v)
		Mods.WalkValue = v
	end)
	CreateToggle(card, "JumpPower", false, function(v)
		Mods.Jump = v
		if not v then
			local _, Hum = GetParts()
			if Hum then Hum.JumpPower = 50 end
		end
	end)
	CreateSlider(card, "JumpPower Value", 50, 200, Mods.JumpValue, 1, function(v)
		Mods.JumpValue = v
	end)
 
	local extra = CreateCard(r, "Extras")
	CreateToggle(extra, "Infinite Jump", false, function(v)
		Mods.InfJump = v
	end)
	CreateToggle(extra, "Noclip", false, function(v)
		SetNoclip("manual", v)
	end)
end
 
-- VISUALS
do
	local c, r = CreateTab("Visuals", "👁")
	local card = CreateCard(c, "Lighting")
	CreateToggle(card, "Fullbright", false, function(v)
		Fullbright = v
		ApplyLighting()
	end)
	CreateToggle(card, "Winter Night 🌙", false, function(v)
		WinterNight = v
		ApplyLighting()
	end)
 
	local perf = CreateCard(r, "Performance")
	CreateButton(perf, "FPS Boost", FpsBoost)
end
 
-- CHRISTMAS
local LightsToggle, DecorToggle
do
	local c, r = CreateTab("Christmas", "🎄")
	local card = CreateCard(c, "Christmas Features 🎄")
	LightsToggle = CreateToggle(card, "Blinking Lights 💡", true, function(v)
		LightRow.Visible = v
	end)
	DecorToggle = CreateToggle(card, "Decorations 🎅", true, function(v)
		Decor.Visible = v
	end)
	CreateToggle(card, "Winter Night 🌙", false, function(v)
		WinterNight = v
		ApplyLighting()
	end)
 
	local greet = CreateCard(r, "Greeting 🎁")
	CreateText(greet, "Spread some Christmas cheer!", 34)
	CreateButton(greet, "Send Cheer 🎅", function()
		Notify(Cheers[math.random(1, #Cheers)])
	end)
end
 
-- MISC
local DestroyBtn
do
	local c, r = CreateTab("Misc", "🧰")
	local card = CreateCard(c, "Utility")
	CreateToggle(card, "Anti-AFK", false, SetAntiAfk)
	CreateButton(card, "Rejoin Server", function()
		Notify("Rejoining...")
		TeleportService:Teleport(game.PlaceId, Player)
	end)
 
	local hub = CreateCard(r, "Hub")
	CreateText(hub, "RightShift = itago / ipakita ang hub.\nGamitin ang [-] para mag-minimize.", 56)
	DestroyBtn = CreateButton(hub, "Unload Crimson Hub", function() end)
end
 
-- Snow toggle sa sidebar (ilalim)
local SnowToggle = CreateToggle(SnowBar, "❄ Snow", true, function(v)
	SnowHolder.Visible = v
end)
SnowToggle.Row.Position = UDim2.new(0, 12, 0, 1)
SnowToggle.Row.Size = UDim2.new(1, -24, 1, -2)
 
SelectTab("Farm")
 
--------------------------------------------------------------------
-- DESTROY
--------------------------------------------------------------------
local function DestroyAll()
	if Destroyed then return end
	Destroyed = true
	StopFarming()
	Mods.WalkSpeed, Mods.Jump, Mods.InfJump = false, false, false
	local _, Hum = GetParts()
	if Hum then
		Hum.WalkSpeed = 16
		Hum.JumpPower = 50
	end
	NoclipSources = {}
	RefreshNoclip()
	SetAntiAfk(false)
	Fullbright, WinterNight = false, false
	ApplyLighting()
	for _, c in ipairs(Connections) do
		pcall(function() c:Disconnect() end)
	end
	Connections = {}
	if Gui then Gui:Destroy() end
	_G.CrimsonHub = nil
end
 
DestroyBtn.MouseButton1Click:Connect(DestroyAll)
CloseBtn.MouseButton1Click:Connect(DestroyAll)
 
Connect(Player.CharacterAdded, function()
	CancelTween()
	NoclipSources.farm = false
	RefreshNoclip()
end)
 
--------------------------------------------------------------------
-- WELCOME SPLASH
--------------------------------------------------------------------
local Splash = Instance.new("Frame")
Splash.AnchorPoint = Vector2.new(0.5, 0.5)
Splash.Position = UDim2.new(0.5, 0, 0.5, 0)
Splash.Size = UDim2.new(0, 380, 0, 170)
Splash.BackgroundColor3 = Theme.Bg
Splash.BorderSizePixel = 0
Splash.Parent = Gui
Corner(Splash, 14)
local SplashStroke = Stroke(Splash, Theme.Gold, 2)
 
local SplashTitle = Label(Splash, {
	Text = "Welcome to Crimson Hub",
	Font = Enum.Font.GothamBold,
	Size = 26,
	AlignX = Enum.TextXAlignment.Center,
	Dim = UDim2.new(1, -20, 0, 40),
	Pos = UDim2.new(0, 10, 0, 28),
})
 
local SplashSub = Label(Splash, {
	Text = "🎄 Merry Christmas, " .. Player.DisplayName .. "! 🎁",
	Font = Enum.Font.Gotham,
	Size = 16,
	Color = Theme.SubText,
	AlignX = Enum.TextXAlignment.Center,
	Dim = UDim2.new(1, -20, 0, 24),
	Pos = UDim2.new(0, 10, 0, 72),
})
 
local BarBg = Instance.new("Frame")
BarBg.Size = UDim2.new(1, -60, 0, 8)
BarBg.Position = UDim2.new(0, 30, 1, -42)
BarBg.BackgroundColor3 = Theme.Off
BarBg.BorderSizePixel = 0
BarBg.Parent = Splash
Corner(BarBg, 4)
 
local BarFill = Instance.new("Frame")
BarFill.Size = UDim2.new(0, 0, 1, 0)
BarFill.BackgroundColor3 = Theme.Gold
BarFill.BorderSizePixel = 0
BarFill.Parent = BarBg
Corner(BarFill, 4)
 
task.spawn(function()
	CreateSnow(Splash, 45)
	TweenService:Create(BarFill, TweenInfo.new(1.8, Enum.EasingStyle.Quad), { Size = UDim2.new(1, 0, 1, 0) }):Play()
	task.wait(2.1)
	if Destroyed then return end
 
	local info = TweenInfo.new(0.4)
	TweenService:Create(Splash, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(SplashStroke, info, { Transparency = 1 }):Play()
	TweenService:Create(SplashTitle, info, { TextTransparency = 1 }):Play()
	TweenService:Create(SplashSub, info, { TextTransparency = 1 }):Play()
	TweenService:Create(BarBg, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(BarFill, info, { BackgroundTransparency = 1 }):Play()
	task.wait(0.45)
	if Destroyed then return end
 
	Splash:Destroy()
	HubReady = true
	SetHubVisible(true)
	Notify("🎄 Merry Christmas! Crimson Hub loaded")
end)
 
--------------------------------------------------------------------
-- API
--------------------------------------------------------------------
_G.CrimsonHub = {
	Start = StartFarming,
	Stop = StopFarming,
	Toggle = function()
		if State.Running then StopFarming() else StartFarming() end
	end,
	Reset = ResetStats,
	SetSpeed = function(n) Config.Speed = math.clamp(tonumber(n) or 28, Config.MinSpeed, Config.MaxSpeed) end,
	SetDepth = function(n) Config.Depth = tonumber(n) or 3.5 end,
	Destroy = DestroyAll,
}
 
return Gui
 
