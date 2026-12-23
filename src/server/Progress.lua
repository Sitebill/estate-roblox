-- Сохранение прогресса. Таймеры хранятся остатком в секундах: пока игрока нет, аренда офиса
-- не списывается и реклама не гаснет. Незаконченные звонки, заявки и показы не сохраняются.
local DataStoreService = game:GetService("DataStoreService")

local Progress = {}
local STORE = "EstateProgress_v1"
local TRIES = 3

local function attempt(action)
	local result
	for i = 1, TRIES do
		-- GetDataStore тоже бросает ошибку (место не опубликовано), поэтому внутри pcall
		local ok, value = pcall(function() return action(DataStoreService:GetDataStore(STORE)) end)
		if ok then return true, value end
		result = value
		if i < TRIES then task.wait(i) end
	end
	warn("[Estate] хранилище недоступно: " .. tostring(result))
	return false, result
end

-- ok = false значит «не смогли прочитать»: тогда сохранять нельзя, иначе затрём настоящий прогресс
function Progress.load(userId)
	return attempt(function(store) return store:GetAsync(tostring(userId)) end)
end

function Progress.save(userId, data)
	return attempt(function(store) store:SetAsync(tostring(userId), data) end)
end

local function remaining(map, t)
	local out = {}
	for key, ends in map do
		if ends > t then out[tostring(key)] = math.ceil(ends - t) end
	end
	return out
end

function Progress.snapshot(s, t)
	local staff, signed, known = {}, {}, {}
	for _, worker in s.staff do table.insert(staff, worker.name) end
	for id in s.signed do table.insert(signed, id) end
	for id in s.known do table.insert(known, id) end
	return {
		version = 1,
		money = s.money, deals = s.deals, xp = s.xp, ratingSum = s.ratingSum, ratingCount = s.ratingCount,
		owned = s.owned, signed = signed, known = known, staff = staff,
		rented = remaining(s.rented, t), ads = remaining(s.ads, t), flyers = remaining(s.flyers, t),
		rentLeft = s.office and math.max(0, math.ceil(s.office.rentAt - t)) or nil,
	}
end

return Progress
