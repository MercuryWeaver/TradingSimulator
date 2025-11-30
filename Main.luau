-- Simulation Setup
local Def_Price = 1
local Steps = 1
local Successful_Bid = {}
local Bids = MarketModule:GetAllBids() -- Ensure local ref matches module ref
local RGO_Factor  = 1
local RGO_Fund = 10000 
local ConsecutiveSurplus = 0
local ConsecutiveShortage = 0

local Iron_Farm = {
	RGO_Factor = 1,
	RGO_Fund = 10000,
	Supply = 0
}

for i=1, 250 do
	MarketModule.CompanyClass:New()
end
local Companies = MarketModule:GetAllCompanies()

local Occurence_Table = {
	Accident = 0.05,
	Surplus = 0.2,
	Decline = 0.2,
	Nothing = 0.35,
	Boom = 0.05
}

local function PickEvents()
	local Weight = 0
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
	if RGO_Factor >= 25 then
		RGO_Factor = 25 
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
	local Boost = PickEvents() or 1
	Supply *= Boost_Modifier[Boost]
	return Supply
end

local function MainLoop(Bottom_Line_Price)
    local TotalDemand = 0
    
    -- VISUALIZATION: Print Supply and Fund to verify the fix
    if Steps % 10 == 0 then 
        print("Step:", Steps, "Price:", string.format("%.2f", Bottom_Line_Price), 
              "RGO_LEV", RGO_Factor, "Supply:", math.floor(Iron_Farm.Supply), 
              "Fund:", math.floor(Iron_Farm.RGO_Fund)) -- Added Fund tracking
    end

    -- 1. PRODUCTION
    -- Deduct running costs from the REAL fund
    Iron_Farm.RGO_Fund -= RGO_Factor*50 
    Iron_Farm.Supply += GetSupply()
    
    if Steps == 1000 then
        print("Final Price:", Bottom_Line_Price)
        return Bottom_Line_Price
    end

    -- 2. COMPANY ACTIONS
    for i=1, #Companies do
        Companies[i]:Tick(Bottom_Line_Price)
    end
    
    -- 3. MARKET RESOLUTION
    if Bids[1] then
        for i=1, #Bids do
            TotalDemand += Bids[i].Demand
        end

        local SortedBids = table.clone(SortAlgorithm:Mergesort(Bids))
        
        for i=1, #SortedBids do
            if Iron_Farm.Supply > 0 then
                SortedBids[i]:Resolve(Iron_Farm, Successful_Bid)
            else
                break
            end
        end
        
        -- MARKET ADJUSTMENT LOGIC
        if Iron_Farm.Supply > 0 then
            -- SURPLUS LOGIC
            ConsecutiveShortage = 0 
            ConsecutiveSurplus += 1 

            if ConsecutiveSurplus >= 5 then
                RGO_Factor -= 1
                if RGO_Factor < 1 then RGO_Factor = 1 end
                ConsecutiveSurplus = 0 
                print("--- Market Correction: Downsizing Mine ---")
            end

            local RandomAskingPrice_Mod = math.random(1,3)
            local Ideal_Price = Bottom_Line_Price - (0.05 * RandomAskingPrice_Mod) 
            if Ideal_Price <= 0.1 then Ideal_Price = 0.1 end

            Iron_Farm.Supply = 0 
            Steps += 1
            return MainLoop(Ideal_Price)
        else
            -- SOLD OUT LOGIC
            ConsecutiveSurplus = 0 
            ConsecutiveShortage += 1
            
            -- FIX: Check Iron_Farm.RGO_Fund (The Real Wallet), not RGO_Fund
            if Iron_Farm.RGO_Fund >= 5000 and ConsecutiveShortage >= 5 then
                RGO_Factor += 1
                Iron_Farm.RGO_Fund -= 5000 -- Deduct from Real Wallet
                ConsecutiveShortage = 0
                print("+++ Market Boom: Expanding Mine (Lv " .. RGO_Factor .. ") +++")
            end

            local AvgPaid = 0
            if #Successful_Bid > 0 then
                for i=1, #Successful_Bid do
                    AvgPaid += Successful_Bid[i].AskingPrice
                end
                AvgPaid /= #Successful_Bid
            else
                AvgPaid = Bottom_Line_Price 
            end

            Successful_Bid = {}
            Steps += 1
            return MainLoop(AvgPaid)
        end
    else
        -- NO BIDS LOGIC
        Steps += 1
        local Decay = Bottom_Line_Price * 0.95 
        if Decay < 0.1 then Decay = 0.1 end
        Iron_Farm.Supply = 0 
        return MainLoop(Decay)
    end
end

local FinalPrice = MainLoop(Def_Price)
