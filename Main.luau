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
	local Supply = 500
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
		table.insert(UniqueID)
		return tostring(UniqueID)
	else
		GetUniquenumstr()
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
		["Capital"] = Capital or 1000;}
	setmetatable(Company, Company_Class)
	table.insert(Companies, Company)
	return Company
end

function Company_Class:Require_Resources(Company)
	local factor = math.random(1,5)
	Company["Require_Resource"] = 325 + 50*factor
end

local Bid_Class = {}
local Bids = {}
function Bid_Class:new(Bidder: Instance, Demand: number, AskingPrice: number)
	local Bid = {
		["Bidder"] = Bidder;
		["Demand"] = Demand or 0; 
		["Asking Price"] = AskingPrice or 0; 
	}
	setmetatable(Bid, Bid_Class)
	table.insert(Bids, Bid)
end

function MakeBid(Company, Price)
	local factor = math.random(1,5)
	Bid_Class:new(Company, 325 + 50*factor, Price + 0.1*factor)
end

local Def_Price = 1
local Steps = 1

Company_Class:new("Black Ludwell")
Company_Class:new("Long-Hair Kladweiss")
Company_Class:new("Galatir")
Company_Class:new("Pierre-Chou")

print(Companies)
local Supply = 0
local function MainLoop(Price, Companies)
	if Steps == 100 then --exit condition
		print(Price)
		return Price
	end
	
	
	
	print(Price)
	if not Steps%5 == 0 and Supply > 0 then
		--lower sell price
		Supply = 0
	else
		if Steps%2 == 0 then --on steps divisible by 2
			for _, Company in pairs(Companies) do
				Company_Class:Require_Resources(Company)
				MakeBid(Company, Price)
			end
		elseif Steps%2 == 1 then --on odd steps
			Supply += GetSupply()
		end
	end

	table.sort(Bids) --i need to find a way to sort the bids by their price, but since it is a table...
	
	--Restart the loop by feeding in the average price of the bids that are completed and partially completed
	--if there is still a remainder of supply after the first bid, each bid the next will sell at the asking price of that bid

	MainLoop(Bids[1])
end

print(MainLoop(Def_Price, Companies))
