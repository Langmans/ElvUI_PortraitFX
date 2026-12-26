-- Only my hits (Mine.lua): on the target, focus and party frames the text can show only what was the
-- player's own. The game names every hit on a unit, not whose; LibWasThatMe-1.0 (embedded, loaded for
-- real here) tells by the player's swings and casts, and in a group by the combat log's lines while
-- its filter lets only the player through. Every hit on such a frame goes to it, also those not
-- shown, as it learns from them; what was the player's shows through its callback, also when that
-- comes a moment later.

---The text on a unit's frame.
local function Text(client, unit)
    return client:Holder(unit).text
end

---A client in a group, with "Only my hits" on the target's frame.
local function Grouped()
    local client = NewClient()
    client.inGroup = true
    client:db().units.target.onlyMine = true
    client.ns.ApplyAll()
    return client
end

describe("only my hits", function()
    it("is off at first, and offered on the target, focus and party frames only", function()
        local client = NewClient()
        local units = client:LoadOptions().args.units.args
        for _, kind in ipairs(client.ns.unitOrder) do
            assert.is_false(client:db().units[kind].onlyMine, kind)
        end
        for _, kind in ipairs({ "target", "focus", "party" }) do
            assert.are.equal("toggle", units[kind].args.show.args.onlyMine.type, kind)
        end
        for _, kind in ipairs({ "player", "pet" }) do
            assert.is_nil(units[kind].args.show.args.onlyMine, kind .. ": its text is about what happens to it")
        end
    end)

    it("shows everything while you are not in a group: it can only be you", function()
        local client = NewClient()
        client:db().units.target.onlyMine = true
        client.ns.ApplyAll()
        client:Combat("target", "WOUND", "", 120, 1)
        assert.are.equal("120", Text(client, "target"):GetText())
    end)

    it("leaves out a hit in a group that no swing or cast of yours explains", function()
        local client = Grouped()
        client:Combat("target", "WOUND", "", 120, 1)
        assert.is_false(Text(client, "target"):IsShown())
    end)

    it("shows a hit that comes with your cast, also with a hidden amount", function()
        local client = Grouped()
        client:Cast():Combat("target", "WOUND", "", SECRET, 4)
        assert.are.equal("<secret>", Text(client, "target"):GetText())
    end)

    it("shows a hit a moment later when your cast comes just after it", function()
        local client = Grouped()
        client:Combat("target", "WOUND", "CRITICAL", 300, 4)
        assert.is_false(Text(client, "target"):IsShown())
        client:Advance(0.02):Cast()
        assert.are.equal("300", Text(client, "target"):GetText())
    end)

    it("shows a spell that flies or damage over time by its line in the combat log, before or after it", function()
        local client = Grouped()
        client:Fight()
        assert.is_true(client.linesOn, "asked for, as the filter lets only you through")
        client:Line():Combat("target", "WOUND", "", 210, 4)
        assert.are.equal("210", Text(client, "target"):GetText())
        client:Advance(3)
        client:Combat("target", "WOUND", "", 35, 32)
        assert.is_false(Text(client, "target"):IsShown())
        client:Advance(0.02):Line()
        assert.are.equal("35", Text(client, "target"):GetText(), "the line just after it")
    end)

    it("leaves out such a hit when the combat log's filter lets others through", function()
        local client = NewClient()
        Blizzard_CombatLog_CurrentSettings.filters[1].sourceFlags[0x548] = true -- hostile units too
        client.inGroup = true
        client:db().units.target.onlyMine = true
        client.ns.ApplyAll()
        client:Fight()
        assert.is_false(client.linesOn)
        client:Line():Combat("target", "WOUND", "", 210, 4)
        assert.is_false(Text(client, "target"):IsShown())
    end)

    it("shows the hit that kills, though a dead unit can't be attacked any more", function()
        local client = Grouped()
        client.dead.target = true
        client:Cast():Combat("target", "WOUND", "CRITICAL", 640, 4)
        assert.are.equal("640", Text(client, "target"):GetText())
    end)

    it("shows a hit that lands when your swing's should", function()
        local client = Grouped()
        client:Swing():Advance(0.45)
        client:Combat("target", "WOUND", "", 80, 1)
        assert.are.equal("80", Text(client, "target"):GetText())
    end)

    it("leaves out damage on a party member, shows your heal on one", function()
        local client = NewClient()
        client.inGroup = true
        client:db().units.party.onlyMine = true
        client.ns.ApplyAll()
        client:Cast():Combat("party1", "WOUND", "", 50, 1)
        assert.is_false(Text(client, "party1"):IsShown(), "you cannot attack your party")
        client:Cast():Combat("party1", "HEAL", "", 200, 2)
        assert.are.equal("200", Text(client, "party1"):GetText())
    end)

    it("is not asked on the frames without it, nor on the player's while switched on by hand", function()
        local client = Grouped()
        client:Combat("focus", "WOUND", "", 70, 1)
        assert.are.equal("70", Text(client, "focus"):GetText(), "the focus frame has it off")
        client:db().units.player.onlyMine = true
        client.ns.ApplyAll()
        client:Combat("player", "WOUND", "", 60, 1)
        assert.are.equal("60", Text(client, "player"):GetText(), "the player's frame never asks")
    end)

    it("listens to your swings and casts only while some frame has it on", function()
        local client = NewClient()
        local ears = LibStub("LibWasThatMe-1.0").ears
        assert.is_falsy((ears.frameEvents or {}).PLAYER_SWING)
        client:db().units.focus.onlyMine = true
        client.ns.ApplyAll()
        assert.is_true(ears.frameEvents.PLAYER_SWING)
        client:db().units.focus.onlyMine = false
        client.ns.ApplyAll()
        assert.is_falsy(ears.frameEvents.PLAYER_SWING)
    end)

    it("leaves test mode's samples alone", function()
        local client = Grouped()
        client.ns.SetTesting(true)
        client:Advance(client.ns.TEST_INTERVAL)
        assert.is_true(Text(client, "target"):IsShown())
    end)

    it("tells OAP Debug what it decided, at the detailed level", function()
        local client = NewClient({ oapDebug = true, debugLevel = "detailed" })
        client.inGroup = true
        client:db().units.target.onlyMine = true
        client.ns.ApplyAll()
        client:Combat("target", "WOUND", "", 120, 1)
        assert.is_true(client:logged("mine: {1} on {2}: {3}"))
    end)
end)
