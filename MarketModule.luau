local MarketModule = {}

local function PickEvents(t, _a, _b)
	return
		_a
		and (_a > 0
			and -math.random(_a)
			or _a < 0
			and (select(2, next(t, _b)) >= -_a
				and next(t, _b)
				or PickEvents(t, _a + select(2, next(t, _b)), next(t, _b)))
			or (next(t, _b)
				and select(2, next(t, _b)) + PickEvents(t, 0, next(t, _b))
				or 0))
		or PickEvents(t, PickEvents(t, PickEvents(t, 0)))
end

local function SellPrice()
	local Boost_Modifier = {
		Accident = 0.1;
		Surplus = 1.1;
		Decline = 0.9;
		Nothing = 1;
		Boom = 2
	}
	return 100 * Boost_Modifier[PickEvents({Accident = 5, Surplus = 20, Decline = 20, Nothing = 35, Boom = 5})]
end

-- Bid Class
local Bid = {}
local Bids = {} --used for collecting bid classes
Bid.__index = Bid

function Bid:New(Bidder, Demand, AskingPrice)
	local self = setmetatable({}, Bid)
	self.Bidder = Bidder
	self.Demand = Demand or 0
	self.AskingPrice = AskingPrice or 0
	return self
end

function Bid:Resolve(RGO_OP: {}, Successful_Bid: {})
	if RGO_OP.Supply - self.Demand > 0 then
		RGO_OP.Supply -= self.Demand
		RGO_OP.RGO_Fund += self.Demand*self.AskingPrice
		self.Bidder.Resource += self.Demand
		self.Bidder.Capital -= self.Demand * self.AskingPrice
		-- Remove bid from company's bid list
		local bidIndex = table.find(self.Bidder.Bids, self)
		if bidIndex then
			table.remove(self.Bidder.Bids, bidIndex)
		end
		table.insert(Successful_Bid, self)
		-- Remove from global bids list
		local globalBidIndex = table.find(Bids, self)
		if globalBidIndex then
			table.remove(Bids, globalBidIndex)
		end
	elseif RGO_OP.Supply < self.Demand then
		self.Demand -= RGO_OP.Supply
		RGO_OP.RGO_Fund += self.Demand*self.AskingPrice
		self.Bidder.Resource += RGO_OP.Supply
		self.Bidder.Capital -= RGO_OP.Supply * self.AskingPrice
		local Part_Success_Bid = Bid:New(self.Bidder, RGO_OP.Supply, self.AskingPrice)
		table.insert(Successful_Bid, Part_Success_Bid)
		RGO_OP.Supply = 0
	end
end

-- Company Class
local Company = {}
Company.__index = Company

local AllCompanies = {}
local Bankrupt_Companies = {}
local Bankrupt_Collector = {}
local UsedNameNumStr = {}

local function GetUniquenumstr()
	local UniqueID = math.random(0, 99999)
	if not table.find(UsedNameNumStr, UniqueID) then
		table.insert(UsedNameNumStr, UniqueID)
		return tostring(UniqueID)
	else
		return GetUniquenumstr()
	end
end

function Company:New(Name, Attitude, Capital)
	local self = setmetatable({}, Company)

	self.Name = Name or "Company_" .. GetUniquenumstr()
	self.Bids = {}
	self.Attitude = Attitude or "Normal"
	self.Resource = 0
	self.ConditionTimers = {
		SatiatedFor = 0, 
		StepsSinceLastPurchase = 0
	}
	self.Capital = Capital or 1000
	self.ProductionLevel = 1
	self.FinishedProduct = 0
	self.Foundation = 0

	table.insert(AllCompanies, self)
	return self
end

function Company:Refine()
	if self.Resource >= 50 then
		self.Resource -= 50
		self.FinishedProduct += 1
	end
end

function Company:Bankrupt()
	table.remove(AllCompanies, table.find(AllCompanies, self))
end

function Company:Sell()
	local SellPrice = SellPrice()
	self.Capital += self.FinishedProduct * (SellPrice + SellPrice*(self.Foundation/100))
	self.FinishedProduct = 0
end

function Company:DecidePrice(Need, MarketPrice, Importance_Modifier)
	local Upperline = 65/150*0.9 --can only pay 90% of manufacturing cost to keep profit
	if MarketPrice + MarketPrice*0.5 <= Upperline then
		return MarketPrice + (MarketPrice/10) * Importance_Modifier
	else
		return Upperline
	end
end

function Company:MakeBid(Offered_Price, Importance_Modifier)
	local RandomDemand_Mod = math.random(0, 3)
	if #self.Bids > 0 then
		-- Update existing bid
		self.Bids[1].Demand = 500 + 50 * RandomDemand_Mod
		self.Bids[1].AskingPrice = self:DecidePrice(500 + 50 * RandomDemand_Mod, Offered_Price, Importance_Modifier)
	else
		-- Create new bid
		local newBid = Bid:New(self, 500 + (50 * RandomDemand_Mod), self:DecidePrice(500 + 50 * RandomDemand_Mod, Offered_Price, Importance_Modifier))
		table.insert(self.Bids, newBid)
		table.insert(Bids, newBid)
	end
end

function Company:Tick(Offered_Price)
	Offered_Price = Offered_Price or 1
	if self.Capital <= 0 then
		if self.Foundation >= 35 then
			self.Capital = 500 + 500 * 3 * self.Foundation/100
			self.Foundation = 0
		else
			table.insert(Bankrupt_Companies, self)
			table.insert(Bankrupt_Collector, self)
		end
	end
	if self.Resource > 0 then
		self:Refine()
	elseif self.FinishedProduct > 0 then
		self:Sell()
	else
		if self.Attitude == "Satiated" then
			if self.ConditionTimers.SatiatedFor >= 3 then
				self.Attitude = "Normal"
				self.ConditionTimers.SatiatedFor = 0
			else
				self.ConditionTimers.SatiatedFor += 1
			end
		elseif self.Attitude == "Desperate" then
			local Desperation_Modifier = math.random(2,5)
			self:MakeBid(Offered_Price, Desperation_Modifier)
		else
			local Desperation_Modifier = math.random(-2,2)
			self:MakeBid(Offered_Price, Desperation_Modifier)
		end
	end
	self.Capital -= 50
	self.Foundation += 1
end

-- Module functions
function MarketModule:GetAllCompanies()
	return AllCompanies
end

function MarketModule:GetAllBids()
	return Bids
end

function MarketModule:GetBankrupts()
	return Bankrupt_Companies
end

function MarketModule:Debug_GetBankrupts()
	return Bankrupt_Collector
end

function MarketModule:ClearAll_Companies()
	for i = #AllCompanies, 1, -1 do
		table.remove(AllCompanies, i)
	end
end

function MarketModule:ClearAll_Bids()
	for i = #Bids, 1, -1 do
		table.remove(Bids, i)
	end
end

-- Return the classes and functions
MarketModule.BidClass = Bid
MarketModule.CompanyClass = Company

return MarketModule
