-- Серая карта прототипа: офис (место встречи) и квартира из четырёх зон. Запускается в Edit, пересобирает EstateMap.
local old = workspace:FindFirstChild("EstateMap")
if old then old:Destroy() end
local map = Instance.new("Folder")
map.Name = "EstateMap"

local function part(name, size, pos, color, props)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position, p.Anchored = name, size, pos, true
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in props or {} do p[k] = v end
	p.Parent = map
	return p
end

local function sign(target, text, height)
	local bg = Instance.new("BillboardGui")
	bg.Size, bg.StudsOffsetWorldSpace, bg.MaxDistance = UDim2.fromOffset(180, 34), Vector3.new(0, height, 0), 70
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.BackgroundColor3 = UDim2.fromScale(1, 1), 0.35, Color3.fromRGB(20, 24, 32)
	t.TextColor3, t.Text, t.TextScaled, t.Font = Color3.new(1, 1, 1), text, true, Enum.Font.BuilderSansBold
	t.Parent, bg.Parent = bg, target
end

local grey, wall, blue = Color3.fromRGB(150, 150, 155), Color3.fromRGB(120, 160, 215), Color3.fromRGB(70, 110, 190)

-- офис
local office = part("Office", Vector3.new(18, 10, 4), Vector3.new(0, 5, -18), grey)
sign(office, "Агентство", 7)
part("ClientSpot", Vector3.new(6, 0.2, 6), Vector3.new(0, 0.1, -8), Color3.fromRGB(245, 205, 60), { CanCollide = false })

-- квартира: пол 40x32, центр (70, 0, 0), вход со стороны офиса (-X)
local cx, h, t = 70, 7, 1
part("Floor", Vector3.new(40, 0.4, 32), Vector3.new(cx, 0.2, 0), Color3.fromRGB(190, 160, 120))
local function w(name, sx, sz, x, z) part(name, Vector3.new(sx, h, sz), Vector3.new(x, h / 2, z), wall) end
w("North", 40, t, cx, -16) w("South", 40, t, cx, 16) w("East", t, 32, cx + 20, 0)
w("WestA", t, 13, cx - 20, -9.5) w("WestB", t, 13, cx - 20, 9.5) -- проём 6 стадов
w("RoomWallA", t, 5, cx, -13.5) w("RoomWallB", t, 16, cx, 3) w("RoomWallC", t, 3, cx, 14.5)
w("KitchenWallA", 7, t, cx - 16.5, 0) w("KitchenWallB", 7, t, cx - 3.5, 0)
local roof = part("Marker", Vector3.new(1, 1, 1), Vector3.new(cx - 20, h, 0), blue, { Transparency = 1, CanCollide = false })
sign(roof, "Квартира на Садовой", 4)

local function spot(id, label, size, pos, color)
	local p = part("Spot_" .. id, size, pos, color)
	sign(p, label, size.Y / 2 + 1.5)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText, pr.ObjectText, pr.RequiresLineOfSight, pr.MaxActivationDistance = "Осмотреть", label, false, 7
	pr:SetAttribute("Spot", id)
	pr.Parent = p
end

spot("door", "Замок", Vector3.new(1, 5, 1), Vector3.new(cx - 19, 2.9, 3.5), Color3.fromRGB(110, 75, 50))
spot("sink", "Мойка", Vector3.new(5, 3, 3), Vector3.new(cx - 14, 1.9, -13.5), Color3.fromRGB(225, 225, 230))
spot("stove", "Плита", Vector3.new(4, 3, 3), Vector3.new(cx - 5, 1.9, -13.5), Color3.fromRGB(60, 60, 65))
spot("bath", "Кран в ванной", Vector3.new(7, 2, 4), Vector3.new(cx - 14, 1.4, 13), Color3.fromRGB(150, 215, 235))
spot("window", "Окно", Vector3.new(0.4, 4, 7), Vector3.new(cx + 19.3, 4, -6), Color3.fromRGB(190, 235, 255))
spot("wardrobe", "Шкаф", Vector3.new(7, 6, 3), Vector3.new(cx + 12, 3.4, 13.5), Color3.fromRGB(140, 100, 65))
spot("socket", "Розетка", Vector3.new(1.2, 1.2, 0.4), Vector3.new(cx + 8, 2, -15.3), Color3.fromRGB(250, 250, 250))

map.Parent = workspace

local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if not sp then
	sp = Instance.new("SpawnLocation")
	sp.Parent = workspace
end
sp.Anchored, sp.Size, sp.CFrame = true, Vector3.new(6, 1, 6), CFrame.lookAt(Vector3.new(0, 0.5, 8), Vector3.new(0, 0.5, -8))
return "map parts: " .. #map:GetChildren()
