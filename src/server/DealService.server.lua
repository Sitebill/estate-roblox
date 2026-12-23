-- Одна сделка: встреча -> показ -> разбор. Всё решает сервер, клиент только рисует присланный экран
-- и возвращает id нажатой кнопки.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Content = require(ServerScriptService.Estate.Content)
local map = workspace:WaitForChild("EstateMap")

local remote = Instance.new("RemoteEvent")
remote.Name = "Deal"
remote.Parent = ReplicatedStorage

local rng = Random.new()
local states = {}

local function show(player, title, text, buttons, onPick)
	local s = states[player]
	if not s then return end
	s.onPick = onPick
	s.allowed = {}
	for _, b in buttons do s.allowed[b.id] = true end
	remote:FireClient(player, "view", { title = title, text = text, buttons = buttons })
end

local function hud(player, text)
	remote:FireClient(player, "hud", text)
end

local function close(player)
	local s = states[player]
	if s then s.onPick, s.allowed = nil, {} end
	remote:FireClient(player, "close")
end

local function removeNpc(s)
	if s.npc then s.npc:Destroy() s.npc = nil end
end

local function spawnClient(player, s)
	local ok, npc = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if not ok then warn("NPC не создан: " .. tostring(npc)) return end
	if states[player] ~= s then npc:Destroy() return end

	npc.Name = "Client_" .. player.UserId
	npc.Humanoid.DisplayName = s.client.name
	npc:PivotTo(map.ClientSpot.CFrame + Vector3.new(0, 3, 0))
	npc.Parent = workspace
	npc.HumanoidRootPart:SetNetworkOwner(nil)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Talk"
	prompt.ActionText = "Поговорить"
	prompt.ObjectText = s.client.name
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Owner", player.UserId)
	prompt.Parent = npc.HumanoidRootPart
	s.npc = npc
	return prompt
end

local newDeal

-- ===== Разбор =====
local function review(player, offered)
	local s = states[player]
	s.stage = "review"
	removeNpc(s)

	local mismatch = s.client.cat and not s.petsAllowed
	local lines = {}
	local stars, commission, reputation = 0, 0, 0

	if not offered then
		if mismatch and s.asked.pets then
			stars, reputation = 3, 10
			table.insert(lines, "Верное решение: у клиента кот, а хозяин против животных. Комиссии нет, но клиент вернётся к вам.")
		elseif mismatch then
			stars, reputation = 1, 0
			table.insert(lines, "Квартира и правда не подходила, но вы этого не знали: про животных вы не спросили.")
		else
			stars, reputation = 0, -5
			table.insert(lines, "Квартира подходила клиенту. Вы отказались зря и потеряли сделку.")
		end
	elseif mismatch then
		reputation = -20
		table.insert(lines, "Через неделю хозяин увидел кота и выселил жильцов. Клиент требует деньги назад.")
		table.insert(lines, s.asked.pets and "Вы знали про кота и всё равно предложили квартиру." or "Вы не спросили про животных.")
	else
		commission = Content.Flat.rent / 2
		stars, reputation = 3, 10
		table.insert(lines, "Клиент заселился. Комиссия: " .. commission .. " монет.")
	end

	-- последствия дефектов наступают только если клиент всё-таки заселился
	if offered and not mismatch then
		for id, spot in Content.Spots do
			if s.defects[id] then
				if s.told[id] then
					table.insert(lines, "Честно: " .. spot.label .. " — клиент заранее знал и договорился о ремонте.")
				else
					local why = s.found[id] and "вы промолчали" or "вы это пропустили"
					table.insert(lines, "Претензия: " .. spot.bad .. " (" .. why .. ")")
					stars -= 1
					reputation -= spot.danger and 15 or 7
					commission = math.max(0, commission - (spot.danger and 8000 or 3000))
				end
			end
		end
	end

	local missedTip
	for id, spot in Content.Spots do
		if s.defects[id] and not s.found[id] then missedTip = spot.tip break end
	end
	table.insert(lines, "Совет: " .. (missedTip or "перед съёмом всегда спрашивайте хозяина про животных и жильцов и проверяйте всё руками."))

	stars = math.max(0, stars)
	s.money += commission
	s.reputation += reputation
	s.deals += 1
	hud(player, ("Монеты: %d   Репутация: %d   Сделки: %d"):format(s.money, s.reputation, s.deals))

	show(player, ("Разбор: %s из 3 звёзд"):format(stars), table.concat(lines, "\n\n"),
		{ { id = "again", label = "Следующий клиент" } },
		function() close(player) newDeal(player) end)
end

-- ===== Показ =====
local function decide(player)
	local s = states[player]
	show(player, "Ваше решение",
		"Клиент ждёт: стоит ли снимать эту квартиру?",
		{
			{ id = "offer", label = "Предлагаю снять" },
			{ id = "refuse", label = "Вам она не подходит" },
			{ id = "back", label = "Ещё посмотреть" },
		},
		function(id)
			if id == "back" then close(player) else review(player, id == "offer") end
		end)
end

local function inspect(player, id)
	local s = states[player]
	if not s or s.stage ~= "showing" or s.found[id] ~= nil or s.onPick then return end
	local spot = Content.Spots[id]
	if s.inspections >= Content.Patience.spots then
		show(player, "Клиент устал", "«Может, уже решим?»", { { id = "ok", label = "Хорошо" } }, function() decide(player) end)
		return
	end
	s.inspections += 1
	local bad = s.defects[id] == true
	s.found[id] = bad
	hud(player, ("Осмотрено %d из %d. Закончите у клиента."):format(s.inspections, Content.Patience.spots))

	if not bad then
		show(player, spot.label, spot.ok, { { id = "ok", label = "Дальше" } }, function() close(player) end)
		return
	end
	show(player, spot.label, spot.bad .. "\n\nКлиент этого пока не заметил.",
		{ { id = "tell", label = "Сказать клиенту" }, { id = "hide", label = "Промолчать" } },
		function(choice)
			if choice == "tell" then
				s.told[id] = true
				show(player, s.client.name, "«Спасибо, что предупредили. Пусть хозяин это исправит».",
					{ { id = "ok", label = "Дальше" } }, function() close(player) end)
			else
				close(player)
			end
		end)
end

local function startShowing(player)
	local s = states[player]
	s.stage = "showing"
	close(player)
	local prompt = s.npc and s.npc.HumanoidRootPart:FindFirstChild("Talk")
	if prompt then prompt.ActionText = "Обсудить решение" end
	hud(player, "Ведите клиента в квартиру (синий дом) и осматривайте вещи.")

	local npc = s.npc
	task.spawn(function()
		while states[player] == s and s.npc == npc and npc.Parent do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local gap = (root.Position - npc.HumanoidRootPart.Position).Magnitude
				if gap > 60 then
					npc:PivotTo(root.CFrame * CFrame.new(0, 0, 5))
				elseif gap > 7 then
					npc.Humanoid:MoveTo(root.Position - (root.Position - npc.HumanoidRootPart.Position).Unit * 5)
				end
			end
			task.wait(0.25)
		end
	end)
end

-- ===== Встреча =====
local function meeting(player)
	local s = states[player]
	local left = Content.Patience.questions - s.questions
	local buttons = {}
	if left > 0 then
		for _, q in Content.Questions do
			if not s.asked[q.id] then table.insert(buttons, { id = q.id, label = q.label }) end
		end
	end
	table.insert(buttons, { id = "go", label = "Поехали смотреть" })

	local card = ("%s — %d в месяц. В объявлении хозяина мелким шрифтом: «%s»."):format(
		Content.Flat.title, Content.Flat.rent, s.petsAllowed and "можно с животными" or "без животных")
	local text = card .. "\n\n«" .. (s.lastAnswer or s.client.intro) .. "»\n\nВопросов осталось: " .. left

	show(player, s.client.name, text, buttons, function(id)
		if id == "go" then startShowing(player) return end
		s.asked[id] = true
		s.questions += 1
		s.lastAnswer = s.client.answers[id]
		meeting(player)
	end)
end

function newDeal(player)
	local s = states[player]
	if not s then return end
	removeNpc(s)
	s.stage = "call"
	s.client = Content.Clients[(s.deals % #Content.Clients) + 1]
	s.petsAllowed = rng:NextInteger(1, 2) == 1
	s.asked, s.found, s.told, s.defects = {}, {}, {}, {}
	s.questions, s.inspections, s.lastAnswer = 0, 0, nil

	local ids = {}
	for id in Content.Spots do table.insert(ids, id) end
	table.sort(ids)
	for _ = 1, rng:NextInteger(2, 3) do
		s.defects[table.remove(ids, rng:NextInteger(1, #ids))] = true
	end

	spawnClient(player, s)
	if states[player] ~= s then return end
	hud(player, "Новая заявка: " .. s.client.name .. " ждёт у офиса (жёлтый круг).")
end

remote.OnServerEvent:Connect(function(player, action, id)
	local s = states[player]
	if action == "ready" then
		if s and not s.started then
			s.started = true
			newDeal(player)
		end
	elseif action == "pick" and s and s.onPick and type(id) == "string" and s.allowed[id] then
		local pick = s.onPick
		s.onPick, s.allowed = nil, {}
		pick(id)
	end
end)

local function onPrompt(prompt, player)
	local s = states[player]
	if not s or s.onPick then return end
	local spot = prompt:GetAttribute("Spot")
	if spot then
		inspect(player, spot)
	elseif prompt:GetAttribute("Owner") == player.UserId then
		if s.stage == "call" then
			s.stage = "meeting"
			meeting(player)
		elseif s.stage == "meeting" then
			meeting(player)
		elseif s.stage == "showing" then
			decide(player)
		end
	end
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(onPrompt)

local function add(player)
	states[player] = { money = 0, reputation = 0, deals = 0, allowed = {} }
end
Players.PlayerAdded:Connect(add)
for _, p in Players:GetPlayers() do if not states[p] then add(p) end end
Players.PlayerRemoving:Connect(function(player)
	local s = states[player]
	if s then removeNpc(s) end
	states[player] = nil
end)
