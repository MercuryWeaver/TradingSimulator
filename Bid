local Bid = {}
Bid.__index = Bid
type Company = {}
function Bid:New(Bidder: Company, Demand: number, AskingPrice: number)
	local self = setmetatable({}, Bid)
	self["Bidder"] = Bidder;
	self["Demand"] = Demand or 0; 
	self["Asking Price"] = AskingPrice or 0; 
	return self
end

function Bid:Resolve(Supply: number, Successful_Bid: {}, Bids: {})
	if Supply - self["Demand"] > 0 then --If there is enough supply to complete the bid
		Supply -= self["Demand"]
		table.remove(self["Bidder"]["Bid"], 1) --remove from company's listed bid
		table.insert(Successful_Bid, self)
		table.remove(Bids, table.find(Bids, self))
		return Supply
	elseif Supply < self["Demand"] then
		--if there is not enough supply to complete the bid
		self["Demand"] -= Supply
		local Part_Success_Bid = self:New(self["Bidder"], Supply, self["Asking Price"])
		table.insert(Successful_Bid, Part_Success_Bid)
		return 0
	end
end

return Bid
