-- forge: MonetizationService 0.4.1
-- Developer products: the receipt is processed once per purchase id.
-- Gamepasses are handled by PassService. Server only. Also tells the client whether
-- paid random items may be shown (PolicyService), see join.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require(ReplicatedStorage.Shared.Theme)
local DataService = require(script.Parent.DataService)
local TelemetryService = require(script.Parent.TelemetryService)
local ReceiptRules = require(script.Parent.ReceiptRules)

local MonetizationService = {}
-- the longest a receipt waits for the join to finish; over DataService.LOCK_WAIT
MonetizationService.READY_WAIT = 200

-- Product key -> what the buyer gets, filled by the game's product service.
local grants = {}

-- [player] = true once the game has finished its join (MonetizationService.ready)
local ready = setmetatable({}, { __mode = "k" })

-- What the receipt code talks to. Tests replace them with stand-ins (useDeps).
local deps = {
	-- Holds a receipt back until the join is over: a reward given in the middle of it
	-- could be handled twice (e.g. queued by the reward and again by the join).
	wait = function(player)
		local started = os.clock()
		while not ready[player] and player.Parent == Players and os.clock() - started < MonetizationService.READY_WAIT do
			task.wait(0.2)
		end
	end,
	getPlayer = function(userId)
		return Players:GetPlayerByUserId(userId)
	end,
	getData = function(player)
		return DataService.get(player)
	end,
	save = function(player)
		return DataService.save(player)
	end,
	telemetry = TelemetryService,
	products = Theme.Products,
	getPolicy = function(player)
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end,
	prompt = function(player, productId)
		MarketplaceService:PromptProductPurchase(player, productId)
	end,
	clock = os.clock,
}

-- Only for tests: { wait, getPlayer, getData, save, telemetry, products, getPolicy, prompt, clock }.
function MonetizationService.useDeps(replacements)
	for name, value in replacements do
		deps[name] = value
	end
end

-- The game calls this when the player is fully joined (data loaded and every service
-- has set him up). Until then his receipts wait.
function MonetizationService.ready(player)
	ready[player] = true
end

function MonetizationService.register(key, grant)
	grants[key] = grant
end

local function processReceipt(info)
	local player = deps.getPlayer(info.PlayerId)
	if player then
		deps.wait(player)
	end
	local data = player and deps.getData(player)
	if not data then
		-- Roblox asks again when the player is back and their data is loaded.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local purchaseId = tostring(info.PurchaseId)
	local bought = nil
	for _, product in deps.products do
		if product.Kind == "product" and product.Id == info.ProductId and grants[product.Key] then
			bought = product
		end
	end
	if not bought and not data.purchases[purchaseId] then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	-- The reward and the purchase id live in the same data, so they save together.
	local stored = ReceiptRules.settle(data, purchaseId, function()
		grants[bought.Key](player)
		deps.telemetry.custom(player, "Purchase", 1, { key = bought.Key })
	end, function()
		return deps.save(player)
	end)
	return stored and Enum.ProductPurchaseDecision.PurchaseGranted
		or Enum.ProductPurchaseDecision.NotProcessedYet
end

MonetizationService.processReceipt = processReceipt

-- Where paid random items are restricted, the shop does not show them. Hidden
-- also when the question cannot be answered. Call when the player has joined.
function MonetizationService.join(player)
	local ok, info = pcall(deps.getPolicy, player)
	if not ok then
		warn(`Policy check failed: {info}`)
	end
	player:SetAttribute("PaidRandomAllowed", ok and not info.ArePaidRandomItemsRestricted)
end

-- Paid random items are offered only where PolicyService allows them. A receipt that
-- arrives anyway is still granted (processReceipt): the player has paid.
function MonetizationService.canBuy(player, product)
	if product.Random and player:GetAttribute("PaidRandomAllowed") ~= true then
		return false
	end
	return true
end

local COOLDOWN = 0.5
local lastAsk = {}

-- The client asks the server to prompt a random product (it cannot be trusted to
-- check the policy itself). Only a string naming a product passes.
function MonetizationService.handleBuy(player, key)
	if type(key) ~= "string" then
		return false
	end
	local now = deps.clock()
	if lastAsk[player] and now - lastAsk[player] < COOLDOWN then
		return false
	end
	lastAsk[player] = now
	for _, product in deps.products do
		if product.Kind == "product" and product.Key == key and product.Id ~= 0 then
			if not MonetizationService.canBuy(player, product) then
				return false
			end
			deps.prompt(player, product.Id)
			return true
		end
	end
	return false
end

function MonetizationService.start()
	MarketplaceService.ProcessReceipt = processReceipt
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyProduct")
	remote.OnServerEvent:Connect(MonetizationService.handleBuy)
	Players.PlayerRemoving:Connect(function(player)
		lastAsk[player] = nil
	end)
	-- only for the measuring, the reward comes through the receipt
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		local player = Players:GetPlayerByUserId(userId)
		for _, product in deps.products do
			if player and product.Kind == "product" and product.Id == productId then
				deps.telemetry.custom(player, "ProductPrompt", 1, { key = product.Key, bought = purchased })
			end
		end
	end)
end

return MonetizationService
