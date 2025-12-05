1.0.3v

local MarketModule = {}
local Default_Sell_Price = 300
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
		Good = 1.25;
		Normal = 1;
		Bad = 0.75;
	}
	return Default_Sell_Price * Boost_Modifier[PickEvents({Good = 20, Normal = 20, Bad = 20})]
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
	self.Loans = {}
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

local Loan = {}
local Loans = {}
Loan.__index = Loan

function Loan:New(Debtor, Amount)
	local self = setmetatable({}, Loan)
	self.Debtor = Debtor
	self.Amount = Amount or 2500
	Debtor.Capital += self.Amount
	table.insert(Loans, self)
	table.insert(Debtor.Loans, self)
	return self
end

function Company:Refine()
	for i=1, self.ProductionLevel do
		if self.Resource < 50 then
			return
		end
		
		self.FinishedProduct += 1
		self.Resource -= 50
	end
end

function Company:Bankrupt()
	--look for their bid and remove it
	table.remove(AllCompanies, table.find(AllCompanies, self))
end

function Company:Sell()
	local SellPrice = SellPrice()
	self.Capital += self.FinishedProduct * (SellPrice + SellPrice*(self.Foundation/20))
	print("Sold:", self.FinishedProduct, "for:", (SellPrice + SellPrice*(self.Foundation/20)))
	self.FinishedProduct = 0
end

function Company:MakeBid(Market_Price, Importance_Modifier)
	local Spending_Wallet = (self.Capital-150)*0.8
	local Desired_Amount = math.floor(self.ProductionLevel*50*1.1)
	local Upperline = tonumber(string.format("%.2f", Spending_Wallet/Desired_Amount*0.9))
	local Affordable_Amount = math.floor(Spending_Wallet/Market_Price)
	--local AmountOfCompetitors = math.floor((#AllCompanies-1)/2)+1
	local MaximumIdealPrice = tonumber(string.format("%.2f", math.lerp(Market_Price, Upperline, 0.5+0.05*Importance_Modifier)))
	local BidPrice = MaximumIdealPrice + (Upperline-MaximumIdealPrice)*0.3
	
	if Desired_Amount >= Affordable_Amount then
		Desired_Amount = Affordable_Amount
	end
	if not BidPrice then
		return
	end
	
	if #self.Bids > 0 then
		self.Bids[1].Demand = Desired_Amount
		self.Bids[1].AskingPrice = tonumber(string.format("%.2f", BidPrice))
		return
	end
	
	local newBid = Bid:New(self, Desired_Amount, tonumber(string.format("%.2f", BidPrice)))
	table.insert(self.Bids, newBid)
	table.insert(Bids, newBid)
end

function Company:CalculateLoans()
	local Total = 0
	if not #self.Loans then
		return 0
	end
	
	for i=1, #self.Loans do
		Total += self.Loans[i].Amount
	end
	return Total
end
function Company:ImpendBankruptcy()
	if self.Foundation >= 35 then
		self.Capital = 500 + 500 * 3 * self.Foundation/100
		self.Foundation = 0
	else
		table.insert(Bankrupt_Companies, self)
		table.insert(Bankrupt_Collector, self)
	end
end

function Company:ConsiderBid(Market_Price)
	local Behavior
	if self.Attitude == "Satiated" then
		if self.ConditionTimers.SatiatedFor >= 3 then
			self.Attitude = "Normal"
			self.ConditionTimers.SatiatedFor = 0
		else
			self.ConditionTimers.SatiatedFor += 1
		end
	elseif self.Attitude == "Desperate" then
		Behavior =  math.random(2,5)
	else
		Behavior = math.random(-2,2)
	end

	if not Behavior then
		return
	end
	
	if not self:MakeBid(Market_Price, Behavior) then
		return
	end
end

function Company:Evaluate()
	return self.Foundation*2500
end

function Company:PayLoans()
	if not #self.Loans then
		return
	end
	
	for i=#self.Loans, 1, -1 do
		if self.Capital < self.Loans[i].Amount*0.01 then
			return
		end
		
		if self.Loans[i].Amount - self.Loans[i].Amount*0.01 >= 0 then
			self.Capital -= self.Loans[i].Amount
			table.remove(self.Loans, i)
		end
	end
end

function Company:Tick(Market_Price)
	Market_Price = Market_Price or 1
	if self.Capital <= 0 and self:CalculateLoans() > self:Evaluate() then
		self:ImpendBankruptcy()
	elseif self.Capital <= 0 and self:CalculateLoans() < self:Evaluate() then
		Loan:New(self, Market_Price*self.ProductionLevel*50*1.3)
	end
	
	if self.Foundation > 10 and self.Capital >= Market_Price*self.ProductionLevel*50 then
		self.Capital -= Market_Price*self.ProductionLevel*50
		self.Foundation = 1
		self.ProductionLevel += 1
	end
	
	if self.Resource >= 50 then
		self:Refine()
	elseif self.FinishedProduct > 0 then
		self:Sell()
		self.Foundation += 1
	else
		self:ConsiderBid(Market_Price)
	end
	self.Capital -= 50
	self:PayLoans()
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
MarketModule.LoanClass = Loan

return MarketModule
