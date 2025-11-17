-- Optimized Luau version (drop-in)
local SortAlgorithm = require(game.ServerScriptService.Library.SortingAlgorithms) -- keep if needed
local Supply = 0
local Def_Price = 1
local Steps = 1
local Successful_Bid = {}
local Bids = {}
local Companies = {}

-- Occurrence table and precomputed cumulative weights
local Occurence_Table = {
    Accident = 0.05,
    Surplus = 0.2,
    Decline = 0.2,
    Nothing = 0.35,
    Boom = 0.05
}
local CumulativeEvents = {}
do
    local sum = 0
    for name, prob in pairs(Occurence_Table) do
        sum = sum + prob
        table.insert(CumulativeEvents, {name = name, cum = sum})
    end
    -- Ensure last cumulative is exactly 1.0 (or close)
end

local function PickEvents()
    local r = math.random()
    for i = 1, #CumulativeEvents do
        if r <= CumulativeEvents[i].cum then
            return CumulativeEvents[i].name
        end
    end
    return CumulativeEvents[#CumulativeEvents].name
end

local function GetSupply()
    local base = 500
    local Boost_Modifier = {
        Accident = 0.1,
        Surplus = 1.1,
        Decline = 0.9,
        Nothing = 1,
        Boom = 2
    }
    local boostName = PickEvents()
    local mod = Boost_Modifier[boostName] or 1
    return math.floor(base * mod)
end

-- Unique ID set (O(1) existence)
local UsedNameNumSet = {}
local function GetUniquenumstr()
    while true do
        local id = math.random(0, 99999)
        if not UsedNameNumSet[id] then
            UsedNameNumSet[id] = true
            return tostring(id)
        end
    end
end

-- Company class
local Company_Class = {}
Company_Class.__index = Company_Class
function Company_Class.new(name, attitude, capital)
    local self = setmetatable({}, Company_Class)
    self.Name = name or ("Company_" .. GetUniquenumstr())
    self.Bid = {}
    self.Attitude = attitude or "Normal"
    self.Require_Resource = 0
    self.Condition = { ["Satiated_For"] = 0, ["Steps_Since_Last_Purchase"] = 0 }
    self.Capital = capital or 1000
    table.insert(Companies, self)
    return self
end

-- Bid class
local Bid_Class = {}
Bid_Class.__index = Bid_Class
function Bid_Class.new(bidder, demand, askingPrice)
    local self = setmetatable({}, Bid_Class)
    self.Bidder = bidder
    self.Demand = demand or 0
    self.AskingPrice = askingPrice or 0
    return self
end

-- Create some companies
Company_Class.new("Black Ludwell")
Company_Class.new("Long-Hair Kladweiss")
Company_Class.new("Galatir")
Company_Class.new("Pierre-Chou")

-- Make or refresh a bid
local function MakeBid(company, offeredPrice)
    local rd = math.random(0, 5)
    local rp = math.random(0, 5)
    if company.Bid[1] then
        company.Bid[1].Demand = 500 + (50 * rd)
        company.Bid[1].AskingPrice = offeredPrice + (0.1 * rp)
    else
        local bid = Bid_Class.new(company, 500 + (50 * rd), offeredPrice + (0.1 * rp))
        table.insert(company.Bid, bid)
        table.insert(Bids, bid)
    end
end

-- Resolve a single bid (in-place modifications)
local function ResolveBid(bid)
    if Supply <= 0 then return end
    if Supply >= bid.Demand then
        -- full fill
        Supply = Supply - bid.Demand
        -- remove bid from bidder list (assume it's the first)
        if bid.Bidder and bid.Bidder.Bid and bid.Bidder.Bid[1] == bid then
            table.remove(bid.Bidder.Bid, 1)
        end
        table.insert(Successful_Bid, bid)
    else
        -- partial fill
        local fulfilled = Supply
        bid.Demand = bid.Demand - fulfilled
        local part = Bid_Class.new(bid.Bidder, fulfilled, bid.AskingPrice)
        table.insert(Successful_Bid, part)
        Supply = 0
    end
end

-- Company tick
local function CompanyTick(company, offeredPrice)
    if company.Attitude == "Satiated" then
        if company.Condition.Satiated_For >= 3 then
            company.Attitude = "Normal"
            company.Condition.Satiated_For = 0
        else
            company.Condition.Satiated_For = company.Condition.Satiated_For + 1
        end
    else
        MakeBid(company, offeredPrice)
    end
end

-- Helper: clear an array in-place
local function clearArray(t)
    for i = #t, 1, -1 do t[i] = nil end
end

-- Iterative main loop
local function MainLoop(price)
    local maxSteps = 99999
    local currentPrice = price
    while true do
        Supply = Supply + GetSupply()
        if Steps == maxSteps then
            return currentPrice
        end

        -- Debug print
        -- print("Steps:", Steps, "Price:", currentPrice)

        -- Companies act on even steps
        if Steps % 2 == 0 then
            for i = 1, #Companies do
                CompanyTick(Companies[i], currentPrice)
            end
        end

        if #Bids > 0 then
            -- Sort bids by AskingPrice ascending (cheapest first)
            table.sort(Bids, function(a, b)
                return a.AskingPrice < b.AskingPrice
            end)

            -- Resolve in order, removing fulfilled bids from Bids
            local i = 1
            while i <= #Bids and Supply > 0 do
                local bid = Bids[i]
                local beforeDemand = bid.Demand
                ResolveBid(bid)
                -- if bid was fully removed from its bidder, remove from Bids table as well
                if beforeDemand > 0 and bid.Demand == 0 then
                    table.remove(Bids, i)
                else
                    i = i + 1
                end
            end

            -- compute average paid: weighted average of asking prices by quantity
            local totalQty = 0
            local totalPriceTimesQty = 0
            for i = 1, #Successful_Bid do
                local s = Successful_Bid[i]
                totalQty = totalQty + s.Demand
                totalPriceTimesQty = totalPriceTimesQty + (s.AskingPrice * s.Demand)
            end
            local avgPaid = (totalQty > 0) and (totalPriceTimesQty / totalQty) or currentPrice

            -- reuse Successful_Bid table
            clearArray(Successful_Bid)

            Steps = Steps + 1
            currentPrice = avgPaid
        else
            Steps = Steps + 1
        end
    end
end

local FinalPrice = MainLoop(Def_Price)
print(FinalPrice)
