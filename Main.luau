local SortAlgorithm = require(game.ServerScriptService.Library.SortingAlgorithms)
local Replicate
local Supply = 0
local Def_Price = 1
local Steps = 1
local Successful_Bid = {}
local Bid_Class = {}
local Bids = {}
local RGO_Factor  = 1
local Occurence_Table = {
	Accident = 0.05,
	Surplus = 0.2,
	Decline = 0.2,
	Nothing = 0.35,
	Boom = 0.05
}
local function PickEvents()
	local Weight = 0
	local pick
	for Event_Name, Chance in pairs(Occurence_Table) do
		Weight += (Chance*100)
	end
	local ranNumber = math.random(1, Weight)
	Weight = 0

	for Event_Name, Chance in pairs(Occurence_Table) do
		Weight += (Chance*100)

		if Weight >= ranNumber then
			return Event_Name
		end
	end
end

local function GetSupply()
	local Supply = 500 +(50*(1+RGO_Factor))
	local Boost_Modifier = {
		Accident = 0.1;
		Surplus = 1.1;
		Decline = 0.9;
		Nothing = 1;
		Boom = 2
	}
	local Boost = PickEvents() or 1
	Supply *= Boost_Modifier[Boost]
	return Supply
end



local UsedNameNumStr = {}
function GetUniquenumstr()
	local UniqueID = math.random(0, 99999)
	if not table.find(UsedNameNumStr, UniqueID) then
		table.insert(UsedNameNumStr, UniqueID)
		return tostring(UniqueID)
	else
		return GetUniquenumstr()
	end
end

local Company_Class = {}
local Companies = {}
function Company_Class:new(Name: string, Attitude: string, Capital: number)
	local Company = {
		["Name"] = Name or "Company_"..GetUniquenumstr(); 
		["Bid"] = {};
		["Attitude"] = Attitude or "Normal";
		["Require_Resource"] = 0;
		["Condition Timers"] = {
			["Satiated For"] = 0;
			["Steps Since Last Purchase"] = 0;
		};
		["Capital"] = Capital or 1000;}
	setmetatable(Company, Company_Class)
	table.insert(Companies, Company)
	return Company
end




Company_Class:new("Black Ludwell")
Company_Class:new("Long-Hair Kladweiss")
Company_Class:new("Galatir")
Company_Class:new("Pierre-Chou")



function Bid_Class:new(Bidder: Instance, Demand: number, AskingPrice: number)
	local Bid = {
		["Bidder"] = Bidder;
		["Demand"] = Demand or 0; 
		["Asking Price"] = AskingPrice or 0; 
	}
	setmetatable(Bid, Bid_Class)
	return Bid
end


function MakeBid(Company, Offered_Price)
	--refresh old bid from active bid if there is any
	local RandomDemand_Mod = math.random(0,5)
	local RandomAskingPrice_Mod = math.random(0,5)
	if #Company["Bid"] > 1 then
		Company["Bid"][1]["Demand"] = 500+(50*RandomDemand_Mod)
		Company["Bid"][1]["Asking Price"] = Offered_Price+(0.1*RandomAskingPrice_Mod)
	elseif #Company["Bid"] == 0 then
		local Bid = Bid_Class:new(Company, 500+(50*RandomDemand_Mod), Offered_Price+(0.1*RandomAskingPrice_Mod))
		table.insert(Bid["Bidder"]["Bid"], Bid)
		table.insert(Bids, Bid)
	end
end

function Bid_Class:Resolve(Bid)
	--supply
	--demand
	if Supply - Bid["Demand"] > 0 then --If there is enough supply to complete the bid
		Supply -= Bid["Demand"]
		table.remove(Bid["Bidder"]["Bid"], 1) --remove from company's listed bid
		table.insert(Successful_Bid, Bid)
		table.remove(Bids, table.find(Bids, Bid))
	elseif Supply < Bid["Demand"] then
		--if there is not enough supply to complete the bid
		Bid["Demand"] -= Supply
		local Part_Success_Bid = Bid_Class:new(Bid["Bidder"]["Bid"], Supply, Bid["Asking Price"])
		table.insert(Successful_Bid, Part_Success_Bid)
		Supply = 0
	end
end


function Company_Class:Tick(Company, Offered_Price) --tick the timers
	if Company["Attitude"] == "Satiated" then
		if Company["Condition"]["Condition Timers"]["Satiated_For"] >= 3 then
			Company["Attitude"] = "Normal"
			Company["Condition"]["Condition Timers"]["Satiated_For"] = 0
		else
			Company["Condition"]["Condition Timers"]["Satiated_For"] += 1
		end
	else
		MakeBid(Company, Offered_Price)
	end
end 

local function MainLoop(Price)
	if Supply == 0 then
		RGO_Factor += 1
	else
		RGO_Factor -= 1
	end
	print(Bids)
	Supply += GetSupply()
	print("Steps:" ,Steps, "Price:", Price, "Supply:", Supply, "RGO_LEV:", RGO_Factor)
	if Steps == 1000 then
		print(Price)
		return Price
	end

	if Steps%2 == 1 then

	elseif Steps%2 == 0 then
		for i=1, #Companies do
			Company_Class:Tick(Companies[i], Price)
		end
	end

	if Bids[1] then
		local SortedBids = table.clone(SortAlgorithm:Mergesort(Bids)) 
		for i=1, #SortedBids do
			if Supply ~= 0 then
				Bid_Class:Resolve(SortedBids[i])
			else
				break
			end
		end
		local AvgPaid = 0
		for i=1, #Successful_Bid do
			AvgPaid += (Successful_Bid[i]["Demand"] / Successful_Bid[i]["Asking Price"])
		end
		AvgPaid /= #Successful_Bid
		Successful_Bid = {}
		Steps += 1
		return MainLoop(AvgPaid)
	else
		Steps += 1
		return MainLoop(Price)
	end

	--if we still have supply we need to reduce the price, if this happens for more than 5 turns we reduce our RGO
	--if we sell 

end

local FinalPrice = MainLoop(Def_Price)

print(type(FinalPrice), typeof(FinalPrice), FinalPrice)
