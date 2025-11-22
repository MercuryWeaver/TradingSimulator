local Mod_Bids = require(game.ServerScriptService.Class.Bid)
local Company = {}
local UsedNameNumStr = {}
Company.__index = Company

function GetUniquenumstr()
	local UniqueID = math.random(0, 99999)
	if not table.find(UsedNameNumStr, UniqueID) then
		table.insert(UsedNameNumStr, UniqueID)
		return tostring(UniqueID)
	else
		return GetUniquenumstr()
	end
end


function Company:New(Name: string, Attitude: string, Capital: number, Companies: {})
	local self = setmetatable({}, Company)
	table.insert(Companies, Company)
	self["Name"]  = Name or "Company_"..GetUniquenumstr(); 
	self["Bid"] = {};
	self["Attitude"] = Attitude or "Normal";
	self["Resource"] = 0;
	self["Condition Timers"] = {["Satiated For"] = 0, ["Steps Since Last Purchase"] = 0};
	self["Capital"] = Capital or 1000;
	self["Production Level"] = 1;
	self["Finished Product"] = 0;
	return self
end

function Company:Refine()
	local Projected_Finishes = 	math.floor(Company["Resource"]/50)
	Company["Resource"] -= Projected_Finishes*50
	Company["Finished Product"] += Projected_Finishes
end

function Company:Sell()
end



function Company:MakeBid(Offered_Price: number, Bids: {})
	--refresh old bid from active bid if there is any
	local RandomDemand_Mod = math.random(0,3)
	local RandomAskingPrice_Mod = math.random(0,5)
	if #self["Bid"] > 1 then
		self["Bid"][1]["Demand"] = 500+(50*RandomDemand_Mod)
		self["Bid"][1]["Asking Price"] = Offered_Price+0.1*RandomAskingPrice_Mod
	elseif #self["Bid"] == 0 then

		local Bid = Mod_Bids:New(self, 500+(50*RandomDemand_Mod), Offered_Price+0.1*RandomAskingPrice_Mod)
		table.insert(Bid["Bidder"]["Bid"], Bid)
		table.insert(Bids, Bid)
	end
end

function Company:Tick(Offered_Price: number)
	if self["Attitude"] == "Satiated" then
		if self["Condition"]["Condition Timers"]["Satiated_For"] >= 3 then
			self["Attitude"] = "Normal"
			self["Condition"]["Condition Timers"]["Satiated_For"] = 0
		else
			self["Condition"]["Condition Timers"]["Satiated_For"] += 1
		end
	else
		self:MakeBid(Offered_Price)
	end
end
return Company
