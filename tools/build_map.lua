-- Казуальная карта: офис и шесть домов вдоль улицы. Двери и цвета совпадают с Content.Flats.
local old = workspace:FindFirstChild("EstateMap")
if old then old:Destroy() end
local map = Instance.new("Model")
map.Name = "EstateMap"
-- карта маленькая: всегда целиком у игрока, иначе дальние двери и таблички не подгружаются
map.ModelStreamingMode = Enum.ModelStreamingMode.Persistent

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

-- русский текст в карте — запасной: на экране клиент подставляет перевод по ключу
local function localized(object, key, objectKey)
	object:SetAttribute("L", key)
	if objectKey then object:SetAttribute("LO", objectKey) end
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
	bg.AutoLocalize = false
	return bg
end

-- ===== Украшения =====
-- Всё декоративное не имеет столкновений: прохожие и клиенты ходят напрямую и не должны застревать.
local rng = Random.new(7) -- одна и та же улица при каждой сборке
local rgb = Color3.fromRGB
local WHITE, GLASS, WOOD = rgb(245, 243, 236), rgb(140, 200, 235), rgb(110, 76, 52)

local function decor(parent, name, size, pos, color, props)
	local p = part(name, size, pos, color, props)
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Parent = parent
	return p
end

local function ball(parent, pos, d, color)
	return decor(parent, "Leaves", Vector3.new(d, d, d), pos, color, { Shape = Enum.PartType.Ball, Material = Enum.Material.Grass })
end

-- окно на стене, смотрящей по оси Z (axis = "z") или X
local function window(parent, pos, w, h, axis)
	local function size(a, b, t) return axis == "x" and Vector3.new(t, b, a) or Vector3.new(a, b, t) end
	decor(parent, "Frame", size(w + 0.6, h + 0.6, 0.3), pos, WHITE)
	decor(parent, "Glass", size(w, h, 0.45), pos, GLASS, { Material = Enum.Material.Glass, Reflectance = 0.15 })
	decor(parent, "Bar", size(0.2, h, 0.55), pos, WHITE)
	decor(parent, "Sill", size(w + 1, 0.3, 0.9), pos - Vector3.new(0, h / 2 + 0.4, 0), WHITE)
end

-- двускатная крыша: два клина коньком вдоль улицы
local function gable(parent, center, width, depth, height, color)
	for _, half in { { -1, 0 }, { 1, 180 } } do
		local w = Instance.new("WedgePart")
		w.Name, w.Size, w.Color, w.Anchored = "Roof", Vector3.new(width, height, depth / 2), color, true
		w.CanCollide, w.CanTouch, w.CanQuery, w.Material = false, false, false, Enum.Material.Slate
		w.CFrame = CFrame.new(center + Vector3.new(0, height / 2, half[1] * depth / 4)) * CFrame.Angles(0, math.rad(half[2]), 0)
		w.Parent = parent
	end
end

local function tree(pos)
	local h = rng:NextNumber(5, 7.5)
	decor(map, "Trunk", Vector3.new(1.2, h, 1.2), pos + Vector3.new(0, h / 2, 0), WOOD, { Material = Enum.Material.Wood })
	local green = rgb(rng:NextInteger(60, 95), rng:NextInteger(140, 175), rng:NextInteger(60, 85))
	ball(map, pos + Vector3.new(0, h + 2, 0), rng:NextNumber(6, 7.5), green)
	ball(map, pos + Vector3.new(1.8, h + 0.8, 1), rng:NextNumber(3.5, 4.5), green)
	ball(map, pos + Vector3.new(-1.7, h + 1.2, -0.8), rng:NextNumber(3.5, 4.5), green)
end

local function bush(pos)
	ball(map, pos + Vector3.new(0, 0.9, 0), rng:NextNumber(2.2, 2.8), rgb(75, 155, 75))
	local flower = Color3.fromHSV(rng:NextNumber(), 0.6, 1)
	for _ = 1, 3 do
		ball(map, pos + Vector3.new(rng:NextNumber(-1, 1), 2, rng:NextNumber(-1, 1)), 0.6, flower).Material = Enum.Material.SmoothPlastic
	end
end

local function lamp(x, z)
	local side = z < 0 and 1 or -1 -- плафон свешивается к дороге
	decor(map, "LampPost", Vector3.new(0.5, 11, 0.5), Vector3.new(x, 5.5, z), rgb(55, 60, 70), { Material = Enum.Material.Metal })
	decor(map, "LampArm", Vector3.new(0.35, 0.35, 2.2), Vector3.new(x, 10.9, z + side), rgb(55, 60, 70))
	local bulb = decor(map, "Bulb", Vector3.new(1.3, 0.7, 1.3), Vector3.new(x, 10.5, z + side * 2), rgb(255, 232, 170), { Material = Enum.Material.Neon })
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color, light.Parent = 18, 0.6, bulb.Color, bulb
end

local function bench(x, z)
	local back = z < 0 and -0.9 or 0.9
	decor(map, "Seat", Vector3.new(6, 0.4, 2), Vector3.new(x, 1.6, z), WOOD, { Material = Enum.Material.WoodPlanks })
	decor(map, "Back", Vector3.new(6, 1.8, 0.35), Vector3.new(x, 2.9, z + back), WOOD, { Material = Enum.Material.WoodPlanks })
	for _, dx in { -2.5, 2.5 } do
		decor(map, "Leg", Vector3.new(0.4, 1.4, 1.8), Vector3.new(x + dx, 0.7, z), rgb(55, 60, 70))
	end
end

-- газон поверх базовой пластины
part("Ground", Vector3.new(2048, 0.1, 2048), Vector3.new(40, 0, 0), rgb(116, 170, 92), { Material = Enum.Material.Grass })

-- дороги
part("Road", Vector3.new(340, 0.2, 14), Vector3.new(45, 0.1, 0), rgb(62, 64, 70), { Material = Enum.Material.Asphalt })
local crossings = { -22, 38, 135 }
for x = -122, 212, 8 do
	decor(map, "Dash", Vector3.new(4, 0.05, 0.4), Vector3.new(x, 0.22, 0), rgb(240, 236, 220))
end
for _, x in crossings do
	for z = -5.5, 5.5, 2.2 do
		decor(map, "Zebra", Vector3.new(6, 0.06, 1.2), Vector3.new(x, 0.23, z), WHITE)
	end
end
for _, z in { -7.6, 7.6 } do
	decor(map, "Curb", Vector3.new(340, 0.35, 0.8), Vector3.new(45, 0.17, z), rgb(215, 212, 205), { Material = Enum.Material.Concrete })
end

local office = part("Office", Vector3.new(20, 12, 10), Vector3.new(0, 6, -30), Color3.fromRGB(235, 235, 240))
local officeDoor = part("OfficeDoor", Vector3.new(5, 8, 0.6), Vector3.new(0, 4, -24.8), Color3.fromRGB(60, 110, 200))
board(officeDoor, "Sign", "🏢 Офис сдаётся", Vector3.new(0, 11, 0), UDim2.fromOffset(200, 40), 250)
local officePrompt = Instance.new("ProximityPrompt")
officePrompt.ActionText, officePrompt.ObjectText, officePrompt.HoldDuration = "Арендовать офис", "Офис", 1.5
officePrompt.RequiresLineOfSight, officePrompt.MaxActivationDistance = false, 9
officePrompt:SetAttribute("Office", true)
officePrompt.Parent = officeDoor
localized(officePrompt, "map.rentOffice", "map.office")

-- офис агентства
for _, x in { -6.5, 6.5 } do window(map, Vector3.new(x, 5.5, -25), 4.5, 4) end
decor(map, "OfficeTrim", Vector3.new(21, 1.4, 11), Vector3.new(0, 12.4, -30), rgb(50, 95, 190))
decor(map, "OfficeCanopy", Vector3.new(9, 0.5, 3), Vector3.new(0, 9, -23.5), rgb(50, 95, 190))

-- магазины
local function shop(name, key, x, color)
	local b = part("Shop_" .. x, Vector3.new(20, 11, 14), Vector3.new(x, 5.5, 38), color)
	part("ShopDoor_" .. x, Vector3.new(5, 7, 0.4), Vector3.new(x, 3.5, 30.9), Color3.fromRGB(170, 220, 245))
	part("ShopAwning_" .. x, Vector3.new(20, 0.6, 3), Vector3.new(x, 8.5, 29.6), Color3.fromRGB(240, 240, 240), { CanCollide = false })
	localized(board(b, "Sign", name, Vector3.new(0, 8, 0), UDim2.fromOffset(150, 32), 120).Label, key)
	for _, dx in { -6.5, 6.5 } do window(map, Vector3.new(x + dx, 4, 31), 5, 4.5) end
	for i = -4, 4 do
		decor(map, "Stripe", Vector3.new(1.1, 0.65, 3.05), Vector3.new(x + i * 2.2, 8.5, 29.6), color)
	end
	decor(map, "Parapet", Vector3.new(21, 1, 15), Vector3.new(x, 11.4, 38), WHITE)
	bush(Vector3.new(x - 10.5, 0, 29.5))
end
shop("🛒 Продукты", "map.grocery", 0, Color3.fromRGB(235, 120, 90))
shop("☕ Кафе", "map.cafe", 26, Color3.fromRGB(150, 110, 80))

-- тротуары и остановка
for _, z in { -11, 11 } do
	part("Walk_" .. z, Vector3.new(340, 0.15, 6), Vector3.new(45, 0.08, z), rgb(196, 190, 180), { Material = Enum.Material.Pavement })
end
local stop = part("BusStop", Vector3.new(10, 0.5, 4), Vector3.new(30, 8, -15), Color3.fromRGB(60, 110, 200), { CanCollide = false })
for _, x in { 25.5, 34.5 } do
	part("Pole_" .. x, Vector3.new(0.5, 8, 0.5), Vector3.new(x, 4, -16), Color3.fromRGB(80, 80, 90))
end
localized(board(stop, "Sign", "🚌 Остановка", Vector3.new(0, 3, 0), UDim2.fromOffset(150, 32), 120).Label, "map.busStop")

-- МФЦ: здесь оформляют продажи
local mfc = Content.MfcDoor
part("Mfc", Vector3.new(20, 13, 14), Vector3.new(mfc.X, 6.5, mfc.Z + 7), Color3.fromRGB(200, 225, 205))
local mfcDoor = part("MfcDoor", Vector3.new(5, 7, 0.6), Vector3.new(mfc.X, 3.5, mfc.Z - 0.2), Color3.fromRGB(60, 140, 90))
board(mfcDoor, "Sign", "🏛 МФЦ", Vector3.new(0, 11, -1), UDim2.fromOffset(150, 36), 200)
local mfcPrompt = Instance.new("ProximityPrompt")
mfcPrompt.ActionText, mfcPrompt.ObjectText, mfcPrompt.HoldDuration = "Оформить сделку", "МФЦ", 1.5
mfcPrompt.RequiresLineOfSight, mfcPrompt.MaxActivationDistance, mfcPrompt.Enabled = false, 10, false
mfcPrompt:SetAttribute("Mfc", true)
mfcPrompt.Parent = mfcDoor
localized(mfcPrompt, "map.register", "map.mfcName")

-- колонны и ступени МФЦ
for _, dx in { -8, -4.5, 4.5, 8 } do
	decor(map, "Column", Vector3.new(1.3, 10, 1.3), Vector3.new(mfc.X + dx, 5, mfc.Z - 1.2), WHITE, { Material = Enum.Material.Marble })
end
decor(map, "Pediment", Vector3.new(21, 1.6, 4), Vector3.new(mfc.X, 10.8, mfc.Z - 0.5), WHITE, { Material = Enum.Material.Marble })
decor(map, "MfcStep", Vector3.new(19, 0.35, 3), Vector3.new(mfc.X, 0.18, mfc.Z - 1.6), rgb(170, 165, 160), { Material = Enum.Material.Concrete })
gable(map, Vector3.new(mfc.X, 13, mfc.Z + 7), 22, 16, 4, rgb(70, 110, 90))

-- телефонные будки для обзвона базы
for i, pos in Content.Booths do
	local side = pos.Z < 0 and 1 or -1
	local booth = part("Booth_" .. i, Vector3.new(4, 9, 3), pos + Vector3.new(0, 4.5, 0), Color3.fromRGB(215, 50, 50))
	part("BoothGlass_" .. i, Vector3.new(2.8, 5, 0.2), pos + Vector3.new(0, 4.8, side * 1.55), Color3.fromRGB(180, 225, 250), { CanCollide = false })
	decor(map, "PhoneRoof_" .. i, Vector3.new(4.8, 0.7, 3.8), pos + Vector3.new(0, 9.3, 0), rgb(170, 35, 40))
	decor(map, "PhoneStripe_" .. i, Vector3.new(4.1, 0.9, 3.1), pos + Vector3.new(0, 8.1, 0), WHITE)
	localized(board(booth, "Sign", "📞 База", Vector3.new(0, 7, 0), UDim2.fromOffset(110, 30), 220).Label, "map.base")
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText, prompt.HoldDuration = "Позвонить по базе", "Будка", 0
	prompt.RequiresLineOfSight, prompt.MaxActivationDistance = false, 9
	prompt:SetAttribute("Booth", true)
	localized(prompt, "map.call", "map.booth")
	prompt.Parent = booth
	local click = Instance.new("ClickDetector")
	click.MaxActivationDistance = 16
	click.Parent = booth
end

-- столбы для объявлений
for i, pos in Content.Poles do
	local pole = part("AdPole_" .. i, Vector3.new(0.8, 9, 0.8), pos + Vector3.new(0, 4.5, 0), Color3.fromRGB(110, 90, 70))
	local side = pos.Z < 0 and 1 or -1
	part("Paper_" .. i, Vector3.new(2.4, 3, 0.2), pos + Vector3.new(0, 4.5, side * 0.55), Color3.fromRGB(255, 250, 220), { CanCollide = false, Transparency = 1 })
	board(pole, "Sign", "📌", Vector3.new(0, 6, 0), UDim2.fromOffset(36, 36), 90)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText, prompt.HoldDuration = "Наклеить объявление", "Столб", 1.2
	prompt.RequiresLineOfSight, prompt.MaxActivationDistance = false, 8
	prompt:SetAttribute("Pole", i)
	localized(prompt, "map.paste", "map.pole")
	prompt.Parent = pole
end

local ROOFS = { rgb(150, 70, 60), rgb(70, 85, 110), rgb(90, 70, 60), rgb(70, 110, 90) }
for index, f in Content.Flats do
	local side = f.door.Z < 0 and -1 or 1
	local center = f.door + Vector3.new(0, 0, side * 10)
	-- чем дороже жильё, тем выше дом: уровень виден издалека
	local height = f.level == 1 and 11 or f.level == 2 and 14 or 18
	local house = Instance.new("Model")
	house.Name, house.Parent = "House_" .. f.id, map

	local walls = part("Walls", Vector3.new(22, height, 18), center + Vector3.new(0, height / 2, 0), f.color)
	walls.Parent = house
	decor(house, "Base", Vector3.new(22.6, 1.2, 18.6), center + Vector3.new(0, 0.6, 0), rgb(120, 112, 105), { Material = Enum.Material.Brick })
	decor(house, "Cornice", Vector3.new(23, 0.6, 19), center + Vector3.new(0, height, 0), WHITE)
	gable(house, center + Vector3.new(0, height + 0.2, 0), 24, 21, 6.5, ROOFS[(index - 1) % #ROOFS + 1])
	decor(house, "Chimney", Vector3.new(2, 5, 2), center + Vector3.new(6, height + 5, side * 3), rgb(150, 80, 65), { Material = Enum.Material.Brick })

	local front = f.door.Z + side * 0.9
	local floors = f.level == 1 and { 5.5 } or f.level == 2 and { 5.5, 11 } or { 5.5, 10.8, 15.4 }
	for _, y in floors do
		for _, dx in { -7, 7 } do
			window(house, Vector3.new(f.door.X + dx, y, front), 3.6, f.level == 3 and 2.8 or 3.2)
		end
		for _, sx in { -11, 11 } do
			window(house, Vector3.new(center.X + sx, y, center.Z), 4, 2.8, "x")
		end
	end
	if f.level >= 2 then window(house, Vector3.new(f.door.X, floors[2], front), 3.6, 2.8) end
	if f.level == 3 then
		decor(house, "Balcony", Vector3.new(8, 0.4, 2.4), Vector3.new(f.door.X, 9.2, front - side * 1.2), WHITE)
		decor(house, "Rail", Vector3.new(8, 1.4, 0.2), Vector3.new(f.door.X, 10, front - side * 2.3), rgb(60, 64, 74), { Transparency = 0.3 })
	else
		decor(house, "Canopy", Vector3.new(8, 0.5, 3), Vector3.new(f.door.X, 9, front - side * 1.5), ROOFS[(index - 1) % #ROOFS + 1])
	end
	decor(house, "DoorFrame", Vector3.new(6, 8.6, 0.3), Vector3.new(f.door.X, 4.3, front), WHITE)
	decor(house, "Handle", Vector3.new(0.4, 0.4, 0.4), Vector3.new(f.door.X + 1.6, 4, f.door.Z + side * 0.4), rgb(230, 190, 80), { Material = Enum.Material.Metal })
	decor(house, "Step", Vector3.new(8, 0.4, 2.4), Vector3.new(f.door.X, 0.2, f.door.Z - side * 0.4), rgb(160, 155, 150), { Material = Enum.Material.Concrete })

	-- дорожка от тротуара и зелень у крыльца
	decor(map, "Path", Vector3.new(4.5, 0.08, 25), Vector3.new(f.door.X, 0.06, side * 26.5), rgb(205, 190, 165), { Material = Enum.Material.Cobblestone })
	for _, dx in { -9, -6.5, 7, 9.5 } do
		bush(Vector3.new(f.door.X + dx, 0, f.door.Z - side * 1.2))
	end

	local door = part("Door_" .. f.id, Vector3.new(5, 8, 0.6), f.door + Vector3.new(0, 4, side * 0.8), Color3.fromRGB(100, 65, 40))
	localized(board(door, "Sign", f.name, Vector3.new(0, 6, -side * 3), UDim2.fromOffset(150, 30), 90).Label, "flat." .. f.id)
	board(door, "Marker", "", Vector3.new(0, 16, 0), UDim2.fromOffset(170, 44), 260).Enabled = false
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText, prompt.ObjectText, prompt.HoldDuration = "Показать квартиру", f.name, 1
	prompt.RequiresLineOfSight, prompt.MaxActivationDistance, prompt.Enabled = false, 10, false
	prompt:SetAttribute("Flat", f.id)
	localized(prompt, "ui.show", "flat." .. f.id)
	prompt.Parent = door
end

-- остановка: задняя стенка и скамейка
decor(map, "StopWall", Vector3.new(10, 6, 0.2), Vector3.new(30, 4.5, -16.6), GLASS, { Material = Enum.Material.Glass, Transparency = 0.5 })
bench(30, -15.6)

for _, x in { -112, -66, -30, 60, 90, 138, 196 } do
	lamp(x, -15.5)
	lamp(x, 15.5)
end
-- скамейки и передние деревья — между дорожками к домам
for _, x in { -46, 46, 136 } do
	bench(x, -18.5)
	bench(x, 18.5)
end

-- деревья между домами и полосой позади них
for _, x in { -122, -80, -45, 45, 75, 105, 135, 165, 205 } do
	tree(Vector3.new(x, 0, -48 + rng:NextNumber(-4, 4)))
	tree(Vector3.new(x, 0, 48 + rng:NextNumber(-4, 4)))
end
for x = -150, 230, 17 do
	tree(Vector3.new(x + rng:NextNumber(-5, 5), 0, -74 + rng:NextNumber(-7, 7)))
	tree(Vector3.new(x + rng:NextNumber(-5, 5), 0, 74 + rng:NextNumber(-7, 7)))
end
for _, x in { -80, 45, 105, 200 } do
	tree(Vector3.new(x, 0, 25))
	tree(Vector3.new(x, 0, -25))
end

-- свет и воздух
local Lighting = game:GetService("Lighting")
Lighting.ClockTime, Lighting.Brightness, Lighting.GeographicLatitude = 15.2, 2.4, 35
Lighting.OutdoorAmbient, Lighting.Ambient = rgb(130, 135, 150), rgb(95, 95, 100)
for _, name in { "Atmosphere", "ColorCorrectionEffect", "SunRaysEffect" } do
	local old_ = Lighting:FindFirstChildOfClass(name)
	if old_ then old_:Destroy() end
end
local air = Instance.new("Atmosphere")
air.Density, air.Offset, air.Haze, air.Glare = 0.28, 0.2, 1, 0.2
air.Color, air.Decay = rgb(200, 220, 240), rgb(120, 150, 190)
air.Parent = Lighting
local grade = Instance.new("ColorCorrectionEffect")
grade.Saturation, grade.Contrast = 0.12, 0.05
grade.Parent = Lighting
Instance.new("SunRaysEffect", Lighting).Intensity = 0.05

map.Parent = workspace

local sp = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
if not sp then
	sp = Instance.new("SpawnLocation")
	sp.Parent = workspace
end
sp.Transparency = 1
for _, d in sp:GetChildren() do
	if d:IsA("Decal") then d:Destroy() end
end
sp.Anchored, sp.Size, sp.CFrame = true, Vector3.new(6, 1, 6), CFrame.lookAt(Vector3.new(0, 0.5, -19), Vector3.new(30, 0.5, -19))
return "map parts: " .. #map:GetChildren()
