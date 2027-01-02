-- forge: ReceiptRules 0.3.0
-- When a purchase may be confirmed to Roblox: only once it is stored. Given but
-- not stored is remembered, so a retry saves again and gives nothing twice.
local ReceiptRules = {}

-- [data] = { [purchase id] = true }: given in this session, the save failed
local unsaved = setmetatable({}, { __mode = "k" })

-- True when the purchase can be confirmed. data.purchases records what was given,
-- it is saved together with the reward. `save` returns true once it is stored.
function ReceiptRules.settle(data, purchaseId, grant, save)
	local waiting = unsaved[data]
	if data.purchases[purchaseId] then
		if not (waiting and waiting[purchaseId]) then
			return true
		end
	else
		data.purchases[purchaseId] = true
		local ok, problem = pcall(grant)
		if not ok then
			warn(`Grant of purchase {purchaseId} failed: {problem}`)
			data.purchases[purchaseId] = nil
			return false
		end
		waiting = waiting or {}
		unsaved[data] = waiting
		waiting[purchaseId] = true
	end
	if not save() then
		return false
	end
	waiting[purchaseId] = nil
	return true
end

return ReceiptRules
