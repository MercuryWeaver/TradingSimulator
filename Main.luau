local SortAlgorithm = require(game.ServerScriptService.Library.SortingAlgorithms)
local MarketModule = require(game.ServerScriptService.Market)
local Def_Price = 1
local Steps = 1
local Successful_Bid = {}
local Bids = {}
local RGO_Factor  = 1
local RGO_Fund = 10000 --10k start

local Iron_Farm = {
	RGO_Factor = 1,
	RGO_Fund = 10000,
	Supply = 0,
	RGO_Cost_Per_LVL = 75
}

-- Create companies without passing the Companies table
--MarketModule.CompanyClass:New("Black Ludwell")
--MarketModule.CompanyClass:New("Long-Hair Kladweiss")
--MarketModule.CompanyClass:New("Galatir")
--MarketModule.CompanyClass:New("Pierre-Chou")
--MarketModule.CompanyClass:New("Test_Cannot_Afford", nil, 200)
--MarketModule.CompanyClass:New("Test_Wealthy", nil, 1000)

for i=1, 100 do
	MarketModule.CompanyClass:New()
end
local Bids = MarketModule:GetAllBids()
local Companies = MarketModule:GetAllCompanies()
local Bankrupt_Companies = MarketModule:GetBankrupts()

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

local function GetSupply()
	if RGO_Factor >= 25 then
		RGO_Factor = 25 --max size
	elseif RGO_Factor <= 0 then
		RGO_Factor = 1
	end
	local Supply = 300 +(50*(1+RGO_Factor))
	local Boost_Modifier = {
		Accident = 0.1;
		Surplus = 1.1;
		Decline = 0.9;
		Nothing = 1;
		Boom = 2
	}
	Supply *= Boost_Modifier[PickEvents({Accident = 5 ,Surplus = 20 ,Decline = 20, Nothing = 35, Boom = 5})]
	return Supply
end

local function CalculateMarketPrice()
	local AvgPaid = 0
	--print("******************************************")
	--print("Step:", Steps)
	for i=1, #Successful_Bid do
		print(Successful_Bid[i].Bidder.Name, "Paid Per Unit", Successful_Bid[i].AskingPrice, "For", Successful_Bid[i].Demand)
		AvgPaid += Successful_Bid[i].AskingPrice
	end
	AvgPaid /= #Successful_Bid
	Successful_Bid = {}
	--print("******************************************")
	return AvgPaid
end

local function CalculateTotalDemand()
	for i=1, #Bids do
		TotalDemand += Bids[i].Demand
	end
end

local function MainLoop(MarketPrice: number)
	local NewPriceParam = 0
	Iron_Farm.RGO_Fund -= RGO_Factor*50
	Iron_Farm.Supply = GetSupply() --Always reset supply to this
	local BottomLine = Iron_Farm.RGO_Cost_Per_LVL*Iron_Farm.RGO_Factor/Iron_Farm.Supply
	
	print("Step:", Steps, "Price:", MarketPrice, "RGO_LEV", Iron_Farm.RGO_Factor, "Supply", Iron_Farm.Supply, "CompanyCount", #Companies)
	if Steps == 1000 then
		print(MarketPrice)
		print(MarketModule:Debug_GetBankrupts())
		print(Companies)
		return MarketPrice
	end

	if Steps%2 == 1 then

	elseif Steps%2 == 0 then
		--print(Companies[1].Capital)
		for i=1, #Companies do
			Companies[i]:Tick(MarketPrice)
		end
	end
	
	if Iron_Farm.Supply > 0 then
		print("******************************************")
		print("There was a remaining supply worth:", Iron_Farm.Supply*BottomLine)
		print("******************************************")
		NewPriceParam = MarketPrice
	end
	
	if not Bids[1] then
		NewPriceParam = MarketPrice
	else
		local SortedBids = table.clone(SortAlgorithm:Mergesort(Bids))
		local index = 1
		while Iron_Farm.Supply > 0 and SortedBids[index] do
			SortedBids[index]:Resolve(Iron_Farm, Successful_Bid)
			index += 1
		end
		NewPriceParam = CalculateMarketPrice()
	end
	
	if Iron_Farm.RGO_Fund >= 5000 then
		Iron_Farm.RGO_Factor += 1
		Iron_Farm.RGO_Fund -= 5000
	end
	
	for i=1, #Bankrupt_Companies do
		table.remove(Companies, table.find(Companies, Bankrupt_Companies[i]))
	end
	table.clear(Bankrupt_Companies)
	Steps += 1
	return MainLoop(NewPriceParam)
end

local FinalPrice = MainLoop(5)

--print(type(FinalPrice), typeof(FinalPrice), FinalPrice)
