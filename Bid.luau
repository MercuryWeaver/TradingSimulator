local Bid = {}
Bid.__index = Bid

-- Add type definition for better code completion
export type Bid = {
    Bidder: any,
    Demand: number,
    AskingPrice: number,
    Resolve: (self: Bid, Supply: number, Successful_Bid: {Bid}, Bids: {Bid}) -> number
}

export type Company = any -- This would reference your Company type

function Bid:New(Bidder: Company, Demand: number, AskingPrice: number)
    local self = setmetatable({}, Bid)
    self.Bidder = Bidder  -- Use dot notation instead of string keys
    self.Demand = Demand or 0
    self.AskingPrice = AskingPrice or 0  -- Fixed: use AskingPrice instead of "Asking Price"
    return self
end

function Bid:Resolve(Supply: number, Successful_Bid: {Bid}, Bids: {Bid})
    if Supply - self.Demand > 0 then
        Supply -= self.Demand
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
        return Supply
    elseif Supply < self.Demand then
        self.Demand -= Supply
        local Part_Success_Bid = Bid:New(self.Bidder, Supply, self.AskingPrice)
        table.insert(Successful_Bid, Part_Success_Bid)
        return 0
    end
    return Supply
end

return Bid
