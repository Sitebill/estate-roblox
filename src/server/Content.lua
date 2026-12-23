-- Баланс и контент в одном месте: эти же числа читает симуляция tools/simulate_economy.lua.
local Content = {}

local function flat(id, name, price, rooms, pets, level, x, side, color, deal)
	-- door — точка перед входом, туда бежит игрок
	return { id = id, name = name, price = price, rooms = rooms, pets = pets, level = level, deal = deal or "rent",
		door = Vector3.new(x, 0, side * 40), color = Color3.fromRGB(table.unpack(color)) }
end

Content.Flats = {
	-- уровень 1: дешёвые
	flat("f1", "Садовая, 3", 20000, 1, false, 1, 60, -1, { 90, 140, 220 }),
	flat("f2", "Лесная, 7", 22000, 1, true, 1, 120, -1, { 90, 180, 120 }),
	flat("f3", "Тихая, 5", 24000, 1, false, 1, -60, 1, { 220, 190, 70 }),
	flat("f4", "Полевая, 8", 26000, 1, true, 1, 90, -1, { 130, 190, 200 }),
	flat("f5", "Мира, 4", 28000, 1, false, 1, 90, 1, { 200, 150, 120 }),
	-- уровень 2: средние
	flat("f6", "Речная, 1", 34000, 1, true, 2, 120, 1, { 230, 150, 70 }),
	flat("f7", "Парковая, 9", 40000, 2, true, 2, 60, 1, { 180, 110, 200 }),
	flat("f8", "Южная, 6", 44000, 2, false, 2, 150, -1, { 150, 200, 90 }),
	flat("f9", "Озёрная, 2", 48000, 2, true, 2, 150, 1, { 100, 120, 200 }),
	-- уровень 3: дорогие
	flat("f10", "Центральная, 2", 62000, 3, false, 3, -60, -1, { 220, 90, 100 }),
	flat("f11", "Набережная, 1", 70000, 3, true, 3, -100, -1, { 60, 160, 170 }),
	flat("f12", "Бульварная, 10", 80000, 3, true, 3, -100, 1, { 210, 120, 170 }),
	-- продажа: цена квартиры, а не месяц аренды
	flat("s1", "Солнечная, 11", 2400000, 1, true, 2, -30, -1, { 240, 200, 120 }, "sale"),
	flat("s2", "Кленовая, 2", 3000000, 2, false, 2, 30, -1, { 200, 130, 90 }, "sale"),
	flat("s3", "Вокзальная, 14", 4500000, 2, true, 3, 180, -1, { 120, 170, 210 }, "sale"),
	flat("s4", "Театральная, 3", 6000000, 3, true, 3, 180, 1, { 170, 130, 190 }, "sale"),
}

Content.Names = { "Алина", "Игорь", "Марина", "Сергей", "Тимур", "Ольга", "Денис", "Вика", "Руслан", "Катя" }
Content.Problems = { "💧 течёт кран", "💡 нет света", "🗑 мусор у двери" }

-- навык общения с клиентами
Content.Levels = {
	{ xp = 0, name = "Новичок", unlock = "дешёвые квартиры" },
	{ xp = 180, name = "Агент", unlock = "средние квартиры, продажи и офис" },
	{ xp = 600, name = "Эксперт", unlock = "дорогие квартиры и 2 сотрудника" },
	{ xp = 1400, name = "Директор", unlock = "третий сотрудник" },
}
Content.XP = { sign = 10, deal = 30, sale = 60, fail = 5 }

function Content.levelOf(xp)
	local level = 1
	for i, l in Content.Levels do
		if xp >= l.xp then level = i end
	end
	return level
end

-- Реклама: сила гаснет равномерно от peak до нуля за duration секунд. Нет силы — нет звонков.
Content.Ads = {
	flyer = { name = "📌 Листовки", peak = 0.2, duration = 90 }, -- бесплатно, но столб надо обежать
	internet = { name = "🌐 Интернет", text = "на полторы минуты", price = 10000, peak = 1.6, duration = 90, level = 1 },
	billboard = { name = "🪧 Щит", text = "на три минуты, мощный", price = 40000, peak = 2.4, duration = 180, level = 2 },
}
Content.AdMax = 2.5
Content.CallCharge = { 16, 24 } -- звонок, когда набралось столько «сила × секунды»

Content.Poles = {}
for i, p in { { -90, -1 }, { -45, 1 }, { 15, 1 }, { 48, -1 }, { 105, 1 }, { 165, -1 } } do
	Content.Poles[i] = Vector3.new(p[1], 0, p[2] * 15)
end

-- продажа: после показа клиент думает, потом сделку надо оформить в МФЦ
Content.MfcDoor = Vector3.new(-28, 0, 31)
Content.SaleCommission = 0.02
Content.SaleChance = 0.7
Content.PaperTime = 45
Content.SaleReturns = { 240, 360 }

-- обзвон базы: каждый звонок из будки с шансом открывает, кто что сдаёт или продаёт
Content.Booths = { Vector3.new(-14, 0, -16), Vector3.new(72, 0, 16), Vector3.new(-78, 0, -16) }
Content.CallBase = { chance = 0.35, pity = 4, cooldown = 0.6 } -- pity: после стольких неудач подряд повезёт точно

Content.SaveEvery = 60 -- автосохранение, секунды; ещё сохраняем при выходе и остановке сервера

-- деньги
Content.Commission = 0.5 -- доля месячной аренды
Content.OnTimeBonus = 1.2
Content.ProblemPenalty = 0.7
Content.ProblemChance = 0.5
Content.Returns = { 120, 210 } -- через сколько секунд сданная квартира освобождается

Content.Office = {
	level = 2, price = 80000,
	rent = 45000, period = 180, -- не хватило на аренду — офис закрывается, долгов нет
	requests = 5,
	walkIn = { 45, 65 }, -- клиент сам приходит в офис, даже без рекламы
	owner = { 25, 40 }, -- собственник сам приходит подписать договор
}

Content.Staff = {
	level = 3, price = 200000,
	share = 0.5, -- доля комиссии сотруднику; оклада нет, поэтому разориться на нём нельзя
	max = { [3] = 2, [4] = 3 },
	takeAfter = 12, -- берёт только заявки, которые игрок не тронул
	rest = 15, showTime = 4,
	success = 0.8,
}

Content.Time = {
	firstCall = 3,
	callRings = 15,
	requestLives = 120,
	slots = { 30, 60, 120 },
	comeEarly = 16, -- за столько до показа клиент выезжает
	late = 30,
	gap = 20,
}

Content.MaxRequests = 3

Content.Shop = {
	{ id = "shoes", name = "👟 Кроссовки", text = "Бегать быстрее", price = 30000 },
	{ id = "scooter", name = "🛴 Самокат", text = "Ещё быстрее", price = 150000 },
}

return Content
