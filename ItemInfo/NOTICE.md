# Notices

ItemInfo is licensed under the GNU General Public License, version 2 (see
`LICENSE`). It includes data and ideas from the projects below.

## Gathering nodes

`Data/Gathering.lua` is generated from QuestieDB's objects: which herbs and
veins hold an item and where they are, and the same for other objects such as
what lies on the ground. The skill each node takes is the game's own.

## AtlasLootClassic (GPL-2.0)

`Data/Recipes.lua` is generated from the profession and recipe tables of
AtlasLootClassic / AtlasLoot Continued (`Data/Profession.lua`,
`Data/Recipe.lua`): which spell creates which item, the skill it requires, its
reagents, and the recipe item that teaches it. The reagents are those of the
client's `SpellReagents` table, hotfixes included, as published by wago.tools.
Which classes may wear a piece of the PvP vendors (`Data/PvP.lua`) is from the
client's `ItemSparse` table, likewise.

The drop rates of dungeon and raid bosses in `Data/Sources.lua` come from
AtlasLoot Continued's `AtlasLootContinued_DungeonsAndRaids/droprate.lua`.

The raid bosses' loot that QuestieDB does not know yet comes from its
`AtlasLootContinued_DungeonsAndRaids/data-forever.lua`.

Which rare PvP piece an Emboldened Seal turns into which epic one, and the
rank and Honor a seal takes (`Data/PvP.lua`), is as Dungeon Journal by Exehn
lists it.

`Data/Sets.lua` is generated from AtlasLoot Continued's item sets
(`Data/ItemSet.lua`), the tier sets of its collections
(`AtlasLootContinued_Collections/data.lua`, and `data-sod.lua` for the T0.5
pieces offered for each role) and the PvP class sets of Forever
(`AtlasLootContinued_PvP/data-forever.lua`): the pieces of each set, and the
tier, class and faction it belongs to.

## Crafter's Journal

`Data/Crates.lua`, which bundles of items fill each Waylaid Crate, is as
Crafter's Journal by Bruno lists them (`Data/Crates.lua`), taken there from the
client's own tables.

## QuestieDB / Questie

`Data/Sources.lua`, `Data/NpcNames.lua`, `Data/Quests.lua`,
`Data/QuestItems.lua` and `Data/VendorFactions.lua` are generated from
QuestieDB: which NPCs sell or drop an item, which quests reward it, ask for
it or hand it out, and each NPC's and quest's name, zone, spawn points,
faction, races, classes and next quest.

Questie's license allows others to copy from it under the terms of the GPLv3.
Questie's license also notes that not every historic contributor has 
agreed to a license, see its `LICENSE.md`.

## ItemAutocomplete (MIT)

The item scan in `Core/Scanner.lua` is adapted from ItemAutocomplete, as is
the way `UI/ChatComplete.lua` listens to the chat and takes over keys.

    Copyright (c) 2019 Elliott Linder

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in
    all copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
    THE SOFTWARE.
