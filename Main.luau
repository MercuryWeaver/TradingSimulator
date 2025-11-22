local SortAlgorithm = require(game.ServerScriptService.Library.SortingAlgorithms)
local CompanyClass = require(game.ServerScriptService.Class.Company)

-- Create companies without passing the Companies table
local company1 = CompanyClass:New("Apple Inc", "Normal", 5000)
local company2 = CompanyClass:New("Microsoft", "Satiated", 8000)

-- Get all companies from the module
local AllCompanies = CompanyClass.GetAllCompanies()

-- Print all companies to verify they're collected
print("Number of companies:", #AllCompanies)
for i, company in ipairs(AllCompanies) do
    print(string.format("Company %d: %s (Capital: %d, Attitude: %s)", 
        i, company.Name, company.Capital, company.Attitude))
end

-- Alternative: Create your own companies table and manually add them
local MyCompanies = {}
local company3 = CompanyClass:New("Google", "Normal", 10000)
table.insert(MyCompanies, company3)

print("\nManually managed companies:")
for i, company in ipairs(MyCompanies) do
    print(string.format("Company %d: %s", i, company.Name))
end
