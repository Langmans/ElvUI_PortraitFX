# ElvUI Portrait FX

Combat text and a crowd control icon on the portraits of ElvUI's unit frames, for WoW: Forever.
The default unit frames show what happens to a unit on its portrait (damage, heals, misses) and
Blizzard's own frames can show crowd control there; ElvUI's frames do neither. This plugin adds both.

> [!NOTE]
> **Inspiration:** IntersPortraitCombatText and EnjoyLoseControlForever. I wanted what they do on
> ElvUI's portraits; this is written from scratch, with no code from either.

![ElvUI unit frames with the plugin: a critical hit on the player's portrait, Polymorph with its countdown on the target's, a heal on a party member's; with the portrait as an overlay, fire damage and Divine Shield on the health bar, a partial block with its icon, and a resist.](docs/images/portraits.svg)

## What it does

- **Combat text** on the portrait of the player, target, focus, pet and party: damage, heals,
  misses, dodges, blocks, absorbs and immunities, optionally power gains. Critical hits are bigger,
  glancing ones smaller, as on Blizzard's frames. Spell damage can be coloured by its school.
- **A crowd control icon** over the portrait, with a countdown swipe and numbers: stuns, fears,
  polymorphs and the like, and the game's loss of control (also interrupts, silences and roots).
  Without crowd control it shows a big defensive (Divine Shield, Ice Block) or an external one
  (Blessing of Protection).
- **Portrait styles:** with the portrait beside the bars both sit on the portrait. With the
  portrait as an overlay on the health bar, or without a portrait, the text sits in the middle of
  the health bar and the icon at the health bar's portrait end.
- **Only my hits** on the target, focus and party frames, if you like: the text shows only what you
  did, judged from your swings and casts by
  [LibWasThatMe-1.0](https://github.com/Langmans/LibWasThatMe-1.0). Alone, everything is yours. In
  a group spells that fly and damage over time count too, by the combat log, when its filter is "My
  actions"; with another filter they can't be told apart and stay out.
- **Test mode** shows sample text and a sample icon on every frame.

## Settings

ElvUI's options (`/ec`) → Plugins → **Portrait FX**:

- **Frames:** a page per kind of frame (player, target, focus, pet, party): combat text and the
  icon on or off, only my hits (target, focus, party; off at first), and where each sits: anchored to the portrait, the health or power bar or the
  whole frame, or automatic; a point on it and an X/Y offset. Below them the strata and level of
  both (the text is always above the icon) and how much goes to OAP Debug and _DebugLog.
- **Combat text:** font, size (as a part of the portrait's height), outline, critical size, time
  shown, small icons instead of words for a block, absorb, dodge, parry, miss and immunity (a
  partial block or absorb is the number and the icon), the absorbing buff's icon beside an absorb,
  which kinds of event, short numbers (in ElvUI's number style), colour by school, the
  colours. The colours of the schools of magic come from
  [LibOldSchool-1.0](https://github.com/Langmans/LibOldSchool-1.0): changed here, they change in
  every addon that has it, unless you tick **Only for this addon**.
- **Crowd control:** countdown numbers, interrupts, defensives.

![The options of Portrait FX: Combat text; Crowd control icon; Anchor to; Position; X offset; Y offset; Strata; Level; Send to OAP Debug; Test mode; Font; Size; and more](docs/options.svg)

## Requirements

- WoW: Forever (interface 16001)
- ElvUI

## Technical part

### Files

| File | What it does |
| --- | --- |
| `Core.lua` | The ElvUI module: settings in ElvUI's profile, the unit changes it passes on |
| `Debug.lua` | The bridge to OAP Debug and _DebugLog |
| `Spot.lua` | Where on a frame the text and the icon go, per portrait style |
| `CombatText.lua` | UNIT_COMBAT to text: words, sizes, colours, the fade |
| `Mine.lua` | Only my hits: asks LibWasThatMe-1.0 whose a hit was |
| `CrowdControl.lua` | The aura container's slot, the player's loss of control |
| `Holder.lua` | The plugin's parts on each frame: made once, laid out and stacked on each Configure_Portrait, its unit events |
| `Test.lua` | Test mode |
| `Dev.lua` | Development screenshots (repository copies only) |
| `Options.lua` | The page in ElvUI's options |

### How it hooks into ElvUI

ElvUI runs `UF:Configure_Portrait(frame)` for every unit frame on every settings change. The plugin
hooks it: the first time it makes its parts on the frame, afterwards it lays them out again. The
parts sit on the frame's `RaisedElementParent`, above the 3D portrait (a PlayerModel placed above
the health bar) and the frame's texts, by default 5 levels up, below ElvUI's auras at 10. Bottom to
top: the icon's frame, the aura container (external, big defensive, crowd control slot), the loss of
control, test mode's sample icon, the text.

Each frame registers `UNIT_COMBAT` and the loss of control events for its own unit
(`RegisterUnitEvent`, as Blizzard's unit frames do), again when a party frame shows another unit.

With "Only my hits" on, a frame's every `UNIT_COMBAT` goes to LibWasThatMe-1.0's `Hear`, also
what is then left out, as the library learns a swing's delay from the hits. What was yours shows
through its callback, which can come up to 0.03 seconds after the hit when the cast, or in a group
the combat log's line (`COMBAT_LOG_MESSAGE`), comes just after it. The library listens to
`PLAYER_SWING`, the player's casts and those lines only while some frame has it on; it asks the game
for the lines only while the combat log's filter lets nobody else through. It is embedded through
`.pkgmeta` (`tag: 3`); `tests/libs.lua` fetches the same tag into `Libs/` for the tests, which load
it for real.

ElvUI's own flags say where the portrait is: `USE_PORTRAIT` and `USE_PORTRAIT_OVERLAY`. Beside the
bars the spot is the portrait's backdrop, which keeps its size whatever the portrait style. As an
overlay ElvUI fits the portrait into the health bar's filled part (unless "full overlay" is on), so
the portrait itself changes size with the health; the health bar is the spot then.

### Secret values

WoW: Forever hides some values from addons in combat (secret values). They can be passed to the
game, never compared or tested. So:

- **Combat text:** Blizzard's own functions for portrait text (`CombatFeedback_OnCombatEvent`)
  compare the event's values, which an addon may not do, so they cannot be borrowed. Their data
  can: the words (`CombatFeedbackText`) and timings (`COMBATFEEDBACK_*TIME`). A hidden amount only
  goes to `BreakUpLargeNumbers` or `AbbreviateNumbers` (ElvUI's own `E:ShortValue` does arithmetic
  and cannot take one) and then to `FontString:SetFormattedText`. With a hidden amount the flags
  decide: ABSORB, BLOCK or RESIST is shown as the word, anything else as the number.
- **Crowd control:** Blizzard's custom aura container (`CustomAuraContainerTemplate`) picks the
  auras and draws them, so the plugin never reads aura data: three `AddAuraSlot`s per frame,
  `HARMFUL|CROWD_CONTROL`, `HELPFUL|BIG_DEFENSIVE` and `HELPFUL|EXTERNAL_DEFENSIVE` (filter parts
  all have to hold, hence a slot each). The loss of control comes from `C_LossOfControl` per unit,
  as Blizzard's nameplates read it (`GetActiveLossOfControlDataByUnit`); hidden times come as a
  duration object (`GetActiveLossOfControlDuration`, `SetCooldownFromDurationObject`).

- **The absorbing buff:** the addon cannot read buffs in combat (the absorb spells' auras are
  secret there, by `C_Secrets.ShouldSpellAuraBeSecret`), so a second aura container per frame does:
  one slot, `HELPFUL` buffs limited by `candidateFilters.includeSpellIDs` to the absorb spells.
  The game draws the icon of the one on the unit, beside an absorb's text. It matches spell IDs
  only on units the player can assist, so on an enemy it stays empty. `Data/Absorbs.lua` is
  generated by `lua tools/absorbs.lua` from the shared spell data (`../.spelldata/wowf`): every
  spell whose aura description says it absorbs damage.

### Debugging in game

With OAP Debug (`/oapd`) or _DebugLog installed the plugin sends lines there; Frames tab → OAP Debug
sets how much. Normal: each frame it takes on, an aura container it could not make
(with the game's error), each loss of control shown. Detailed adds every combat event on a frame
(event, flags, unit, amount or "hidden") and why one showed nothing. Metrics counts both.

### School colours

The colours of the schools of magic come from LibOldSchool-1.0 (`.pkgmeta`, `tag: 1`), asked for
with every hit (`Get`, which gives `nil` for a hidden school or several at once: those are spell
damage). Its saved data is in ElvUI's global data (`E.global.<addon>.schools`), shared by all
characters as the library needs; `magic = true` leaves Physical to the plugin's own colour setting.
Its options group is on the Combat text tab.

### Icons

The icons for a block, absorb, dodge, parry, miss and immunity are the plugin's own, drawn in
ElvUI's style (a dark outline, a gradient, a highlight, like its Tank and Combat icons). The source
is `Media/src/<Name>.svg`; `bash tools/icons.sh` (ImageMagick 7 with librsvg) renders each to
`Media/<Name>.tga`, 64x64, 32-bit with alpha, uncompressed. Neither the sources nor the script are
packaged. A spec checks every icon the code names has both files.

### Tests

`lua tests/check.lua` runs StyLua, WoW Lua LS (100% type coverage) and the busted specs with a 100%
line coverage check. `tests/wow.lua` simulates the client and ElvUI. Set up locally with
`tests/setup-lua.ps1`.

### Screenshots while testing in game

A copy straight from the repository (the game folder's worktree) has `Dev.lua`; the packager
comments it out of every release. Frames tab → Development → **Dev screenshots** switches it on.
The first time each kind of moment from the in-game checks happens (combat text per frame and
portrait style, a hidden amount, the loss of control, test mode), a grey `[ElvUI_PortraitFX dev]`
chat line names it and one screenshot follows, at most one every two seconds. "Forget the
screenshots taken" starts over.

### Renaming

Every name the game and ElvUI see comes from the folder's name (module, profile key, options
page). A rename is the folder, the .toc, the rockspec and the CI files' comments.

## Licence

MIT
