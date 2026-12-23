-- Интерфейс: деньги сверху, звонок, мини-компьютер и стрелка к ближайшему показу.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Lang = require(ReplicatedStorage:WaitForChild("Lang"))
-- атрибут ForceLang у workspace позволяет проверить другой язык в Studio
local locale = Lang.pick(workspace:GetAttribute("ForceLang") or game:GetService("LocalizationService").RobloxLocaleId)
local function T(key, args) return Lang.t(locale, key, args) end
local function who(name) return Lang.name(locale, name) end
local remote = ReplicatedStorage:WaitForChild("Deal")
local map = workspace:WaitForChild("EstateMap")

local WHITE, DARK = Color3.new(1, 1, 1), Color3.fromRGB(28, 34, 46)
local BLUE, GREEN, RED, GREY = Color3.fromRGB(46, 110, 220), Color3.fromRGB(46, 160, 90), Color3.fromRGB(200, 70, 70), Color3.fromRGB(70, 78, 95)

local state = { meetings = {}, requests = {}, flats = {}, shop = {}, slots = {}, offers = {}, money = 0, deals = 0, rating = 5,
	level = 1, xp = 0, office = {}, staff = {}, ads = {}, flyers = {}, adMax = 1 }
local tab, picking, pickedFlat = "requests", nil, nil
local gotState = false

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn = "DealGui", false
gui.AutoLocalize = false -- переводим сами, автоперевод Roblox только помешает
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
local call = round(make("Frame", { Name = "Call", Visible = false, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -90),
	Size = UDim2.fromOffset(210, 120), BackgroundColor3 = DARK }, gui))
local callName = text(call, { Name = "Who", Size = UDim2.new(1, 0, 0, 62), TextSize = 20 })
button(call, { Name = "Accept", Text = T("ui.answer"), Position = UDim2.fromOffset(8, 66), Size = UDim2.fromOffset(112, 46), BackgroundColor3 = GREEN },
	function() remote:FireServer("answer", true) end)
button(call, { Name = "Decline", Text = T("ui.decline"), Position = UDim2.fromOffset(126, 66), Size = UDim2.fromOffset(76, 46), BackgroundColor3 = RED, TextSize = 15 },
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

-- объявлены до шкал рекламы: те считают силу по тем же часам, что и сервер
local serverNow = function() return workspace:GetServerTimeNow() end
local function adPower(ad, ends)
	return (ends and ad.peak or 0) * math.clamp(((ends or 0) - serverNow()) / (ad.duration or 1), 0, 1)
end

local refresh -- render объявлен ниже
local adPanel = round(button(gui, { Name = "Ads", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 96),
	Size = UDim2.fromOffset(230, 112), BackgroundColor3 = DARK, BackgroundTransparency = 0.15 }, function()
	tab, picking, pickedFlat = "ads", nil, nil
	laptop.Visible = true
	refresh()
end))
local adTitle = text(adPanel, { Name = "Title", Position = UDim2.fromOffset(8, 2), Size = UDim2.new(1, -16, 0, 26), TextSize = 16 })
local bars = {}
for i, item in { { "flyer", T("ad.flyer") }, { "internet", T("ad.internet") }, { "billboard", T("ad.billboard") } } do
	local y = 2 + i * 26
	text(adPanel, { Position = UDim2.fromOffset(8, y), Size = UDim2.fromOffset(92, 22), Text = item[2], TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left })
	local back = round(make("Frame", { Position = UDim2.fromOffset(102, y + 4), Size = UDim2.fromOffset(118, 14), BackgroundColor3 = GREY, BorderSizePixel = 0 }, adPanel))
	bars[item[1]] = round(make("Frame", { Name = "Fill_" .. item[1], Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, back))
end

local function setBar(id, share)
	local bar = bars[id]
	bar.Visible = share > 0.01
	bar.Size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
	bar.BackgroundColor3 = share > 0.6 and GREEN or share > 0.3 and Color3.fromRGB(230, 170, 0) or RED
end

local function totalPower()
	local flyers = 0
	for _, ends in state.flyers do flyers += adPower(state.flyer, ends) end
	local total = flyers
	for id, ad in state.ads do
		local power = adPower(ad, ad.ends)
		setBar(id, power / ad.peak)
		total += power
	end
	setBar("flyer", state.flyer and flyers / (state.flyer.peak * #state.flyers) or 0)
	return math.min(total, state.adMax)
end

local function updateAds()
	local power = totalPower()
	adTitle.Text = T(power < 0.05 and "ui.noAds" or power < 0.5 and "ui.fewCalls" or power < 1.2 and "ui.calls" or "ui.manyCalls")
	adTitle.TextColor3 = power < 0.05 and Color3.fromRGB(255, 130, 110) or WHITE
	return power
end

local order = 0
local function row(label, color, onClick, name)
	order += 1
	local props = { Name = name or "Row", Text = label, Size = UDim2.new(1, -8, 0, 52), BackgroundColor3 = color, LayoutOrder = order }
	return button(list, props, onClick or function() end)
end

local function petIcon(pets) return T(pets and "ui.petsOk" or "ui.petsNo") end

local function money(n) return Lang.money(locale, n) end

local function priceText(f)
	if f.deal == "sale" then return Lang.millions(locale, f.price) end
	return money(f.price) .. (locale == "ru" and "/мес" or "/mo")
end

local function wishText(r)
	local budget = r.deal == "sale" and priceText({ deal = "sale", price = r.budget }) or money(r.budget)
	return T(r.deal == "sale" and "ui.wishSale" or "ui.wishRent",
		{ who = who(r.name), budget = budget, rooms = r.rooms, cat = r.pet and " • 🐱" or "" })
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
	if f.deal == "sale" then
		return T("ui.flatSale", { flat = "@flat." .. f.id, price = priceText(f), rooms = f.rooms })
	end
	return T("ui.flatRent", { flat = "@flat." .. f.id, price = priceText(f), rooms = f.rooms, pets = petIcon(f.pets) })
end

local function meetingRow(m)
	local left = math.floor(m.at - workspace:GetServerTimeNow())
	local when = left >= 0 and T("ui.inSeconds", { n = left }) or T(m.here and "ui.waiting" or "ui.timeUp")
	local how = m.here and T(m.paper and "ui.atMfc" or "ui.atDoor") or m.coming and T(m.byCar and "ui.byCar" or "ui.byBus") or (m.byCar and "🚗" or "🚌")
	return ("%s%s • %s • %s • %s%s"):format(m.paper and "📝 " or "", T("flat." .. m.flat), who(m.name), how, when, m.problem and (" • " .. T("problem." .. m.problem)) or ""),
		left >= 0 and BLUE or RED
end

local render
local function renderTabs()
	for _, c in tabs:GetChildren() do
		if c:IsA("GuiButton") then c:Destroy() end
	end
	local items = {
		{ "requests", T("ui.tab.requests", { n = #state.requests }) },
		{ "meetings", T("ui.tab.meetings", { n = #state.meetings }) },
		{ "flats", T("ui.tab.flats", { n = signedCount() }) },
		{ "ads", T("ui.tab.ads") },
		{ "career", T("ui.tab.career") },
	}
	for i, item in items do
		button(tabs, { Name = item[1], Text = item[2], Size = UDim2.new(0.2, -5, 1, 0), LayoutOrder = i, TextSize = 13,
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
		row(wishText(request), DARK)
		if pickedFlat then
			row(T("ui.when"), DARK)
			for _, delay in state.slots do
				row(T("ui.slot", { n = delay }), GREEN, function()
					remote:FireServer("book", request.id, pickedFlat, delay)
					tab, picking, pickedFlat = "meetings", nil, nil
					laptop.Visible = false
				end, "Slot" .. delay)
			end
		else
			if signedCount() == 0 then row(T("ui.noFlats"), DARK) end
			for _, f in state.flats do
				if f.status == "signed" and f.deal == request.deal then
					row(flatText(f), BLUE, function()
						pickedFlat = f.id
						render()
					end, f.id)
				end
			end
		end
	elseif tab == "requests" then
		if #state.requests == 0 then row(T(signedCount() > 0 and "ui.waitCall" or "ui.signFirst"), DARK) end
		for _, r in state.requests do
			row(wishText(r), BLUE, function()
				picking, pickedFlat = r.id, nil
				render()
			end, "Request")
		end
	elseif tab == "flats" then
		for _, id in state.offers do
			local f = flatById(id)
			row(T("ui.signOffer", { flat = flatText(f) }), GREEN, function() remote:FireServer("sign_offer", id) end, "Offer")
		end
		local any = false
		for _, f in state.flats do
			if f.status == "signed" then
				any = true
				row(flatText(f), BLUE, nil, f.id)
			end
		end
		if not any then row(T("ui.useBooth"), DARK) end
	elseif tab == "ads" then
		row(T("ui.adsHint"), DARK)
		for _, id in { "internet", "billboard" } do
			local ad = state.ads[id]
			if ad then
				local locked = state.level < ad.level
				row(T("ui.adRow", { ad = "@ad." .. id, price = ad.price, text = "@ad." .. id .. ".text" }) .. (locked and T("ui.lockLevel", { level = ad.level }) or ""),
					(locked or state.money < ad.price) and GREY or GREEN, function() remote:FireServer("advertise", id) end, id)
			end
		end
		row(T("ui.flyersHint"), DARK)
	elseif tab == "meetings" then
		if #state.meetings == 0 then row(T("ui.noVisits"), DARK) end
		for _, m in state.meetings do
			local text_, color = meetingRow(m)
			row(text_, color, nil, "M" .. m.id)
		end
	else
		local next_ = state.nextXp and T("ui.xp", { xp = state.xp, next = state.nextXp, unlock = "@level." .. (state.level + 1) .. ".unlock" }) or T("ui.maxLevel")
		row(T("ui.level", { level = state.level, name = "@level." .. state.level .. ".name" }) .. "\n" .. next_, DARK)

		local office, staff = state.office, state.staff
		if office.open then
			row(T("ui.officeOn", { rent = office.rent }), GREY, nil, "Office")
		elseif state.level < (office.level or 2) then
			row(T("ui.officeLocked", { level = office.level }), GREY, nil, "Office")
		else
			row(T("ui.officeBuy", { price = office.price, rent = office.rent }), GREEN,
				function() remote:FireServer("office") end, "Office")
		end
		if state.level < (staff.level or 3) then
			row(T("ui.staffLocked", { level = staff.level }), GREY, nil, "Hire")
		elseif not office.open then
			row(T("ui.staffOffice"), GREY, nil, "Hire")
		elseif staff.count >= staff.max then
			row(T("ui.staffFull", { n = staff.count, max = staff.max }), GREY, nil, "Hire")
		else
			row(T("ui.hire", { n = staff.count, max = staff.max, price = staff.price, share = math.floor(staff.share * 100) }),
				GREEN, function() remote:FireServer("hire") end, "Hire")
		end
		for _, item in state.shop do
			row(("%s — %s • %s"):format(T("shop." .. item.id), T("shop." .. item.id .. ".text"), item.owned and T("ui.owned") or money(item.price)), item.owned and GREY or GREEN, function()
				remote:FireServer("buy", item.id)
			end, item.id)
		end
	end
end

refresh = render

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
				BackgroundColor3 = Color3.fromRGB(230, 170, 0), Text = model:GetAttribute("ClientIcon") .. " " .. who(model:GetAttribute("ClientName")) }))
		elseif not mine and mark then
			mark:Destroy()
		end
	end
end

-- свой объект светится: заметно через весь город
local function glow(house, on)
	if not house then return end
	local light = house:FindFirstChild("Glow")
	if on and not light then
		make("Highlight", { Name = "Glow", FillColor = Color3.fromRGB(70, 255, 130), FillTransparency = 0.55,
			OutlineColor = Color3.fromRGB(150, 255, 180), DepthMode = Enum.HighlightDepthMode.AlwaysOnTop }, house)
	elseif not on and light then
		light:Destroy()
	end
end

-- собственник у двери тоже выдаёт, что квартира на рынке, — прячем его до обзвона
local function showOwner(id, visible)
	local owner = workspace:FindFirstChild("Owner_" .. id)
	if not owner then return end
	for _, p in owner:GetDescendants() do
		if p:IsA("BasePart") then p.LocalTransparencyModifier = visible and 0 or 1 end
	end
end

local function updateWorld()
	markClients()
	local nearest
	for _, m in state.meetings do
		if not nearest or m.at < nearest.at then nearest = m end
	end
	local paper
	for _, m in state.meetings do
		if m.paper and (not paper or m.at < paper.at) then paper = m end
	end
	for _, door in map:GetChildren() do
		local prompt = door:FindFirstChildOfClass("ProximityPrompt")
		local flat = prompt and flatById(prompt:GetAttribute("Flat"))
		if flat then
			local meeting
			for _, m in state.meetings do
				if m.flat == flat.id and not m.paper then meeting = m end
			end
			local locked = flat.level > state.level
			local mine = flat.status == "signed"
			local known = flat.status == "free" and flat.known
			local label = door.Marker.Label
			-- чужой рынок виден только после обзвона, свои объекты и показы — всегда и издалека
			door.Marker.Enabled = meeting ~= nil or mine or known or flat.status == "rented"
			door.Marker.MaxDistance = (meeting or mine) and 2000 or flat.status == "rented" and 70 or 400
			prompt.Enabled = meeting ~= nil or known
			glow(map:FindFirstChild("House_" .. flat.id), mine)
			showOwner(flat.id, mine or known)
			prompt.HoldDuration = meeting and 1 or 2
			label.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
			if meeting then
				prompt.ActionText = meeting.problem and T("ui.fix", { problem = "@problem." .. meeting.problem }) or T("ui.show")
				local left = math.floor(meeting.at - serverNow())
				label.Text = left >= 0 and T("ui.doorLeft", { who = who(meeting.name), n = left }) or T("ui.doorWaits", { who = who(meeting.name) })
				if nearest and meeting.id == nearest.id then beamEnd.WorldPosition = door.Position end
			elseif flat.status == "rented" then
				label.Text = T(flat.deal == "sale" and "ui.signSold" or "ui.signRented")
				label.BackgroundColor3 = Color3.fromRGB(90, 90, 100)
			elseif flat.status == "signed" then
				label.Text = T("ui.mine", { price = priceText(flat) })
				label.BackgroundColor3 = Color3.fromRGB(35, 120, 70)
			else
				prompt.ActionText = locked and T("ui.needLevel", { level = flat.level }) or T("ui.sign")
				label.Text = T(flat.deal == "sale" and "ui.forSale" or "ui.forRent", { price = priceText(flat) })
					.. (locked and T("ui.locked", { level = flat.level }) or "")
				label.BackgroundColor3 = locked and Color3.fromRGB(90, 90, 100)
					or flat.deal == "sale" and Color3.fromRGB(130, 70, 190) or Color3.fromRGB(190, 60, 50)
			end
		end
	end

	local officeDoor = map:FindFirstChild("OfficeDoor")
	if officeDoor then
		officeDoor.ProximityPrompt.Enabled = not state.office.open
		officeDoor.Sign.Label.Text = state.office.open and T("ui.yourAgency")
			or T("ui.officeSign") .. (state.level < (state.office.level or 2) and T("ui.lockLevel", { level = state.office.level or 2 }) or "")
	end

	local mfcDoor = map:FindFirstChild("MfcDoor")
	if mfcDoor then
		mfcDoor.ProximityPrompt.Enabled = paper ~= nil
		mfcDoor.Sign.AlwaysOnTop = paper ~= nil
		mfcDoor.Sign.MaxDistance = paper and 1000 or 200
		mfcDoor.Sign.Label.Text = paper and T("ui.mfcLeft", { n = math.max(0, math.floor(paper.at - serverNow())) }) or T("map.mfc")
		if paper and nearest and paper.id == nearest.id then beamEnd.WorldPosition = mfcDoor.Position end
	end

	-- объявление видно только тому, кто его наклеил
	for i, ends in state.flyers do
		local paperPart, pole = map:FindFirstChild("Paper_" .. i), map:FindFirstChild("AdPole_" .. i)
		if paperPart and pole then
			local share = state.flyer and adPower(state.flyer, ends) / state.flyer.peak or 0
			paperPart.Transparency = share > 0 and 0.8 * (1 - share) or 1
			pole.ProximityPrompt.Enabled = share <= 0
			pole.Sign.Enabled = share <= 0
		end
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	-- луч: сначала к собственнику, потом к свободному столбу, пока не звонят
	local guide = false
	if gotState and root and not nearest then
		local target
		if signedCount() == 0 then
			-- сначала к найденной квартире, а пока базу не обзвонили — к будке
			local best = math.huge
			for _, door in map:GetChildren() do
				local prompt = door:FindFirstChildOfClass("ProximityPrompt")
				local flat = prompt and flatById(prompt:GetAttribute("Flat"))
				local gap = flat and flat.status == "free" and flat.known and (door.Position - root.Position).Magnitude
				if gap and gap < best then best, target = gap, door.Position end
			end
			if not target then
				for _, booth in map:GetChildren() do
					local gap = booth.Name:match("^Booth_%d") and (booth.Position - root.Position).Magnitude
					if gap and gap < best then best, target = gap, booth.Position end
				end
			end
		elseif #state.requests == 0 and not state.call and totalPower() < 0.05 then
			local best = math.huge
			for i, ends in state.flyers do
				local pole = map:FindFirstChild("AdPole_" .. i)
				local gap = pole and ends < serverNow() and (pole.Position - root.Position).Magnitude
				if gap and gap < best then best, target = gap, pole.Position end
			end
		end
		if target then guide, beamEnd.WorldPosition = true, target end
	end
	beam.Attachment0 = root and root:FindFirstChild("RootAttachment")
	beam.Enabled = (nearest ~= nil or guide) and beam.Attachment0 ~= nil
end

local function updateHud()
	local xp = state.nextXp and ("%d/%d"):format(state.xp, state.nextXp) or tostring(state.xp)
	local rent = ""
	if state.office.open then
		rent = T("ui.rentIn", { n = math.max(0, math.floor(state.office.rentAt - serverNow())) })
	end
	hud.Text = ("💰 %s    ⭐ %s    🤝 %d\n🎓 %d. %s  %s%s"):format(
		money(state.money), tostring(state.rating), state.deals, state.level, T("level." .. state.level .. ".name"), xp, rent)
	openButton.Text = #state.requests > 0 and ("💻 " .. #state.requests) or "💻"
	call.Visible = state.call ~= nil
	if state.call then
		local left = math.max(0, math.floor(state.call.ends - workspace:GetServerTimeNow()))
		callName.Text = T(state.call.deal == "sale" and "ui.callSale" or "ui.callRent", { who = who(state.call.name), n = left })
	end
end

local function localize(o)
	local key = o:GetAttribute("L")
	if not key then return end
	if o:IsA("ProximityPrompt") then
		o.AutoLocalize = false
		o.ActionText, o.ObjectText = T(key), T(o:GetAttribute("LO"))
	else
		o.Text = T(key)
	end
end
for _, o in map:GetDescendants() do localize(o) end
map.DescendantAdded:Connect(localize)

local toastId = 0
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "state" then
		state, gotState = data, true
		updateHud()
		updateAds()
		updateWorld()
		render()
	elseif kind == "toast" then
		toastId += 1
		local mine = toastId
		toasts.Text = T(data.key, data.args)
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
	updateAds()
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
