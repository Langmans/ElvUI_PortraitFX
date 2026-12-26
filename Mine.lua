-- Only my hits: on the target, focus and party frames the text can show only what was the player's
-- own. UNIT_COMBAT names every hit on a unit, not whose; LibWasThatMe-1.0 (Libs\) tells by the
-- player's swings and casts, and in a group by the combat log's lines while its filter lets only the
-- player through ("My actions"). Every hit on such a frame goes to it, also those it then leaves
-- out, as it learns from them; what was the player's shows through its callback, which may come a
-- moment after the hit, with the cast or the line just after it. What it can't tell stays out.

local _, ns = ... ---@type string, AddonNamespace

-- The kinds of frame that offer it; the player's and the pet's text is about what happens to them.
ns.mineKinds = { target = true, focus = true, party = true }

-- What the library answered, for the debug line.
local ANSWERS = { [true] = "yours", [false] = "not yours" }

---A hit the library says was the player's: shown on the frame it was asked for.
---@param holder AddonHolder
---@param event string|AddonSecret
---@param flags string|AddonSecret
---@param amount number|AddonSecret
---@param school number|AddonSecret
local function Told(holder, event, flags, amount, school)
    ns.ShowText(holder, event, flags, amount, school)
end

---@type LibWasThatMeAsker
local hits = LibStub("LibWasThatMe-1.0"):New(Told)

---Whether a frame shows only the player's own hits.
---@param holder AddonHolder
---@return boolean
function ns.OnlyMine(holder)
    return ns.mineKinds[holder.key] and ns.db().units[holder.key].onlyMine or false
end

---Asks the library about a hit on a frame that shows only the player's own; it shows it if so.
---@param holder AddonHolder
---@param unit string
---@param event string|AddonSecret
---@param flags string|AddonSecret
---@param amount number|AddonSecret
---@param school number|AddonSecret
function ns.HearMine(holder, unit, event, flags, amount, school)
    ---@cast event string
    ---@cast school number
    local mine = hits:Hear(unit, event, school, holder, event, flags, amount, school)
    if ns.Logging("debug") then
        ns.Log("debug", "mine: {1} on {2}: {3}", ns.Shown(event), unit, ANSWERS[mine] or "can't tell")
    end
end

---The library listens to the player's swings and casts while some frame shows only their own.
function ns.ApplyMine()
    local units = ns.db().units
    for kind in pairs(ns.mineKinds) do
        if units[kind].onlyMine then
            hits:Start()
            return
        end
    end
    hits:Stop()
end
