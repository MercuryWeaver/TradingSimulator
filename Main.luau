1.0.3v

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

for i=1, 3 do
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

local function ResourceOperation(Event_Mod)
	if Iron_Farm.RGO_Fund <= 0 then
		Iron_Farm.Supply = 0
		return 0
	end
	
	if RGO_Factor >= 25 then
		RGO_Factor = 25 --max size
	elseif RGO_Factor <= 0 then
		RGO_Factor = 1
	end
	local Boost_Modifier = {
		Accident = 0.75;
		Surplus = 1.05;
		Decline = 0.95;
		Nothing = 1;
		Boom = 1.35
	}
	Iron_Farm.Supply = (300 + (25*(1+RGO_Factor))*Boost_Modifier[PickEvents({Accident = 5 ,Surplus = 20 ,Decline = 20, Nothing = 35, Boom = 5})])*Event_Mod
	Iron_Farm.RGO_Fund -= Iron_Farm.RGO_Cost_Per_LVL*Iron_Farm.RGO_Factor
	return Iron_Farm.RGO_Cost_Per_LVL*Iron_Farm.RGO_Factor/Iron_Farm.Supply * 1.1 --at all times atleast get 10% profit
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

local function RemoveBelowBottomLine(BottomLine: number)
	for i=#Bids, 1, -1 do
		if Bids[i].AskingPrice < BottomLine then
			table.remove(Bids, i)
		end
	end
end
local Event_Index
local function MainLoop(MarketPrice: number)
	if Steps%10 == 0 or Steps == 1 then
		local Long_Boost_Modifier = {
			Decline = 0.65,
			Boom = 1.9,
			Surplus = 1.15,
			Stagnate = 0.95
		}
		Event_Index = PickEvents({Decline = 30, Boom = 100, Surplus = 39, Stagnate = 50})
		print("***Market has entered:", Event_Index.."***")
		Event_Index = Long_Boost_Modifier[Event_Index]
	end
	
	local NewPriceParam = 0
	local BottomLine = ResourceOperation(Event_Index or 1)

	print("Step:", Steps, "Price:", MarketPrice, "RGO_LEV", Iron_Farm.RGO_Factor, "Supply", Iron_Farm.Supply, "CompanyCount", #Companies,"Bids:", #Bids, "BottomL:", BottomLine)
	print("Step:", Steps, "BottomL:", BottomLine)
	if Steps == 750 then
		print(MarketPrice)
		print(MarketModule:Debug_GetBankrupts())
		print(Companies)
		return MarketPrice
	end
	
	if Iron_Farm.RGO_Fund <= 0 then
		print("RGO went bankrupt on Step:", Steps)
		return MarketPrice
	end
	
	for i=1, #Companies do
		Companies[i]:Tick(MarketPrice)
	end

	
	if Iron_Farm.Supply > 0 then
		print("***Remaining Supply Worth:", Iron_Farm.Supply*BottomLine, "N_Supply:", Iron_Farm.Supply.."***")
		if Iron_Farm.RGO_Factor > 1 then
			Iron_Farm.RGO_Factor -= 1
			Iron_Farm.RGO_Fund += Iron_Farm.RGO_Cost_Per_LVL*0.9
		end
		NewPriceParam = MarketPrice
	end
	
	if Bids[1] == nil then
		NewPriceParam = MarketPrice
	else
		RemoveBelowBottomLine(BottomLine)
		print(Bids)
		local SortedBids = table.clone(SortAlgorithm:Mergesort(Bids))
		local index = 1
		while Iron_Farm.Supply > 0 and SortedBids[index] do
			SortedBids[index]:Resolve(Iron_Farm, Successful_Bid)
			index += 1
		end
		NewPriceParam = CalculateMarketPrice()
	end
	
	if Iron_Farm.RGO_Fund-Iron_Farm.RGO_Factor*Iron_Farm.RGO_Cost_Per_LVL*2 >= 5000 then
		Iron_Farm.RGO_Factor += 1
		Iron_Farm.RGO_Fund -= 5000
	end
	
	if Bankrupt_Companies[1] then
		for i=#Bankrupt_Companies, 1, -1 do
			print(Companies[i].Name,"Went Bankrupt on Step:", Steps)
			table.remove(Companies, table.find(Companies, Bankrupt_Companies[i]))
		end
	end
	table.clear(Bankrupt_Companies)
	Steps += 1
	return MainLoop(NewPriceParam)
end

local FinalPrice = MainLoop(5)

--print(type(FinalPrice), typeof(FinalPrice), FinalPrice)
