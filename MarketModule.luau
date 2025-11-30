local MarketModule = {}

-- Bid Class
local Bid = {}
local Bids = {} 
Bid.__index = Bid

function Bid:New(Bidder, Demand, AskingPrice)
	local self = setmetatable({}, Bid)
	self.Bidder = Bidder
	self.Demand = Demand or 0
	self.AskingPrice = AskingPrice or 0
	return self
end

function Bid:Resolve(RGO_OP, Successful_Bid)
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
		
		-- Update company's average cost per unit
		self.Bidder.AvgCostPerUnit = self.AskingPrice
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
		-- Update company's average cost per unit for partial fulfillment
		self.Bidder.AvgCostPerUnit = self.AskingPrice
		table.insert(Successful_Bid, Part_Success_Bid)
		RGO_OP.Supply = 0
	end
end

-- Company Class
local Company = {}
Company.__index = Company

local AllCompanies = {}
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
	self.AvgCostPerUnit = 1 -- Default to avoid nil math

	table.insert(AllCompanies, self)
	return self
end

function Company:Refine()
	-- CHANGED: Lowered from 50 to 5 to ensure profitability
	-- Logic: 5 Cost vs 6 Revenue = Profit. 50 Cost vs 6 Revenue = Bankruptcy.
	if self.Resource >= 5 then
		self.Resource -= 5
		self.FinishedProduct += 1
	end
end

function Company:Sell()
	-- Sell finished goods at 6x the average cost per unit of raw materials
	-- Ensure we don't multiply by 0 if they haven't bought anything yet
	local BaseCost = self.AvgCostPerUnit
	if BaseCost <= 0 then BaseCost = 1 end
	
	local RevenuePerProduct = BaseCost * 6 -- 6x markup on cost
	self.Capital += self.FinishedProduct * RevenuePerProduct
	self.FinishedProduct = 0
end

function Company:MakeBid(Offered_Price, Initial_Mod)
	local RandomDemand_Mod = math.random(0, 3)
	local PriceToBid = Offered_Price + (0.1 * Initial_Mod)
	
	-- Calculate how much they can afford at this price
	local MaxAffordable = math.floor(self.Capital / PriceToBid)
	
	-- Cap demand at what they want, OR what they can afford
	local FinalDemand = math.min(500 + 50 * RandomDemand_Mod, MaxAffordable)

	-- Don't bid if demand is 0 (can't afford anything)
	if FinalDemand <= 0 then return end

	if #self.Bids > 0 then
		-- Update existing bid
		self.Bids[1].Demand = FinalDemand
		self.Bids[1].AskingPrice = PriceToBid
	else
		-- Create new bid
		local newBid = Bid:New(self, FinalDemand, PriceToBid)
		table.insert(self.Bids, newBid)
		table.insert(Bids, newBid)
	end
end

function Company:Tick(Offered_Price)
	Offered_Price = Offered_Price or 1
	
	-- 1. BAILOUT CHECK (New!)
	-- If a company is stuck with no money and no assets, give them a restart grant
	-- This prevents the "0.10 flatline" if they do go broke.
	if self.Capital < 1 and self.Resource < 5 and self.FinishedProduct == 0 then
		self.Capital = 500 -- Bailout grant
	end

	-- 2. Work
	if self.FinishedProduct > 0 then
		self:Sell()
	end
	if self.Resource > 0 then
		self:Refine()
	end

	-- 3. Buy
	if self.Resource < 20 then -- Lowered buffer slightly to match new refine rate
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
			local Desperation_Modifier = math.random(0,2)
			self:MakeBid(Offered_Price, Desperation_Modifier)
		end
	end
end

-- Module functions
function MarketModule:GetAllCompanies()
	return AllCompanies
end

function MarketModule:GetAllBids()
	return Bids
end

MarketModule.BidClass = Bid
MarketModule.CompanyClass = Company

return MarketModule
