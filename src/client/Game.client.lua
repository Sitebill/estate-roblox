-- Только отрисовка: экран присылает сервер, назад уходит id кнопки.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:WaitForChild("Deal")

local gui = Instance.new("ScreenGui")
gui.Name = "DealGui"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end

local function label(parent, props)
	local base = {
		BackgroundTransparency = 1, TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.BuilderSans,
		TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0),
	}
	for k, v in props do base[k] = v end
	return make("TextLabel", base, parent)
end

local hud = label(gui, {
	Name = "Hud", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.new(0.8, 0, 0, 0),
	TextSize = 20, BackgroundTransparency = 0.35, BackgroundColor3 = Color3.fromRGB(20, 24, 32), Text = "Загрузка…",
})

local panel = make("ScrollingFrame", {
	Name = "Panel", Visible = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12),
	Size = UDim2.new(0.92, 0, 0.72, 0), BackgroundColor3 = Color3.fromRGB(28, 34, 46), BorderSizePixel = 0,
	AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6,
}, gui)
make("UISizeConstraint", { MaxSize = Vector2.new(560, 640) }, panel)
make("UICorner", { CornerRadius = UDim.new(0, 12) }, panel)
make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
make("UIPadding", {
	PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16),
}, panel)

local function render(view)
	for _, c in panel:GetChildren() do
		if c:IsA("GuiObject") then c:Destroy() end
	end
	label(panel, { Name = "Title", Text = view.title, TextSize = 24, Font = Enum.Font.BuilderSansBold, LayoutOrder = 0 })
	label(panel, { Name = "Body", Text = view.text, TextSize = 19, LayoutOrder = 1, TextXAlignment = Enum.TextXAlignment.Left })
	for i, b in view.buttons do
		local btn = make("TextButton", {
			Name = b.id, Text = b.label, TextSize = 19, Font = Enum.Font.BuilderSansMedium, TextColor3 = Color3.new(1, 1, 1),
			BackgroundColor3 = Color3.fromRGB(46, 110, 220), Size = UDim2.new(1, 0, 0, 44), TextWrapped = true, LayoutOrder = i + 1,
		}, panel)
		make("UICorner", { CornerRadius = UDim.new(0, 8) }, btn)
		btn.Activated:Connect(function()
			remote:FireServer("pick", b.id)
		end)
	end
	panel.CanvasPosition = Vector2.zero
	panel.Visible = true
end

remote.OnClientEvent:Connect(function(kind, data)
	if kind == "view" then
		render(data)
	elseif kind == "close" then
		panel.Visible = false
	elseif kind == "hud" then
		hud.Text = data
	end
end)

remote:FireServer("ready")
