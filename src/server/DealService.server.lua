-- Договор → звонок → заявка → показ → деньги и опыт → офис и сотрудники. Всё решает сервер,
-- клиент получает снимок состояния и присылает действия.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Content = require(ServerScriptService.Estate.Content)
local World = require(ServerScriptService.Estate.World)
local T, Office, Staff = Content.Time, Content.Office, Content.Staff

local remote = Instance.new("RemoteEvent")
remote.Name = "Deal"
remote.Parent = ReplicatedStorage

local rng = Random.new()
local actions = {}
local states = {}
local nextId = 0

local flats = {}
for _, f in Content.Flats do flats[f.id] = f end

local function now() return workspace:GetServerTimeNow() end
local function newId() nextId += 1 return nextId end
local function between(range) return rng:NextInteger(range[1], range[2]) end
local function levelOf(s) return Content.levelOf(s.xp) end
local function randomName() return Content.Names[rng:NextInteger(1, #Content.Names)] end

local function toast(player, text, good)
	remote:FireClient(player, "toast", { text = text, good = good })
end

local function meetingFor(s, flatId)
	for _, m in s.meetings do
		if m.flat.id == flatId then return m end
	end
	return nil
end

-- квартиры, которые прямо сейчас можно предлагать
local function available(s)
	local list = {}
	for _, f in Content.Flats do
		if s.signed[f.id] and not s.rented[f.id] then table.insert(list, f) end
	end
	return list
end

local function push(player)
	local s = states[player]
	if not s then return end
	local level = levelOf(s)

	local flatList = {}
	for _, f in Content.Flats do
		table.insert(flatList, {
			id = f.id, name = f.name, price = f.price, rooms = f.rooms, pets = f.pets, level = f.level,
			status = s.rented[f.id] and "rented" or s.signed[f.id] and "signed" or "free",
		})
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

	local current, following = Content.Levels[level], Content.Levels[level + 1]
	remote:FireClient(player, "state", {
		money = s.money, deals = s.deals, rating = s.rating,
		level = level, levelName = current.name, xp = s.xp,
		nextXp = following and following.xp, unlock = following and following.unlock,
		call = s.call and { name = s.call.name, ends = s.call.ends },
		requests = s.requests, meetings = meetings, flats = flatList, shop = shop, slots = T.slots, offers = s.offers,
		office = { open = s.office ~= nil, rentAt = s.office and s.office.rentAt, rent = Office.rent, price = Office.price, level = Office.level },
		staff = { count = #s.staff, max = Staff.max[level] or 0, price = Staff.price, level = Staff.level, share = Staff.share },
	})
end

local function gainXp(player, s, amount)
	local before = levelOf(s)
	s.xp += amount
	local after = levelOf(s)
	if after > before then
		toast(player, ("🎓 Уровень %d: %s! Открыты %s"):format(after, Content.Levels[after].name, Content.Levels[after].unlock), true)
	end
end

local function rate(s, stars)
	s.ratingSum += stars
	s.ratingCount += 1
	s.rating = math.floor(s.ratingSum / s.ratingCount * 10 + 0.5) / 10
end

local function applySpeed(player)
	local s = states[player]
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if s and humanoid then
		humanoid.WalkSpeed = s.owned.scooter and 34 or s.owned.shoes and 26 or 20
	end
end

-- ===== Квартиры =====
local function sign(player, s, flat)
	if s.signed[flat.id] or s.rented[flat.id] then return false end
	if flat.level > levelOf(s) then
		toast(player, ("🔒 «С вами пока не работаю»: нужен уровень %d"):format(flat.level), false)
		return false
	end
	if not next(s.signed) then s.nextCall = now() + T.firstCall end
	s.signed[flat.id] = true
	local i = table.find(s.offers, flat.id)
	if i then table.remove(s.offers, i) end
	toast(player, "🤝 Договор заключён: " .. flat.name, true)
	gainXp(player, s, Content.XP.sign)
	return true
end

-- сданная квартира уходит с рынка вместе с договором
local function rentOut(s, flat)
	s.signed[flat.id] = nil
	s.rented[flat.id] = now() + between(Content.Returns)
end

-- ===== Показы =====
-- leave: nil — убрать сразу, true/false — клиент уходит довольным или нет
local function removeMeeting(s, m, leave)
	if m.actor then
		if leave == nil then m.actor.destroy() else m.actor.leave(leave) end
	end
	local i = table.find(s.meetings, m)
	if i then table.remove(s.meetings, i) end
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
		gainXp(player, s, Content.XP.fail)
	else
		local pay = m.flat.price * Content.Commission
		local stars = 5
		local notes = {}
		if now() <= m.at then
			pay *= Content.OnTimeBonus
			table.insert(notes, "⏱ вовремя +20%")
		else
			stars -= 1
		end
		if m.problem then
			pay *= Content.ProblemPenalty
			stars -= 2
			table.insert(notes, m.problem .. " −30%")
		end
		pay = math.floor(pay)
		s.money += pay
		s.deals += 1
		rate(s, stars)
		rentOut(s, m.flat)
		toast(player, ("🎉 Сдано! +%d  %s"):format(pay, table.concat(notes, "  ")), true)
		gainXp(player, s, Content.XP.deal)
	end
	removeMeeting(s, m, why == nil)
end

local function onPrompt(prompt, player)
	local s = states[player]
	if not s then return end
	if prompt:GetAttribute("Office") then
		actions.office(player, s)
		push(player)
		return
	end
	local flatId = prompt:GetAttribute("Flat")
	if not flatId then return end
	local m = meetingFor(s, flatId)
	if m then
		if m.problem then
			m.problem = nil
			toast(player, "🔧 Исправлено!", true)
		elseif m.arrived then
			finish(player, s, m)
		else
			toast(player, "Клиент ещё в пути", false)
		end
	else
		sign(player, s, flats[flatId])
	end
	push(player)
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(onPrompt)

-- ===== Заявки =====
local function makeRequest(s, name)
	-- заявка строится от свободной квартиры из договоров, чтобы подходящая существовала
	local mine = available(s)
	if #mine == 0 then return nil end
	local f = mine[rng:NextInteger(1, #mine)]
	return {
		id = newId(), name = name, expires = now() + T.requestLives, created = now(),
		budget = f.price + rng:NextInteger(0, 4) * 1000,
		rooms = f.rooms,
		pet = f.pets and rng:NextInteger(1, 2) == 1,
	}
end

local function maxRequests(s)
	return s.office and Office.requests or Content.MaxRequests
end

-- ===== Офис и сотрудники =====
local function closeOffice(player, s, reason)
	s.office = nil
	for _, worker in s.staff do worker.actor.destroy() end
	s.staff, s.offers = {}, {}
	toast(player, reason, false)
end

function actions.office(player, s)
	if s.office then return end
	if levelOf(s) < Office.level then toast(player, "🔒 Офис — с уровня " .. Office.level, false) return end
	if s.money < Office.price then toast(player, "Пока не хватает денег на офис", false) return end
	s.money -= Office.price
	local t = now()
	s.office = { rentAt = t + Office.period, walkAt = t + 6, ownerAt = t + 12 }
	toast(player, "🏢 Офис открыт! Клиенты и собственники теперь приходят сами", true)
end

function actions.hire(player, s)
	local level = levelOf(s)
	if not s.office then toast(player, "Сначала арендуйте офис", false) return end
	if level < Staff.level then toast(player, "🔒 Сотрудники — с уровня " .. Staff.level, false) return end
	if #s.staff >= (Staff.max[level] or 0) then toast(player, "Мест больше нет", false) return end
	if s.money < Staff.price then toast(player, "Пока не хватает денег", false) return end
	s.money -= Staff.price
	local slot = #s.staff + 1
	local worker = { name = randomName(), freeAt = now() + 3 }
	worker.actor = World.employee(slot, "💼 " .. worker.name, player.UserId)
	table.insert(s.staff, worker)
	toast(player, "💼 " .. worker.name .. " теперь работает у вас", true)
end

function actions.sign_offer(player, s, flatId)
	if type(flatId) == "string" and table.find(s.offers, flatId) then sign(player, s, flats[flatId]) end
end

function actions.answer(player, s, accept)
	if not s.call then return end
	if accept == true then
		if #s.requests >= maxRequests(s) then
			toast(player, "Сначала разберите заявки", false)
			return
		end
		local request = makeRequest(s, s.call.name)
		if request then
			table.insert(s.requests, request)
			toast(player, "📝 Новая заявка в компьютере", true)
		else
			toast(player, "Свободных квартир нет — найдите собственника", false)
		end
	end
	s.call = nil
end

function actions.book(player, s, requestId, flatId, delay)
	local flat = type(flatId) == "string" and flats[flatId]
	if not flat or not s.signed[flat.id] or not table.find(T.slots, delay) then return end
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
	for _, worker in s.staff do
		if worker.flat == flat then toast(player, "Эту квартиру уже показывает сотрудник", false) return end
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

-- сотрудник берёт давно лежащую заявку и сам идёт на показ
local function work(player, s, worker, t)
	if worker.flat or t < worker.freeAt then return false end
	for i, request in s.requests do
		if t - request.created >= Staff.takeAfter then
			for _, flat in available(s) do
				local taken = meetingFor(s, flat.id) ~= nil
				for _, other in s.staff do taken = taken or other.flat == flat end
				if not taken and not mismatch(request, flat) then
					table.remove(s.requests, i)
					worker.flat = flat
					toast(player, ("💼 %s ведёт клиента: %s"):format(worker.name, flat.name), true)
					worker.actor.job(flat.door, Staff.showTime, function()
						worker.flat, worker.freeAt = nil, now() + Staff.rest
						if states[player] ~= s or not s.signed[flat.id] then return end
						if rng:NextNumber() < Staff.success then
							local pay = math.floor(flat.price * Content.Commission * (1 - Staff.share))
							s.money += pay
							s.deals += 1
							rentOut(s, flat)
							toast(player, ("💼 %s сдал(а) %s: +%d"):format(worker.name, flat.name, pay), true)
						else
							toast(player, ("💼 %s: клиент передумал"):format(worker.name), false)
						end
						push(player)
					end)
					return true
				end
			end
		end
	end
	return false
end

local function officeTick(player, s, t)
	local office = s.office
	local changed = false
	if t >= office.rentAt then
		if s.money < Office.rent then
			closeOffice(player, s, "🏚 Нечем платить за офис — он закрыт")
			return true
		end
		s.money -= Office.rent
		office.rentAt = t + Office.period
		toast(player, ("🏢 Аренда офиса: −%d"):format(Office.rent), false)
		changed = true
	end
	if t >= office.walkAt then
		office.walkAt = t + between(Office.walkIn)
		if #s.requests < maxRequests(s) then
			local request = makeRequest(s, randomName())
			if request then
				World.visit(request.name, player.UserId, function()
					if states[player] ~= s or not s.office or #s.requests >= maxRequests(s) then return end
					request.created, request.expires = now(), now() + T.requestLives
					table.insert(s.requests, request)
					toast(player, "🚶 " .. request.name .. " пришёл в офис", true)
					push(player)
				end)
			end
		end
	end
	if t >= office.ownerAt then
		office.ownerAt = t + between(Office.owner)
		local free = {}
		for _, f in Content.Flats do
			if f.level <= levelOf(s) and not s.signed[f.id] and not s.rented[f.id] and not table.find(s.offers, f.id) then
				table.insert(free, f)
			end
		end
		if #free > 0 and #s.offers < 2 then
			local flat = free[rng:NextInteger(1, #free)]
			World.visit("Собственник", player.UserId, function()
				if states[player] ~= s or not s.office or s.signed[flat.id] or s.rented[flat.id] then return end
				table.insert(s.offers, flat.id)
				toast(player, "📋 Собственник в офисе: " .. flat.name, true)
				push(player)
			end)
		end
	end
	for _, worker in s.staff do
		changed = work(player, s, worker, t) or changed
	end
	return changed
end

local function tick(player, s)
	if not s.ready then return end
	local t, changed = now(), false

	for id, at in s.rented do
		if t >= at then
			s.rented[id] = nil
			changed = true
			toast(player, "🔑 Освободилась квартира: " .. flats[id].name, true)
		end
	end
	if s.call and t > s.call.ends then
		s.call, changed = nil, true
		toast(player, "📵 Пропущенный звонок", false)
	end
	if not s.call and t >= s.nextCall and #available(s) > 0 then
		if #s.requests < maxRequests(s) then
			s.call = { name = randomName(), ends = t + T.callRings }
			changed = true
		end
		local wait = between(T.callEvery)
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
	if s.office then changed = officeTick(player, s, t) or changed end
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
		money = 0, deals = 0, xp = 0, rating = 5, ratingSum = 0, ratingCount = 0, nextCall = 0,
		requests = {}, meetings = {}, owned = {}, signed = {}, rented = {}, offers = {}, staff = {},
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
		for _, worker in s.staff do worker.actor.destroy() end
	end
	states[player] = nil
end)

-- последними и отдельными потоками: функции ждут между созданиями, а игроки должны подключаться сразу
task.spawn(World.startPassersby, 8)
for _, flat in Content.Flats do task.spawn(World.placeOwner, flat) end
