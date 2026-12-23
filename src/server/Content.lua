-- Баланс и контент. Тексты намеренно короткие: игра казуальная, читать почти нечего.
local Content = {}

-- door — точка перед входом, туда бежит игрок
Content.Flats = {
	{ id = "f1", name = "Садовая, 3", price = 30000, rooms = 1, pets = false, door = Vector3.new(60, 0, -40), color = Color3.fromRGB(90, 140, 220) },
	{ id = "f2", name = "Лесная, 7", price = 34000, rooms = 1, pets = true, door = Vector3.new(120, 0, -40), color = Color3.fromRGB(90, 180, 120) },
	{ id = "f3", name = "Речная, 1", price = 42000, rooms = 2, pets = false, door = Vector3.new(120, 0, 40), color = Color3.fromRGB(230, 150, 70) },
	{ id = "f4", name = "Парковая, 9", price = 48000, rooms = 2, pets = true, door = Vector3.new(60, 0, 40), color = Color3.fromRGB(180, 110, 200) },
	{ id = "f5", name = "Центральная, 2", price = 55000, rooms = 3, pets = false, door = Vector3.new(-60, 0, -40), color = Color3.fromRGB(220, 90, 100) },
	{ id = "f6", name = "Тихая, 5", price = 62000, rooms = 3, pets = true, door = Vector3.new(-60, 0, 40), color = Color3.fromRGB(220, 190, 70) },
}

Content.Names = { "Алина", "Игорь", "Марина", "Сергей", "Тимур", "Ольга", "Денис", "Вика", "Руслан", "Катя" }

Content.Problems = { "💧 течёт кран", "💡 нет света", "🗑 мусор у двери" }

-- секунды
Content.Time = {
	firstCall = 3,
	callEvery = { 14, 24 },
	callRings = 15,
	requestLives = 120,
	slots = { 30, 60, 120 }, -- через сколько назначить показ
	comeEarly = 10, -- клиент подходит к двери раньше назначенного
	late = 30, -- столько ждёт после назначенного
	gap = 20, -- минимальный промежуток между показами
}

Content.MaxRequests = 3
Content.ProblemChance = 0.5

Content.Shop = {
	{ id = "shoes", name = "👟 Кроссовки", text = "Бегать быстрее", price = 40000 },
	{ id = "scooter", name = "🛴 Самокат", text = "Ещё быстрее", price = 120000 },
	{ id = "ads", name = "📣 Реклама", text = "Звонки чаще", price = 80000 },
}

return Content
