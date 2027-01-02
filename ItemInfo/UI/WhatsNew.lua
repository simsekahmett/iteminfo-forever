local _, ns = ...

-- A page that tells what a new version brings, shown once after an update.
--
-- Each release with something to tell adds an entry on top of 'NOTES'. The
-- page is shown when the newest entry has not been seen, so it works the same
-- for a release and for a development copy. A fresh install is not shown
-- anything, there's nothing new to someone who never used ItemInfo.
--
-- The page lists the last few versions, each by the titles of its sections.
-- A click on a version unfolds what it brings. The newest is unfolded first.

local L = ns.L

local WhatsNew = {}
ns.WhatsNew = WhatsNew

local GOLD = '|cffffd100'
local GRAY = '|cff909090'
local WIDTH, HEIGHT, PADDING = 460, 300, 16
local VERSIONS = 4
local PLUS = 'Interface\\Buttons\\UI-PlusButton-Up'
local MINUS = 'Interface\\Buttons\\UI-MinusButton-Up'

-- The newest first. The texts are keys of the translations.
WhatsNew.NOTES = {
  {
    version = '3.5.0',
    sections = {
      {
        title = 'Guild sharing',
        lines = {
          "ItemInfo no longer shares recipes or wishlists with your guild. The guild's professions and wishlists windows, their tabs and the guild members in tooltips are gone.",
          "What you shared before is taken back from your guild members after you log in.",
        },
      },
    },
  },
  {
    version = '3.4.1',
    sections = {
      {
        title = "Quest data",
        lines = {
          "Spare Part, Faintly Glowing Staff and Tuft of Fox Fur now show their quests.",
          "Peculiar Fungus, Hexxed Cloth, Dreadbound Sabatons and Scales of the Devourer now show where they drop.",
        },
      },
    },
  },
  {
    version = '3.4.0',
    sections = {
      {
        title = "Item links in chat",
        lines = {
          "Type [ and the start of a name in the chat to list the matching items, and pick one to write its link.",
          "Tab, Enter or a click picks an item, and the arrows show the tooltip of each. /iteminfo chat turns it off.",
          "ItemAutocomplete is no longer needed. While it is loaded, ItemInfo leaves the chat to it.",
        },
      },
    },
  },
  {
    version = '3.3.1',
    sections = {
      {
        title = "Quest data",
        lines = {
          "New quests show on their items, among them Egg Collection, Nathanos' Ruse and A Bit of Wet Work.",
          "Drops, creature data, object places and translations are up to date with QuestieDB 1.1.18.",
        },
      },
    },
  },
  {
    version = '3.3.0',
    sections = {
      {
        title = "Creature levels",
        lines = {
          "Creatures that drop an item show their level, in tooltips and in the main window.",
          "A world drop tells the levels it mostly drops at.",
          "Some of Forever's new creatures have no known level yet, so they show none.",
        },
      },
    },
  },
  {
    version = '3.2.3',
    sections = {
      {
        title = "Boss order",
        lines = {
          "The bosses of Hyjal Summit, Barrow Deeps and five dungeons are listed in the order of their encounters.",
        },
      },
      {
        title = "Quest data",
        lines = {
          "Two new quests show on their items: In Demand - Plague Records and Maul or Nothing!",
          "The Felhound Tracker Kit shows the quest Azsharite, and the places of Mushgog, The Razza, Skarr the Unbreakable and some other creatures are up to date.",
        },
      },
    },
  },
  {
    version = '3.2.2',
    sections = {
      {
        title = "Raid loot",
        lines = {
          "Umbrinoth, the extra boss of Barrow Deeps, lists 5 more items, among them the Legion Commander Mantle and the Pit Lord Pauldrons.",
        },
      },
    },
  },
  {
    version = '3.2.1',
    sections = {
      {
        title = "Waylaid Crates",
        lines = {
          "The Waylaid Crate lines have their own row in the tooltip settings: show them always, only while Shift is held, or never.",
        },
      },
    },
  },
  {
    version = '3.2.0',
    sections = {
      {
        title = "Waylaid Crates",
        lines = {
          "The tooltip of a Waylaid Crate tells the cheapest bundle that fills it, from your Auctionator prices.",
          "Hold Shift to see every bundle with its price.",
        },
      },
    },
  },
  {
    version = '3.1.1',
    sections = {
      {
        title = "Quest data",
        lines = {
          "The quest data follows QuestieDB 1.1.16, with 50 new quests and the items they ask for and reward.",
          "Drops, creature names and the places of gathering nodes and other objects are up to date with it.",
        },
      },
    },
  },
  {
    version = '3.1.0',
    sections = {
      {
        title = 'Known recipes',
        lines = {
          "A recipe is no longer marked as known only because another recipe has the same name, as happened with Enchant Weapon - Crusader.",
          "The recipes your characters know are read again when you open their profession windows.",
        },
      },
      {
        title = 'Your other characters',
        lines = {
          "Your other characters show with their full names in the main window and in tooltips.",
        },
      },
    },
  },
  {
    version = '3.0.0',
    sections = {
      {
        title = 'Camping',
        lines = {
          "Camping is a new category with the camp objects of every profession, from the campfire kits to the Fishing Hut, profession by profession.",
          "Created by lists the Fish Bowl, Incense Candle, Lodestone and Camp Chair, which were missing.",
        },
      },
      {
        title = 'Crafting cost',
        lines = {
          "Crafting cost counts a reagent at its auction price, and at what a vendor asks only when it has no auction price.",
          "Reagents only the Darkmoon Faire sells, such as Dreamfoil, no longer count at a vendor price.",
        },
      },
      {
        title = 'Guild sharing',
        lines = {
          "Guild sharing works when the game is slow to tell your guild's name, and sends a message again that the game refused.",
          "Characters whose recipes or wishlist never arrived are asked for again every few minutes.",
          "/iteminfo guildstatus tells where the guild sharing stands.",
        },
      },
    },
  },
  {
    version = '2.9.0',
    sections = {
      {
        title = "Raid loot",
        lines = {
          "Barrow Deeps lists the loot of the three bosses behind its locked door: Ravus and Darlissa, Del'lynar Songwood and Sonya Darkhallow.",
          "Umbrinoth, the extra boss of Barrow Deeps, is listed with his 12 items.",
          "Hyjal Summit has many more items on its bosses, for example The Wild King now lists 22.",
          "The Corrupted Gloves of Ravus and Darlissa and the Corrupted Leggings of Sonya Darkhallow, the last Tier 1 pieces, can be found now.",
          "The trash of both raids lists many more recipes.",
        },
      },
      {
        title = 'Crafting',
        lines = {
          "Created by lists 34 more recipes that were missing, such as the Cerulean, Magenta and Viridian Dye of the alchemists.",
        },
      },
    },
  },
  {
    version = '2.8.0',
    sections = {
      {
        title = 'Minimap button',
        lines = {
          'A checkbox in the tooltip settings shows or hides the minimap button.',
        },
      },
      {
        title = 'Vendor prices',
        lines = {
          'Vendors ask the same for an item, so its price shows once, in the title of Sold by, without a reputation discount.',
          'The prices of the items vendors sell come with the addon.',
        },
      },
    },
  },
  {
    version = '2.6.1',
    sections = {
      {
        title = 'Your own presets',
        lines = {
          'Save and Load next to the presets in the tooltip settings keep your own presets under a name.',
          'The settings from before a preset are kept, and Load brings them back as Before the last preset.',
        },
      },
      {
        title = 'Guild sharing',
        lines = {
          'Guild sharing asks again for characters whose recipes or wishlist did not arrive.',
        },
      },
    },
  },
  {
    version = '2.5.0',
    sections = {
      {
        title = 'Objects on the map',
        lines = {
          'The item details list under Looted from the objects holding an item, with their zones. A click on one opens the map on it.',
          'The wishlist pins show those objects too. Objects found in many places, such as world chests, are left out.',
        },
      },
      {
        title = 'Full names',
        lines = {
          'The guild lists and tooltips show members by their full names.',
        },
      },
    },
  },
  {
    version = '2.4.0',
    sections = {
      {
        title = 'Guild wishlists',
        lines = {
          'Guild wishlists lists what the members of your guild are after, and item tooltips name who wants an item. /iteminfo guild stops sharing yours.',
          "Two tabs on the game's guild window open the professions and the wishlists of your guild.",
          'The settings (/iteminfo settings) turn the sharing of recipes and wishlist, and the tabs, on or off.',
        },
      },
    },
  },
  {
    version = '2.3.0',
    sections = {
      {
        title = 'Guild professions',
        lines = {
          'Guild professions in the window, or /iteminfo professions, lists who in your guild has which profession, and the recipes none of them knows.',
          "Recipe tooltips name the guild members of that profession who don't know the recipe yet.",
        },
      },
      {
        title = 'Asking your guild for materials',
        lines = {
          'Ask guild in the shopping list asks for the materials you are missing in guild chat, with links.',
        },
      },
    },
  },
  {
    version = '2.2.0',
    sections = {
      {
        title = 'Character items',
        lines = {
          'Item tooltips tell which of your characters have an item: worn, in the bags, in the bank or in the mail.',
          'Character items in the window lists everything they have. Open the bank and the mailbox once on each, so that they are counted.',
          'Recipes in the window tell which of your other characters know them or can learn them.',
        },
      },
    },
  },
  {
    version = '2.1.0',
    sections = {
      {
        title = 'PvP gear',
        lines = {
          'The PvP gear is listed by PvP rank. The epic pieces of the Emboldened Seals are at their rank.',
        },
      },
    },
  },
  {
    version = '2.0.0',
    sections = {
      {
        title = 'Themes',
        lines = {
          'Pick a look for the windows in the settings (/iteminfo settings): Classic, Modern or Forever.',
        },
      },
      {
        title = 'A new look',
        lines = {
          'Item details are split into cards and the menu has icons.',
          'Adding to the shopping list is now a button.',
        },
      },
    },
  },
  {
    version = '1.31.0',
    sections = {
      {
        title = 'Shopping list',
        lines = {
          'Add recipes from the window and see all the materials you still need, intermediate parts included.',
          'The shopping list opens with the auction house.',
        },
      },
      {
        title = 'Gathering',
        lines = {
          'Herbs and ores now tell which nodes they come from, the skill needed and the zones. See the Gathering categories.',
        },
      },
      {
        title = 'Map',
        lines = {
          'Click a vendor, creature, quest giver or herb zone in the window to see it on the world map. With TomTom, a waypoint is set too.',
          'The wishlist pins now show vendors, quest givers, herbs and veins too.',
        },
      },
    },
  },
  {
    version = '1.28.0',
    sections = {
      {
        title = 'Window and text size',
        lines = {
          'The tooltip settings have a Text size, up to 150%, which makes ItemInfo\'s windows and their text larger.',
          'Drag a bottom corner of the main window to resize it: the details get the added width, and every list the added height.',
        },
      },
      {
        title = 'PvP gear',
        lines = {
          'Druids now see polearms among the PvP gear, as they can train them in Forever.',
        },
      },
    },
  },
  {
    version = '1.27.0',
    sections = {
      {
        title = 'PvP gear',
        lines = {
          'Alliance and Horde now unfold into the classes: pick one to see only the honor gear it can wear, and what an Emboldened Seal turns into for it.',
          'What the battleground factions sell for reputation has a heading of its own, PvP reputation.',
        },
      },
    },
  },
  {
    version = '1.26.1',
    sections = {
      {
        title = 'PvP gear',
        lines = {
          'PvP gear has a heading of its own in the categories, apart from the loot, with its lists right under it.',
        },
      },
    },
  },
  {
    version = '1.26.0',
    sections = {
      {
        title = 'Reputation rewards',
        lines = {
          'PvP gear now lists what the battleground factions sell for reputation, under a header for each faction and standing. Pick a battleground under it to see only its own.',
        },
      },
    },
  },
  {
    version = '1.25.0',
    sections = {
      {
        title = 'Emboldened Seals',
        lines = {
          'A rare Premier piece now says which epic piece its Emboldened Seal turns it into, and the epic piece what it is made of.',
          "A seal lists your class's pieces, and the PvP rank and Honor it takes are shown with them.",
          'The weapons, shields and tomes of the PvP vendors say the PvP rank they take.',
        },
      },
    },
  },
  {
    version = '1.24.0',
    sections = {
      {
        title = 'Sharing a comparison',
        lines = {
          'The Share button of the compare window tells the comparison in party, raid or guild chat, or in a whisper, to players without ItemInfo too.',
          "Each item comes with its link and how its stats differ from the reference's. /iteminfo compare share does the same.",
        },
      },
    },
  },
  {
    version = '1.23.1',
    sections = {
      {
        title = 'Reagents put right',
        lines = {
          "The reagents now come from the game's own tables, hotfixes included. Some recipes had lost a reagent, such as the fish of the Plated Armorfish or the Black Lotus of the flasks, and Forever has lowered what some potions and flasks take.",
          "Sell prices changed by the game are now taken over as items are seen. To bring all of them up to date at once, for ordering a search by sell price, type /iteminfo rebuild.",
        },
      },
    },
  },
  {
    version = '1.23.0',
    sections = {
      {
        title = 'Tier 1 tokens',
        lines = {
          "The tooltip of a Corrupted Helm, Pauldrons, Chestguard or Boots token says what it upgrades into: your class's new Tier 1 piece worn there.",
          'A Tier 1 piece names the token it is upgraded from.',
        },
      },
    },
  },
  {
    version = '1.22.1',
    sections = {
      {
        title = 'More raid loot',
        lines = {
          'Hyjal Summit, Barrow Deeps and Onyxia list the loot seen since the last update, such as more of Sylvestris Dusksong and the Well of Sorrow.',
        },
      },
    },
  },
  {
    version = '1.22.0',
    sections = {
      {
        title = 'Dungeons',
        lines = {
          'The new Dungeons category lists the loot of every dungeon boss by boss, with what Forever added to them, such as the Tooth of the Matriarch.',
        },
      },
      {
        title = 'Filter by item type',
        lines = {
          'The Filter has an Item type button: keep only daggers, cloth, shields and the other types of weapons and armor, in any category.',
        },
      },
      {
        title = 'A tidier category list',
        lines = {
          'The categories are told in groups, Items, Loot and Crafting, by a line with a title.',
        },
      },
    },
  },
  {
    version = '1.21.0',
    sections = {
      {
        title = 'PvP gear',
        lines = {
          "The new PvP gear category lists the honor gear of the PvP vendors for each faction: the Premier weapons, shields and tomes, the armor, cloaks and seals, and the insignia.",
        },
      },
    },
  },
  {
    version = '1.20.1',
    sections = {
      {
        title = 'Recipes as the game has them',
        lines = {
          'The reagents of 363 recipes now follow the game itself, which had changed them since the data was made. Crafting costs are lower where a reagent was dropped, such as the dyes of the Runecloth Bag.',
        },
      },
    },
  },
  {
    version = '1.19.0',
    sections = {
      {
        title = 'Forever tier sets',
        lines = {
          "The Tier sets window lists Forever's own Tier 1: 18 class sets of item level 65. They take the place of Classic's T1, T2, T2.5 and T3, which the game does not have.",
        },
      },
      {
        title = 'More raid loot',
        lines = {
          'Hyjal Summit and Barrow Deeps list the loot seen since: new bosses such as the Wild King and Elder Tangleclaw, and the trash of both raids.',
        },
      },
    },
  },
  {
    version = '1.18.0',
    sections = {
      {
        title = 'The raids',
        lines = {
          "Raids is a new category: Hyjal Summit, Barrow Deeps and Onyxia's Lair, their loot listed boss by boss. Raid loot only becomes known once it has dropped, so more will follow.",
          'Loot the game does not tell about yet can be searched by its name, e.g. Moonwake Bands.',
          'The tooltip of raid loot, and of the new dungeon loot, names the creature that drops it.',
        },
      },
      {
        title = 'Recipes as Forever has them',
        lines = {
          'Reagents, required skill and the yellow and green levels of the recipes Forever changed now match the game, and six Blacksmithing plans are listed as the Leatherworking patterns they are.',
          'The quests, creatures and sets are up to date as well.',
        },
      },
    },
  },
  {
    version = '1.17.0',
    sections = {
      {
        title = 'Dungeon set upgrades',
        lines = {
          'The tooltip of a Dungeon Set 2 (T0.5) piece names the Dungeon Set 1 (T0) piece its quest takes, and a T0 piece names the T0.5 piece it becomes.',
          'Both tell whether you already have that piece. The tooltip settings place the section or turn it off, like the others.',
        },
      },
      {
        title = 'T0.5 pieces for each role',
        lines = {
          "Forever's quests offer a T0.5 piece for each role. The Tier sets window lists them as T0.5 roles.",
          'Their tooltip names the quest that offers them, the T0 piece it takes and the other roles\' pieces worn in the same place.',
        },
      },
    },
  },
  {
    version = '1.16.0',
    sections = {
      {
        title = 'Search by reagent',
        lines = {
          'Turn on Used in in the Filter panel and search for a reagent, e.g. wool cloth, to list everything made with it, in any category.',
          'An exact name stands alone: linen cloth lists what takes Linen Cloth, not what takes Bolts of Linen Cloth.',
          'Pick a profession as well to see only its recipes, with the skill each needs.',
        },
      },
    },
  },
  {
    version = '1.15.0',
    sections = {
      {
        title = 'Crafting cost',
        lines = {
          'Crafted items tell in their tooltips what crafting them costs at the prices of your last Auctionator scan, each reagent at the cheaper of the auction house and a vendor.',
          'What you already have in your bags and bank is taken off what is left to buy, and the profit after the auction house cut is shown beside the auction price.',
          'Hold Shift for the price of each reagent. The tooltip settings place the section and choose what it shows, like the others.',
        },
      },
    },
  },
  {
    version = '1.14.0',
    sections = {
      {
        title = 'Tooltip settings',
        lines = {
          'Choose what item tooltips show, in which order, and how much of it: /iteminfo settings, or right-click the minimap button.',
          'Each section can show always, only while Shift is held, or never, list more or fewer lines, and leave out details such as zones, prices or guild members.',
          'The Compact and Minimal presets put vendors and drops first and trim the rest. A preview beside the window shows the result as you go.',
        },
      },
      {
        title = 'Trying items on',
        lines = {
          'Ctrl-click a piece of gear in the ItemInfo window or in the comparison to see it on your character in the dressing room, as anywhere else in the game.',
        },
      },
    },
  },
  {
    version = '1.13.0',
    sections = {
      {
        title = 'Finished quest items',
        lines = {
          'A quest item now says in its tooltip when no quest needs it anymore: every quest that uses it is completed by this character. Its bag slot can be freed.',
          'ItemInfo stays cautious: items that may still be needed, can be traded, or are rare or better say nothing. /iteminfo questitems turns this off.',
        },
      },
    },
  },
  {
    version = '1.12.0',
    sections = {
      {
        title = 'Comparing items',
        lines = {
          'The Compare button beside the wishlist star puts items side by side in a window of their own, as many as you like.',
          "Their stats line up row by row, and each item tells how much it differs from the first one. Right-click an item's name to compare the others against it.",
          'Ctrl-Alt-click an item in your bags or a chat link to add it. /iteminfo compareclick changes the click.',
        },
      },
    },
  },
  {
    version = '1.11.0',
    sections = {
      {
        title = 'Search by item text',
        lines = {
          'The search finds weapons, armor and bags by their tooltips as well: 18 slot lists the 18 slot bags, hit 1% the items that improve your chance to hit by 1%.',
          'The words must be on one line of the tooltip, in any order, and numbers match whole. Items found this way come after those whose names match.',
          'ItemInfo reads the tooltips once, slowly in the background. The Filter panel turns this off.',
        },
      },
    },
  },
  {
    version = '1.10.0',
    sections = {
      {
        title = 'Sorting results',
        lines = {
          'The Sort button orders the results by name, quality, required level, item level or sell price, and bags and quivers by their slots.',
          'Pick the chosen order again to reverse it. Professions, creatures and the wishlist keep their own order until you pick another.',
        },
      },
      {
        title = 'Tier sets',
        lines = {
          'The Tier sets button at the top lists the pieces of the T0, T0.5, T1, T2, T2.5 and T3 sets, set by set.',
          'Pick a tier and your class or every class. Filters and sorting apply to them as well.',
          "The PvP class sets of Forever are there too, rare and epic, of your faction or the other.",
        },
      },
    },
  },
  {
    version = '1.9.0',
    sections = {
      {
        title = 'Search filters',
        lines = {
          'The Filter button beside the search narrows the results to item qualities and a range of required levels, in any category.',
          'With a filter on, every item can be listed without typing a name, e.g. all epic items for levels 50 to 60.',
        },
      },
    },
  },
  {
    version = '1.8.0',
    sections = {
      {
        title = 'Wishlist by zone',
        lines = {
          'The wishlist is grouped by the zones its items are sold, dropped or rewarded in, the zone you are in first.',
          'Crafted items and world drops have a group of their own.',
        },
      },
    },
  },
  {
    version = '1.7.0',
    sections = {
      {
        title = 'Crafters of your guild',
        lines = {
          'Tooltips and the window tell who in your guild knows a recipe or can make an item, those online first. A click in the window whispers them.',
          'The ItemInfo users of your guild share the recipes of their characters with each other. /iteminfo guild stops sharing yours.',
        },
      },
    },
  },
  {
    version = '1.6.0',
    sections = {
      {
        title = 'Recipes you can learn',
        lines = {
          'Recipe tooltips tell whether you know the recipe, can learn it now or at which skill, and the same for your other characters on the realm.',
          'Open each profession window once on every character, so that ItemInfo learns the recipes it knows.',
        },
      },
      {
        title = 'Crafting your wishlist',
        lines = {
          'For a crafted item on your wishlist, the tooltips of its reagents show how many you have, and the chat tells when you get more.',
          'The window shows the same beside each reagent.',
        },
      },
      {
        title = 'Quest items',
        lines = {
          'Items a quest asks for name it in their tooltip, the quests in your log first.',
          'Creature tooltips list what your quests ask for right after the wishlist.',
        },
      },
      {
        title = 'Drops and the map',
        lines = {
          'Bosses of dungeons and raids show how often they drop their loot.',
          'Wishlist stars on a zone map now cover every place the creature roams.',
        },
      },
      {
        title = 'Mage scrolls',
        lines = {
          'Undeciphered scrolls list what a mage may decipher them into, and deciphered ones which scrolls they may come from.',
        },
      },
    },
  },
  {
    version = '1.5.4',
    sections = {
      {
        title = 'What a creature drops',
        lines = {
          'Hover or target a creature: its tooltip lists the few items worth knowing that it drops, its own loot first. Hold Shift for more.',
          'The look-up key over a creature, or /iteminfo target, lists everything it drops in the window.',
          'Choose what creature tooltips show with /iteminfo creature.',
        },
      },
      {
        title = 'Wishlist',
        lines = {
          "Click the star beside an item's name in the window to add it to the wishlist of your character.",
          'Stars on the world map show where the creatures that drop them are. Hide them with /iteminfo map.',
          'Targeting a creature that drops one of them, or opening a vendor that sells one, tells you in chat.',
          'Getting one takes it off the list. Turn the alerts off with /iteminfo alerts.',
        },
      },
    },
  },
}

function WhatsNew:_Create()
  local frame = ns.Theme:CreateFrame('ItemInfoWhatsNewFrame', UIParent)
  self.frame = frame

  frame:SetSize(WIDTH, HEIGHT)
  -- Held by its top, so that unfolding a version grows it downwards
  frame:SetPoint('TOP', 0, -120)
  frame:SetFrameStrata('DIALOG')
  frame:SetToplevel(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:RegisterForDrag('LeftButton')
  frame:SetScript('OnDragStart', frame.StartMoving)
  frame:SetScript('OnDragStop', frame.StopMovingOrSizing)
  ns.Window:Register(frame)
  frame:Hide()

  ns.Theme:Skin(frame, 'page')

  -- Escape closes the page
  table.insert(UISpecialFrames, 'ItemInfoWhatsNewFrame')

  local logo = frame:CreateTexture(nil, 'ARTWORK')
  logo:SetTexture(ns.LOGO)
  logo:SetSize(40, 40)
  logo:SetPoint('TOPLEFT', PADDING - 4, -PADDING + 6)

  local title = frame:CreateFontString(nil, 'ARTWORK', 'GameFontNormalLarge')
  title:SetPoint('TOPLEFT', logo, 'TOPRIGHT', 6, -4)
  self.title = title

  local subtitle = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  subtitle:SetPoint('TOPLEFT', title, 'BOTTOMLEFT', 0, -3)
  subtitle:SetText(L['What is new in the recent versions'])

  local close = ns.Theme:CloseButton(frame)
  ns.Theme:PlaceClose(frame, close)

  local done = ns.Theme:Button(frame)
  done:SetSize(110, 22)
  done:SetPoint('BOTTOMRIGHT', -PADDING, PADDING - 4)
  done:SetText(_G.OKAY or L['Got it'])
  done:SetScript('OnClick', function()
    frame:Hide()
  end)

  local footer = frame:CreateFontString(nil, 'ARTWORK', 'GameFontDisableSmall')
  footer:SetPoint('BOTTOMLEFT', PADDING, PADDING + 2)
  footer:SetPoint('RIGHT', done, 'LEFT', -8, 0)
  footer:SetJustifyH('LEFT')
  footer:SetText(L['/iteminfo news shows this page again.'])

  self.texts = {}
  self.headers = {}
end

-- Returns the button of a version, creating it when there are not enough
function WhatsNew:_Header(index)
  local header = self.headers[index]

  if header == nil then
    header = CreateFrame('Button', nil, self.frame)
    ns.Theme:Highlight(header)

    local icon = header:CreateTexture(nil, 'ARTWORK')
    icon:SetSize(14, 14)
    icon:SetPoint('TOPLEFT', 2, -2)
    header.icon = icon

    local text = header:CreateFontString(nil, 'ARTWORK', 'GameFontNormal')
    text:SetPoint('TOPLEFT', icon, 'TOPRIGHT', 6, 0)
    text:SetJustifyH('LEFT')
    text:SetJustifyV('TOP')
    text:SetWordWrap(true)
    header.text = text

    header:SetScript('OnClick', function()
      self:Toggle(header.version)
    end)

    self.headers[index] = header
  end

  return header
end

-- Returns a text of the page, creating it when there are not enough
function WhatsNew:_Text(index)
  local text = self.texts[index]

  if text == nil then
    text = self.frame:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
    text:SetJustifyH('LEFT')
    text:SetJustifyV('TOP')
    text:SetWordWrap(true)
    self.texts[index] = text
  end

  return text
end

-- Returns the summary of a version: the titles of its sections
function WhatsNew:GetSummary(notes)
  local titles = {}

  for _, section in ipairs(notes.sections) do
    titles[#titles + 1] = L[section.title]
  end

  return table.concat(titles, ', ')
end

-- Fills the page with the last versions, the unfolded one with its notes
function WhatsNew:_Fill()
  self.title:SetText(L['ItemInfo %s']:format(self.NOTES[1].version))

  local width = WIDTH - PADDING * 2
  local top = -PADDING - 46
  local count = 0
  local shown = math.min(VERSIONS, #self.NOTES)

  local function Add(content, font, indent, gap)
    count = count + 1
    local text = self:_Text(count)

    top = top - gap
    text:SetFontObject(font)
    text:ClearAllPoints()
    text:SetPoint('TOPLEFT', PADDING + indent, top)
    text:SetWidth(width - indent)
    text:SetText(content)
    text:Show()
    top = top - (text:GetStringHeight() or 14)
  end

  for index = 1, shown do
    local notes = self.NOTES[index]
    local isOpen = notes.version == self.expanded
    local header = self:_Header(index)

    top = top - (index > 1 and 10 or 0)
    header.version = notes.version
    header.icon:SetTexture(isOpen and MINUS or PLUS)
    header.text:SetWidth(width - 22)
    header.text:SetText(GOLD .. notes.version .. '|r  ' .. GRAY .. self:GetSummary(notes) .. '|r')
    header:ClearAllPoints()
    header:SetPoint('TOPLEFT', PADDING, top)
    header:SetSize(width, math.max(18, (header.text:GetStringHeight() or 14) + 4))
    header:Show()
    top = top - header:GetHeight()

    if isOpen then
      for sectionIndex, section in ipairs(notes.sections) do
        Add(GOLD .. L[section.title] .. '|r', GameFontNormal, 22, sectionIndex > 1 and 10 or 6)

        for _, line in ipairs(section.lines) do
          Add(GRAY .. '-|r ' .. L[line], GameFontHighlight, 30, 5)
        end
      end
    end
  end

  for index = shown + 1, #self.headers do
    self.headers[index]:Hide()
  end

  for index = count + 1, #self.texts do
    self.texts[index]:Hide()
  end

  self.versions = shown
  self.lines = count

  -- The page grows with the notes, the footer and button below them
  self.frame:SetHeight(math.max(HEIGHT, -top + 56))
end

-- Unfolds the notes of a version, or folds them if they are unfolded
function WhatsNew:Toggle(version)
  self.expanded = self.expanded ~= version and version or nil
  self:_Fill()
end

-- Shows the last versions, the newest unfolded
function WhatsNew:Show()
  if self.frame == nil then
    self:_Create()
  end

  self.expanded = self.NOTES[1].version
  self:_Fill()
  self.frame:Show()
end

-- Shows the page if the newest notes are unseen, once the chat has settled
-- after login and never in combat
function WhatsNew:Init(saved, isFirstRun)
  local newest = self.NOTES[1].version

  if isFirstRun then
    saved.whatsNew = newest
  end

  if saved.whatsNew == newest then
    return
  end

  C_Timer.After(4, function()
    if InCombatLockdown() then
      ns.On('PLAYER_REGEN_ENABLED', function()
        if saved.whatsNew ~= newest then
          saved.whatsNew = newest
          self:Show()
        end
      end)
      return
    end

    saved.whatsNew = newest
    self:Show()
  end)
end
