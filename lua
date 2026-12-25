--// Crimson Hub - Christmas Edition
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
local StatsService = game:GetService("Stats")

local Player = Players.LocalPlayer

local HUB_NAME = "Crimson Hub"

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

local C = {
	Bg = Color3.fromRGB(8, 14, 27),
	Panel = Color3.fromRGB(14, 24, 43),
	Card = Color3.fromRGB(15, 27, 48),
	Line = Color3.fromRGB(44, 64, 96),
	Red = Color3.fromRGB(232, 42, 62),
	RedDark = Color3.fromRGB(86, 16, 32),
	Text = Color3.fromRGB(255, 255, 255),
	Sub = Color3.fromRGB(150, 166, 192),
	Off = Color3.fromRGB(74, 86, 108),
	Gold = Color3.fromRGB(245, 205, 110),
	Green = Color3.fromRGB(80, 220, 120),
}

local Connections = {}
local Destroyed = false

local function Connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(Connections, c)
	return c
end

--------------------------------------------------------------------
-- HELPERS
--------------------------------------------------------------------
local function New(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function Round(o, r)
	return New("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o)
end

local function Edge(o, color, thickness, transparency)
	return New("UIStroke", {
		Color = color or C.Line,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

local function Text(parent, props)
	local d = {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = C.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		Size = UDim2.new(1, 0, 1, 0),
	}
	for k, v in pairs(props or {}) do
		d[k] = v
	end
	return New("TextLabel", d, parent)
end

local function Tw(o, t, props, style)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad), props):Play()
end

local Order = 0
local function NextOrder()
	Order += 1
	return Order
end

local function IsPointer(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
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

local Gui = New("ScreenGui", {
	Name = "CrimsonHub",
	IgnoreGuiInset = true,
	DisplayOrder = 999999999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	ResetOnSpawn = false,
}, GetGuiParent())

--------------------------------------------------------------------
-- SNOW
--------------------------------------------------------------------
local SnowSystems = {}

local function CreateSnow(parent, count)
	local Holder = New("Frame", {
		Name = "Snow",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		ClipsDescendants = true,
		ZIndex = 30,
	}, parent)

	local flakes = {}
	for i = 1, count do
		local f
		local size = math.random(2, 5)
		if i % 7 == 0 then
			f = New("TextLabel", {
				BackgroundTransparency = 1,
				Text = "❄",
				TextSize = math.random(12, 20),
				TextColor3 = Color3.new(1, 1, 1),
				TextTransparency = math.random(35, 65) / 100,
				Size = UDim2.new(0, 22, 0, 22),
				ZIndex = 30,
			}, Holder)
			size = 5
		else
			f = New("Frame", {
				Size = UDim2.new(0, size, 0, size),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = math.random(10, 45) / 100,
				BorderSizePixel = 0,
				ZIndex = 30,
			}, Holder)
			Round(f, size)
		end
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
local Toast = New("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, -60),
	Size = UDim2.new(0, 300, 0, 36),
	BackgroundColor3 = C.Panel,
	TextColor3 = C.Text,
	Font = Enum.Font.GothamMedium,
	TextSize = 14,
	Text = "",
	ZIndex = 100,
}, Gui)
Round(Toast, 10)
Edge(Toast, C.Red, 1.5)

local ToastId = 0
local function Notify(text)
	ToastId += 1
	local id = ToastId
	Toast.Text = text
	Tw(Toast, 0.25, { Position = UDim2.new(0.5, 0, 0, 56) })
	task.delay(2.2, function()
		if ToastId == id and Toast.Parent then
			Tw(Toast, 0.25, { Position = UDim2.new(0.5, 0, 0, -60) })
		end
	end)
end

--------------------------------------------------------------------
-- FPS / PING
--------------------------------------------------------------------
local FpsValue, PingValue = 60, 0
local fpsAcc, fpsFrames = 0, 0

Connect(RunService.RenderStepped, function(dt)
	fpsAcc += dt
	fpsFrames += 1
end)

local function StatText()
	return string.format(
		'<font color="#50dc78">●</font> %d fps   <font color="#50dc78">●</font> %d ms',
		FpsValue, PingValue
	)
end

--------------------------------------------------------------------
-- MAIN WINDOW
--------------------------------------------------------------------
local SizeNormal = Vector2.new(740, 430)
local SizeLarge = Vector2.new(920, 540)
local IsLarge = false

local Main = New("Frame", {
	Name = "Main",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, SizeNormal.X, 0, SizeNormal.Y),
	BackgroundTransparency = 1,
	Visible = false,
}, Gui)

local Scale = New("UIScale", {}, Main)
local function UpdateScale()
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local size = IsLarge and SizeLarge or SizeNormal
	Scale.Scale = math.clamp(math.min(vp.X / (size.X + 40), vp.Y / (size.Y + 40)), 0.45, 1)
end
UpdateScale()
if workspace.CurrentCamera then
	Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), UpdateScale)
end

local Body = New("Frame", {
	Name = "Body",
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.new(1, 1, 1), -- puti ang base para tama ang kulay ng gradient
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Active = true,
}, Main)
Round(Body, 14)
Edge(Body, Color3.fromRGB(200, 214, 240), 1.5, 0.4)
New("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(14, 28, 52), Color3.fromRGB(6, 10, 20)),
	Rotation = 90,
}, Body)
local Pop = New("UIScale", {}, Body)

-- Aurora (northern lights) sa background
local function Aurora(x, w, color, rot)
	local f = New("Frame", {
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Position = UDim2.new(x, 0, 0, 20),
		Size = UDim2.new(w, 0, 0.7, 0),
		Rotation = rot,
	}, Body)
	New("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 0.8),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, f)
	return f
end
local Aur1 = Aurora(0.3, 0.4, Color3.fromRGB(40, 210, 160), -10)
local Aur2 = Aurora(0.55, 0.4, Color3.fromRGB(80, 140, 235), 8)

-- Snow sa taas ng window
do
	local cap = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -24, 0, 16),
		Position = UDim2.new(0, 12, 0, -9),
		ZIndex = 40,
	}, Main)
	local x = 0
	while x < 1 do
		local w = 0.035 + math.random() * 0.05
		local blob = New("Frame", {
			BackgroundColor3 = Color3.fromRGB(245, 250, 255),
			BorderSizePixel = 0,
			Position = UDim2.new(x, 0, 0, math.random(0, 4)),
			Size = UDim2.new(w, 0, 0, math.random(8, 13)),
			ZIndex = 40,
		}, cap)
		Round(blob, 6)
		x += w * 0.7
	end
end

--------------------------------------------------------------------
-- HEADER
--------------------------------------------------------------------
local Header = New("Frame", {
	Name = "Header",
	Size = UDim2.new(1, 0, 0, 62),
	BackgroundColor3 = Color3.fromRGB(8, 16, 32),
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Active = true,
}, Body)
New("Frame", {
	Size = UDim2.new(1, 0, 0, 1),
	Position = UDim2.new(0, 0, 1, -1),
	BackgroundColor3 = C.Line,
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
}, Header)

local Logo = Text(Header, {
	Text = "★",
	TextSize = 26,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(0, 40, 0, 40),
	Position = UDim2.new(0, 14, 0, 11),
})

Text(Header, {
	Text = HUB_NAME,
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	Size = UDim2.new(0, 110, 0, 20),
	Position = UDim2.new(0, 62, 0, 10),
})

local Pill = New("Frame", {
	Size = UDim2.new(0, 96, 0, 22),
	Position = UDim2.new(0, 168, 0, 10),
	BackgroundColor3 = C.RedDark,
	BorderSizePixel = 0,
}, Header)
Round(Pill, 11)
Edge(Pill, C.Red, 1)
Text(Pill, {
	Text = "🎄 CHRISTMAS",
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextXAlignment = Enum.TextXAlignment.Center,
})

local RedDot = New("Frame", {
	Size = UDim2.new(0, 12, 0, 12),
	Position = UDim2.new(0, 272, 0, 15),
	BackgroundColor3 = C.Red,
	BorderSizePixel = 0,
}, Header)
Round(RedDot, 6)

local StatLbl = Text(Header, {
	Text = StatText(),
	RichText = true,
	TextSize = 11,
	Font = Enum.Font.Gotham,
	TextColor3 = C.Sub,
	Size = UDim2.new(0, 200, 0, 16),
	Position = UDim2.new(0, 62, 0, 33),
})

-- Search
local Search = New("TextBox", {
	Size = UDim2.new(1, -440, 0, 34),
	Position = UDim2.new(0, 300, 0, 14),
	BackgroundColor3 = Color3.fromRGB(18, 32, 56),
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = C.Text,
	PlaceholderText = "🔍  Search settings",
	PlaceholderColor3 = C.Sub,
	Text = "",
	ClearTextOnFocus = false,
	TextXAlignment = Enum.TextXAlignment.Left,
}, Header)
Round(Search, 10)
Edge(Search, C.Line, 1)
New("UIPadding", { PaddingLeft = UDim.new(0, 12) }, Search)

-- Header buttons
local function HBtn(label, index)
	local b = New("TextButton", {
		Size = UDim2.new(0, 34, 0, 34),
		Position = UDim2.new(1, -(14 + (3 - index + 1) * 34 + (3 - index) * 8), 0, 14),
		BackgroundColor3 = Color3.fromRGB(18, 32, 56),
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		TextColor3 = C.Text,
		Text = label,
		AutoButtonColor = false,
	}, Header)
	Round(b, 10)
	Edge(b, C.Line, 1)
	b.MouseEnter:Connect(function() Tw(b, 0.12, { BackgroundColor3 = Color3.fromRGB(34, 54, 88) }) end)
	b.MouseLeave:Connect(function() Tw(b, 0.12, { BackgroundColor3 = Color3.fromRGB(18, 32, 56) }) end)
	return b
end
local MinBtn = HBtn("–", 1)
local MaxBtn = HBtn("□", 2)
local CloseBtn = HBtn("✕", 3)
CloseBtn.BackgroundColor3 = Color3.fromRGB(40, 20, 34)

-- Christmas lights sa ilalim ng header
local LightRow = New("Frame", {
	BackgroundTransparency = 1,
	Size = UDim2.new(1, -40, 0, 8),
	Position = UDim2.new(0, 20, 0, 64),
	ZIndex = 5,
}, Body)
local Lights = {}
for i = 1, 34 do
	local d = New("Frame", {
		Size = UDim2.new(0, 5, 0, 5),
		Position = UDim2.new((i - 1) / 33, -2, 0, (i % 2) * 2),
		BackgroundColor3 = (i % 3 == 0) and Color3.fromRGB(255, 120, 120) or Color3.fromRGB(255, 232, 160),
		BorderSizePixel = 0,
		ZIndex = 5,
	}, LightRow)
	Round(d, 3)
	Lights[i] = d
end

task.spawn(function()
	local phase = 0
	while not Destroyed do
		phase += 1
		if LightRow.Visible then
			for i, d in ipairs(Lights) do
				local on = ((i + phase) % 2 == 0)
				Tw(d, 0.4, { BackgroundTransparency = on and 0 or 0.7 })
			end
		end
		task.wait(0.7)
	end
end)

-- Snow sa loob ng window
local SnowHolder = CreateSnow(Body, 40)

--------------------------------------------------------------------
-- LAYOUT: SIDEBAR / CONTENT
--------------------------------------------------------------------
local Nav = New("ScrollingFrame", {
	Position = UDim2.new(0, 10, 0, 76),
	Size = UDim2.new(0, 196, 1, -152),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	ScrollBarImageColor3 = C.Red,
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	CanvasSize = UDim2.new(),
}, Body)
New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, Nav)

-- Profile card
local Profile = New("Frame", {
	Position = UDim2.new(0, 10, 1, -66),
	Size = UDim2.new(0, 196, 0, 56),
	BackgroundColor3 = C.Panel,
	BorderSizePixel = 0,
}, Body)
Round(Profile, 12)
Edge(Profile, C.Line, 1)

local Avatar = New("ImageLabel", {
	Size = UDim2.new(0, 38, 0, 38),
	Position = UDim2.new(0, 9, 0.5, -19),
	BackgroundColor3 = Color3.fromRGB(40, 56, 84),
	BorderSizePixel = 0,
	Image = "rbxthumb://type=AvatarHeadShot&id=" .. Player.UserId .. "&w=150&h=150",
}, Profile)
Round(Avatar, 19)
local OnlineDot = New("Frame", {
	Size = UDim2.new(0, 10, 0, 10),
	Position = UDim2.new(0, 38, 0.5, 9),
	BackgroundColor3 = C.Green,
	BorderSizePixel = 0,
}, Profile)
Round(OnlineDot, 5)
Edge(OnlineDot, C.Panel, 2)
Text(Profile, {
	Text = Player.DisplayName,
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	Size = UDim2.new(1, -64, 0, 18),
	Position = UDim2.new(0, 56, 0, 10),
})
Text(Profile, {
	Text = "@" .. Player.Name,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextColor3 = C.Sub,
	Size = UDim2.new(1, -64, 0, 16),
	Position = UDim2.new(0, 56, 0, 29),
})

New("Frame", {
	Position = UDim2.new(0, 212, 0, 74),
	Size = UDim2.new(0, 1, 1, -86),
	BackgroundColor3 = C.Line,
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
}, Body)

local Content = New("Frame", {
	Position = UDim2.new(0, 222, 0, 76),
	Size = UDim2.new(1, -232, 1, -86),
	BackgroundTransparency = 1,
}, Body)

local TitleSmall = Text(Content, {
	Text = "FARMING",
	Font = Enum.Font.GothamBold,
	TextSize = 10,
	TextColor3 = C.Sub,
	Size = UDim2.new(1, 0, 0, 14),
	Position = UDim2.new(0, 4, 0, 0),
})
local TitleBig = Text(Content, {
	Text = "Auto Farm",
	Font = Enum.Font.GothamBold,
	TextSize = 20,
	Size = UDim2.new(1, 0, 0, 28),
	Position = UDim2.new(0, 4, 0, 14),
})

local PagesHolder = New("Frame", {
	BackgroundTransparency = 1,
	Position = UDim2.new(0, 0, 0, 52),
	Size = UDim2.new(1, 0, 1, -52),
}, Content)

-- Decorations (emoji)
local Decor = New("Frame", {
	Name = "Decor",
	BackgroundTransparency = 1,
	Size = UDim2.new(1, 0, 1, 0),
	ZIndex = 45,
}, Main)

local function Deco(txt, size, pos, rot)
	return New("TextLabel", {
		BackgroundTransparency = 1,
		Text = txt,
		TextSize = size,
		Size = UDim2.new(0, size + 12, 0, size + 12),
		Position = pos,
		Rotation = rot or 0,
		ZIndex = 45,
	}, Decor)
end
Deco("🎅", 30, UDim2.new(0, 4, 0, -24), -16)
Deco("⛄", 56, UDim2.new(1, -46, 1, -60))
Deco("🎁", 34, UDim2.new(0, -12, 1, -34))

--------------------------------------------------------------------
-- TABS / SECTIONS / PAGES
--------------------------------------------------------------------
local Tabs = {}
local ActiveSlider = nil

local function SelectTab(key)
	for k, t in pairs(Tabs) do
		local on = (k == key)
		t.Page.Visible = on
		t.Bar.Visible = on
		Tw(t.Button, 0.18, { BackgroundTransparency = on and 0 or 1 })
		Tw(t.Stroke, 0.18, { Transparency = on and 0.1 or 1 })
		if on then
			TitleSmall.Text = string.upper(t.Section)
			TitleBig.Text = k
		end
	end
end

local function AddSection(title, icon)
	local sec = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = NextOrder(),
	}, Nav)
	New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, sec)

	local head = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 0,
	}, sec)
	Text(head, {
		Text = icon .. "  " .. string.upper(title),
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextColor3 = C.Sub,
		Position = UDim2.new(0, 8, 0, 0),
		Size = UDim2.new(1, -30, 1, 0),
	})
	local chev = Text(head, {
		Text = "▼",
		TextSize = 9,
		TextColor3 = C.Sub,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(1, -24, 0, 0),
		Size = UDim2.new(0, 16, 1, 0),
	})

	local items = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
	}, sec)
	New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, items)

	head.MouseButton1Click:Connect(function()
		items.Visible = not items.Visible
		chev.Text = items.Visible and "▼" or "▶"
	end)
	return items, title
end

local function AddDivider()
	New("Frame", {
		Size = UDim2.new(1, -16, 0, 1),
		BackgroundColor3 = C.Line,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(),
	}, Nav)
end

local function AddTab(container, sectionName, key, icon)
	local btn = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = C.RedDark,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = NextOrder(),
	}, container)
	Round(btn, 10)
	local st = Edge(btn, C.Red, 1, 1)
	local bar = New("Frame", {
		Size = UDim2.new(0, 3, 0.55, 0),
		Position = UDim2.new(0, 2, 0.225, 0),
		BackgroundColor3 = C.Red,
		BorderSizePixel = 0,
		Visible = false,
	}, btn)
	Round(bar, 2)
	Text(btn, {
		Text = icon,
		TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(0, 24, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
	})
	Text(btn, {
		Text = key,
		Position = UDim2.new(0, 46, 0, 0),
		Size = UDim2.new(1, -54, 1, 0),
	})

	local page = New("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Red,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Visible = false,
	}, PagesHolder)
	New("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	New("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, page)

	local tab = { Button = btn, Stroke = st, Bar = bar, Page = page, Section = sectionName, Labels = {} }
	Tabs[key] = tab

	btn.MouseEnter:Connect(function()
		if not bar.Visible then Tw(btn, 0.12, { BackgroundTransparency = 0.7 }) end
	end)
	btn.MouseLeave:Connect(function()
		if not bar.Visible then Tw(btn, 0.12, { BackgroundTransparency = 1 }) end
	end)
	btn.MouseButton1Click:Connect(function() SelectTab(key) end)
	return tab
end

--------------------------------------------------------------------
-- CARDS & CONTROLS
--------------------------------------------------------------------
local function AddCard(tab, title, icon)
	local card = { Count = 0 }

	local frame = New("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.Card,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(),
	}, tab.Page)
	Round(frame, 12)
	Edge(frame, C.Line, 1, 0.15)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, frame)

	local head = New("TextButton", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = 0,
	}, frame)
	Text(head, {
		Text = icon or "•",
		TextSize = 16,
		TextColor3 = C.Red,
		TextXAlignment = Enum.TextXAlignment.Center,
		Size = UDim2.new(0, 24, 1, 0),
		Position = UDim2.new(0, 14, 0, 0),
	})
	Text(head, {
		Text = title,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Position = UDim2.new(0, 46, 0, 0),
		Size = UDim2.new(1, -110, 1, 0),
	})
	local countLbl = Text(head, {
		Text = "0",
		TextSize = 12,
		TextColor3 = C.Sub,
		TextXAlignment = Enum.TextXAlignment.Right,
		Position = UDim2.new(1, -62, 0, 0),
		Size = UDim2.new(0, 30, 1, 0),
	})
	local chev = Text(head, {
		Text = "▼",
		TextSize = 9,
		TextColor3 = C.Sub,
		TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.new(1, -28, 0, 0),
		Size = UDim2.new(0, 16, 1, 0),
	})

	local body = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = 1,
	}, frame)
	New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, body)

	head.MouseButton1Click:Connect(function()
		body.Visible = not body.Visible
		chev.Text = body.Visible and "▼" or "▶"
	end)

	local function Row(height, label)
		card.Count += 1
		countLbl.Text = tostring(card.Count)
		local row = New("Frame", {
			Size = UDim2.new(1, 0, 0, height),
			BackgroundTransparency = 1,
			LayoutOrder = card.Count,
		}, body)
		New("Frame", {
			Size = UDim2.new(1, -24, 0, 1),
			Position = UDim2.new(0, 12, 0, 0),
			BackgroundColor3 = C.Line,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		}, row)
		if label then
			table.insert(tab.Labels, string.lower(label))
		end
		return row
	end

	function card.Toggle(label, default, callback)
		local row = Row(44, label)
		Text(row, {
			Text = label,
			Position = UDim2.new(0, 16, 0, 0),
			Size = UDim2.new(1, -90, 1, 0),
		})
		local sw = New("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(0, 44, 0, 24),
			Position = UDim2.new(1, -60, 0.5, -12),
			BackgroundColor3 = C.Off,
			BorderSizePixel = 0,
		}, row)
		Round(sw, 12)
		local dot = New("Frame", {
			Size = UDim2.new(0, 18, 0, 18),
			Position = UDim2.new(0, 3, 0.5, -9),
			BackgroundColor3 = C.Text,
			BorderSizePixel = 0,
		}, sw)
		Round(dot, 9)

		local obj = { Value = false }
		function obj.Set(v, silent)
			obj.Value = v and true or false
			Tw(sw, 0.15, { BackgroundColor3 = obj.Value and C.Red or C.Off })
			Tw(dot, 0.15, {
				Position = obj.Value and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9),
			})
			if not silent and callback then
				task.spawn(function()
					local ok, err = pcall(callback, obj.Value)
					if not ok then warn("[CrimsonHub] " .. tostring(err)) end
				end)
			end
		end
		sw.MouseButton1Click:Connect(function() obj.Set(not obj.Value) end)
		obj.Set(default or false, true)
		return obj
	end

	function card.Slider(label, min, max, default, step, callback)
		local row = Row(60, label)
		Text(row, {
			Text = label,
			Position = UDim2.new(0, 16, 0, 6),
			Size = UDim2.new(0.7, 0, 0, 24),
		})
		local valLbl = Text(row, {
			Text = "",
			Font = Enum.Font.GothamBold,
			TextColor3 = C.Red,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(0.7, -16, 0, 6),
			Size = UDim2.new(0.3, 0, 0, 24),
		})
		local track = New("Frame", {
			Size = UDim2.new(1, -32, 0, 6),
			Position = UDim2.new(0, 16, 0, 40),
			BackgroundColor3 = Color3.fromRGB(38, 52, 78),
			BorderSizePixel = 0,
		}, row)
		Round(track, 3)
		local fill = New("Frame", {
			Size = UDim2.new(0, 0, 1, 0),
			BackgroundColor3 = C.Red,
			BorderSizePixel = 0,
		}, track)
		Round(fill, 3)
		local knob = New("Frame", {
			Size = UDim2.new(0, 18, 0, 18),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0, 0, 0.5, 0),
			BackgroundColor3 = C.Text,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, track)
		Round(knob, 9)
		Edge(knob, C.Red, 2)
		local hit = New("TextButton", {
			BackgroundTransparency = 1,
			Text = "",
			Size = UDim2.new(1, 0, 0, 30),
			Position = UDim2.new(0, 0, 0.5, -15),
			ZIndex = 4,
		}, track)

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
			fill.Size = UDim2.new(a, 0, 1, 0)
			knob.Position = UDim2.new(a, 0, 0.5, 0)
			valLbl.Text = fmt(v)
			if not silent and callback then
				local ok, err = pcall(callback, v)
				if not ok then warn("[CrimsonHub] " .. tostring(err)) end
			end
		end
		local function fromInput(input)
			local rel = (input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
			obj.Set(min + math.clamp(rel, 0, 1) * (max - min))
		end
		hit.InputBegan:Connect(function(input)
			if IsPointer(input) then
				ActiveSlider = fromInput
				fromInput(input)
			end
		end)
		obj.Set(default, true)
		return obj
	end

	function card.Button(label, callback)
		local row = Row(50, label)
		local b = New("TextButton", {
			Size = UDim2.new(1, -32, 0, 32),
			Position = UDim2.new(0, 16, 0, 9),
			BackgroundColor3 = C.Panel,
			Font = Enum.Font.GothamBold,
			TextSize = 14,
			TextColor3 = C.Text,
			Text = label,
			AutoButtonColor = false,
		}, row)
		Round(b, 10)
		Edge(b, C.Red, 1, 0.3)
		b.MouseEnter:Connect(function() Tw(b, 0.12, { BackgroundColor3 = C.RedDark }) end)
		b.MouseLeave:Connect(function() Tw(b, 0.12, { BackgroundColor3 = C.Panel }) end)
		b.MouseButton1Click:Connect(function()
			local ok, err = pcall(callback)
			if not ok then warn("[CrimsonHub] " .. tostring(err)) end
		end)
		return b
	end

	function card.Stat(label)
		local row = Row(38, label)
		Text(row, {
			Text = label,
			TextColor3 = C.Sub,
			Position = UDim2.new(0, 16, 0, 0),
			Size = UDim2.new(0.6, 0, 1, 0),
		})
		return Text(row, {
			Text = "0",
			Font = Enum.Font.GothamBold,
			TextSize = 15,
			TextXAlignment = Enum.TextXAlignment.Right,
			Position = UDim2.new(0.5, -16, 0, 0),
			Size = UDim2.new(0.5, 0, 1, 0),
		})
	end

	function card.Info(txt, height)
		local row = Row(height or 40, txt)
		Text(row, {
			Text = txt,
			Font = Enum.Font.Gotham,
			TextSize = 13,
			TextColor3 = C.Sub,
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Center,
			Position = UDim2.new(0, 16, 0, 0),
			Size = UDim2.new(1, -32, 1, 0),
		})
	end

	return card
end

--------------------------------------------------------------------
-- WINDOW BEHAVIOR (drag, minimize, maximize, open box, hotkey)
--------------------------------------------------------------------
local HubReady = false
local OpenBox = New("TextButton", {
	Size = UDim2.new(0, 52, 0, 52),
	Position = UDim2.new(0, 14, 0.5, -26),
	BackgroundColor3 = Color3.fromRGB(14, 20, 34),
	Font = Enum.Font.GothamBlack,
	TextSize = 30,
	TextColor3 = Color3.fromRGB(255, 255, 255),
	Text = "C",
	AutoButtonColor = false,
	Visible = false,
	ZIndex = 60,
}, Gui)
Round(OpenBox, 12)
Edge(OpenBox, Color3.fromRGB(255, 255, 255), 2)

local function SetHubVisible(v)
	if not HubReady then return end
	Main.Visible = v
	OpenBox.Visible = not v
	if v then
		Pop.Scale = 0.9
		Tw(Pop, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

local WindowDrag = { Active = false, Start = nil, StartPos = nil }
local BoxDrag = { Active = false, Moved = false, Start = nil, StartPos = nil }

Header.InputBegan:Connect(function(input)
	if IsPointer(input) then
		WindowDrag.Active = true
		WindowDrag.Start = input.Position
		WindowDrag.StartPos = Main.Position
	end
end)

OpenBox.InputBegan:Connect(function(input)
	if IsPointer(input) then
		BoxDrag.Active = true
		BoxDrag.Moved = false
		BoxDrag.Start = input.Position
		BoxDrag.StartPos = OpenBox.Position
	end
end)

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
	elseif BoxDrag.Active then
		local d = input.Position - BoxDrag.Start
		if d.Magnitude > 6 then BoxDrag.Moved = true end
		if BoxDrag.Moved then
			OpenBox.Position = UDim2.new(
				BoxDrag.StartPos.X.Scale, BoxDrag.StartPos.X.Offset + d.X,
				BoxDrag.StartPos.Y.Scale, BoxDrag.StartPos.Y.Offset + d.Y
			)
		end
	elseif ActiveSlider then
		ActiveSlider(input)
	end
end)

Connect(UserInputService.InputEnded, function(input)
	if IsPointer(input) then
		WindowDrag.Active = false
		BoxDrag.Active = false
		ActiveSlider = nil
	end
end)

OpenBox.MouseButton1Click:Connect(function()
	if BoxDrag.Moved then
		BoxDrag.Moved = false
		return
	end
	SetHubVisible(true)
end)

Connect(UserInputService.InputBegan, function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		SetHubVisible(not Main.Visible)
	end
end)

-- X = isara (puting "C" box ang matitira)
CloseBtn.MouseButton1Click:Connect(function() SetHubVisible(false) end)

-- Minimize = header lang ang matitira
local Collapsed = false
MinBtn.MouseButton1Click:Connect(function()
	Collapsed = not Collapsed
	local size = IsLarge and SizeLarge or SizeNormal
	if Collapsed then
		Tw(Main, 0.25, { Size = UDim2.new(0, size.X, 0, 74) })
	else
		Tw(Main, 0.25, { Size = UDim2.new(0, size.X, 0, size.Y) })
	end
	for _, o in ipairs({ Nav, Profile, Content, Decor }) do
		o.Visible = not Collapsed
	end
	SnowHolder.Visible = not Collapsed
end)

MaxBtn.MouseButton1Click:Connect(function()
	if Collapsed then return end
	IsLarge = not IsLarge
	local size = IsLarge and SizeLarge or SizeNormal
	Tw(Main, 0.25, { Size = UDim2.new(0, size.X, 0, size.Y) })
	UpdateScale()
end)

--------------------------------------------------------------------
-- SEARCH
--------------------------------------------------------------------
Search:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(Search.Text)
	for key, t in pairs(Tabs) do
		local show = (q == "") or (string.find(string.lower(key), q, 1, true) ~= nil)
		if not show then
			for _, l in ipairs(t.Labels) do
				if string.find(l, q, 1, true) then
					show = true
					break
				end
			end
		end
		t.Button.Visible = show
	end
end)

--------------------------------------------------------------------
-- GAME HELPERS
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
-- NOCLIP (shared)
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

local BagCfg = { AutoReset = false, Limit = 40, Count = 0, Resetting = false }

-- returns full(bool), info(string)
local function BagStatus()
	local full, info = false, "no bag GUI found"
	pcall(function()
		local pg = Player:FindFirstChild("PlayerGui")
		if not pg then return end
		for _, d in ipairs(pg:GetDescendants()) do
			if d:IsA("GuiObject") then
				local nm = d.Name
				if nm == "Full" and d.Visible and d:IsDescendantOf(pg) then
					local p = d.Parent
					local inBag = false
					while p and p ~= pg do
						if p.Name:lower():find("bag") then inBag = true break end
						p = p.Parent
					end
					if inBag then full, info = true, "Full indicator visible" end
				elseif (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible then
					local p, inBag = d.Parent, d.Name:lower():find("bag") ~= nil
					while p and p ~= pg and not inBag do
						if p.Name:lower():find("bag") then inBag = true end
						p = p.Parent
					end
					if inBag then
						local a, b = d.Text:match("(%d+)%s*/%s*(%d+)")
						if a and b then
							info = a .. "/" .. b
							if tonumber(a) >= tonumber(b) then full = true end
						end
					end
				end
			end
		end
	end)
	return full, info
end

local function DoBagReset(reason)
	if BagCfg.Resetting then return end
	BagCfg.Resetting = true
	CancelTween()
	SetUnder(false)
	Notify("🎒 Bag is full (" .. reason .. "), resetting...")
	local _, Hum = GetParts()
	if Hum then
		Hum.Health = 0
		pcall(function() Hum:ChangeState(Enum.HumanoidStateType.Dead) end)
	end
	BagCfg.Count = 0
	task.delay(4, function() BagCfg.Resetting = false end)
end

local function CheckBagReset()
	if not BagCfg.AutoReset or BagCfg.Resetting then return end
	if BagCfg.Count >= BagCfg.Limit then
		DoBagReset("limit " .. BagCfg.Limit)
		return
	end
	local full, info = BagStatus()
	if full then DoBagReset(info) end
end

task.spawn(function()
	while not Destroyed do
		if BagCfg.AutoReset and State.Running and Player:GetAttribute("Alive") then
			pcall(CheckBagReset)
		end
		task.wait(0.4)
	end
end)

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
			BagCfg.Count += 1
			UpdateStats()
			CheckBagReset()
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
local Mods = {
	WalkSpeed = false, WalkValue = 24,
	Jump = false, JumpValue = 70,
	InfJump = false,
	TpWalk = false, TpValue = 16,
}

Connect(RunService.Heartbeat, function(dt)
	local _, Hum = GetParts()
	if not Hum then return end
	if Mods.TpWalk and Hum.MoveDirection.Magnitude > 0 and Player.Character then
		Player.Character:TranslateBy(Hum.MoveDirection * dt * Mods.TpValue)
	end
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

local XrayWas = {}
local function SetXray(on)
	if on then
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") and d.Transparency < 0.5 then
				local model = d:FindFirstAncestorWhichIsA("Model")
				if not (model and Players:GetPlayerFromCharacter(model)) then
					if XrayWas[d] == nil then
						XrayWas[d] = d.Transparency
					end
					d.Transparency = 0.5
				end
			end
		end
	else
		for part, old in pairs(XrayWas) do
			pcall(function()
				if part.Parent then part.Transparency = old end
			end)
		end
		XrayWas = {}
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

--------------------------------------------------------------------
-- ITEMS (coins / gun drops)
--------------------------------------------------------------------
local Items = { Coin = false, Gun = false, AutoGrab = false, NotifyGun = false }
local GunNames = { GunDrop = true, DropGun = true }

local function ItemParts()
	local coins, guns = {}, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Name == "Coin_Server" then
				table.insert(coins, d)
			elseif GunNames[d.Name] then
				table.insert(guns, d)
			end
		end
	end
	return coins, guns
end

local function TagItem(part, kind, color)
	local name = "CrimsonHL_" .. kind
	if part:FindFirstChild(name) then return end
	New("Highlight", {
		Name = name,
		Adornee = part,
		FillColor = color,
		OutlineColor = Color3.new(1, 1, 1),
		FillTransparency = 0.45,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	}, part)
end

local function ClearTags(kind)
	local name = "CrimsonHL_" .. kind
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == name then d:Destroy() end
	end
end

task.spawn(function()
	while not Destroyed do
		if Items.Coin or Items.Gun then
			local coins, guns = ItemParts()
			if Items.Coin then
				for _, p in ipairs(coins) do TagItem(p, "Coin", Color3.fromRGB(255, 215, 0)) end
			end
			if Items.Gun then
				for _, p in ipairs(guns) do TagItem(p, "Gun", Color3.fromRGB(255, 0, 255)) end
			end
		end
		task.wait(2)
	end
end)

Connect(workspace.DescendantAdded, function(child)
	if Items.NotifyGun and GunNames[child.Name] and child:IsA("BasePart") then
		Notify("🔫 A gun dropped on the map!")
	end
end)

local function HasKnife()
	local c = Player.Character
	return Player.Backpack:FindFirstChild("Knife") or (c and c:FindFirstChild("Knife"))
end

local function GrabGun()
	if HasKnife() then
		Notify("You cannot grab the gun while holding the knife")
		return
	end
	local Root = GetParts()
	local _, guns = ItemParts()
	local gun = guns[1]
	if not Root or not gun then
		Notify("No gun drop right now")
		return
	end
	local back = Root.CFrame
	Root.CFrame = gun.CFrame
	task.wait(0.2)
	local prompt = gun:FindFirstChildOfClass("ProximityPrompt")
	if prompt and fireproximityprompt then
		pcall(fireproximityprompt, prompt)
	end
	task.wait(0.2)
	if Root.Parent then Root.CFrame = back end
end

--------------------------------------------------------------------
-- ITEM ESP (Drawing API: coin / gun drop only)
--------------------------------------------------------------------
local ESPCfg = {
	Coin = { names = false, boxes = false, tracers = false, distance = false, color = Color3.fromRGB(255, 215, 0), label = "Coin" },
	Gun  = { names = false, boxes = false, tracers = false, distance = false, color = Color3.fromRGB(255, 0, 255), label = "Gun" },
}
local ESPObjs = {}
local ESPConn
local ESPLast, ESPCache = 0, { coins = {}, guns = {} }

local function NewESP()
	local o = {
		box = Drawing.new("Square"),
		tracer = Drawing.new("Line"),
		name = Drawing.new("Text"),
		dist = Drawing.new("Text"),
	}
	o.box.Thickness = 2
	o.box.Filled = false
	o.tracer.Thickness = 1
	for _, t in ipairs({ o.name, o.dist }) do
		t.Size = 14
		t.Center = true
		t.Outline = true
	end
	return o
end

local function HideESP(o)
	o.box.Visible, o.tracer.Visible, o.name.Visible, o.dist.Visible = false, false, false, false
end

local function KillESP(o)
	for _, d in pairs(o) do
		pcall(function() d:Remove() end)
	end
end

local function ESPActive()
	for _, c in pairs(ESPCfg) do
		if c.names or c.boxes or c.tracers or c.distance then return true end
	end
	return false
end

local function ClearESP()
	for part, o in pairs(ESPObjs) do
		KillESP(o)
		ESPObjs[part] = nil
	end
end

local function ESPStep()
	local cam = workspace.CurrentCamera
	if not cam then return end
	if os.clock() - ESPLast > 2 then
		ESPLast = os.clock()
		local c, g = ItemParts()
		ESPCache.coins, ESPCache.guns = c, g
	end
	local bottom = Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y)
	local seen = {}
	local function Draw(list, cfg)
		if not (cfg.names or cfg.boxes or cfg.tracers or cfg.distance) then return end
		for _, part in ipairs(list) do
			if part.Parent then
				seen[part] = true
				local o = ESPObjs[part]
				if not o then
					o = NewESP()
					ESPObjs[part] = o
				end
				local v, on = cam:WorldToViewportPoint(part.Position)
				if on and v.Z > 0 then
					local s = 20
					o.box.Visible = cfg.boxes
					o.box.Size = Vector2.new(s, s)
					o.box.Position = Vector2.new(v.X - s / 2, v.Y - s / 2)
					o.box.Color = cfg.color
					o.tracer.Visible = cfg.tracers
					o.tracer.From = bottom
					o.tracer.To = Vector2.new(v.X, v.Y)
					o.tracer.Color = cfg.color
					o.name.Visible = cfg.names
					o.name.Text = cfg.label
					o.name.Position = Vector2.new(v.X, v.Y - s / 2 - 16)
					o.name.Color = cfg.color
					o.dist.Visible = cfg.distance
					o.dist.Text = math.floor((part.Position - cam.CFrame.Position).Magnitude) .. "m"
					o.dist.Position = Vector2.new(v.X, v.Y + s / 2 + 3)
					o.dist.Color = cfg.color
				else
					HideESP(o)
				end
			end
		end
	end
	Draw(ESPCache.coins, ESPCfg.Coin)
	Draw(ESPCache.guns, ESPCfg.Gun)
	for part, o in pairs(ESPObjs) do
		if not seen[part] then
			KillESP(o)
			ESPObjs[part] = nil
		end
	end
end

local function RefreshESP()
	if ESPActive() then
		if not ESPConn then
			ESPConn = RunService.RenderStepped:Connect(function()
				pcall(ESPStep)
			end)
		end
	else
		if ESPConn then
			ESPConn:Disconnect()
			ESPConn = nil
		end
		ClearESP()
	end
end

local function StopItems()
	Items.Coin, Items.Gun, Items.AutoGrab, Items.NotifyGun = false, false, false, false
	ClearTags("Coin")
	ClearTags("Gun")
	for _, c in pairs(ESPCfg) do
		c.names, c.boxes, c.tracers, c.distance = false, false, false, false
	end
	RefreshESP()
end

--------------------------------------------------------------------
-- BUILD SECTIONS / TABS / CARDS
--------------------------------------------------------------------
--------------------------------------------------------------------
-- TOOLS (Fly / Click TP / Waypoints / Spin / FOV / Emotes)
--------------------------------------------------------------------
local Tools = {
	Fly = false, FlySpeed = 60,
	ClickTP = false,
	Spin = false, SpinSpeed = 10,
	Fov = false, FovValue = 70,
}
local FlyBV, FlyBG

local function StopFly()
	if FlyBV then FlyBV:Destroy() FlyBV = nil end
	if FlyBG then FlyBG:Destroy() FlyBG = nil end
	local _, Hum = GetParts()
	if Hum then Hum.PlatformStand = false end
end

local function SetFly(on)
	Tools.Fly = on
	if not on then StopFly() end
end

Connect(RunService.Heartbeat, function()
	if Destroyed then return end
	local Root, Hum = GetParts()
	if not Root or not Hum then return end
	local cam = workspace.CurrentCamera

	if Tools.Fly and cam then
		if not FlyBV or FlyBV.Parent ~= Root then
			StopFly()
			FlyBV = New("BodyVelocity", { Name = "CrimsonFlyV", MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, Root)
			FlyBG = New("BodyGyro", { Name = "CrimsonFlyG", MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4 }, Root)
		end
		Hum.PlatformStand = true
		local dir = Hum.MoveDirection
		local vel = dir * Tools.FlySpeed
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			vel = vel + Vector3.new(0, Tools.FlySpeed, 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			vel = vel - Vector3.new(0, Tools.FlySpeed, 0)
		end
		FlyBV.Velocity = vel
		FlyBG.CFrame = CFrame.new(Root.Position, Root.Position + cam.CFrame.LookVector)
	end

	if Tools.Spin and not Tools.Fly then
		Root.CFrame = Root.CFrame * CFrame.Angles(0, math.rad(Tools.SpinSpeed), 0)
	end
end)

Connect(RunService.RenderStepped, function()
	if Tools.Fov and workspace.CurrentCamera then
		workspace.CurrentCamera.FieldOfView = Tools.FovValue
	end
end)

Connect(UserInputService.InputBegan, function(input, processed)
	if processed or not Tools.ClickTP then return end
	local t = input.UserInputType
	if t ~= Enum.UserInputType.MouseButton1 and t ~= Enum.UserInputType.Touch then return end
	local cam = workspace.CurrentCamera
	local Root = GetParts()
	if not cam or not Root then return end
	local pos = UserInputService:GetMouseLocation()
	if t == Enum.UserInputType.Touch then
		pos = Vector2.new(input.Position.X, input.Position.Y + 36)
	end
	local ray = cam:ViewportPointToRay(pos.X, pos.Y)
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { Player.Character }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if hit then
		Root.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3, 0))
	end
end)

local function StopTools()
	Tools.Fly, Tools.Spin, Tools.ClickTP = false, false, false
	StopFly()
	if Tools.Fov and workspace.CurrentCamera then
		workspace.CurrentCamera.FieldOfView = 70
	end
	Tools.Fov = false
end

local cheers = {
	"🎄 Merry Christmas!",
	"🎁 Happy Holidays!",
	"⛄ Stay warm and have fun!",
	"🎅 Ho ho ho!",
	"❄ Merry Christmas!",
}

local SnowToggle, LightsToggle, DecorToggle
local DestroyAll

-- FARMING
local farmItems, farmName = AddSection("Farming", "🌾")
do
	local tab = AddTab(farmItems, farmName, "Auto Farm", "🪙")
	local c1 = AddCard(tab, "Coin Farm", "🪙")
	FarmToggle = c1.Toggle("Auto Farm Coins", false, function(v)
		if v then StartFarming() else StopFarming() end
	end)
	c1.Slider("Farm Speed", Config.MinSpeed, Config.MaxSpeed, Config.Speed, 1, function(v)
		Config.Speed = v
	end)
	c1.Slider("Farm Depth", 2, 10, Config.Depth, 0.5, function(v)
		Config.Depth = v
	end)
	c1.Toggle("Auto Reset When Bag Full", false, function(v)
		BagCfg.AutoReset = v
		BagCfg.Count = 0
	end)
	c1.Slider("Bag Limit (coins)", 10, 60, BagCfg.Limit, 1, function(v)
		BagCfg.Limit = v
	end)
	c1.Button("Check Bag (debug)", function()
		local full, info = BagStatus()
		Notify("Bag: " .. info .. " | count: " .. BagCfg.Count .. "/" .. BagCfg.Limit .. (full and " | FULL" or ""))
	end)

	local c2 = AddCard(tab, "Session Stats", "📊")
	StatLabels.Coins = c2.Stat("Coins")
	StatLabels.Cph = c2.Stat("Coins / Hour")
	StatLabels.Timer = c2.Stat("Timer")
	StatLabels.Timer.Text = "00:00"
	c2.Button("Reset Stats", function()
		ResetStats()
		Notify("Stats reset")
	end)
end

do
	local tab = AddTab(farmItems, farmName, "Items", "🎁")
	local c1 = AddCard(tab, "Item Highlights", "✨")
	c1.Toggle("Coin Highlight", false, function(v)
		Items.Coin = v
		if not v then ClearTags("Coin") end
	end)
	c1.Toggle("Gun Drop Highlight", false, function(v)
		Items.Gun = v
		if not v then ClearTags("Gun") end
	end)
	c1.Toggle("Notify Gun Drops", false, function(v)
		Items.NotifyGun = v
	end)

	local c2 = AddCard(tab, "Gun Grabber", "🔫")
	c2.Toggle("Auto Grab Gun", false, function(v)
		Items.AutoGrab = v
		if v then
			task.spawn(function()
				while Items.AutoGrab and not Destroyed do
					if not HasKnife() then pcall(GrabGun) end
					task.wait(2)
				end
			end)
		end
	end)
	c2.Button("Manual Grab Gun", GrabGun)

	if Drawing and Drawing.new then
		for _, key in ipairs({ "Coin", "Gun" }) do
			local cfg = ESPCfg[key]
			local c = AddCard(tab, key .. " ESP", key == "Coin" and "🪙" or "🔫")
			c.Toggle("Names", false, function(v) cfg.names = v; RefreshESP() end)
			c.Toggle("Boxes", false, function(v) cfg.boxes = v; RefreshESP() end)
			c.Toggle("Tracers", false, function(v) cfg.tracers = v; RefreshESP() end)
			c.Toggle("Distance", false, function(v) cfg.distance = v; RefreshESP() end)
		end
	else
		local c = AddCard(tab, "Item ESP", "👁")
		c.Button("No Drawing API", function()
			Notify("Your executor does not support the Drawing API")
		end)
	end
end

AddDivider()

-- HOME
local homeItems, homeName = AddSection("Home", "🏠")
do
	local tab = AddTab(homeItems, homeName, "Home", "🏠")
	local c1 = AddCard(tab, "Welcome", "🎄")
	c1.Info("Merry Christmas, " .. Player.DisplayName .. "! Welcome to " .. HUB_NAME .. ".", 44)
	c1.Info("Version 1.0 - Christmas Edition ❄", 34)
	local c2 = AddCard(tab, "Controls", "🎮")
	c2.Info("RightShift = itago / ipakita ang hub.", 36)
	c2.Info("X = isara (puting \"C\" box ang matitira, pindutin para buksan).", 48)
	c2.Info("[–] = i-collapse ang window, [□] = palakihin / paliitin.", 48)
end

AddDivider()

-- PLAYER
local playerItems, playerName = AddSection("Player", "👤")
do
	local tab = AddTab(playerItems, playerName, "Movement", "🏃")
	local c1 = AddCard(tab, "Speed & Jump", "⚡")
	c1.Toggle("WalkSpeed", false, function(v)
		Mods.WalkSpeed = v
		if not v then
			local _, Hum = GetParts()
			if Hum then Hum.WalkSpeed = 16 end
		end
	end)
	c1.Slider("WalkSpeed Value", 16, 100, Mods.WalkValue, 1, function(v)
		Mods.WalkValue = v
	end)
	c1.Toggle("JumpPower", false, function(v)
		Mods.Jump = v
		if not v then
			local _, Hum = GetParts()
			if Hum then Hum.JumpPower = 50 end
		end
	end)
	c1.Slider("JumpPower Value", 50, 200, Mods.JumpValue, 1, function(v)
		Mods.JumpValue = v
	end)
	c1.Toggle("TpWalk", false, function(v)
		Mods.TpWalk = v
	end)
	c1.Slider("TpWalk Speed", 1, 100, Mods.TpValue, 1, function(v)
		Mods.TpValue = v
	end)

	local c2 = AddCard(tab, "Abilities", "🌀")
	c2.Toggle("Infinite Jump", false, function(v)
		Mods.InfJump = v
	end)
	c2.Toggle("Noclip", false, function(v)
		SetNoclip("manual", v)
	end)
end

do
	local tab = AddTab(playerItems, playerName, "Tools", "🧭")
	local c1 = AddCard(tab, "Fly", "🕊")
	c1.Toggle("Fly", false, SetFly)
	c1.Slider("Fly Speed", 10, 200, Tools.FlySpeed, 5, function(v)
		Tools.FlySpeed = v
	end)

	local c2 = AddCard(tab, "Teleport", "📍")
	c2.Toggle("Click TP (tap the ground)", false, function(v)
		Tools.ClickTP = v
	end)
	local Spots = {}
	local c3 = AddCard(tab, "Waypoints", "🗺")
	c3.Button("Save Current Spot", function()
		local Root = GetParts()
		if not Root then return end
		table.insert(Spots, Root.CFrame)
		local n = #Spots
		local cf = Root.CFrame
		c3.Button("TP to Spot " .. n, function()
			local R = GetParts()
			if R then R.CFrame = cf end
		end)
		Notify("📍 Saved Spot " .. n)
	end)

	local c4 = AddCard(tab, "Camera & Fun", "🎥")
	c4.Toggle("Custom FOV", false, function(v)
		Tools.Fov = v
		if not v and workspace.CurrentCamera then
			workspace.CurrentCamera.FieldOfView = 70
		end
	end)
	c4.Slider("FOV Value", 40, 120, Tools.FovValue, 1, function(v)
		Tools.FovValue = v
	end)
	c4.Toggle("Spin", false, function(v)
		Tools.Spin = v
	end)
	c4.Slider("Spin Speed", 1, 40, Tools.SpinSpeed, 1, function(v)
		Tools.SpinSpeed = v
	end)
	for _, e in ipairs({ "dance", "cheer", "laugh", "wave" }) do
		c4.Button("Emote: " .. e, function()
			local _, Hum = GetParts()
			if Hum then pcall(function() Hum:PlayEmote(e) end) end
		end)
	end
end

do
	local tab = AddTab(playerItems, playerName, "Visuals", "👁")
	local c1 = AddCard(tab, "Lighting", "💡")
	c1.Toggle("Fullbright", false, function(v)
		Fullbright = v
		ApplyLighting()
	end)
	c1.Toggle("Winter Night 🌙", false, function(v)
		WinterNight = v
		ApplyLighting()
	end)
	local c2 = AddCard(tab, "World", "🌍")
	c2.Toggle("X-Ray (see through walls)", false, SetXray)
	c2.Button("FPS Boost", FpsBoost)
end

AddDivider()

-- SETTINGS
local setItems, setName = AddSection("Settings", "⚙")
do
	local tab = AddTab(setItems, setName, "Christmas", "🎄")
	local c1 = AddCard(tab, "Christmas Features", "🎄")
	SnowToggle = c1.Toggle("Snow ❄", true, function(v)
		SnowHolder.Visible = v
	end)
	LightsToggle = c1.Toggle("Blinking Lights 💡", true, function(v)
		LightRow.Visible = v
	end)
	DecorToggle = c1.Toggle("Decorations 🎅", true, function(v)
		Decor.Visible = v
	end)
	c1.Toggle("Winter Night 🌙", false, function(v)
		WinterNight = v
		ApplyLighting()
	end)
	local c2 = AddCard(tab, "Greeting", "🎁")
	c2.Button("Send Cheer 🎅", function()
		Notify(cheers[math.random(1, #cheers)])
	end)
end

do
	local tab = AddTab(setItems, setName, "Misc", "🧰")
	local c1 = AddCard(tab, "Utility", "🧰")
	c1.Toggle("Anti-AFK", false, SetAntiAfk)
	c1.Button("Rejoin Server", function()
		Notify("Rejoining...")
		TeleportService:Teleport(game.PlaceId, Player)
	end)
	local c2 = AddCard(tab, "Hub", "⭐")
	c2.Button("Unload " .. HUB_NAME, function()
		if DestroyAll then DestroyAll() end
	end)
end

SelectTab("Auto Farm")

--------------------------------------------------------------------
-- FPS PILL (laging nakikita sa taas)
--------------------------------------------------------------------
local FpsPill = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.new(0, 190, 0, 40),
	BackgroundColor3 = Color3.fromRGB(10, 18, 34),
	BorderSizePixel = 0,
	ZIndex = 20,
}, Gui)
Round(FpsPill, 20)
Edge(FpsPill, C.Red, 1.5)
Text(FpsPill, {
	Text = "★  " .. HUB_NAME .. " 🎄",
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, 0, 0, 20),
	Position = UDim2.new(0, 0, 0, 3),
	ZIndex = 21,
})
local PillStat = Text(FpsPill, {
	Text = StatText(),
	RichText = true,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextColor3 = C.Sub,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, 0, 0, 14),
	Position = UDim2.new(0, 0, 0, 22),
	ZIndex = 21,
})

task.spawn(function()
	while not Destroyed do
		task.wait(0.5)
		if fpsAcc > 0 then
			FpsValue = math.floor(fpsFrames / fpsAcc + 0.5)
			fpsAcc, fpsFrames = 0, 0
		end
		pcall(function()
			PingValue = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
		end)
		local s = StatText()
		StatLbl.Text = s
		PillStat.Text = s
	end
end)

--------------------------------------------------------------------
-- DESTROY
--------------------------------------------------------------------
DestroyAll = function()
	if Destroyed then return end
	Destroyed = true
	StopFarming()
	Mods.WalkSpeed, Mods.Jump, Mods.InfJump, Mods.TpWalk = false, false, false, false
	StopItems()
	StopTools()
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
	SetXray(false)
	for _, c in ipairs(Connections) do
		pcall(function() c:Disconnect() end)
	end
	Connections = {}
	if Gui then Gui:Destroy() end
	_G.CrimsonHub = nil
end

Connect(Player.CharacterAdded, function()
	CancelTween()
	BagCfg.Count = 0
	NoclipSources.farm = false
	RefreshNoclip()
end)

--------------------------------------------------------------------
-- WELCOME SPLASH
--------------------------------------------------------------------
local Splash = New("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.new(0, 360, 0, 170),
	BackgroundColor3 = Color3.fromRGB(10, 18, 34),
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, Gui)
Round(Splash, 16)
local SplashStroke = Edge(Splash, C.Red, 2)

local SplashStar = Text(Splash, {
	Text = "★",
	TextSize = 34,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, 0, 0, 44),
	Position = UDim2.new(0, 0, 0, 12),
})
local SplashTitle = Text(Splash, {
	Text = "Welcome to " .. HUB_NAME,
	Font = Enum.Font.GothamBold,
	TextSize = 22,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, -20, 0, 30),
	Position = UDim2.new(0, 10, 0, 56),
})
local SplashSub = Text(Splash, {
	Text = "🎄 Merry Christmas, " .. Player.DisplayName .. "! 🎁",
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = C.Sub,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, -20, 0, 20),
	Position = UDim2.new(0, 10, 0, 88),
})
local SplashStatus = Text(Splash, {
	Text = "Loading features...",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = C.Sub,
	TextXAlignment = Enum.TextXAlignment.Center,
	Size = UDim2.new(1, -20, 0, 16),
	Position = UDim2.new(0, 10, 0, 118),
})
local BarBg = New("Frame", {
	Size = UDim2.new(1, -60, 0, 6),
	Position = UDim2.new(0, 30, 1, -26),
	BackgroundColor3 = Color3.fromRGB(38, 52, 78),
	BorderSizePixel = 0,
}, Splash)
Round(BarBg, 3)
local BarFill = New("Frame", {
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = C.Red,
	BorderSizePixel = 0,
}, BarBg)
Round(BarFill, 3)

local function FinishSplash()
	if HubReady then return end
	pcall(function() Splash:Destroy() end)
	HubReady = true
	SetHubVisible(true)
	Notify("🎄 Merry Christmas! " .. HUB_NAME .. " loaded")
end

-- Safety: kahit may error sa splash, ipapakita pa rin ang hub
task.delay(5, function()
	if Destroyed then return end
	FinishSplash()
end)

task.spawn(function()
	pcall(CreateSnow, Splash, 36)
	Tw(BarFill, 1.8, { Size = UDim2.new(1, 0, 1, 0) })
	task.wait(0.7)
	SplashStatus.Text = "Preparing Christmas theme..."
	task.wait(0.7)
	SplashStatus.Text = "Done!"
	task.wait(0.5)
	if Destroyed then return end

	local info = TweenInfo.new(0.35)
	for _, o in ipairs({ SplashStar, SplashTitle, SplashSub, SplashStatus }) do
		TweenService:Create(o, info, { TextTransparency = 1 }):Play()
	end
	TweenService:Create(Splash, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(SplashStroke, info, { Transparency = 1 }):Play()
	TweenService:Create(BarBg, info, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(BarFill, info, { BackgroundTransparency = 1 }):Play()
	task.wait(0.4)
	if Destroyed then return end
	FinishSplash()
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
