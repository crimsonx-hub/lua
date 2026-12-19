local MainGui = {}
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local Player = Players.LocalPlayer

MainGui["1"] = Instance.new("ScreenGui", CoreGui)
MainGui["1"].IgnoreGuiInset = true
MainGui["1"].DisplayOrder = 999999999
MainGui["1"].ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
MainGui["1"].ZIndexBehavior = Enum.ZIndexBehavior.Sibling
MainGui["1"].ResetOnSpawn = false

MainGui["2"] = Instance.new("ImageLabel", MainGui["1"])
MainGui["2"].BorderSizePixel = 0
MainGui["2"].BackgroundColor3 = Color3.fromRGB(255, 255, 255)
MainGui["2"].Image = "rbxassetid://106004218806602"
MainGui["2"].Size = UDim2.new(0, 498, 0, 339)
MainGui["2"].BorderColor3 = Color3.fromRGB(0, 0, 0)
MainGui["2"].BackgroundTransparency = 1
MainGui["2"].Position = UDim2.new(0.18619, 0, 0.25468, 0)

MainGui["3"] = Instance.new("TextLabel", MainGui["2"])
MainGui["3"].TextWrapped = true
MainGui["3"].BorderSizePixel = 0
MainGui["3"].TextSize = 25
MainGui["3"].BackgroundColor3 = Color3.fromRGB(255, 255, 255)
MainGui["3"].Font = Enum.Font.GothamBold
MainGui["3"].TextColor3 = Color3.fromRGB(255, 255, 255)
MainGui["3"].BackgroundTransparency = 1
MainGui["3"].Size = UDim2.new(0, 93, 0, 22)
MainGui["3"].BorderColor3 = Color3.fromRGB(0, 0, 0)
MainGui["3"].Text = "0"
MainGui["3"].Name = "CoinsCollected"
MainGui["3"].Position = UDim2.new(0.60241, 0, 0.43068, 0)

MainGui["4"] = Instance.new("TextLabel", MainGui["2"])
MainGui["4"].TextWrapped = true
MainGui["4"].BorderSizePixel = 0
MainGui["4"].TextSize = 25
MainGui["4"].BackgroundColor3 = Color3.fromRGB(255, 255, 255)
MainGui["4"].Font = Enum.Font.GothamBold
MainGui["4"].TextColor3 = Color3.fromRGB(255, 255, 255)
MainGui["4"].BackgroundTransparency = 1
MainGui["4"].Size = UDim2.new(0, 83, 0, 22)
MainGui["4"].BorderColor3 = Color3.fromRGB(0, 0, 0)
MainGui["4"].Text = "0"
MainGui["4"].Name = "CoinsPerHour"
MainGui["4"].Position = UDim2.new(0.61245, 0, 0.60177, 0)

MainGui["5"] = Instance.new("TextLabel", MainGui["2"])
MainGui["5"].TextWrapped = true
MainGui["5"].BorderSizePixel = 0
MainGui["5"].TextSize = 25
MainGui["5"].BackgroundColor3 = Color3.fromRGB(255, 255, 255)
MainGui["5"].Font = Enum.Font.GothamBold
MainGui["5"].TextColor3 = Color3.fromRGB(255, 255, 255)
MainGui["5"].BackgroundTransparency = 1
MainGui["5"].Size = UDim2.new(0, 88, 0, 22)
MainGui["5"].BorderColor3 = Color3.fromRGB(0, 0, 0)
MainGui["5"].Text = "00:00"
MainGui["5"].Name = "Timer"
MainGui["5"].Position = UDim2.new(0.61245, 0, 0.77581, 0)

local Dragging = false
local DragStart, StartPos
MainGui["2"].InputBegan:Connect(function(Input)
	if Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch then
		Dragging = true
		DragStart = Input.Position
		StartPos = MainGui["2"].Position
		Input.Changed:Connect(function()
			if Input.UserInputState == Enum.UserInputState.End then
				Dragging = false
			end
		end)
	end
end)
UserInputService.InputChanged:Connect(function(Input)
	if Dragging and (Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch) then
		local Delta = Input.Position - DragStart
		MainGui["2"].Position = UDim2.new(
			StartPos.X.Scale,
			StartPos.X.Offset + Delta.X,
			StartPos.Y.Scale,
			StartPos.Y.Offset + Delta.Y
		)
	end
end)

local IsFarming = false
local FarmingThread = nil
local TimerThread = nil
local CoinsCollected = 0
local StartTime = os.time()

local FarmSpeed = 28
local FarmDepth = 3.5
local ClipWas = {}
local ClipConn = nil
local ActiveTween = nil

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
		if Obj:FindFirstChild("CoinContainer") or (Obj:GetAttribute("MapID") and Obj:FindFirstChild("CoinContainer")) then
			return Obj
		end
	end
	return nil
end

local function GetNearest(Root)
	if not Root then return nil end
	local Map = GetMap()
	if not Map then return nil end
	local Container = Map:FindFirstChild("CoinContainer")
	if not Container then return nil end

	local Closest, Dist = nil, math.huge
	for _, Coin in ipairs(Container:GetChildren()) do

		local Visual = Coin:FindFirstChild("CoinVisual")
		local ok = false
		if Visual and not Visual:GetAttribute("Collected") then
			ok = true
		elseif Coin.Name == "Coin_Server" and not Coin:GetAttribute("Collected") then
			ok = true
		end
		if ok then
			local D = (Root.Position - Coin.Position).Magnitude
			if D < Dist then
				Closest = Coin
				Dist = D
			end
		end
	end
	return Closest
end

local function SetNoclip(on)
	if on then
		if ClipConn then return end
		ClipConn = RunService.Stepped:Connect(function()
			local Char = Player.Character
			if not Char then return end
			for _, part in ipairs(Char:GetDescendants()) do
				if part:IsA("BasePart") and part.CanCollide then
					if ClipWas[part] == nil then
						ClipWas[part] = true
					end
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
				if part.Parent then
					part.CanCollide = true
				end
			end)
		end
		ClipWas = {}
	end
end

local function SetUnder(on)
	local Char = Player.Character
	local Root, Hum = GetParts()
	local Upper = Char and (Char:FindFirstChild("UpperTorso") or Char:FindFirstChild("Torso") or Root)
	if not Root or not Hum or not Upper then return end

	local gyro = Upper:FindFirstChild("XeraFarmGyro")
	local vel = Upper:FindFirstChild("XeraFarmVelocity")

	if on then
		if gyro or vel then return end
		local cf = Root.CFrame
		local underCF = CFrame.new(cf.X, cf.Y, cf.Z) * CFrame.Angles(math.pi / 2, 0, math.pi / 2)

		SetNoclip(true)

		gyro = Instance.new("BodyGyro")
		gyro.Name = "XeraFarmGyro"
		gyro.Parent = Upper
		gyro.P = 90000
		gyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
		gyro.CFrame = underCF

		vel = Instance.new("BodyVelocity")
		vel.Name = "XeraFarmVelocity"
		vel.Parent = Upper
		vel.Velocity = Vector3.zero
		vel.MaxForce = Vector3.new(9e9, 9e9, 9e9)

		Root.CFrame = underCF
		Hum.PlatformStand = true
	else
		if gyro then gyro:Destroy() end
		if vel then vel:Destroy() end
		Hum.PlatformStand = false
		SetNoclip(false)
	end
end

local function CancelTween()
	if ActiveTween then
		pcall(function() ActiveTween:Cancel() end)
		ActiveTween = nil
	end
end

local function MoveToUnderground(Root, Hum, Target)
	if not Root or not Hum or not Target then return end

	CancelTween()
	SetUnder(true)

	local dist = (Root.Position - Target.Position).Magnitude
	local t = dist / FarmSpeed
	if t > 15 then t = 3 end
	if t < 0.05 then t = 0.05 end

	Root.Velocity = Vector3.zero
	local goal = CFrame.new(Target.Position.X, Target.Position.Y - FarmDepth, Target.Position.Z)
		* CFrame.Angles(math.pi / 2, 0, math.pi / 2)

	ActiveTween = TweenService:Create(Root, TweenInfo.new(t, Enum.EasingStyle.Linear), { CFrame = goal })
	ActiveTween:Play()
	ActiveTween.Completed:Wait()
	Root.Velocity = Vector3.zero
end

local function SuckCoin(Root, Coin)
	if not Root or not Coin then return end
	local mag = (Root.Position - Coin.Position).Magnitude
	if mag <= 8 then
		pcall(function()
			Coin.CFrame = CFrame.new(
				Root.Position
					+ Vector3.new(
						math.random(-80, 80) / 100,
						math.random(-50, 300) / 100,
						math.random(-80, 80) / 100
					)
			)
		end)
	end
end

local function IsCollected(Coin)
	if not Coin or not Coin.Parent then return true end
	local Visual = Coin:FindFirstChild("CoinVisual")
	if Visual then
		return Visual:GetAttribute("Collected") == true or not Visual.Parent
	end
	return Coin:GetAttribute("Collected") == true
end

local function StartFarming()
	if FarmingThread then return end
	CoinsCollected = 0
	StartTime = os.time()
	MainGui["3"].Text = "0"
	MainGui["4"].Text = "0"
	MainGui["5"].Text = "00:00"

	TimerThread = task.spawn(function()
		while IsFarming do
			local Elapsed = os.time() - StartTime
			local Minutes = string.format("%02d", math.floor(Elapsed / 60))
			local Seconds = string.format("%02d", Elapsed % 60)
			if MainGui["5"] and MainGui["5"].Parent then
				MainGui["5"].Text = Minutes .. ":" .. Seconds
			end
			task.wait(1)
		end
	end)

	FarmingThread = task.spawn(function()
		while IsFarming do
			local Success, Err = pcall(function()
				while IsFarming do
					local Root, Hum = GetParts()
					if not Root or not Hum or not Player:GetAttribute("Alive") then
						CancelTween()
						SetUnder(false)
						task.wait(0.5)
						continue
					end

					local Target = GetNearest(Root)
					if Target then
						MoveToUnderground(Root, Hum, Target)

						local CollectedByUs = false
						local stuck = os.clock()
						while IsFarming and Target and Target.Parent and not IsCollected(Target) do
							if not Player:GetAttribute("Alive") then break end
							Root = GetParts()
							if not Root then break end

							local Next = GetNearest(Root)
							if Next and Next ~= Target then
								break
							end

							SuckCoin(Root, Target)

							if os.clock() - stuck > 4 then
								break
							end
							task.wait()
						end

						if IsCollected(Target) then
							CollectedByUs = true
						end

						if CollectedByUs then
							CoinsCollected = CoinsCollected + 1
							if MainGui["3"] and MainGui["3"].Parent then
								MainGui["3"].Text = tostring(CoinsCollected)
							end
						end

						local Elapsed = os.time() - StartTime
						if Elapsed > 0 then
							local Cph = math.floor((CoinsCollected / Elapsed) * 3600)
							if MainGui["4"] and MainGui["4"].Parent then
								MainGui["4"].Text = tostring(Cph)
							end
						else
							if MainGui["4"] and MainGui["4"].Parent then
								MainGui["4"].Text = "0"
							end
						end
					else
						CancelTween()
						SetUnder(false)
						task.wait(0.5)
					end
				end
			end)
			if not IsFarming then break end
			if Err then
				warn("Farming error: " .. tostring(Err))
				CancelTween()
				SetUnder(false)
				task.wait(1)
			end
		end
	end)
end

local function StopFarming()
	IsFarming = false
	CancelTween()
	SetUnder(false)
	FarmingThread = nil
	TimerThread = nil
end

local function ToggleFarming()
	IsFarming = not IsFarming
	if IsFarming then
		StartFarming()
	else
		StopFarming()
	end
end

ToggleFarming()

_G.XeraHUDFarm = {
	Toggle = ToggleFarming,
	Stop = StopFarming,
	Start = function()
		if not IsFarming then ToggleFarming() end
	end,
	SetSpeed = function(n) FarmSpeed = math.clamp(tonumber(n) or 25, 5, 80) end,
	SetDepth = function(n) FarmDepth = tonumber(n) or 3.5 end,
}

return MainGui["1"]
