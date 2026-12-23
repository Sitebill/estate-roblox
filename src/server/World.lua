-- Жизнь улицы: клиенты приезжают на машине или автобусе, прохожие ходят по своим делам.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local World = {}

local rng = Random.new()
local BUS_STOP = Vector3.new(30, 0, -11)
local ROAD_START, ROAD_END = -120, 205
local OFFICE_DOOR = Vector3.new(0, 0, -23)
local WALK_ANIM, IDLE_ANIM = "rbxassetid://507777826", "rbxassetid://507766388"
-- прохожие ходят между этими точками; inside = заходит внутрь и пропадает на время
local PLACES = {
	{ pos = Vector3.new(0, 0, 29), inside = true }, -- продукты
	{ pos = Vector3.new(26, 0, 29), inside = true }, -- кафе
	{ pos = Vector3.new(30, 0, -11), inside = true }, -- остановка
	{ pos = Vector3.new(-30, 0, 11) },
	{ pos = Vector3.new(90, 0, 11) },
	{ pos = Vector3.new(90, 0, -11) },
	{ pos = Vector3.new(-30, 0, -11) },
	{ pos = Vector3.new(180, 0, 11) },
	{ pos = Vector3.new(-110, 0, -11) },
}

PhysicsService:RegisterCollisionGroup("Npc")
PhysicsService:CollisionGroupSetCollidable("Npc", "Npc", false)

local function createNpc(shirt, position, speed)
	local look = Instance.new("HumanoidDescription")
	local skins = { Color3.fromRGB(245, 205, 165), Color3.fromRGB(234, 184, 146), Color3.fromRGB(160, 110, 80) }
	local skin = skins[rng:NextInteger(1, #skins)]
	local legs = Color3.fromRGB(50, 60, 90)
	look.HeadColor, look.LeftArmColor, look.RightArmColor = skin, skin, skin
	look.TorsoColor, look.LeftLegColor, look.RightLegColor = shirt, legs, legs
	local ok, npc = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
	end)
	if not ok then warn("NPC не создан: " .. tostring(npc)) return nil end

	local humanoid = npc.Humanoid
	humanoid.WalkSpeed = speed
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	for _, part in npc:GetDescendants() do
		if part:IsA("BasePart") then part.CollisionGroup = "Npc" end
	end
	npc.Name = "Npc"
	npc:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
	npc.Parent = workspace
	npc.HumanoidRootPart:SetNetworkOwner(nil)

	-- серверные NPC сами не анимируются
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local function track(id)
		local anim = Instance.new("Animation")
		anim.AnimationId = id
		local good, result = pcall(animator.LoadAnimation, animator, anim)
		return good and result or nil
	end
	local walk, idle = track(WALK_ANIM), track(IDLE_ANIM)
	if idle then idle:Play() end
	humanoid.Running:Connect(function(velocity)
		if not walk then return end
		if velocity > 0.5 and not walk.IsPlaying then walk:Play() elseif velocity <= 0.5 then walk:Stop() end
	end)
	return npc
end

-- Идём тротуаром и переходим дорогу поперёк: так не нужен поиск пути
local function walkTo(npc, target, alive)
	local from = npc.HumanoidRootPart.Position
	local function side(z) return z < 0 and -11 or 11 end
	local points = { Vector3.new(from.X, 0, side(from.Z)), Vector3.new(target.X, 0, side(from.Z)) }
	if side(from.Z) ~= side(target.Z) then table.insert(points, Vector3.new(target.X, 0, side(target.Z))) end
	table.insert(points, target)

	for _, point in points do
		if not alive() or not npc.Parent then return false end
		local root = npc.HumanoidRootPart
		local function gap() return ((root.Position - point) * Vector3.new(1, 0, 1)).Magnitude end
		local deadline = os.clock() + gap() / npc.Humanoid.WalkSpeed + 2
		npc.Humanoid:MoveTo(Vector3.new(point.X, root.Position.Y, point.Z))
		while gap() > 2 and alive() and npc.Parent do
			if os.clock() > deadline then
				npc:PivotTo(CFrame.new(point + Vector3.new(0, 3, 0))) -- застрял
				break
			end
			task.wait(0.1)
		end
	end
	return alive() and npc.Parent ~= nil
end

local function vehicle(kind, color)
	local model = Instance.new("Model")
	model.Name = kind
	local bus = kind == "bus"
	local function part(size, offset, partColor, shape)
		local p = Instance.new("Part")
		p.Size, p.CFrame, p.Color, p.Anchored, p.CanCollide = size, offset, partColor, true, false
		p.Material = Enum.Material.SmoothPlastic
		if shape then p.Shape = shape end
		p.Parent = model
		return p
	end
	local length = bus and 20 or 10
	local body = part(Vector3.new(length, bus and 6 or 2.4, 5), CFrame.new(0, bus and 4.4 or 2.2, 0), color)
	part(Vector3.new(bus and 18 or 5, bus and 2.2 or 2, 5.1), CFrame.new(bus and 0 or -0.6, bus and 5.6 or 4.4, 0), Color3.fromRGB(170, 220, 245))
	if not bus then part(Vector3.new(5.4, 0.5, 5.2), CFrame.new(-0.6, 5.6, 0), color) end
	for _, x in { -length * 0.32, length * 0.32 } do
		for _, z in { -2.6, 2.6 } do
			part(Vector3.new(0.8, 2.2, 2.2), CFrame.new(x, 1.1, z) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(30, 30, 34), Enum.PartType.Cylinder)
		end
	end
	model.PrimaryPart = body
	model.WorldPivot = CFrame.new()
	body.PivotOffset = body.CFrame:Inverse()
	return model
end

local function drive(model, fromX, toX, z, alive)
	local seconds = math.abs(toX - fromX) / 50
	local start = os.clock()
	while alive() and model.Parent do
		local a = math.min(1, (os.clock() - start) / seconds)
		model:PivotTo(CFrame.new(fromX + (toX - fromX) * a, 0, z))
		if a >= 1 then return true end
		task.wait()
	end
	return false
end

-- Клиент едет к двери. info: door, name, owner, byCar; onArrived вызывается у двери.
function World.arrive(info, onArrived)
	local actor = { gone = false }
	local color = Color3.fromHSV(rng:NextNumber(), 0.75, 0.9)
	local door = info.door
	local side = door.Z < 0 and -1 or 1
	local spot = door + Vector3.new(4, 0, -side)
	local car, npc
	local function alive() return not actor.gone end
	local function mark(model)
		model:SetAttribute("ClientOwner", info.owner)
		model:SetAttribute("ClientName", info.name)
		model:SetAttribute("ClientIcon", "⭐")
	end

	function actor.destroy()
		actor.gone = true
		if car then car:Destroy() end
		if npc then npc:Destroy() end
	end

	-- happy: заходит в квартиру, иначе уезжает тем же способом
	function actor.leave(happy)
		task.spawn(function()
			if npc then
				npc:SetAttribute("ClientOwner", nil)
				local target = happy and door or info.byCar and car.PrimaryPart.Position * Vector3.new(1, 0, 1) or BUS_STOP
				walkTo(npc, target, alive)
				if npc then npc:Destroy() npc = nil end
			end
			if car then
				car:SetAttribute("ClientOwner", nil)
				drive(car, car:GetPivot().Position.X, ROAD_END, car:GetPivot().Position.Z, alive)
			end
			actor.destroy()
		end)
	end

	task.spawn(function()
		local start
		if info.byCar then
			car = vehicle("car", color)
			mark(car)
			car:PivotTo(CFrame.new(ROAD_START, 0, side * 4))
			car.Parent = workspace
			if not drive(car, ROAD_START, door.X, side * 4, alive) then return end
			start = Vector3.new(door.X, 0, side * 9)
		else
			local bus = vehicle("bus", Color3.fromRGB(250, 200, 40))
			mark(bus)
			bus.Parent = workspace
			local arrived = drive(bus, ROAD_START, BUS_STOP.X, -4, alive)
			task.delay(1, function()
				drive(bus, BUS_STOP.X, ROAD_END, -4, function() return true end)
				bus:Destroy()
			end)
			if not arrived then return end
			start = BUS_STOP
		end
		npc = createNpc(color, start, 18)
		if not npc then return end
		if actor.gone then npc:Destroy() return end
		mark(npc)
		if walkTo(npc, spot, alive) then onArrived() end
	end)

	return actor
end

-- Собственник стоит у своей двери (слева; клиенты подходят справа)
function World.placeOwner(flat)
	local side = flat.door.Z < 0 and -1 or 1
	local npc = createNpc(Color3.fromRGB(245, 245, 245), flat.door + Vector3.new(-4, 0, -side), 0)
	if not npc then return end
	npc.Name = "Owner_" .. flat.id
	npc:PivotTo(CFrame.lookAt(npc:GetPivot().Position, npc:GetPivot().Position + Vector3.new(0, 0, -side)))
	npc.HumanoidRootPart.Anchored = true
end

-- Посетитель офиса: пришёл со стороны, вошёл — тогда и появляется заявка
function World.visit(name, owner, onArrived)
	task.spawn(function()
		local start = Vector3.new(rng:NextInteger(0, 1) == 0 and -50 or 55, 0, 11)
		local npc = createNpc(Color3.fromHSV(rng:NextNumber(), 0.75, 0.9), start, 18)
		if not npc then return end
		npc:SetAttribute("ClientOwner", owner)
		npc:SetAttribute("ClientName", name)
		npc:SetAttribute("ClientIcon", "⭐")
		if walkTo(npc, OFFICE_DOOR, function() return true end) then onArrived() end
		npc:Destroy()
	end)
end

-- Сотрудник агентства: ждёт у офиса и сам ходит на показы
function World.employee(slot, name, owner)
	local actor = { gone = false }
	local home = Vector3.new(11 + slot * 3, 0, -22)
	local npc
	local function alive() return not actor.gone end

	task.spawn(function()
		npc = createNpc(Color3.fromRGB(30, 90, 200), home, 18)
		if not npc then return end
		if actor.gone then npc:Destroy() return end
		npc:SetAttribute("ClientOwner", owner)
		npc:SetAttribute("ClientName", name)
		npc:SetAttribute("ClientIcon", "💼")
	end)

	function actor.destroy()
		actor.gone = true
		if npc then npc:Destroy() end
	end

	function actor.job(door, showTime, done)
		task.spawn(function()
			while not npc and alive() do task.wait(0.2) end
			local side = door.Z < 0 and -1 or 1
			if npc and walkTo(npc, door + Vector3.new(4, 0, -side), alive) then
				task.wait(showTime)
				if alive() then
					done()
					walkTo(npc, home, alive)
				end
			end
		end)
	end

	return actor
end

function World.startPassersby(count)
	for _ = 1, count do
		task.spawn(function()
			local place = rng:NextInteger(1, #PLACES)
			local shirt = Color3.fromHSV(rng:NextNumber(), 0.25, 0.7) -- бледнее клиентов
			local npc = createNpc(shirt, PLACES[place].pos, rng:NextInteger(7, 10))
			local function alive() return true end
			while npc do
				local nextPlace = rng:NextInteger(1, #PLACES - 1)
				if nextPlace >= place then nextPlace += 1 end
				place = nextPlace
				if not walkTo(npc, PLACES[place].pos, alive) then break end
				if PLACES[place].inside then
					npc.Parent = nil
					task.wait(rng:NextInteger(3, 8))
					npc.Parent = workspace
					npc.HumanoidRootPart:SetNetworkOwner(nil)
				else
					task.wait(rng:NextInteger(1, 3))
				end
			end
		end)
		task.wait(0.4)
	end
end

return World
