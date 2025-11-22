local Mod_Bids = require(game.ServerScriptService.Class.Bid)
local Company = {}
Company.__index = Company

-- Track all company instances
local AllCompanies = {}

-- Add type definitions
export type Company = {
    Name: string,
    Bids: {Mod_Bids.Bid},
    Attitude: string,
    Resource: number,
    ConditionTimers: {[string]: number},
    Capital: number,
    ProductionLevel: number,
    FinishedProduct: number,
    Refine: (self: Company) -> (),
    Sell: (self: Company) -> (),
    MakeBid: (self: Company, Offered_Price: number, Bids: {Mod_Bids.Bid}) -> (),
    Tick: (self: Company, Offered_Price: number) -> ()
}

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

function Company:New(Name: string, Attitude: string, Capital: number)
    local self = setmetatable({}, Company)
    
    self.Name = Name or "Company_" .. GetUniquenumstr()
    self.Bids = {}  -- Fixed: Changed from "Bid" to "Bids" for consistency
    self.Attitude = Attitude or "Normal"
    self.Resource = 0
    self.ConditionTimers = {  -- Fixed: Use proper variable name (no space)
        SatiatedFor = 0, 
        StepsSinceLastPurchase = 0
    }
    self.Capital = Capital or 1000
    self.ProductionLevel = 1
    self.FinishedProduct = 0
    
    -- Store the instance in the global companies table
    table.insert(AllCompanies, self)
    
    return self
end

-- Function to get all companies (optional, for external access)
function Company.GetAllCompanies()
    return AllCompanies
end

function Company:Refine()
    local Projected_Finishes = math.floor(self.Resource / 50)  -- Fixed: use self instead of Company
    self.Resource -= Projected_Finishes * 50
    self.FinishedProduct += Projected_Finishes
end

function Company:Sell()
    -- Implementation for selling
end

function Company:MakeBid(Offered_Price: number, Bids: {Mod_Bids.Bid})
    local RandomDemand_Mod = math.random(0, 3)
    local RandomAskingPrice_Mod = math.random(0, 5)
    
    if #self.Bids > 0 then
        -- Update existing bid
        self.Bids[1].Demand = 500 + (50 * RandomDemand_Mod)
        self.Bids[1].AskingPrice = Offered_Price + 0.1 * RandomAskingPrice_Mod
    else
        -- Create new bid
        local Bid = Mod_Bids:New(self, 500 + (50 * RandomDemand_Mod), Offered_Price + 0.1 * RandomAskingPrice_Mod)
        table.insert(self.Bids, Bid)
        table.insert(Bids, Bid)
    end
end

function Company:Tick(Offered_Price: number)
    if self.Attitude == "Satiated" then
        if self.ConditionTimers.SatiatedFor >= 3 then
            self.Attitude = "Normal"
            self.ConditionTimers.SatiatedFor = 0
        else
            self.ConditionTimers.SatiatedFor += 1
        end
    else
        self:MakeBid(Offered_Price)
    end
end

return Company
