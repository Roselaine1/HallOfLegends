-- Hall of Legends — is this the last boss of the dungeon?
--
-- First the game's own Dungeon Journal: the last boss it lists for this instance (this covers
-- Forever's new dungeons too). Then a list of the classic final bosses, by name. Then "every
-- boss the journal lists is dead" (Ragefire Chasm and The Stockade have no clear last boss).
-- Anything else ends when you leave the instance, or when the leader types /legends end.

local _, ns = ...
local Num, Str = ns.Num, ns.Str

local FINAL = {}
for _, n in ipairs({
    -- dungeons
    -- (Ragefire Chasm and The Stockade are left out: they end when every boss is dead)
    "Mutanus the Devourer", "Edwin VanCleef",
    "Archmage Arugal", "Aku'mai", "Mekgineer Thermaplugg", "Charlga Razorflank",
    "Bloodmage Thalnos", "Arcanist Doan", "Herod", "High Inquisitor Whitemane",
    "Amnennar the Coldbringer", "Archaedas", "Chief Ukorz Sandscalp", "Princess Theradras",
    "Shade of Eranikus", "Emperor Dagran Thaurissan", "Overlord Wyrmthalak", "Alzzin the Wildshaper",
    "Prince Tortheldrin", "King Gordok", "Balnazzar", "Baron Rivendare", "Darkmaster Gandling",
    "General Drakkisath",
    -- raids
    "Ragnaros", "Onyxia", "Nefarian", "Hakkar", "Ossirian the Unscarred", "C'Thun", "Kel'Thuzad",
}) do FINAL[n:lower()] = true end
ns.FINAL_BOSSES = FINAL

-- The journal's bosses for the instance you're in: { dungeonEncounterID, ... } in order.
function ns.JournalBosses()
    if not (EJ_GetInstanceForMap and EJ_GetEncounterInfoByIndex and C_Map and C_Map.GetBestMapForUnit) then
        return nil
    end
    local mapID = Num((ns.Call(C_Map.GetBestMapForUnit, "player")))
    if not mapID then return nil end
    local jid = Num((ns.Call(EJ_GetInstanceForMap, mapID)))
    if not jid or jid == 0 then return nil end
    local list = {}
    for i = 1, 40 do
        local ok, name, _, _, _, _, _, encounterID = pcall(EJ_GetEncounterInfoByIndex, i, jid)
        if not ok or not Str(name) then break end
        list[#list + 1] = { id = Num(encounterID), name = Str(name) }
    end
    if #list == 0 then return nil end
    return list
end

-- killed = { [encounterID] = true, [lowercase name] = true } for this run.
function ns.IsFinalBoss(encounterID, name, killed)
    local lname = name and name:lower()
    local list = ns.JournalBosses()
    if list then
        local last = list[#list]
        if (encounterID and last.id == encounterID) or (lname and last.name and last.name:lower() == lname) then
            return true
        end
        if killed then
            local all = true
            for _, b in ipairs(list) do
                if not ((b.id and killed[b.id]) or (b.name and killed[b.name:lower()])) then all = false break end
            end
            if all then return true end
        end
    end
    return lname ~= nil and FINAL[lname] == true
end
