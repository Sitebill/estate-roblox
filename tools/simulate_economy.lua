-- Прогон экономики на числах из Content: когда игрок доходит до уровней, офиса и сотрудников.
-- Выполняется в Studio (Edit). Игрок упрощён: sec — сколько секунд он тратит на один показ с дорогой.
local Content = require(game.ServerScriptService.Estate.Content:Clone())

local function run(seed, sec)
	local rng = Random.new(seed)
	local money, xp, office, staff, rentAt = 0, 0, false, 0, 0
	local busy, signed, marks, rented = {}, {}, {}, {}
	local playerFree, staffFree, closed, deals = 0, {}, 0, 0
	local owned = {}
	local function mark(name, t) marks[name] = marks[name] or t end
	local function level() return Content.levelOf(xp) end

	local function pick()
		local best
		for _, f in Content.Flats do
			if signed[f.id] and not rented[f.id] and not busy[f.id] and (not best or f.price > best.price) then best = f end
		end
		return best
	end
	local function canSign()
		local best
		for _, f in Content.Flats do
			if f.level <= level() and not signed[f.id] and not rented[f.id] and (not best or f.price > best.price) then best = f end
		end
		return best
	end
	local function close(f, share, t)
		local pay = f.price * Content.Commission
		if rng:NextNumber() < 0.8 then pay *= Content.OnTimeBonus end
		if rng:NextNumber() < Content.ProblemChance * 0.15 then pay *= Content.ProblemPenalty end
		money += math.floor(pay * share)
		deals += 1
		signed[f.id] = nil
		rented[f.id] = t + rng:NextInteger(table.unpack(Content.Returns))
	end

	for t = 1, 60 * 60 do
		for id, at in rented do
			if t >= at then rented[id] = nil end
		end
		if office and t >= rentAt then
			if money >= Content.Office.rent then money -= Content.Office.rent else office, staff, closed = false, 0, closed + 1 end
			rentAt = t + Content.Office.period
		end
		-- в офис собственники приходят сами
		if office and t % 32 == 0 then
			local f = canSign()
			if f then signed[f.id] = true; xp += Content.XP.sign end
		end

		if t >= playerFree then
			local f = pick()
			local new = canSign()
			local stock = 0
			for id in signed do stock += 1 end
			if new and (not f or stock < 2) then
				signed[new.id] = true; xp += Content.XP.sign
				playerFree = t + 12
			elseif f then
				playerFree = t + sec
				if rng:NextNumber() < 0.9 then close(f, 1, t); xp += Content.XP.deal else xp += Content.XP.fail end
			end
		end

		for i = 1, staff do
			if t >= (staffFree[i] or 0) then
				local f = pick()
				if f then
					staffFree[i] = t + 25 + Content.Staff.showTime + Content.Staff.rest
					if rng:NextNumber() < Content.Staff.success then close(f, 1 - Content.Staff.share, t) end
				end
			end
		end

		for l = 2, #Content.Levels do
			if level() >= l then mark("L" .. l, t) end
		end
		-- порядок покупок: кроссовки, офис, сотрудники, остальное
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
		end
	end
	marks.closed = closed
	return marks
end

local keys = { "shoes", "L2", "office", "L3", "staff1", "staff2", "L4", "staff3", "deals10", "deals20", "deals40", "money10", "money20", "money40", "closed" }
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
			local isTime = not (k:find("deals") or k:find("money") or k == "closed")
			table.insert(row, ("%s=%s%s"):format(k, isTime and ("%.1fм"):format(value / 60) or ("%.0f"):format(value),
				n[k] < 40 and ("(%d/40)"):format(n[k]) or ""))
		end
	end
	table.insert(out, table.concat(row, "  "))
end
return table.concat(out, "\n")
