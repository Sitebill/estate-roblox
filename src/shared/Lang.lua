-- Все тексты игры на двух языках. Сервер присылает ключ и числа, фразу собирает клиент на языке игрока.
-- Вставки: {имя} — как есть, {$имя} — сумма с разрядами. Значение вида "@ключ" переводится отдельно,
-- "@name:Игорь" — имя человека (в коде и сохранениях имена русские).
local Lang = {}

local ru, en = {}, {}
local function add(key, r, e)
	ru[key], en[key] = r, e
end

-- ===== Адреса =====
for id, pair in {
	f1 = { "Садовая, 3", "3 Garden St" }, f2 = { "Лесная, 7", "7 Forest St" }, f3 = { "Тихая, 5", "5 Quiet Ln" },
	f4 = { "Полевая, 8", "8 Meadow Rd" }, f5 = { "Мира, 4", "4 Peace Ave" }, f6 = { "Речная, 1", "1 River St" },
	f7 = { "Парковая, 9", "9 Park Ave" }, f8 = { "Южная, 6", "6 South St" }, f9 = { "Озёрная, 2", "2 Lake Rd" },
	f10 = { "Центральная, 2", "2 Main St" }, f11 = { "Набережная, 1", "1 Harbor Way" }, f12 = { "Бульварная, 10", "10 Boulevard" },
	s1 = { "Солнечная, 11", "11 Sunny St" }, s2 = { "Кленовая, 2", "2 Maple St" }, s3 = { "Вокзальная, 14", "14 Station Rd" },
	s4 = { "Театральная, 3", "3 Theatre Sq" },
} do
	add("flat." .. id, pair[1], pair[2])
end

local NAMES = { ["Алина"] = "Alina", ["Игорь"] = "Igor", ["Марина"] = "Marina", ["Сергей"] = "Sergey", ["Тимур"] = "Timur",
	["Ольга"] = "Olga", ["Денис"] = "Denis", ["Вика"] = "Vicky", ["Руслан"] = "Ruslan", ["Катя"] = "Kate" }
add("owner", "Собственник", "Owner")

-- ===== Уровни, реклама, покупки, неполадки =====
add("level.1.name", "Новичок", "Rookie")
add("level.2.name", "Агент", "Agent")
add("level.3.name", "Эксперт", "Expert")
add("level.4.name", "Директор", "Director")
add("level.1.unlock", "дешёвые квартиры", "cheap flats")
add("level.2.unlock", "средние квартиры, продажи и офис", "mid-range flats, sales and an office")
add("level.3.unlock", "дорогие квартиры и 2 сотрудника", "luxury flats and 2 employees")
add("level.4.unlock", "третий сотрудник", "a third employee")
add("ad.flyer", "📌 Листовки", "📌 Flyers")
add("ad.internet", "🌐 Интернет", "🌐 Online")
add("ad.billboard", "🪧 Щит", "🪧 Billboard")
add("ad.internet.text", "на полторы минуты", "lasts 1.5 min")
add("ad.billboard.text", "на три минуты, мощный", "strong, lasts 3 min")
add("shop.shoes", "👟 Кроссовки", "👟 Sneakers")
add("shop.shoes.text", "Бегать быстрее", "Run faster")
add("shop.scooter", "🛴 Самокат", "🛴 Scooter")
add("shop.scooter.text", "Ещё быстрее", "Even faster")
add("problem.tap", "💧 течёт кран", "💧 leaking tap")
add("problem.light", "💡 нет света", "💡 no power")
add("problem.trash", "🗑 мусор у двери", "🗑 trash by the door")

-- ===== Сообщения =====
add("t.levelUp", "🎓 Уровень {level}: {name}! Открыты {unlock}", "🎓 Level {level}: {name}! Unlocked {unlock}")
add("t.ownerLocked", "🔒 «С вами пока не работаю»: нужен уровень {level}", "🔒 \"Not working with you yet\": level {level} required")
add("t.signed", "🤝 Договор заключён: {flat}", "🤝 Contract signed: {flat}")
add("t.baseDone", "📒 Всю доступную базу уже обзвонили", "📒 You have called every listing you can")
add("t.noAnswer", "📞 Гудки… никто не сдаёт", "📞 Ringing… nothing this time")
add("t.foundRent", "✅ {flat}: сдают!", "✅ {flat}: for rent!")
add("t.foundSale", "✅ {flat}: продают!", "✅ {flat}: for sale!")
add("t.atDoor", "🙋 {who} ждёт у двери", "🙋 {who} is waiting at the door")
add("t.atMfc", "🙋 {who} ждёт в МФЦ", "🙋 {who} is waiting at the Registry")
add("t.rented", "🎉 Сдано! +{$pay}  {notes}", "🎉 Rented! +{$pay}  {notes}")
add("t.sold", "🎉 Продано! +{$pay}  {notes}", "🎉 Sold! +{$pay}  {notes}")
add("note.onTime", "⏱ вовремя +20%", "⏱ on time +20%")
add("note.problem", "{problem} −30%", "{problem} −30%")
add("t.mismatch", "😕 {who}: {why}", "😕 {who}: {why}")
add("why.needSale", "🔑 хочу купить, а не снять", "🔑 I want to buy, not rent")
add("why.needRent", "🔑 хочу снять, а не купить", "🔑 I want to rent, not buy")
add("why.budget", "💸 дороже бюджета", "💸 over my budget")
add("why.rooms", "🚪 нужно комнат: {rooms}", "🚪 I need {rooms} room(s)")
add("why.cat", "🐱 нельзя с котом", "🐱 no cats allowed")
add("t.thinking", "🤔 {who}: «Я ещё подумаю»", "🤔 {who}: \"I'll think about it\"")
add("t.buying", "📝 {who} покупает! Бегите в МФЦ оформлять", "📝 {who} is buying! Run to the Registry")
add("t.nobodyMfc", "Здесь пока некого оформлять", "Nobody to register here yet")
add("t.flyer", "📌 Объявление расклеено", "📌 Flyer posted")
add("t.fixed", "🔧 Исправлено!", "🔧 Fixed!")
add("t.onTheWay", "Клиент ещё в пути", "The client is still on the way")
add("t.officeClosed", "🏚 Нечем платить за офис — он закрыт", "🏚 You can't pay the rent: the office is closed")
add("t.officeLevel", "🔒 Офис — с уровня {level}", "🔒 Office unlocks at level {level}")
add("t.officeMoney", "Пока не хватает денег на офис", "Not enough money for an office yet")
add("t.officeOpen", "🏢 Офис открыт! Клиенты и собственники теперь приходят сами", "🏢 Office open! Clients and owners now come to you")
add("t.needOffice", "Сначала арендуйте офис", "Rent an office first")
add("t.staffLevel", "🔒 Сотрудники — с уровня {level}", "🔒 Employees unlock at level {level}")
add("t.staffFull", "Мест больше нет", "No more desks")
add("t.noMoney", "Пока не хватает денег", "Not enough money yet")
add("t.hired", "💼 {who} теперь работает у вас", "💼 {who} now works for you")
add("t.needLevel", "🔒 Нужен уровень {level}", "🔒 Level {level} required")
add("t.adRunning", "Эта реклама ещё работает", "This ad is still running")
add("t.adMoney", "Не хватает денег на рекламу", "Not enough money for this ad")
add("t.adStarted", "{ad} — реклама запущена!", "{ad}: ad is running!")
add("t.sortFirst", "Сначала разберите заявки", "Handle your requests first")
add("t.newRequest", "📝 Новая заявка в компьютере", "📝 New request on your computer")
add("t.noFlats", "Свободных квартир нет — найдите собственника", "No free flats: find an owner")
add("t.flatBusy", "Здесь уже назначен показ", "A showing is already booked here")
add("t.timeBusy", "На это время уже есть показ", "You already have a showing at that time")
add("t.staffBusy", "Эту квартиру уже показывает сотрудник", "Your employee is already showing this flat")
add("t.booked", "📅 Показ назначен: {flat}", "📅 Showing booked: {flat}")
add("t.bought", "{item} — куплено!", "{item}: bought!")
add("t.noSave", "⚠️ Прогресс сейчас не сохраняется", "⚠️ Progress is not being saved right now")
add("t.welcome", "💾 С возвращением! Прогресс восстановлен", "💾 Welcome back! Progress restored")
add("t.staffTakes", "💼 {who} ведёт клиента: {flat}", "💼 {who} is taking a client to {flat}")
add("t.staffDone", "💼 {who} сдал(а) {flat}: +{$pay}", "💼 {who} rented out {flat}: +{$pay}")
add("t.staffFail", "💼 {who}: клиент передумал", "💼 {who}: the client changed their mind")
add("t.officeRent", "🏢 Аренда офиса: −{$sum}", "🏢 Office rent: −{$sum}")
add("t.walkIn", "🚶 {who} пришёл в офис", "🚶 {who} walked into the office")
add("t.ownerCame", "📋 Собственник в офисе: {flat}", "📋 An owner is in the office: {flat}")
add("t.listedAgain", "🔑 Кто-то снова выставил квартиру — обзвоните базу", "🔑 A flat is back on the market: call around")
add("t.missed", "📵 Пропущенный звонок", "📵 Missed call")
add("t.gaveUp", "{who}: клиент ушёл к другому агенту", "{who} went to another agent")
add("t.noShow", "⌛ {who}: клиент не дождался вас", "⌛ {who} got tired of waiting")

-- ===== Интерфейс =====
add("ui.answer", "Ответить", "Answer")
add("ui.decline", "Сбросить", "Decline")
add("ui.noAds", "📵 Рекламы нет — не звонят", "📵 No ads, no calls")
add("ui.fewCalls", "📞 Звонят редко", "📞 Few calls")
add("ui.calls", "📞 Звонят", "📞 Calls coming")
add("ui.manyCalls", "🔥 Звонят часто", "🔥 Lots of calls")
add("ui.petsOk", "🐱 можно", "🐱 ok")
add("ui.petsNo", "🚫🐱", "🚫🐱")
add("ui.wishRent", "🔑 Снять {who}: до {budget} • комнат {rooms}{cat}", "🔑 Rent, {who}: up to {budget} • {rooms} rm{cat}")
add("ui.wishSale", "🏷 Купить {who}: до {budget} • комнат {rooms}{cat}", "🏷 Buy, {who}: up to {budget} • {rooms} rm{cat}")
add("ui.flatSale", "🏷 {flat} — {price} • комнат {rooms}", "🏷 {flat}: {price} • {rooms} rm")
add("ui.flatRent", "{flat} — {price} • комнат {rooms} • {pets}", "{flat}: {price} • {rooms} rm • {pets}")
add("ui.inSeconds", "через {n} с", "in {n}s")
add("ui.waiting", "клиент ждёт!", "client is waiting!")
add("ui.timeUp", "время пришло!", "time is up!")
add("ui.atDoor", "🙋 у двери", "🙋 at the door")
add("ui.atMfc", "🙋 в МФЦ", "🙋 at the Registry")
add("ui.byCar", "🚗 едет", "🚗 driving")
add("ui.byBus", "🚌 едет", "🚌 on the bus")
add("ui.tab.requests", "Заявки {n}", "Leads {n}")
add("ui.tab.meetings", "Показы {n}", "Visits {n}")
add("ui.tab.flats", "Квартиры {n}", "Flats {n}")
add("ui.tab.ads", "Реклама", "Ads")
add("ui.tab.career", "Карьера", "Career")
add("ui.when", "Когда показать?", "When to show it?")
add("ui.slot", "Через {n} сек", "In {n} sec")
add("ui.noFlats", "Свободных квартир нет — найдите собственника 📋", "No free flats: find an owner 📋")
add("ui.waitCall", "Ждите звонка 📞", "Wait for a call 📞")
add("ui.signFirst", "Сначала заключите договор с собственником 📋", "Sign a contract with an owner first 📋")
add("ui.signOffer", "📋 Подписать: {flat}", "📋 Sign: {flat}")
add("ui.useBooth", "Обзвоните базу в красной будке 📞 и бегите к найденным домам", "Call around from a red phone booth 📞, then run to the houses you find")
add("ui.adsHint", "Чем ярче шкала, тем чаще звонят. Реклама гаснет.", "Fuller bars mean more calls. Ads fade out.")
add("ui.adRow", "{ad} — {$price}, {text}", "{ad}: {$price}, {text}")
add("ui.lockLevel", " 🔒 ур. {level}", " 🔒 lvl {level}")
add("ui.flyersHint", "📌 Листовки — бесплатно: обегите столбы и наклейте", "📌 Flyers are free: run to the poles and post them")
add("ui.noVisits", "Показов нет", "No showings")
add("ui.xp", "Опыт {xp} / {next}. Дальше: {unlock}", "XP {xp} / {next}. Next: {unlock}")
add("ui.maxLevel", "Высший уровень", "Top level")
add("ui.level", "🎓 Уровень {level} — {name}", "🎓 Level {level}: {name}")
add("ui.officeOn", "🏢 Офис открыт. Аренда {$rent} каждые 3 мин", "🏢 Office open. Rent {$rent} every 3 min")
add("ui.officeLocked", "🔒 Офис — с уровня {level}", "🔒 Office: level {level}")
add("ui.officeBuy", "🏢 Арендовать офис — {$price} (и {$rent} за 3 мин)", "🏢 Rent an office: {$price} (then {$rent} per 3 min)")
add("ui.staffLocked", "🔒 Сотрудники — с уровня {level}", "🔒 Employees: level {level}")
add("ui.staffOffice", "💼 Сотрудникам нужен офис", "💼 Employees need an office")
add("ui.staffFull", "💼 Сотрудников {n} из {max}", "💼 Employees {n} of {max}")
add("ui.hire", "💼 Нанять сотрудника ({n}/{max}) — {$price}, берёт {share}% комиссии", "💼 Hire ({n}/{max}): {$price}, takes {share}% commission")
add("ui.owned", "✔ есть", "✔ owned")
add("ui.fix", "Починить: {problem}", "Fix: {problem}")
add("ui.show", "Показать квартиру", "Show the flat")
add("ui.doorLeft", "📍 {who} • {n} с", "📍 {who} • {n}s")
add("ui.doorWaits", "❗ {who} ждёт", "❗ {who} is waiting")
add("ui.signSold", "🔒 Продано", "🔒 Sold")
add("ui.signRented", "🔒 Сдано", "🔒 Rented")
add("ui.mine", "✅ Ваш объект\n{price}", "✅ Your listing\n{price}")
add("ui.needLevel", "Нужен уровень {level}", "Level {level} required")
add("ui.sign", "Заключить договор", "Sign contract")
add("ui.forSale", "Продам {price}", "For sale {price}")
add("ui.forRent", "Сдам {price}", "For rent {price}")
add("ui.locked", "\n🔒 уровень {level}", "\n🔒 level {level}")
add("ui.yourAgency", "🏢 Ваше агентство", "🏢 Your agency")
add("ui.officeSign", "🏢 Офис сдаётся", "🏢 Office for rent")
add("ui.mfcLeft", "📝 МФЦ • {n} с", "📝 Registry • {n}s")
add("ui.rentIn", "  •  аренда через {n} с", "  •  rent due in {n}s")
add("ui.callRent", "📞 {who} — снять\n{n} с", "📞 {who}: to rent\n{n}s")
add("ui.callSale", "📞 {who} — купить\n{n} с", "📞 {who}: to buy\n{n}s")

-- ===== Карта =====
add("map.office", "Офис", "Office")
add("map.rentOffice", "Арендовать офис", "Rent the office")
add("map.grocery", "🛒 Продукты", "🛒 Grocery")
add("map.cafe", "☕ Кафе", "☕ Cafe")
add("map.busStop", "🚌 Остановка", "🚌 Bus stop")
add("map.mfc", "🏛 МФЦ", "🏛 Registry")
add("map.mfcName", "МФЦ", "Registry")
add("map.register", "Оформить сделку", "Register the deal")
add("map.base", "📞 База", "📞 Listings")
add("map.booth", "Будка", "Phone booth")
add("map.call", "Позвонить по базе", "Call around")
add("map.pole", "Столб", "Pole")
add("map.paste", "Наклеить объявление", "Post a flyer")

local DICT = { ru = ru, en = en }

-- русский — для русских настроек Roblox, всем остальным английский
function Lang.pick(localeId)
	return string.sub(string.lower(localeId or ""), 1, 2) == "ru" and "ru" or "en"
end

function Lang.money(locale, n)
	local sep = locale == "ru" and " " or ","
	local digits = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1" .. sep):reverse()
	return (digits:gsub("^" .. sep, ""))
end

function Lang.millions(locale, n)
	local value = ("%.1f"):format(n / 1000000):gsub("%.0$", "")
	if locale == "ru" then
		return (value:gsub("%.", ",")) .. " млн"
	end
	return value .. "M"
end

function Lang.name(locale, name)
	if string.sub(name, 1, 1) == "@" then return Lang.t(locale, string.sub(name, 2)) end
	return locale == "ru" and name or NAMES[name] or name
end

local function value(locale, v)
	if type(v) == "table" then
		if v.k then return Lang.t(locale, v.k, v) end
		local parts = {}
		for _, item in v do table.insert(parts, value(locale, item)) end
		return table.concat(parts, "  ")
	end
	if type(v) == "string" then
		if string.sub(v, 1, 6) == "@name:" then return Lang.name(locale, string.sub(v, 7)) end
		if string.sub(v, 1, 1) == "@" then return Lang.t(locale, string.sub(v, 2)) end
	end
	return tostring(v)
end

function Lang.t(locale, key, args)
	local text = DICT[locale][key]
	if not text then
		warn("[Estate] нет текста: " .. tostring(key))
		return key
	end
	return (text:gsub("{(%$?)(%w+)}", function(money, name)
		local v = args and args[name]
		if v == nil then return "" end
		return money == "$" and Lang.money(locale, v) or value(locale, v)
	end))
end

return Lang
