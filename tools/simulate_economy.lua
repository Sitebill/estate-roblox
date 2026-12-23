-- Прогон экономики на числах из Content: реклама, аренда, продажи, офис, сотрудники.
-- Выполняется в Studio (Edit). Игрок упрощён: sec — сколько секунд он тратит на один показ с дорогой,
-- листовка — 8 секунд на столб, клиенты не теряются, кроме как по терпению.
local Content = require(game.ServerScriptService.Estate.Content:Clone())
local Ads = Content.Ads

local function run(seed, sec)
	local rng = Random.new(seed)
	local money, xp, office, staff, rentAt = 0, 0, false, 0, 0
	local known, signed, rented, ads, flyers, queue, owned, staffFree = {}, {}, {}, {}, {}, {}, {}, {}
	local marks = {}
	local free, charge, need = 0, 0, 6
	local spent, earned, deals, sales, closed, dry = 0, 0, 0, 0, 0, 0
	local function mark(name, t) marks[name] = marks[name] or t end
	local function level() return Content.levelOf(xp) end
	local function pay(sum) money += sum earned += sum end

	local function left(ad, ends, t) return ends and ad.peak * math.clamp((ends - t) / ad.duration, 0, 1) or 0 end
	local function power(t)
		local p = left(Ads.internet, ads.internet, t) + left(Ads.billboard, ads.billboard, t)
		for _, ends in flyers do p += left(Ads.flyer, ends, t) end
		return math.min(p, Content.AdMax)
	end
	local function canSign(hidden)
		local best
		for _, f in Content.Flats do
			if f.level <= level() and not signed[f.id] and not rented[f.id] and (hidden or known[f.id]) and (not best or f.level > best.level) then best = f end
		end
		return best
	end
	local function available(deal)
		local list = {}
		for _, f in Content.Flats do
			if signed[f.id] and not rented[f.id] and (not deal or f.deal == deal) then table.insert(list, f) end
		end
		return list
	end
	local function rentOut(f, t)
		signed[f.id], known[f.id] = nil, nil
		rented[f.id] = t + rng:NextInteger(table.unpack(f.deal == "sale" and Content.SaleReturns or Content.Returns))
		deals += 1
	end

	for t = 1, 60 * 60 do
		for id, at in rented do
			if t >= at then rented[id] = nil end
		end
		if office and t >= rentAt then
			if money >= Content.Office.rent then money -= Content.Office.rent else office, staff, closed = false, 0, closed + 1 end
			rentAt = t + Content.Office.period
		end
		if office and t % 32 == 0 then
			local f = canSign(true)
			if f then signed[f.id] = true; xp += Content.XP.sign end
		end

		local p = power(t)
		if p < 0.05 then dry += 1 end
		if #available() > 0 and #queue < (office and Content.Office.requests or Content.MaxRequests) then
			charge += p
			if charge >= need then
				charge, need = 0, rng:NextInteger(table.unpack(Content.CallCharge))
				local list = available()
				table.insert(queue, { deal = list[rng:NextInteger(1, #list)].deal, at = t })
			end
		end
		if office and t % 55 == 0 and #available() > 0 and #queue < Content.Office.requests then
			local list = available()
			table.insert(queue, { deal = list[rng:NextInteger(1, #list)].deal, at = t })
		end
		while queue[1] and t - queue[1].at > Content.Time.requestLives do table.remove(queue, 1) end

		if t >= free then
			local index, flat
			for i, request in queue do
				local list = available(request.deal)
				if #list > 0 then index, flat = i, list[#list] break end
			end
			local new = canSign()
			-- платная реклама, когда прежняя почти погасла
			for _, id in { "billboard", "internet" } do
				local ad = Ads[id]
				if level() >= ad.level and money >= ad.price * 1.5 and p < 0.6 then
					money -= ad.price
					spent += ad.price
					ads[id] = t + ad.duration
					break
				end
			end
			local pole
			for i = 1, #Content.Poles do
				if not pole and (not flyers[i] or flyers[i] <= t) then pole = i end
			end
			if new and #available() < 3 then
				signed[new.id] = true; xp += Content.XP.sign
				free = t + 12
			elseif not new and #available() < 3 and canSign(true) then
				-- обзвон базы: дойти до будки и в среднем три звонка
				known[canSign(true).id] = true
				free = t + 9
			elseif flat then
				table.remove(queue, index)
				free = t + (flat.deal == "sale" and sec * 2 or sec)
				if flat.deal == "rent" then
					pay(math.floor(flat.price * Content.Commission * (rng:NextNumber() < 0.8 and Content.OnTimeBonus or 1)))
					rentOut(flat, t); xp += Content.XP.deal
				elseif rng:NextNumber() < Content.SaleChance then
					pay(math.floor(flat.price * Content.SaleCommission))
					rentOut(flat, t); xp += Content.XP.sale; sales += 1
				else
					xp += Content.XP.fail
				end
			elseif pole and p < 0.8 and #available() > 0 then
				flyers[pole] = t + Ads.flyer.duration
				free = t + 8
			end
		end

		for i = 1, staff do
			if t >= (staffFree[i] or 0) and queue[1] and queue[1].deal == "rent" and t - queue[1].at >= Content.Staff.takeAfter then
				local list = available("rent")
				if #list > 0 then
					table.remove(queue, 1)
					staffFree[i] = t + 25 + Content.Staff.showTime + Content.Staff.rest
					if rng:NextNumber() < Content.Staff.success then
						pay(math.floor(list[1].price * Content.Commission * (1 - Content.Staff.share)))
						rentOut(list[1], t)
					end
				end
			end
		end

		for l = 2, #Content.Levels do
			if level() >= l then mark("L" .. l, t) end
		end
		if sales > 0 then mark("sale1", t) end
		local function buy(price, reserve)
			if money >= price + (reserve or 0) then money -= price return true end
			return false
		end
		if not owned.shoes and buy(Content.Shop[1].price) then owned.shoes = true; mark("shoes", t) end
		if not office and level() >= Content.Office.level and buy(Content.Office.price, Content.Office.rent) then
			office, rentAt = true, t + Content.Office.period; mark("office", t)
		end
		if office and staff < (Content.Staff.max[level()] or 0) and buy(Content.Staff.price, Content.Office.rent) then
			staff += 1; mark("staff" .. staff, t)
		end
		if t == 600 or t == 1200 or t == 2400 then
			marks["money" .. t / 60] = money
			marks["deals" .. t / 60] = deals
			marks["adShare" .. t / 60] = earned > 0 and math.floor(spent / earned * 100) or 0
		end
	end
	marks.closed, marks.dry = closed, math.floor(dry / 36)
	return marks
end

local keys = { "shoes", "L2", "sale1", "office", "L3", "staff1", "L4", "deals10", "deals20", "money10", "money20", "money40", "adShare10", "adShare40", "dry", "closed" }
local out = {}
for _, profile in { { "быстрый", 30 }, { "средний", 45 }, { "медленный", 75 } } do
	local sum, n = {}, {}
	for seed = 1, 40 do
		for k, v in run(seed, profile[2]) do
			sum[k] = (sum[k] or 0) + v
			n[k] = (n[k] or 0) + 1
		end
	end
	local row = { profile[1] }
	for _, k in keys do
		if sum[k] then
			local value = sum[k] / n[k]
			local isTime = not (k:find("deals") or k:find("money") or k:find("adShare") or k == "closed" or k == "dry")
			table.insert(row, ("%s=%s%s"):format(k, isTime and ("%.1fм"):format(value / 60) or ("%.0f"):format(value),
				n[k] < 40 and ("(%d/40)"):format(n[k]) or ""))
		end
	end
	table.insert(out, table.concat(row, "  "))
end
return table.concat(out, "\n")
