-- Казуальная карта: офис и шесть домов вдоль улицы. Двери и цвета совпадают с Content.Flats.
local old = workspace:FindFirstChild("EstateMap")
if old then old:Destroy() end
local map = Instance.new("Folder")
map.Name = "EstateMap"

local Content = require(game.ServerScriptService.Estate.Content:Clone())

local function part(name, size, pos, color, props)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Anchored, p.Color = name, size, pos, true, color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = map
	return p
end

local function board(target, name, text, offset, size, distance)
	local bg = Instance.new("BillboardGui")
	bg.Name, bg.Size, bg.StudsOffsetWorldSpace, bg.MaxDistance = name, size, offset, distance
	bg.AlwaysOnTop = name == "Marker"
	local t = Instance.new("TextLabel")
	t.Name, t.Text = "Label", text
	t.Size, t.BackgroundTransparency, t.BackgroundColor3 = UDim2.fromScale(1, 1), 0.25, Color3.fromRGB(20, 24, 32)
	t.TextColor3, t.TextScaled, t.Font = Color3.new(1, 1, 1), true, Enum.Font.BuilderSansBold
	t.Parent, bg.Parent = bg, target
	return bg
end

-- дороги
part("Road", Vector3.new(230, 0.2, 14), Vector3.new(30, 0.1, 0), Color3.fromRGB(70, 70, 76))

local office = part("Office", Vector3.new(20, 12, 10), Vector3.new(0, 6, -30), Color3.fromRGB(235, 235, 240))
board(office, "Sign", "🏢 Агентство", Vector3.new(0, 9, 0), UDim2.fromOffset(200, 40), 120)

for _, f in Content.Flats do
	local side = f.door.Z < 0 and -1 or 1
	local center = f.door + Vector3.new(0, 0, side * 10)
	part("House_" .. f.id, Vector3.new(24, 16, 18), center + Vector3.new(0, 8, 0), f.color)
	part("Roof_" .. f.id, Vector3.new(26, 2, 20), center + Vector3.new(0, 17, 0), Color3.fromRGB(80, 60, 60))
	local door = part("Door_" .. f.id, Vector3.new(5, 8, 0.6), f.door + Vector3.new(0, 4, side * 0.8), Color3.fromRGB(100, 65, 40))
	board(door, "Sign", f.name, Vector3.new(0, 7, 0), UDim2.fromOffset(150, 30), 90)
	board(door, "Marker", "", Vector3.new(0, 16, 0), UDim2.fromOffset(190, 36), 1000).Enabled = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText, prompt.HoldDuration = "Показать квартиру", f.name, 1
	prompt.RequiresLineOfSight, prompt.MaxActivationDistance, prompt.Enabled = false, 10, false
	prompt:SetAttribute("Flat", f.id)
	prompt.Parent = door
end

map.Parent = workspace

local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if not sp then
	sp = Instance.new("SpawnLocation")
	sp.Parent = workspace
end
sp.Anchored, sp.Size, sp.CFrame = true, Vector3.new(6, 1, 6), CFrame.lookAt(Vector3.new(0, 0.5, -12), Vector3.new(30, 0.5, -12))
return "map parts: " .. #map:GetChildren()
