-- The names the forge purchase core (MonetizationService) looks for. The numbers are in
-- Balance.
local Balance = require(script.Parent.Balance)

local Theme = {}

Theme.Products = {}
for _, list in { Balance.GemPacks, Balance.Boost.Options } do
	for _, one in list do
		table.insert(Theme.Products, { Kind = "product", Key = one.Key, Id = one.Id })
	end
end

-- pictures of forge, uploaded under our group
Theme.Icons = { Cart = "rbxassetid://134384700749139", Book = "rbxassetid://81867281602681",
	Coin = "rbxassetid://115772959654632" } -- Coin = our pile of notes (Art.Money)
Theme.GlowImages = { Glow = "rbxassetid://138706139914568", Rays = "rbxassetid://128297489846041" }

table.insert(Theme.Products, { Kind = "pass", Key = Balance.DoubleGems.Key, Id = Balance.DoubleGems.Id })

return Theme
