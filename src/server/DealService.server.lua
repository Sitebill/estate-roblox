-- Цикл: звонок → заявка → квартира и время → показ → деньги. Всё решает сервер,
-- клиент получает снимок состояния и присылает действия.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Content = require(ServerScriptService.Estate.Content)
local World = require(ServerScriptService.Estate.World)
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
	local flatList = {} -- только квартиры, по которым есть договор
	for _, f in Content.Flats do
		if s.signed[f.id] then
			table.insert(flatList, { id = f.id, name = f.name, price = f.price, rooms = f.rooms, pets = f.pets })
		end
	end
	local shop = {}
	for _, item in Content.Shop do
		table.insert(shop, { id = item.id, name = item.name, text = item.text, price = item.price, owned = s.owned[item.id] == true })
	end
	local meetings = {}
	for _, m in s.meetings do
		table.insert(meetings, { id = m.id, name = m.request.name, flat = m.flat.id, flatName = m.flat.name,
			at = m.at, here = m.arrived == true, coming = m.actor ~= nil, byCar = m.byCar, problem = m.problem })
	end
	remote:FireClient(player, "state", {
		money = s.money, deals = s.deals, rating = s.rating,
		call = s.call and { name = s.call.name, ends = s.call.ends },
		requests = s.requests, meetings = meetings, flats = flatList, totalFlats = #Content.Flats, shop = shop, slots = T.slots,
	})
end

local function makeRequest(s)
	-- заявка строится от случайной квартиры из договоров, чтобы подходящая всегда существовала
	local mine = {}
	for _, flat in Content.Flats do
		if s.signed[flat.id] then table.insert(mine, flat) end
	end
	local f = mine[rng:NextInteger(1, #mine)]
	return {
		id = newId(),
		name = Content.Names[rng:NextInteger(1, #Content.Names)],
		budget = f.price + rng:NextInteger(0, 4) * 1000,
		rooms = f.rooms,
		pet = f.pets and rng:NextInteger(1, 2) == 1,
	}
end

-- leave: nil — убрать сразу, true/false — клиент уходит довольным или нет
local function removeMeeting(s, m, leave)
	if m.actor then
		if leave == nil then m.actor.destroy() else m.actor.leave(leave) end
	end
	local i = table.find(s.meetings, m)
	if i then table.remove(s.meetings, i) end
end

local function rate(s, stars)
	s.ratingSum += stars
	s.ratingCount += 1
	s.rating = math.floor(s.ratingSum / s.ratingCount * 10 + 0.5) / 10
end

local function sendClient(player, s, m)
	m.actor = World.arrive({ door = m.flat.door, name = m.request.name, owner = player.UserId, byCar = m.byCar }, function()
		if states[player] == s and table.find(s.meetings, m) then
			m.arrived = true
			toast(player, "🙋 " .. m.request.name .. " ждёт у двери", true)
			push(player)
		end
	end)
	push(player)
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
	removeMeeting(s, m, why == nil)
	push(player)
end

local function onPrompt(prompt, player)
	local s = states[player]
	local flatId = prompt:GetAttribute("Flat")
	if not s or not flatId then return end
	if not s.signed[flatId] then
		if not next(s.signed) then s.nextCall = now() + T.firstCall end
		s.signed[flatId] = true
		toast(player, "🤝 Договор заключён: " .. flats[flatId].name, true)
		push(player)
		return
	end
	for _, m in s.meetings do
		if m.flat.id == flatId then
			if m.problem then
				m.problem = nil
				toast(player, "🔧 Исправлено!", true)
				push(player)
			elseif m.arrived then
				finish(player, s, m)
			else
				toast(player, "Клиент ещё в пути", false)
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
		local request = makeRequest(s)
		request.name, request.expires = s.call.name, now() + T.requestLives
		table.insert(s.requests, request)
		toast(player, "📝 Новая заявка в компьютере", true)
	end
	s.call = nil
end

function actions.book(player, s, requestId, flatId, delay)
	local flat = type(flatId) == "string" and flats[flatId]
	if not flat or not s.signed[flatId] or not table.find(T.slots, delay) then return end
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
		id = newId(), request = request, flat = flat, at = at, byCar = rng:NextInteger(1, 2) == 1,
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
	if not s.call and next(s.signed) and t >= s.nextCall then
		if #s.requests < Content.MaxRequests then
			s.call = { name = Content.Names[rng:NextInteger(1, #Content.Names)], ends = t + T.callRings }
			changed = true
		end
		local wait = rng:NextInteger(T.callEvery[1], T.callEvery[2])
		s.nextCall = t + (s.owned.ads and wait * 0.6 or wait)
	end
	for i = #s.requests, 1, -1 do
		if t > s.requests[i].expires then
			toast(player, s.requests[i].name .. ": клиент ушёл к другому агенту", false)
			table.remove(s.requests, i)
			changed = true
		end
	end
	for i = #s.meetings, 1, -1 do
		local m = s.meetings[i]
		if t > m.at + T.late then
			rate(s, 1)
			toast(player, "⌛ " .. m.request.name .. ": клиент не дождался вас", false)
			removeMeeting(s, m, false)
			changed = true
		elseif not m.actor and t >= m.at - T.comeEarly then
			sendClient(player, s, m)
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
		requests = {}, meetings = {}, owned = {}, signed = {}, nextCall = 0,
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
			if m.actor then m.actor.destroy() end
		end
	end
	states[player] = nil
end)

-- последней и отдельным потоком: функция ждёт между прохожими, а игроки должны подключаться сразу
task.spawn(World.startPassersby, 8)
for _, flat in Content.Flats do task.spawn(World.placeOwner, flat) end
