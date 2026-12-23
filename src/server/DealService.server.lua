-- Цикл: звонок → заявка → квартира и время → показ → деньги. Всё решает сервер,
-- клиент получает снимок состояния и присылает действия.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Content = require(ServerScriptService.Estate.Content)
local T = Content.Time

local remote = Instance.new("RemoteEvent")
remote.Name = "Deal"
remote.Parent = ReplicatedStorage

local rng = Random.new()
local states = {}
local nextId = 0

local flats = {}
for _, f in Content.Flats do flats[f.id] = f end

local function now() return workspace:GetServerTimeNow() end
local function newId() nextId += 1 return nextId end

local function toast(player, text, good)
	remote:FireClient(player, "toast", { text = text, good = good })
end

local function push(player)
	local s = states[player]
	if not s then return end
	local flatList = {}
	for _, f in Content.Flats do
		table.insert(flatList, { id = f.id, name = f.name, price = f.price, rooms = f.rooms, pets = f.pets })
	end
	local shop = {}
	for _, item in Content.Shop do
		table.insert(shop, { id = item.id, name = item.name, text = item.text, price = item.price, owned = s.owned[item.id] == true })
	end
	local meetings = {}
	for _, m in s.meetings do
		table.insert(meetings, { id = m.id, name = m.request.name, flat = m.flat.id, flatName = m.flat.name,
			at = m.at, here = m.npc ~= nil, problem = m.problem })
	end
	remote:FireClient(player, "state", {
		money = s.money, deals = s.deals, rating = s.rating,
		call = s.call and { name = s.call.name, ends = s.call.ends },
		requests = s.requests, meetings = meetings, flats = flatList, shop = shop, slots = T.slots,
	})
end

local function makeRequest()
	-- заявка строится от случайной квартиры, чтобы подходящая всегда существовала
	local f = Content.Flats[rng:NextInteger(1, #Content.Flats)]
	return {
		id = newId(),
		name = Content.Names[rng:NextInteger(1, #Content.Names)],
		budget = f.price + rng:NextInteger(0, 4) * 1000,
		rooms = f.rooms,
		pet = f.pets and rng:NextInteger(1, 2) == 1,
	}
end

local function removeMeeting(s, m)
	if m.npc then m.npc:Destroy() end
	local i = table.find(s.meetings, m)
	if i then table.remove(s.meetings, i) end
end

local function rate(s, stars)
	s.ratingSum += stars
	s.ratingCount += 1
	s.rating = math.floor(s.ratingSum / s.ratingCount * 10 + 0.5) / 10
end

local function spawnClient(player, s, m)
	m.spawning = true
	task.spawn(function()
		local ok, npc = pcall(function()
			-- без цветов описание даёт полностью чёрную фигуру
			local look = Instance.new("HumanoidDescription")
			local skin, shirt = Color3.fromRGB(234, 184, 146), Color3.fromHSV(rng:NextNumber(), 0.6, 0.85)
			look.HeadColor, look.LeftArmColor, look.RightArmColor = skin, skin, skin
			look.TorsoColor, look.LeftLegColor, look.RightLegColor = shirt, Color3.fromRGB(50, 60, 90), Color3.fromRGB(50, 60, 90)
			return Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
		end)
		if not ok then warn("NPC не создан: " .. tostring(npc)) m.spawning = false return end
		if states[player] ~= s or not table.find(s.meetings, m) then npc:Destroy() return end
		npc.Name = "Client_" .. m.id
		npc.Humanoid.DisplayName = m.request.name
		npc.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
		npc:PivotTo(CFrame.new(m.flat.door + Vector3.new(4, 3, 0)))
		npc.HumanoidRootPart.Anchored = true
		npc.Parent = workspace
		m.npc = npc
		push(player)
	end)
end

-- Что не понравилось клиенту; nil — всё подходит
local function mismatch(request, flat)
	if flat.price > request.budget then return "💸 дороже бюджета" end
	if flat.rooms ~= request.rooms then return "🚪 нужно комнат: " .. request.rooms end
	if request.pet and not flat.pets then return "🐱 нельзя с котом" end
	return nil
end

local function finish(player, s, m)
	local why = mismatch(m.request, m.flat)
	if why then
		rate(s, 2)
		toast(player, "😕 " .. m.request.name .. ": " .. why, false)
	else
		local pay = m.flat.price / 2
		local stars = 5
		local notes = {}
		if now() <= m.at then
			pay *= 1.2
			table.insert(notes, "⏱ вовремя +20%")
		else
			stars -= 1
		end
		if m.problem then
			pay *= 0.7
			stars -= 2
			table.insert(notes, m.problem .. " −30%")
		end
		pay = math.floor(pay)
		s.money += pay
		s.deals += 1
		rate(s, stars)
		toast(player, ("🎉 Сдано! +%d  %s"):format(pay, table.concat(notes, "  ")), true)
	end
	removeMeeting(s, m)
	push(player)
end

local function onPrompt(prompt, player)
	local s = states[player]
	local flatId = prompt:GetAttribute("Flat")
	if not s or not flatId then return end
	for _, m in s.meetings do
		if m.flat.id == flatId then
			if m.problem then
				m.problem = nil
				toast(player, "🔧 Исправлено!", true)
				push(player)
			elseif m.npc then
				finish(player, s, m)
			else
				toast(player, "Клиент ещё не подошёл", false)
			end
			return
		end
	end
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(onPrompt)

local function applySpeed(player)
	local s = states[player]
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if s and humanoid then
		humanoid.WalkSpeed = s.owned.scooter and 34 or s.owned.shoes and 26 or 20
	end
end

local actions = {}

function actions.answer(player, s, accept)
	if not s.call then return end
	if accept == true then
		if #s.requests >= Content.MaxRequests then
			toast(player, "Сначала разберите заявки", false)
			return
		end
		local request = makeRequest()
		request.name, request.expires = s.call.name, now() + T.requestLives
		table.insert(s.requests, request)
		toast(player, "📝 Новая заявка в компьютере", true)
	end
	s.call = nil
end

function actions.book(player, s, requestId, flatId, delay)
	local flat = type(flatId) == "string" and flats[flatId]
	if not flat or not table.find(T.slots, delay) then return end
	local index
	for i, r in s.requests do
		if r.id == requestId then index = i end
	end
	if not index then return end
	local at = now() + delay
	for _, m in s.meetings do
		if m.flat == flat then toast(player, "Здесь уже назначен показ", false) return end
		if math.abs(m.at - at) < T.gap then toast(player, "На это время уже есть показ", false) return end
	end
	local request = table.remove(s.requests, index)
	table.insert(s.meetings, {
		id = newId(), request = request, flat = flat, at = at,
		problem = rng:NextNumber() < Content.ProblemChance and Content.Problems[rng:NextInteger(1, #Content.Problems)] or nil,
	})
	toast(player, "📅 Показ назначен: " .. flat.name, true)
end

function actions.buy(player, s, id)
	for _, item in Content.Shop do
		if item.id == id and not s.owned[id] then
			if s.money < item.price then toast(player, "Пока не хватает денег", false) return end
			s.money -= item.price
			s.owned[id] = true
			applySpeed(player)
			toast(player, item.name .. " — куплено!", true)
		end
	end
end

remote.OnServerEvent:Connect(function(player, action, ...)
	local s = states[player]
	if not s then return end
	if action == "ready" then
		s.ready = true
		push(player)
	elseif type(action) == "string" and actions[action] then
		actions[action](player, s, ...)
		push(player)
	end
end)

local function tick(player, s)
	if not s.ready then return end
	local t, changed = now(), false

	if s.call and t > s.call.ends then
		s.call, changed = nil, true
		toast(player, "📵 Пропущенный звонок", false)
	end
	if not s.call and t >= s.nextCall then
		if #s.requests < Content.MaxRequests then
			s.call = { name = Content.Names[rng:NextInteger(1, #Content.Names)], ends = t + T.callRings }
			changed = true
		end
		local wait = rng:NextInteger(T.callEvery[1], T.callEvery[2])
		s.nextCall = t + (s.owned.ads and wait * 0.6 or wait)
	end
	for i = #s.requests, 1, -1 do
		if t > s.requests[i].expires then
			toast(player, s.requests[i].name .. " ушёл к другому агенту", false)
			table.remove(s.requests, i)
			changed = true
		end
	end
	for i = #s.meetings, 1, -1 do
		local m = s.meetings[i]
		if t > m.at + T.late then
			rate(s, 1)
			toast(player, "⌛ " .. m.request.name .. " не дождался вас", false)
			removeMeeting(s, m)
			changed = true
		elseif not m.npc and not m.spawning and t >= m.at - T.comeEarly then
			spawnClient(player, s, m)
		end
	end
	if changed then push(player) end
end

task.spawn(function()
	while true do
		for player, s in states do tick(player, s) end
		task.wait(0.5)
	end
end)

local function add(player)
	if states[player] then return end
	states[player] = {
		money = 0, deals = 0, rating = 5, ratingSum = 0, ratingCount = 0,
		requests = {}, meetings = {}, owned = {}, nextCall = now() + T.firstCall,
	}
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid")
		applySpeed(player)
	end)
	applySpeed(player)
end
Players.PlayerAdded:Connect(add)
for _, p in Players:GetPlayers() do add(p) end
Players.PlayerRemoving:Connect(function(player)
	local s = states[player]
	if s then
		for _, m in s.meetings do
			if m.npc then m.npc:Destroy() end
		end
	end
	states[player] = nil
end)
