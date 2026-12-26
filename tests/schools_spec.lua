-- The school colours (CombatText.lua, Options.lua): from LibOldSchool-1.0 (embedded, loaded for real
-- here), one set for every addon that has it, kept in ElvUI's global data, or PortraitFX's own if
-- the player says so. Physical damage keeps the plugin's own colour setting.

---The text on a unit's frame.
local function Text(client, unit)
    return client:Holder(unit).text
end

---Another addon with the library, with saved data of its own.
local function OtherAddon()
    local saved = {}
    return LibStub("LibOldSchool-1.0"):New({
        saved = function()
            return saved
        end,
    })
end

describe("the school colours", function()
    it("start as before: the library's colours are the plugin's old ones", function()
        local client = NewClient():Combat("target", "WOUND", "", 80, 4)
        assert.are.same({ 1, 0.5, 0 }, Text(client, "target").color)
        client:Combat("target", "WOUND", "", 80, 32)
        assert.are.same({ 0.6, 0.4, 0.9 }, Text(client, "target").color)
    end)

    it("are kept in ElvUI's global data, shared by all characters", function()
        local client = NewClient()
        assert.is_table(client.E.global[ADDON_NAME].schools.shared)
    end)

    it("follow a colour changed in another addon", function()
        local client = NewClient()
        OtherAddon():Set("fire", 0.9, 0.1, 0.1)
        client:Combat("target", "WOUND", "", 80, 4)
        assert.are.same({ 0.9, 0.1, 0.1 }, Text(client, "target").color)
    end)

    it("leave Physical to the plugin's own colour, and several schools to the spell colour", function()
        local client = NewClient()
        client:db().text.colors.physical = { r = 0.5, g = 0.5, b = 0.5 }
        client:Combat("target", "WOUND", "", 80, 1)
        assert.are.same({ 0.5, 0.5, 0.5 }, Text(client, "target").color)
        client:Combat("target", "WOUND", "", 80, 20)
        assert.are.same({ 1, 1, 0 }, Text(client, "target").color, "Frostfire: no colour of its own")
    end)

    it("have the library's options on the Combat text tab: a colour per school, reset, only for this addon", function()
        local client = NewClient()
        local group = client:LoadOptions().args.text.args.schoolColors
        assert.are.equal("group", group.type)
        assert.are.equal("color", group.args.frost.type)
        assert.is_nil(group.args.physical, "Physical stays on the plugin's own colours")
        group.args.frost.set(nil, 0.2, 0.3, 0.4)
        client:Combat("target", "WOUND", "", 80, 16)
        assert.are.same({ 0.2, 0.3, 0.4 }, Text(client, "target").color)
        assert.is_true(group.args.own.hidden(), "no other addon to share with")
        OtherAddon()
        assert.is_false(group.args.own.hidden())
    end)

    it("keep their own when the player says so, while the others change", function()
        local client = NewClient()
        local group = client:LoadOptions().args.text.args.schoolColors
        OtherAddon()
        group.args.own.set(nil, true)
        group.args.fire.set(nil, 0.1, 0.2, 0.3)
        client:Combat("target", "WOUND", "", 80, 4)
        assert.are.same({ 0.1, 0.2, 0.3 }, Text(client, "target").color)
    end)
end)
