-- Интерфейс: деньги сверху, звонок, мини-компьютер и стрелка к ближайшему показу.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Deal")
local map = workspace:WaitForChild("EstateMap")

local WHITE, DARK = Color3.new(1, 1, 1), Color3.fromRGB(28, 34, 46)
local BLUE, GREEN, RED, GREY = Color3.fromRGB(46, 110, 220), Color3.fromRGB(46, 160, 90), Color3.fromRGB(200, 70, 70), Color3.fromRGB(70, 78, 95)

local state = { meetings = {}, requests = {}, flats = {}, shop = {}, slots = {}, offers = {}, money = 0, deals = 0, rating = 5,
	level = 1, levelName = "", xp = 0, office = {}, staff = {} }
local tab, picking, pickedFlat = "requests", nil, nil
local gotState = false

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "DealGui", false
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
local function round(o) make("UICorner", { CornerRadius = UDim.new(0, 10) }, o) return o end

local function text(parent, props)
	local base = { BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.BuilderSansBold, TextSize = 18, TextWrapped = true }
	for k, v in props do base[k] = v end
	return make("TextLabel", base, parent)
end

local function button(parent, props, onClick)
	local base = { BackgroundColor3 = BLUE, TextColor3 = WHITE, Font = Enum.Font.BuilderSansBold, TextSize = 18, TextWrapped = true, BorderSizePixel = 0 }
	for k, v in props do base[k] = v end
	local b = round(make("TextButton", base, parent))
	b.Activated:Connect(onClick)
	return b
end

local hud = round(text(gui, { Name = "Hud", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(350, 56), BackgroundTransparency = 0.2, BackgroundColor3 = DARK, TextSize = 17 }))

local toasts = text(gui, { Name = "Toast", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 70),
	Size = UDim2.new(0.9, 0, 0, 40), TextSize = 20, TextStrokeTransparency = 0.3, Text = "" })

-- звонок
local call = round(make("Frame", { Name = "Call", Visible = false, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.4, 0),
	Size = UDim2.fromOffset(210, 120), BackgroundColor3 = DARK }, gui))
local callName = text(call, { Name = "Who", Size = UDim2.new(1, 0, 0, 62), TextSize = 20 })
button(call, { Name = "Accept", Text = "Ответить", Position = UDim2.fromOffset(8, 66), Size = UDim2.fromOffset(112, 46), BackgroundColor3 = GREEN },
	function() remote:FireServer("answer", true) end)
button(call, { Name = "Decline", Text = "Сбросить", Position = UDim2.fromOffset(126, 66), Size = UDim2.fromOffset(76, 46), BackgroundColor3 = RED, TextSize = 15 },
	function() remote:FireServer("answer", false) end)

-- компьютер
local laptop = round(make("Frame", { Name = "Laptop", Visible = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.55),
	Size = UDim2.new(0.9, 0, 0.72, 0), BackgroundColor3 = DARK }, gui))
make("UISizeConstraint", { MaxSize = Vector2.new(520, 520) }, laptop)
local tabs = make("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(8, 8), Size = UDim2.new(1, -64, 0, 40) }, laptop)
make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, tabs)
button(laptop, { Name = "Close", Text = "X", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = RED },
	function() laptop.Visible = false end)
local list = make("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 56),
	Size = UDim2.new(1, -16, 1, -64), AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollBarThickness = 6 }, laptop)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local openButton = button(gui, { Name = "Open", Text = "💻", TextSize = 30, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 0.72, 0),
	Size = UDim2.fromOffset(74, 62) }, function() laptop.Visible = not laptop.Visible end)

local order = 0
local function row(label, color, onClick, name)
	order += 1
	local props = { Name = name or "Row", Text = label, Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = color, LayoutOrder = order }
	return button(list, props, onClick or function() end)
end

local function petIcon(pets) return pets and "🐱 можно" or "🚫🐱" end

local function money(n)
	return (tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", ""))
end

local function flatById(id)
	for _, f in state.flats do
		if f.id == id then return f end
	end
	return nil
end

local function signedCount()
	local n = 0
	for _, f in state.flats do
		if f.status == "signed" then n += 1 end
	end
	return n
end

local function flatText(f)
	return ("%s — %s/мес • комнат %d • %s"):format(f.name, money(f.price), f.rooms, petIcon(f.pets))
end

local function meetingRow(m)
	local left = math.floor(m.at - workspace:GetServerTimeNow())
	local when = left >= 0 and ("через %d с"):format(left) or (m.here and "клиент ждёт!" or "время пришло!")
	local how = m.here and "🙋 у двери" or m.coming and (m.byCar and "🚗 едет" or "🚌 едет") or (m.byCar and "🚗" or "🚌")
	return ("%s • %s • %s • %s%s"):format(m.flatName, m.name, how, when, m.problem and (" • " .. m.problem) or ""),
		left >= 0 and BLUE or RED
end

local render
local function renderTabs()
	for _, c in tabs:GetChildren() do
		if c:IsA("GuiButton") then c:Destroy() end
	end
	local items = {
		{ "requests", "Заявки " .. #state.requests },
		{ "meetings", "Показы " .. #state.meetings },
		{ "flats", "Квартиры " .. signedCount() },
		{ "career", "Карьера" },
	}
	for i, item in items do
		button(tabs, { Name = item[1], Text = item[2], Size = UDim2.new(0.25, -5, 1, 0), LayoutOrder = i, TextSize = 14,
			BackgroundColor3 = tab == item[1] and BLUE or GREY }, function()
			tab, picking, pickedFlat = item[1], nil, nil
			render()
		end)
	end
end

function render()
	renderTabs()
	for _, c in list:GetChildren() do
		if c:IsA("GuiButton") then c:Destroy() end
	end
	order = 0

	local request
	for _, r in state.requests do
		if r.id == picking then request = r end
	end

	if tab == "requests" and request then
		local wish = ("%s: до %d • комнат %d%s"):format(request.name, request.budget, request.rooms, request.pet and " • 🐱" or "")
		row(wish, DARK)
		if pickedFlat then
			row("Когда показать?", DARK)
			for _, delay in state.slots do
				row(("Через %d сек"):format(delay), GREEN, function()
					remote:FireServer("book", request.id, pickedFlat, delay)
					tab, picking, pickedFlat = "meetings", nil, nil
					laptop.Visible = false
				end, "Slot" .. delay)
			end
		else
			if signedCount() == 0 then row("Свободных квартир нет — найдите собственника 📋", DARK) end
			for _, f in state.flats do
				if f.status == "signed" then
					row(flatText(f), BLUE, function()
						pickedFlat = f.id
						render()
					end, f.id)
				end
			end
		end
	elseif tab == "requests" then
		if #state.requests == 0 then row(signedCount() > 0 and "Ждите звонка 📞" or "Сначала заключите договор с собственником 📋", DARK) end
		for _, r in state.requests do
			row(("%s: до %d • комнат %d%s"):format(r.name, r.budget, r.rooms, r.pet and " • 🐱" or ""), BLUE, function()
				picking, pickedFlat = r.id, nil
				render()
			end, "Request")
		end
	elseif tab == "flats" then
		for _, id in state.offers do
			local f = flatById(id)
			row("📋 Подписать: " .. flatText(f), GREEN, function() remote:FireServer("sign_offer", id) end, "Offer")
		end
		local any = false
		for _, f in state.flats do
			if f.status == "signed" then
				any = true
				row(flatText(f), BLUE, nil, f.id)
			end
		end
		if not any then row("Бегите к домам с надписью «Сдам» 📋", DARK) end
	elseif tab == "meetings" then
		if #state.meetings == 0 then row("Показов нет", DARK) end
		for _, m in state.meetings do
			local text_, color = meetingRow(m)
			row(text_, color, nil, "M" .. m.id)
		end
	else
		local next_ = state.nextXp and ("Опыт %d / %d. Дальше: %s"):format(state.xp, state.nextXp, state.unlock) or "Высший уровень"
		row(("🎓 Уровень %d — %s\n%s"):format(state.level, state.levelName, next_), DARK)

		local office, staff = state.office, state.staff
		if office.open then
			row(("🏢 Офис открыт. Аренда %s каждые 3 мин"):format(money(office.rent)), GREY, nil, "Office")
		elseif state.level < (office.level or 2) then
			row("🔒 Офис — с уровня " .. tostring(office.level), GREY, nil, "Office")
		else
			row(("🏢 Арендовать офис — %s (и %s за 3 мин)"):format(money(office.price), money(office.rent)), GREEN,
				function() remote:FireServer("office") end, "Office")
		end
		if state.level < (staff.level or 3) then
			row("🔒 Сотрудники — с уровня " .. tostring(staff.level), GREY, nil, "Hire")
		elseif not office.open then
			row("💼 Сотрудникам нужен офис", GREY, nil, "Hire")
		elseif staff.count >= staff.max then
			row(("💼 Сотрудников %d из %d"):format(staff.count, staff.max), GREY, nil, "Hire")
		else
			row(("💼 Нанять сотрудника (%d/%d) — %s, берёт %d%% комиссии"):format(staff.count, staff.max, money(staff.price), staff.share * 100),
				GREEN, function() remote:FireServer("hire") end, "Hire")
		end
		for _, item in state.shop do
			row(("%s — %s • %s"):format(item.name, item.text, item.owned and "✔ есть" or money(item.price)), item.owned and GREY or GREEN, function()
				remote:FireServer("buy", item.id)
			end, item.id)
		end
	end
end

-- стрелка-луч к ближайшему показу и подписи на дверях
local beamEnd = make("Attachment", { Name = "GuideEnd" }, workspace.Terrain)
local beam = make("Beam", { Name = "Guide", Width0 = 1.2, Width1 = 1.2, FaceCamera = true, Enabled = false,
	Color = ColorSequence.new(Color3.fromRGB(255, 220, 60)), Transparency = NumberSequence.new(0.25), Attachment1 = beamEnd }, workspace.Terrain)

-- метка «ваш клиент» на человеке, машине и автобусе
local function markClients()
	for _, model in workspace:GetChildren() do
		local mine = model:GetAttribute("ClientOwner") == player.UserId
		local mark = model:FindFirstChild("Mine")
		if mine and not mark and model:IsA("Model") and model.PrimaryPart then
			mark = make("Folder", { Name = "Mine" }, model)
			make("Highlight", { Adornee = model, FillTransparency = 1, OutlineColor = Color3.fromRGB(255, 220, 60) }, mark)
			local tag = make("BillboardGui", { Adornee = model.PrimaryPart, AlwaysOnTop = true, Size = UDim2.fromOffset(150, 30),
				StudsOffsetWorldSpace = Vector3.new(0, 5, 0) }, mark)
			round(text(tag, { Name = "Label", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.1, TextSize = 17,
				BackgroundColor3 = Color3.fromRGB(230, 170, 0), Text = model:GetAttribute("ClientName") }))
		elseif not mine and mark then
			mark:Destroy()
		end
	end
end

local function updateWorld()
	markClients()
	local nearest
	for _, m in state.meetings do
		if not nearest or m.at < nearest.at then nearest = m end
	end
	for _, door in map:GetChildren() do
		local prompt = door:FindFirstChildOfClass("ProximityPrompt")
		local flat = prompt and flatById(prompt:GetAttribute("Flat"))
		if flat then
			local meeting
			for _, m in state.meetings do
				if m.flat == flat.id then meeting = m end
			end
			local locked = flat.level > state.level
			local label = door.Marker.Label
			door.Marker.Enabled = true
			-- показ виден издалека, обычные таблички — только рядом, чтобы не засорять экран
			door.Marker.MaxDistance = meeting and 1000 or 260
			prompt.Enabled = meeting ~= nil or flat.status == "free"
			prompt.HoldDuration = meeting and 1 or 2
			label.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
			if meeting then
				prompt.ActionText = meeting.problem and ("Починить: " .. meeting.problem) or "Показать квартиру"
				local left = math.floor(meeting.at - workspace:GetServerTimeNow())
				label.Text = left >= 0 and ("📍 %s • %d с"):format(meeting.name, left) or ("❗ %s ждёт"):format(meeting.name)
				if nearest and meeting.id == nearest.id then beamEnd.WorldPosition = door.Position end
			elseif flat.status == "rented" then
				label.Text = "🔒 Сдано"
				label.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
			elseif flat.status == "signed" then
				label.Text = ("✅ Ваш объект\n%s/мес"):format(money(flat.price))
				label.BackgroundColor3 = Color3.fromRGB(35, 120, 70)
			else
				prompt.ActionText = locked and ("Нужен уровень " .. flat.level) or "Заключить договор"
				label.Text = ("Сдам %s/мес%s"):format(money(flat.price), locked and ("\n🔒 уровень " .. flat.level) or "")
				label.BackgroundColor3 = locked and Color3.fromRGB(90, 90, 100) or Color3.fromRGB(190, 60, 50)
			end
		end
	end

	local officeDoor = map:FindFirstChild("OfficeDoor")
	if officeDoor then
		officeDoor.ProximityPrompt.Enabled = not state.office.open
		officeDoor.Sign.Label.Text = state.office.open and "🏢 Ваше агентство"
			or ("🏢 Офис сдаётся%s"):format(state.level < (state.office.level or 2) and " 🔒 ур. 2" or "")
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	-- пока предлагать нечего, луч ведёт к ближайшему доступному собственнику
	local toOwner = false
	if gotState and root and not nearest and signedCount() == 0 then
		local best = math.huge
		for _, door in map:GetChildren() do
			local prompt = door:FindFirstChildOfClass("ProximityPrompt")
			local flat = prompt and flatById(prompt:GetAttribute("Flat"))
			local gap = flat and flat.status == "free" and flat.level <= state.level and (door.Position - root.Position).Magnitude
			if gap and gap < best then
				best, toOwner = gap, true
				beamEnd.WorldPosition = door.Position
			end
		end
	end
	beam.Attachment0 = root and root:FindFirstChild("RootAttachment")
	beam.Enabled = (nearest ~= nil or toOwner) and beam.Attachment0 ~= nil
end

local function updateHud()
	local xp = state.nextXp and ("%d/%d"):format(state.xp, state.nextXp) or tostring(state.xp)
	local rent = ""
	if state.office.open then
		rent = ("  •  аренда через %d с"):format(math.max(0, state.office.rentAt - workspace:GetServerTimeNow()))
	end
	hud.Text = ("💰 %s    ⭐ %s    🤝 %d\n🎓 %d. %s  %s%s"):format(
		money(state.money), tostring(state.rating), state.deals, state.level, state.levelName, xp, rent)
	openButton.Text = #state.requests > 0 and ("💻 " .. #state.requests) or "💻"
	call.Visible = state.call ~= nil
	if state.call then
		local left = math.max(0, math.floor(state.call.ends - workspace:GetServerTimeNow()))
		callName.Text = ("📞 %s\n%d с"):format(state.call.name, left)
	end
end

local toastId = 0
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "state" then
		state, gotState = data, true
		updateHud()
		updateWorld()
		render()
	elseif kind == "toast" then
		toastId += 1
		local mine = toastId
		toasts.Text = data.text
		toasts.TextColor3 = data.good and Color3.fromRGB(140, 255, 160) or Color3.fromRGB(255, 170, 150)
		task.delay(4, function()
			if toastId == mine then toasts.Text = "" end
		end)
	end
end)

-- раз в секунду обновляются только счётчики; список перерисовывается лишь во вкладке с таймерами
local elapsed = 0
RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.5 then return end
	elapsed = 0
	updateHud()
	updateWorld()
	-- только подписи: пересоздание кнопок по таймеру съедало нажатия
	if laptop.Visible and tab == "meetings" then
		for _, m in state.meetings do
			local button_ = list:FindFirstChild("M" .. m.id)
			if button_ then button_.Text, button_.BackgroundColor3 = meetingRow(m) end
		end
	end
end)

-- повторяем, пока сервер не ответит: первый сигнал может прийти раньше, чем он заведёт игрока
task.spawn(function()
	while not gotState do
		remote:FireServer("ready")
		task.wait(1)
	end
end)
