-- The flight points (lib:Nodes(), Routes.lua). The ground truth is AltStable's
-- probe on 1.60.1.71309 (AltStable#601, LibTaxiTime#8): the world map of
-- Kalimdor listed 38 nodes, the Eastern Kingdoms' 36, three of them "zzOLD"
-- Riverglades nodes the table leaves out.
dofile("tests/harness.lua")

local lib = newSession("AltStable")
local N = lib:Nodes()
check(N == lib.NODES, "Nodes() is the library's own table")
check(not pcall(lib.Nodes), "a dot call errors")

-- Every entry is whole, keyed by its id.
local count, perContinent, perFaction = 0, { [0] = 0, [1] = 0 }, {}
for id, n in pairs(N) do
    count = count + 1
    eq(n.id, id, "node " .. tostring(id) .. ": keyed by its id")
    check(type(n.name) == "string" and n.name ~= "", "node " .. id .. ": a name")
    check(type(n.zone) == "string" and n.name:sub(-#n.zone) == n.zone, "node " .. id .. ": the zone ends its name")
    check(not n.zone:find(", ", 1, true), "node " .. id .. ": the zone is after the last comma")
    check(n.continent == 0 or n.continent == 1, "node " .. id .. ": continent 0 or 1")
    check(type(n.ns) == "number", "node " .. id .. ": ns is a number")
    check(n.faction == "Alliance" or n.faction == "Horde" or n.faction == "Neutral", "node " .. id .. ": a faction")
    check(n.name:sub(1, 5) ~= "zzOLD", "node " .. id .. ": not an old node")
    if perContinent[n.continent] then perContinent[n.continent] = perContinent[n.continent] + 1 end
    perFaction[n.continent .. n.faction] = (perFaction[n.continent .. n.faction] or 0) + 1
end
eq(count, 71, "71 flight points")
-- The probe's counts, less its zzOLD nodes (3206 Horde, 3207 Alliance on the
-- Eastern Kingdoms; 3208 neutral on Kalimdor).
eq(perContinent[0], 34, "Eastern Kingdoms: the map's 36, less two zzOLD")
eq(perContinent[1], 37, "Kalimdor: the map's 38, less one zzOLD")
eq(perFaction["0Alliance"], 17, "Eastern Kingdoms, Alliance (the map's 18)")
eq(perFaction["0Horde"], 13, "Eastern Kingdoms, Horde (the map's 14)")
eq(perFaction["0Neutral"], 4, "Eastern Kingdoms, neutral")
eq(perFaction["1Alliance"], 15, "Kalimdor, Alliance")
eq(perFaction["1Horde"], 18, "Kalimdor, Horde")
eq(perFaction["1Neutral"], 4, "Kalimdor, neutral (the map's 5)")

-- Some entries in full, Forever's own points among them.
local function is(id, name, zone, continent, faction)
    local n = N[id]
    check(n ~= nil, "node " .. id .. " is listed")
    if not n then return end
    eq(n.name, name, id .. ": name")
    eq(n.zone, zone, id .. ": zone")
    eq(n.continent, continent, id .. ": continent")
    eq(n.faction, faction, id .. ": faction")
end
is(2, "Stormwind, Elwynn", "Elwynn", 0, "Alliance")
is(4, "Sentinel Hill, Westfall", "Westfall", 0, "Alliance")
is(23, "Orgrimmar, Durotar", "Durotar", 1, "Horde")
is(49, "Moonglade", "Moonglade", 1, "Alliance")
is(80, "Ratchet, The Barrens", "The Barrens", 1, "Neutral")
is(3276, "Farholde Keep, Riverglades", "Riverglades", 0, "Alliance")
is(3203, "Rog'mar, Riverglades", "Riverglades", 0, "Horde")
is(559, "Summit of Eternity, Mount Hyjal", "Mount Hyjal", 1, "Neutral")
is(3242, "Tainted Foothills, Mount Hyjal", "Mount Hyjal", 1, "Neutral")

-- North is higher: the Eastern Plaguelands above Stormwind, Moonglade above Gadgetzan.
check(N[67].ns > N[2].ns, "Light's Hope is north of Stormwind")
check(N[49].ns > N[39].ns, "Moonglade is north of Gadgetzan")

-- Left out: what the map doesn't list, and the zzOLD nodes it does.
for _, id in ipairs({ 1, 3, 59, 60, 3205, 3206, 3207, 3208, 3361 }) do
    eq(N[id], nil, "node " .. id .. " is left out")
end

-- No store needed, and reading the table starts nothing.
eq(#lib.stores, 0, "no store was added")
eq(WoW.frameCount(), 0, "no frame was made")
done("test_nodes")
