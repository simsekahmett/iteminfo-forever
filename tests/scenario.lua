local ns = NS
local function add(id, name, t) t = t or {}; t.name = name; ITEMS[id] = t end
add(5764, 'Green Silk Pack', { quality = 2, class = 1, sub = 0, typeName = 'Container', subName = 'Bag', price = 2000, slots = 10 })
add(4238, 'Linen Bag', { class = 1, sub = 0, typeName = 'Container', subName = 'Bag', price = 100, slots = 6 })
add(4245, 'Large Sack', { class = 1, sub = 0, typeName = 'Container', subName = 'Bag', price = 500, slots = 14 })
local ring = { class = 4, sub = 0, typeName = 'Armor', subName = 'Miscellaneous', slot = 'INVTYPE_FINGER' }
local function withLines(lines) local t = {} for k, v in pairs(ring) do t[k] = v end t.lines = lines return t end
add(19384, "Master Dragonslayer's Ring", withLines({ 'Unique', 'Finger', '+14 Stamina', 'Equip: Improves your chance to hit by 1%.' }))
add(19382, 'Pure Elementium Band', withLines({ 'Finger', 'Equip: Improves your chance to hit by 11%.' }))
add(19383, 'Band of Accuria', withLines({ 'Equip: Improves your chance to get a critical strike by 1%.', 'Equip: Restores 5 hit points every 5 sec.' }))
add(5774, 'Pattern: Green Silk Pack', { quality = 2, class = 9, sub = 2, typeName = 'Recipe', subName = 'Tailoring', price = 200 })
add(5772, 'Pattern: Red Woolen Bag', { class = 9, sub = 2, typeName = 'Recipe', subName = 'Tailoring', price = 125 })
add(4305, 'Bolt of Silk Cloth', { class = 7, typeName = 'Trade Goods', subName = 'Cloth', price = 150 })
add(4234, 'Heavy Leather', { class = 7, typeName = 'Trade Goods', subName = 'Leather' })
add(2321, 'Fine Thread', { class = 7, typeName = 'Trade Goods', subName = 'Other' })
add(2605, 'Green Dye', { class = 7, typeName = 'Trade Goods', subName = 'Other', price = 25 })
add(12037, 'Mystery Meat', { class = 7, typeName = 'Trade Goods', subName = 'Meat', price = 87 })
add(7065, 'Green Silk Armor', { quality = 2, class = 4, sub = 1, typeName = 'Armor', subName = 'Cloth', slot = 'INVTYPE_ROBE' })
add(300, 'Monster - Sword', {})
add(301, 'Ünïted GREEN Écu', {})
add(302, 'Зелёный Плащ', {})
for id = 100000, 102999 do add(id, 'Filler ' .. id, { hidden = id % 10 == 0 }) end
add(289560, 'Formula: Enchant Boots - Speed', { class = 9, sub = 8, typeName = 'Recipe', subName = 'Enchanting' })

FireEvent('PLAYER_LOGIN')
assert(SlashCmdList.ITEMINFO, 'slash command missing')
Tick(6)
assert(ns.Scanner:IsScanning(), 'scan did not start')

-- Search whilst scanning
SlashCmdList.ITEMINFO('green')
local n = 0
while ns.Scanner:IsScanning() do
  Tick(0.05); n = n + 1
  assert(n < 20000, 'scan never finished at ' .. ns.Scanner:GetProgress())
end
local expected = 0
for id, i in pairs(ITEMS) do if not i.hidden and id ~= 300 then expected = expected + 1 end end
-- A query dropped on every attempt is left for the daily recheck
assert(ns.Scanner:GetItemCount() >= expected - 2, ns.Scanner:GetItemCount() .. ' ~= ' .. expected)
assert(not ns.Scanner:IsIncomplete() and not ns.Scanner:IsStale(), 'still incomplete')
print('scan: ' .. expected .. ' items in ' .. n .. ' frames, ' .. QUERIES .. ' queries')

local UI, DB = ns.UI, ns.DB
local function dump(title)
  print('--- ' .. title)
  for _, l in ipairs(UI.detailLines) do
    print(string.rep('  ', l.indent or 0) .. (l.text or '') .. (l.right and ('   [' .. tostring(l.right) .. ']') or ''))
  end
end
local function has(refs, ref) for _, r in ipairs(refs) do if r == ref then return true end end end

SlashCmdList.ITEMINFO('green')
assert(has(UI.resultRefs, 5764) and has(UI.resultRefs, 2605) and has(UI.resultRefs, 301), 'substring search')
assert(not has(UI.resultRefs, 4305))
print('"green": ' .. #UI.resultRefs .. ' results')
SlashCmdList.ITEMINFO('ÉCU'); assert(has(UI.resultRefs, 301), 'latin-1 case')
SlashCmdList.ITEMINFO('ЗЕЛЁНЫЙ'); assert(has(UI.resultRefs, 302), 'cyrillic case')

SlashCmdList.ITEMINFO('Green Silk Pack'); assert(UI.selected == 5764); dump('Green Silk Pack')
SlashCmdList.ITEMINFO('|cffffffff|Hitem:12037::::::::|h[Mystery Meat]|h|r'); assert(UI.selected == 12037); dump('Mystery Meat')
SlashCmdList.ITEMINFO('5774'); assert(UI.selected == 5774); dump('Pattern: Green Silk Pack')
FireEvent('MERCHANT_SHOW')
SlashCmdList.ITEMINFO('5772'); dump('Pattern: Red Woolen Bag (after visiting a vendor)')
SlashCmdList.ITEMINFO('Spell 1328948'); assert(UI.selected == -1328948, tostring(UI.selected)); dump('Enchant (spell)')
UI:Back(); assert(UI.selected == 5772); UI:Back(); UI:Back(); UI:Back(); UI:Back(); UI:Back()

-- Every tree node, twice (expand & collapse)
UI.editBox:SetText('')
for pass = 1, 2 do
  local i = 1
  while i <= #UI.nodes do
    local node = UI.nodes[i]
    UI:_OnTreeClick(node)
    if node.filter and node.filter.prof == 8 then
      assert(has(UI.resultRefs, 5764), 'tailoring list'); assert(UI.resultSkills[5764] == 140)
    end
    i = i + 1
  end
end
print('tree nodes: ' .. #UI.nodes)
UI.editBox:SetText('silk'); UI.selectedNode = 'prof8'; UI.filter = { prof = 8 }; UI:Search()
print('tailoring + "silk": ' .. #UI.resultRefs .. ' results')

-- Clicking a result selects that result, not the last one rendered
UI.editBox:SetText('green'); UI.selectedNode = 'all'; UI.filter = nil; UI:Search()
assert(#UI.resultRefs >= 3)
local first = UI.results.rows[1]
first.scripts.OnClick(first); assert(UI.selected == UI.resultRefs[1], 'row click selects its own entry')

-- Rows: render, hover and click
for _, list in ipairs({ UI.tree, UI.results, UI.details }) do
  list:SetOffset(3); list:ScrollTo(1)
  for _, row in ipairs(list.rows) do
    if row.entry then row.scripts.OnEnter(row); row.scripts.OnLeave(row); row.scripts.OnClick(row) end
  end
  list.frame.scripts.OnMouseWheel(list.frame, -1)
end
UI.editBox.scripts.OnTextChanged(UI.editBox, true); Tick(1); Tick(1)
ItemInfoMinimapButton.scripts.OnDragStart(); ItemInfoMinimapButton.scripts.OnUpdate(); ItemInfoMinimapButton.scripts.OnDragStop()
ItemInfoMinimapButton.scripts.OnEnter(); ItemInfoMinimapButton.scripts.OnClick(); ItemInfoMinimapButton.scripts.OnClick()
-- A category change clears the details, the same category keeps them
UI:Select(5764); UI:Select(4305)
for _, node in ipairs(UI.nodes) do if node.key == UI.selectedNode then UI:_OnTreeClick(node) end end
assert(UI.selected == 4305, 'same category keeps the details')
for _, node in ipairs(UI.nodes) do if node.filter and node.key ~= UI.selectedNode then UI:_OnTreeClick(node) break end end
assert(UI.selected == nil and #UI.detailLines == 0 and #UI.history == 0, 'category change clears the details')

-- An update finds what's new without discarding the database
add(250000, 'Brand New Item', {}); local before = ns.Scanner:GetItemCount()
SlashCmdList.ITEMINFO('update'); assert(ns.Scanner:IsScanning()); n = 0
while ns.Scanner:IsScanning() do Tick(0.05); n = n + 1; assert(n < 20000) end
assert(ns.Scanner:GetName(250000) == 'Brand New Item' and ns.Scanner:GetItemCount() >= before + 1, 'update')
expected = expected + 1
for _, c in ipairs({ '', '', 'help', 'minimap', 'minimap', 'rebuild', 'rebuild', 'nothing matches this' }) do SlashCmdList.ITEMINFO(c) end
assert(ns.Scanner:IsScanning()); n = 0
while ns.Scanner:IsScanning() do Tick(0.05); n = n + 1; assert(n < 20000) end
assert(ns.Scanner:GetItemCount() >= expected - 2, 'rebuild count')
for _, m in ipairs(CHATLOG) do print('chat> ' .. m) end

-- A patch makes the database stale, which a login then scans for
ns.Scanner.db.build = ns.Scanner.db.build - 1
assert(ns.Scanner:IsStale() and not ns.Scanner:IsIncomplete(), 'stale after a patch')

-- Item names typed in the chat
do
  local ChatComplete = ns.ChatComplete
  local box = ChatFrame1EditBox
  local function typed(text)
    box:SetText(text); box:SetCursorPosition(#text)
    box.scripts.OnTextChanged(box, true)
  end
  local function key(name) ChatComplete.keys.scripts.OnKeyDown(ChatComplete.keys, name) end

  typed('WTS [g'); assert(not ChatComplete:IsOpen(), 'one letter is not enough')
  typed('/run x[gr'); assert(not ChatComplete:IsOpen(), 'code is left alone')
  typed('WTS [green'); assert(ChatComplete:IsOpen() and has(ChatComplete.results, 5764), 'matches listed')
  assert(ChatComplete.results[1] == 2605, 'names starting with the text come first, by name')
  Tick(1)
  local shown
  function GameTooltip:SetItemByID(itemId) shown = itemId end
  key('DOWN'); assert(ChatComplete.selected == 2); assert(shown == ChatComplete.results[2], 'tooltip follows the arrows')
  key('UP'); assert(ChatComplete.selected == 1); assert(shown == ChatComplete.results[1])
  assert(ChatComplete.keys.propagate == false, 'the arrows are kept from the chat')
  key('A'); assert(ChatComplete.keys.propagate == true, 'other keys are not')
  key('TAB')
  assert(box:GetText() == 'WTS ' .. select(2, ns.GetItemInfo(2605)), box:GetText())
  assert(not ChatComplete:IsOpen())
  typed(box:GetText()); assert(not ChatComplete:IsOpen(), 'a link does not open the list')
  typed('[silk'); key('ESCAPE'); assert(not ChatComplete:IsOpen() and box:GetText() == '[silk')

  COMBAT = true
  typed('[silk'); assert(ChatComplete:IsOpen() and not ChatComplete.keys:IsShown(), 'no keys in combat')
  ChatComplete.frame.rows[1].scripts.OnClick(); assert(box:GetText():find('|Hitem:', 1, true), 'click in combat')
  COMBAT = false

  SlashCmdList.ITEMINFO('chat'); typed('[silk'); assert(not ChatComplete:IsOpen(), 'turned off')
  SlashCmdList.ITEMINFO('chat'); typed('[silk'); assert(ChatComplete:IsOpen())
  box.scripts.OnEditFocusLost(box); assert(not ChatComplete:IsOpen())
  GameTooltip.SetItemByID = nil; GameTooltip:Show()
  print('chat completion ok')
end

-- Item tooltips
local function tip(title, id)
  print('--- tooltip: ' .. title)
  for _, line in ipairs(ShowItemTooltip(id)) do print(line) end
  return #TIP
end
assert(tip('Green Silk Pack', 5764) > 5)
local folded = tip('Bolt of Silk Cloth (folded)', 4305)
assert(ns.Tooltip.folded ~= nil and ns.Tooltip.folded.itemId == 4305)
TIP_OWNER = CreateFrame('Frame')
-- The owner's OnEnter must never be called, it would taint action buttons
local entered = 0
TIP_OWNER:SetScript('OnEnter', function() entered = entered + 1 end)
ShowItemTooltip(4305)
SHIFT = true; FireEvent('MODIFIER_STATE_CHANGED', 'LSHIFT', 1)
assert(#TIP > folded, 'shift unfolds the list'); print('unfolded: ' .. #TIP .. ' lines')
SHIFT = false; FireEvent('MODIFIER_STATE_CHANGED', 'LSHIFT', 0); assert(#TIP == folded, 'release folds it again')
assert(entered == 0, 'the owner is not entered again')
-- Shift over another tooltip, after a folded one, refreshes nothing
local refreshes = REFRESHES
ShowItemTooltip(4305); TIP_ITEM = nil
SHIFT = true; FireEvent('MODIFIER_STATE_CHANGED', 'LSHIFT', 1); SHIFT = false
assert(REFRESHES == refreshes and entered == 0, 'stale fold is ignored')
ShowItemTooltip(4305); TIP_OWNER = CreateFrame('Frame')
SHIFT = true; FireEvent('MODIFIER_STATE_CHANGED', 'LSHIFT', 1); SHIFT = false
assert(REFRESHES == refreshes, 'another owner is ignored')
-- Hiding the tooltip forgets the fold
ShowItemTooltip(4305); GameTooltip.scripts.OnHide(GameTooltip)
assert(ns.Tooltip.folded == nil, 'fold forgotten on hide')
assert(tip('Filler (nothing to add)', 100001) == 0)
SlashCmdList.ITEMINFO('tooltip'); assert(#ShowItemTooltip(5764) == 0, 'tooltips off')
SlashCmdList.ITEMINFO('tooltip'); assert(#ShowItemTooltip(5764) > 5, 'tooltips on')

-- Tooltip settings: the order, visibility, lines and details of sections,
-- saved only as they differ from the defaults
do
  local Config, L = ns.TooltipConfig, ns.L
  local function at(lines, text)
    for index, line in ipairs(lines) do if line:find(text, 1, true) then return index end end
  end
  local function count(lines, text)
    local n = 0
    for _, line in ipairs(lines) do if line == text then n = n + 1 end end
    return n
  end
  local before = table.concat(ShowItemTooltip(4305), '\n')
  assert(Config:GetPreset() == 'default' and next(ItemInfoDB.tooltip.sections) == nil
           and ItemInfoDB.tooltip.order == nil, 'the defaults are saved as nothing')

  -- Moving a section
  local lines = ShowItemTooltip(4305)
  assert(at(lines, L['Used in']) < at(lines, L['Dropped by']), 'default order')
  for _ = 1, 4 do Config:Move('droppedBy', -1) end
  lines = ShowItemTooltip(4305)
  assert(at(lines, L['Dropped by']) < at(lines, L['Used in']) and ItemInfoDB.tooltip.order ~= nil, 'moved up')
  assert(not Config:Move(Config:GetOrder()[1], -1), 'the first cannot move up')
  for _ = 1, 4 do Config:Move('droppedBy', 1) end
  assert(ItemInfoDB.tooltip.order == nil and Config:GetPreset() == 'default', 'moved back is the default')

  -- An order saved by an earlier version gains the sections added since,
  -- and loses those that are gone
  ItemInfoDB.tooltip.order = { 'soldBy', 'usedIn', 'gone' }
  Config:Init(ItemInfoDB.tooltip)
  local order = Config:GetOrder()
  assert(#order == #Config.SECTIONS, 'every section once: ' .. table.concat(order, ' '))
  local position = {}
  for index, key in ipairs(order) do position[key] = index end
  assert(position.soldBy < position.usedIn and position.gone == nil, 'saved order kept')
  assert(position.droppedBy == position.soldBy + 1, 'a new section follows the one before it by default')
  Config:ApplyPreset('default')

  -- Shown only with Shift: a hint tells about it, and Shift unfolds it
  Config:SetShow('usedIn', 'shift')
  lines = ShowItemTooltip(4305)
  assert(at(lines, L['Used in']) == nil and at(lines, L['Hold Shift for more']), 'kept for Shift')
  assert(ns.Tooltip.folded ~= nil, 'Shift refreshes it')
  SHIFT = true; lines = ShowItemTooltip(4305); SHIFT = false
  assert(at(lines, L['Used in']) and not at(lines, L['Hold Shift for more']), 'shown with Shift')
  Config:SetShow('usedIn', 'off')
  lines = ShowItemTooltip(4305)
  assert(at(lines, L['Used in']) == nil and not at(lines, L['Hold Shift for more']), 'off')
  SHIFT = true; assert(at(ShowItemTooltip(4305), L['Used in']) == nil, 'off with Shift too'); SHIFT = false
  assert(not Config:SetShow('usedIn', 'sometimes'), 'unknown visibility')
  Config:SetShow('usedIn', 'always')
  assert(ItemInfoDB.tooltip.sections.usedIn == nil, 'always is the default')

  -- Lines: fewer, none but the title, and clamped
  Config:SetLimit('usedIn', 2)
  lines = ShowItemTooltip(4305)
  local header = at(lines, L['Used in'])
  assert(lines[header + 3]:find(L['Hold Shift for %d more']:format(103), 1, true), 'two lines: ' .. lines[header + 3])
  Config:SetLimit('usedIn', 0)
  lines = ShowItemTooltip(4305)
  header = at(lines, L['Used in'])
  assert(lines[header]:find('(105)', 1, true) and not at(lines, L['Hold Shift for %d more']:format(105)), 'title alone')
  assert(ns.Tooltip.folded ~= nil, 'Shift still unfolds a title alone')
  SHIFT = true; lines = ShowItemTooltip(4305); SHIFT = false
  assert(lines[at(lines, L['Used in']) + 41]:find('+65', 1, true), 'unfolded to forty')
  Config:SetLimit('usedIn', 99); assert(Config:GetLimit('usedIn') == Config.MAX_LIMIT, 'clamped')
  Config:SetLimit('usedIn', -3); assert(Config:GetLimit('usedIn') == 0, 'clamped to none')
  -- Shift showing no more than without it folds nothing
  Config:SetLimit('usedIn', 5); Config:SetExpanded('usedIn', 3)
  lines = ShowItemTooltip(4305)
  assert(lines[at(lines, L['Used in']) + 6]:find('+100', 1, true) and ns.Tooltip.folded == nil, 'fixed')
  Config:SetExpanded('usedIn', 40)
  assert(ItemInfoDB.tooltip.sections.usedIn == nil, 'back to the defaults')

  -- Details
  Config:SetDetail('usedIn', 'skill', false); Config:SetDetail('usedIn', 'icons', false)
  Config:SetDetail('created', 'reagents', false)
  lines = ShowItemTooltip(4305)
  header = at(lines, L['Used in'])
  assert(not lines[header]:find('|T', 1, true) and not lines[header + 1]:find('   [', 1, true), 'no skill, no icons: ' .. lines[header] .. ' ~ ' .. lines[header + 1])
  assert(not at(lines, '4x '), 'no reagents')
  Config:SetDetail('usedIn', 'skill', true); Config:SetDetail('usedIn', 'icons', true)
  Config:SetDetail('created', 'reagents', true)
  assert(next(ItemInfoDB.tooltip.sections) == nil, 'details back to the defaults')

  -- Without spacing, only the first section is set apart
  assert(count(ShowItemTooltip(4305), ' ') > 2)
  Config:SetSpacing(false); assert(count(ShowItemTooltip(4305), ' ') == 1, 'one blank line')
  Config:SetSpacing(true); assert(ItemInfoDB.tooltip.spacing == nil)

  -- Presets
  assert(Config:ApplyPreset('compact') and Config:GetPreset() == 'compact')
  lines = ShowItemTooltip(4305)
  assert(at(lines, L['Dropped by']) < at(lines, L['Used in']) and count(lines, ' ') == 1, 'compact')
  Config:SetLimit('usedIn', 3); assert(Config:GetPreset() == nil, 'changed, no preset')
  Config:ApplyPreset('minimal')
  lines = ShowItemTooltip(4305)
  assert(not at(lines, L['Used in']) and at(lines, L['Hold Shift for more']), 'minimal')
  assert(not at(lines, 'Alt-click'), 'no click hint')
  assert(not Config:ApplyPreset('nonsense'))
  Config:ApplyPreset('default')
  assert(table.concat(ShowItemTooltip(4305), '\n') == before, 'the default preset is as before')

  -- Saved presets, and the settings kept from before a preset
  ItemInfoDB.tooltip.previous = nil
  Config:ApplyPreset('default')
  Config:SetLimit('usedIn', 4); Config:SetShow('cost', 'shift'); Config:Move('hint', -1)
  local mine = table.concat(ShowItemTooltip(4305), '\n')
  assert(Config:GetPreset() == nil and Config:HasPrevious() == false, 'custom settings, nothing kept yet')
  Config:ApplyPreset('minimal')
  assert(Config:HasPrevious(), 'the custom settings are kept before a preset')
  assert(Config:RestorePrevious() and table.concat(ShowItemTooltip(4305), '\n') == mine, 'brought back')
  assert(not Config:HasPrevious(), 'the preset it replaced is not kept: a preset has it')
  assert(Config:SaveSaved('  Mine  ') and Config:GetSaved()[1] == 'Mine', 'saved, trimmed')
  assert(not Config:SaveSaved('   '), 'a name is needed')
  Config:ApplyPreset('compact'); Config:LoadSaved('Mine')
  assert(table.concat(ShowItemTooltip(4305), '\n') == mine, 'loaded')
  -- Settings a saved preset has are not kept again
  ItemInfoDB.tooltip.previous = nil
  Config:ApplyPreset('compact')
  assert(not Config:HasPrevious(), 'saved settings are not kept twice')
  assert(not Config:LoadSaved('Nope') and Config:DeleteSaved('Mine') and #Config:GetSaved() == 0, 'deleted')
  for index = 1, Config.MAX_SAVED do assert(Config:SaveSaved('p' .. index)) end
  assert(not Config:SaveSaved('one more') and Config:SaveSaved('p1'), 'a limit, but a name can be replaced')
  for index = 1, Config.MAX_SAVED do Config:DeleteSaved('p' .. index) end
  ItemInfoDB.tooltip.previous = nil
  Config:ApplyPreset('default')

  -- The switch of earlier versions for finished quest items is carried over
  ItemInfoDB.tooltip.questItems = false
  Config:Init(ItemInfoDB.tooltip)
  assert(Config:GetShow('finished') == 'off' and ItemInfoDB.tooltip.questItems == nil, 'questitems carried over')
  assert(ns.Tooltip:ToggleQuestItems() and Config:GetShow('finished') == 'always')

  -- The window
  local Settings = ns.TooltipSettings
  SlashCmdList.ITEMINFO('settings')
  assert(Settings.frame:IsShown() and Settings.rows.usedIn and Settings.rows.creature, 'opened')
  Settings.rows.usedIn.show.scripts.OnClick()
  assert(Config:GetShow('usedIn') == 'shift' and Settings.rows.usedIn.show:GetText() == L['With Shift'], 'cycled')
  Settings.rows.usedIn.limit.scripts.OnMouseWheel(Settings.rows.usedIn.limit, -1)
  assert(Config:GetLimit('usedIn') == 4 and Settings.rows.usedIn.limit.text:GetText() == '4', 'stepped')
  Settings:Select('soldBy')
  assert(Settings.detailChecks[2].detail == 'coords' and Settings.detailChecks[4]:IsShown() == false, 'details')
  Settings.detailChecks[2].scripts.OnClick()
  assert(not Config:HasDetail('soldBy', 'coords'), 'detail unchecked')
  Settings.rows.droppedBy.up.scripts.OnClick()
  assert(Config:GetOrder()[11] == 'droppedBy', 'moved from the window')
  Settings.presetButtons.default.scripts.OnClick()
  assert(Config:GetPreset() == 'default' and Settings.rows.usedIn.show:GetText() == L['Always'], 'preset')
  -- Saving a preset and loading it again, from the window
  ItemInfoDB.tooltip.previous = nil
  Settings.rows.usedIn.limit.scripts.OnMouseWheel(Settings.rows.usedIn.limit, 1)
  local mineLimit = Config:GetLimit('usedIn')
  Settings.saveButton.scripts.OnClick()
  assert(Settings.saveMenu:IsShown(), 'save menu')
  Settings.saveMenu.name:SetText('My tooltip')
  Settings.saveMenu.button.scripts.OnClick()
  assert(Config:GetSaved()[1] == 'My tooltip' and not Settings.saveMenu:IsShown(), 'saved from the window')
  Settings.presetButtons.minimal.scripts.OnClick()
  Settings.loadButton.scripts.OnClick()
  assert(Settings.loadMenu:IsShown() and Settings.loadMenu.entries[1]:IsShown(), 'load menu')
  Settings.loadMenu.entries[1].load.scripts.OnClick()
  assert(Config:GetPreset() == nil and Config:GetLimit('usedIn') == mineLimit and not Settings.loadMenu:IsShown(), 'loaded from the window')
  Settings.loadButton.scripts.OnClick()
  Settings.loadMenu.entries[1].delete.scripts.OnClick()
  assert(#Config:GetSaved() == 0 and not Settings.loadMenu.entries[1]:IsShown(), 'deleted from the window')
  Settings.loadMenu:Hide()
  ItemInfoDB.tooltip.previous = nil
  Settings.presetButtons.default.scripts.OnClick()
  for _ = 1, 3 do Settings.rows.creature.show.scripts.OnClick() end
  assert(ns.Tooltip:GetCreatureMode() == 'all', 'creature modes cycled round')
  local first = Settings:GetPreviewItem()
  Settings:StepPreview(1); assert(Settings:GetPreviewItem() ~= first)
  Settings:StepPreview(-1); assert(Settings:GetPreviewItem() == first, 'preview items')
  SlashCmdList.ITEMINFO('settings'); assert(not Settings.frame:IsShown(), 'closed')
  assert(table.concat(ShowItemTooltip(4305), '\n') == before, 'all back as before')
end

-- Crafting cost: each reagent at the cheaper of Auctionator's price and a
-- vendor's, what is left to buy, and the profit
do
  local Config, L, Prices = ns.TooltipConfig, ns.L, ns.Prices
  -- The prices of the real data would set every reagent's vendor price, only what
  -- the vendor visited above sells is priced here
  local buyPrices = ns.Data.buyPrices
  ns.Data.buyPrices = {}
  local function at(lines, text)
    for index, line in ipairs(lines) do if line:find(text, 1, true) then return index end end
  end
  local function line(lines, text) local index = at(lines, text); return index and lines[index] end

  assert(not Prices:IsAvailable() and not at(ShowItemTooltip(5764), L['Crafting cost']), 'no Auctionator, no cost')

  local auction, ages = {}, {}
  Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(caller, id) assert(caller == 'ItemInfo'); return auction[id] end,
    GetAuctionAgeByItemID = function(_, id) return ages[id] end,
    GetVendorPriceByItemID = function() error('changed API') end,
  } } }
  assert(Prices:IsAvailable())
  assert(not at(ShowItemTooltip(5764), L['Crafting cost']), 'a vendor price alone, no cost')

  -- Green Silk Pack: 5 Bolt of Silk Cloth, 3 Heavy Leather, 3 Fine Thread and
  -- a Green Dye, which the vendor visited above sells for 50
  -- (the dye has no auction price here: the vendor's is the one that counts)
  auction[4305], auction[4234], auction[2321] = 1000, 500, 200
  for id in pairs(auction) do ages[id] = 0 end
  local lines = ShowItemTooltip(5764)
  for _, text in ipairs(lines) do print(text) end
  assert(line(lines, L['Crafting cost']):find('[0g 71s 50c]', 1, true), 'cost, the dye from the vendor')
  assert(not at(lines, L['To buy']) and not at(lines, L['Profit']), 'nothing owned, no auction price')
  assert(ns.Tooltip.folded ~= nil, 'Shift lists the reagents')

  auction[5764], ages[5764] = 10000, 1
  lines = ShowItemTooltip(5764)
  assert(line(lines, L['Auction price']):find('[1g 0s 0c]', 1, true), 'auction price')
  assert(line(lines, L['Profit']):find('+|r0g 23s 50c', 1, true), 'profit after the cut: ' .. line(lines, L['Profit']))
  auction[5764] = 5000
  assert(line(ShowItemTooltip(5764), L['Profit']):find('-|r0g 24s 0c', 1, true), 'a loss')

  -- What is owned is taken off what is left to buy, the bank too
  ITEM_COUNTS[4305] = 5
  assert(line(ShowItemTooltip(5764), L['To buy']):find('[0g 21s 50c]', 1, true), 'to buy')
  BANK_COUNTS[4234], ITEM_COUNTS[2321], ITEM_COUNTS[2605] = 3, 5, 1
  lines = ShowItemTooltip(5764)
  assert(at(lines, L['You have every reagent']) and line(lines, L['Crafting cost']):find('[0g 71s 50c]', 1, true), 'all owned')
  Config:SetDetail('cost', 'bank', false)
  assert(line(ShowItemTooltip(5764), L['To buy']):find('[0g 15s 0c]', 1, true), 'without the bank')
  Config:SetDetail('cost', 'owned', false)
  lines = ShowItemTooltip(5764)
  assert(not at(lines, L['To buy']) and not at(lines, L['You have every reagent']), 'owned left out')
  Config:SetDetail('cost', 'bank', true); Config:SetDetail('cost', 'owned', true)

  -- Shift lists each reagent, what is owned and where its price comes from
  SHIFT = true; lines = ShowItemTooltip(5764); SHIFT = false
  for _, text in ipairs(lines) do print(text) end
  local reagent = line(lines, '(' .. L['have %d']:format(5) .. ')')
  assert(reagent and reagent:find('5x ', 1, true) and reagent:find('[0g 50s 0c]', 1, true), 'reagent')
  assert(line(lines, '(' .. L['have %d']:format(1) .. ')'):find(L['vendor'] .. '|r 0g 0s 50c', 1, true), 'from the vendor')

  -- A reagent with no price: the cost is a floor and there is no profit
  auction[2321] = nil
  lines = ShowItemTooltip(5764)
  assert(line(lines, L['Crafting cost']):find(L['at least %s']:format('0g 65s 50c'), 1, true), 'at least')
  assert(not at(lines, L['Profit']), 'no profit without every price')
  SHIFT = true; assert(at(ShowItemTooltip(5764), L['no price']), 'no price'); SHIFT = false
  auction[2321] = 200

  -- Old prices are grayed out
  ages[4305] = 5
  assert(line(ShowItemTooltip(5764), L['Crafting cost']):find('|cff909090', 1, true), 'stale')
  ages[4305] = nil
  assert(line(ShowItemTooltip(5764), L['Crafting cost']):find('|cff909090', 1, true), 'too old to tell')
  ages[4305] = 0

  -- Settings: profit off, the section off, and the reagents always listed
  Config:SetDetail('cost', 'profit', false)
  lines = ShowItemTooltip(5764)
  assert(not at(lines, L['Profit']) and not at(lines, L['Auction price']), 'no profit')
  Config:SetShow('cost', 'off'); assert(not at(ShowItemTooltip(5764), L['Crafting cost']), 'off')
  Config:ApplyPreset('default'); Config:SetLimit('cost', 4)
  lines = ShowItemTooltip(5764)
  assert(at(lines, '(' .. L['have %d']:format(5) .. ')') and not at(lines, L['Hold Shift for more']), 'reagents without Shift')
  Config:ApplyPreset('minimal')
  assert(not at(ShowItemTooltip(5764), L['Crafting cost']), 'minimal keeps it for Shift')
  Config:ApplyPreset('default')

  -- A Waylaid Crate (Journeyman Herbs): the cheapest of its bundles, Shift lists
  -- the others by price, those without one last
  local crate = 248686
  assert(not at(ShowItemTooltip(crate), L['Cheapest to fill']), 'no price, no cost')
  auction[3820], auction[2453], auction[3355], auction[3369] = 900, 400, 700, 300
  ages[3820], ages[2453], ages[3355], ages[3369] = 0, 0, 0, 0
  lines = ShowItemTooltip(crate)
  for _, text in ipairs(lines) do print(text) end
  assert(line(lines, L['Cheapest to fill']):find('[0g 30s 0c]', 1, true), 'the cheapest bundle')
  assert(at(lines, '10x ') and not at(lines, L['no price']), 'only the cheapest without Shift')
  assert(ns.Tooltip.folded ~= nil, 'Shift lists the bundles')
  SHIFT = true; lines = ShowItemTooltip(crate); SHIFT = false
  for _, text in ipairs(lines) do print(text) end
  local first = at(lines, L['Cheapest to fill'])
  for offset, total in ipairs({ '[0g 30s 0c]', '[0g 40s 0c]', '[0g 70s 0c]', '[0g 90s 0c]' }) do
    assert(lines[first + offset]:find(total, 1, true), 'bundle ' .. offset .. ': ' .. lines[first + offset])
  end
  assert(lines[first + 5]:find(L['no price'], 1, true), 'no price last')
  Config:SetShow('cost', 'off'); assert(at(ShowItemTooltip(crate), L['Cheapest to fill']), 'its own section')
  Config:SetShow('crate', 'off'); assert(not at(ShowItemTooltip(crate), L['Cheapest to fill']), 'off')
  Config:ApplyPreset('minimal')
  assert(not at(ShowItemTooltip(crate), L['Cheapest to fill']), 'minimal keeps it for Shift')
  Config:ApplyPreset('default')

  -- An Auctionator that fails is ignored
  Auctionator.API.v1.GetAuctionPriceByItemID = function() error('changed API') end
  assert(not at(ShowItemTooltip(5764), L['Crafting cost']), 'a failing API shows nothing')

  ns.Data.buyPrices = buyPrices
  Auctionator = nil
  ITEM_COUNTS[4305], ITEM_COUNTS[2321], ITEM_COUNTS[2605], BANK_COUNTS[4234] = nil, nil, nil, nil
end

-- A login with a complete database reports its state instead of scanning
ns.Scanner.db.build = ns.Scanner.build
local chatCount = #CHATLOG
FireEvent('PLAYER_LOGIN'); Tick(6)
assert(not ns.Scanner:IsScanning(), 'no scan when up to date')
assert(CHATLOG[#CHATLOG]:find(tostring(ns.DB:GetRecipeCount())) and #CHATLOG == chatCount + 1, 'state reported on login')
print('login> ' .. CHATLOG[#CHATLOG])

-- The professions an item is used by are shown as icons, once each
ShowItemTooltip(4305)
local header
for _, line in ipairs(TIP) do if line:find(ns.L['Used in'], 1, true) then header = line end end
local _, iconCount = header:gsub('|T', '')
assert(iconCount >= 2 and iconCount <= 10, 'profession icons: ' .. header)
print('header> ' .. header)

-- Vendors of any item, nearest first, folded beyond three
ShowItemTooltip(6256)
ITEMS[6256] = { name = 'Fishing Pole', class = 2, sub = 20 }
local lines = ShowItemTooltip(6256)
local header, firstVendor
for index, line in ipairs(lines) do
  if line:find(ns.L['Sold by'] .. ' (', 1, true) then header = index end
end
-- Only vendors serving the player's faction (Horde in the tests) are listed
local shown = tonumber(lines[header]:match('%((%d+)%)'))
assert(shown > 3 and shown < 77, 'faction filtered vendor count: ' .. lines[header])
local zoneOf
for _, npcId in ipairs(ns.Data.vendors[6256]) do
  local _, zone, x, _, friendly = ns.DB:GetNpc(npcId)
  if zone and x >= 0 and friendly == 'H' then zoneOf = zone end
end
ZONE = zoneOf
lines = ShowItemTooltip(6256)
for index, line in ipairs(lines) do
  if line:find(ns.L['Sold by'] .. ' (', 1, true) then firstVendor = lines[index + 1] end
end
assert(firstVendor:find(zoneOf, 1, true) and firstVendor:find('%(%d+, %d+%)'), 'nearest vendor first: ' .. firstVendor)
assert(ns.Tooltip.folded ~= nil, 'long vendor list folds')
print('fishing pole> ' .. firstVendor)
ZONE = nil

-- Quest rewards: only quests of the player's faction (Horde), lowest level first
ITEMS[118] = { name = 'Minor Healing Potion', class = 0 }
local lines = ShowItemTooltip(118)
local header
for index, line in ipairs(lines) do
  if line:find(ns.L['Quest reward'] .. ' (', 1, true) then header = index end
end
assert(header and lines[header]:find('(3)', 1, true), 'faction filtered quests: ' .. tostring(header and lines[header]))
for index = header + 1, header + 3 do print('quest> ' .. lines[index]) end
local quests = ns.DB:GetUsableQuestRewards(118)
for _, questId in ipairs(quests) do assert(select(4, ns.DB:GetQuest(questId)) ~= 'A', 'no Alliance quests') end
-- An item rewarded only by quests of the other faction still lists them
ITEMS[60] = { name = 'Layered Tunic', class = 4 }
assert(#ns.DB:GetUsableQuestRewards(60) == 1, 'fallback to all quests')
-- The window lists the quest and its giver
NS.UI:ShowItem(60)
local found
for _, line in ipairs(NS.UI.detailLines) do
  if (line.text or ''):find(ns.L['Quest giver'], 1, true) then found = line.text end
end
assert(found, 'quest giver in the window'); print('giver> ' .. found)

-- Version check: announced to the guild after login
SENT = {}
Tick(11)
local announced
for _, m in ipairs(SENT) do if m[2] == 'V;v1.1.1' and m[3] == 'GUILD' then announced = true end end
assert(announced, 'version announced to the guild')
local function receive(text, channel, sender)
  FireEvent('CHAT_MSG_ADDON', 'ItemInfo', text, channel or 'GUILD', sender or 'Friend-Realm')
end
-- An older client is answered by whisper, nothing is printed
SENT = {}; local chats = #CHATLOG
receive('V;v1.0.0')
assert(#SENT == 1 and SENT[1][3] == 'WHISPER' and SENT[1][4] == 'Friend-Realm', 'older client answered')
assert(#CHATLOG == chats, 'nothing printed for an older version')
-- A newer version is printed once
receive('V;v1.2.0'); receive('V;v1.2.0', 'WHISPER'); receive('V;1.2.0')
assert(#CHATLOG == chats + 1 and CHATLOG[#CHATLOG]:find('v1.2.0', 1, true), 'newer version printed once')
print('notice> ' .. CHATLOG[#CHATLOG])
receive('V;v1.3.0'); assert(#CHATLOG == chats + 2, 'an even newer version is printed')
-- Betas, development copies and junk are ignored, and whispers are not answered
SENT = {}
for _, text in ipairs({ 'V;v9.0.0-beta1', 'V;@project-version@', 'V;', 'V;1', 'V;v1.0.0.0', 'Z;1' }) do receive(text) end
receive('V;v1.0.0', 'WHISPER')
assert(#CHATLOG == chats + 2 and #SENT == 0, 'ignored')
-- A development copy takes no part
ADDON_VERSION = '@project-version@'; SENT = {}
ns.Version:Init(); Tick(11)
for _, m in ipairs(SENT) do assert(not m[2]:find('^V;'), 'development copy announced') end
ADDON_VERSION = 'v1.1.1'

-- Drops of any item: listed creatures, nearest first, or a world drop summary
ITEMS[287013] = { name = "Krol'dok Warplate Legplates", class = 4, sub = 4 }
local lines = ShowItemTooltip(287013)
local header
for index, line in ipairs(lines) do if line:find(ns.L['Dropped by'] .. ' (', 1, true) then header = index end end
assert(header and lines[header]:find('(' .. #ns.DB:GetDrops(287013) .. ')', 1, true), 'creatures listed: ' .. tostring(header and lines[header]))
for index = header, header + 4 do print('drops> ' .. (lines[index] or '')) end
-- Creatures tell their level, a range if they have one
assert(ns.DB:GetNpcLevel(6) == '1-2' and ns.DB:GetNpcLevel(79) == '10', 'creature levels')
assert(ns.DB:GetNpcLevel(1) == nil, 'unknown creature, no level')
local levelled
for itemId, drop in pairs(ns.Data.drops) do
  if #drop == 2 and drop[2] == 6 then levelled = itemId break end
end
ITEMS[levelled] = { name = 'Vermin Loot', class = 4 }
local told
for _, line in ipairs(ShowItemTooltip(levelled)) do
  told = told or line:find('(1-2)', 1, true) ~= nil
end
assert(told, 'level of a listed creature')
local worldDrop
for itemId, drop in pairs(ns.Data.drops) do if #drop == 1 then worldDrop = itemId break end end
ITEMS[worldDrop] = { name = 'Some World Drop', class = 4 }
local summary
for _, line in ipairs(ShowItemTooltip(worldDrop)) do
  if line:find(ns.L['Dropped by'], 1, true) then summary = line end
end
assert(summary and summary:find('%d'), 'world drop summary'); print('world> ' .. summary)
local worldLevel = ns.DB:GetWorldDropLevel(worldDrop)
assert(worldLevel, 'world drop levels')
local function hasLevel(text) return text ~= nil and text:find(' ' .. worldLevel .. '|r', 1, true) ~= nil end
local told
for _, line in ipairs(ShowItemTooltip(worldDrop)) do told = told or hasLevel(line) end
assert(told, 'world drop levels in the tooltip: ' .. worldLevel)
-- ...the tooltip keeps the summary, the main window lists the creatures by name
local creatures = ns.DB:GetWorldDrops(worldDrop)
assert(creatures and #creatures == ns.Data.drops[worldDrop][1], 'world creatures: ' .. tostring(creatures and #creatures))
UI:Select(worldDrop)
local listed = 0
for _, l in ipairs(UI.detailLines) do
  if l.indent == 1 and l.static and l.text and l.text:find((ns.DB:GetNpc(creatures[1])), 1, true) then listed = listed + 1 end
end
assert(listed >= 1, 'world drop creature listed in the window')
local summed
for _, l in ipairs(UI.detailLines) do summed = summed or hasLevel(l.text) end
assert(summed, 'world drop levels in the window')
local rows = 0
for _, l in ipairs(UI.detailLines) do if l.indent == 1 and l.static then rows = rows + 1 end end
assert(rows >= #creatures, 'all world creatures listed: ' .. rows .. ' of ' .. #creatures)
UI.frame:Hide()

-- Look-up clicks: Alt by default, exactly those keys, left button only
local function link(id) return '|cffffffff|Hitem:' .. id .. '::::::::|h[' .. ITEMS[id].name .. ']|h|r' end
UI.frame:Hide(); UI:Select(5764)
ALT = true; HandleModifiedItemClick(link(4305)); ALT = false
assert(UI.frame:IsShown() and UI.selected == 4305 and UI.editBox:GetText() == 'Bolt of Silk Cloth', 'alt-click looks up')
assert(has(UI.resultRefs, 4305), 'alt-click searches the name')
ALT, CTRL = true, true; HandleModifiedItemClick(link(2605)); ALT, CTRL = false, false
assert(UI.selected == 4305, 'ctrl-alt is not alt')
ALT, MOUSE_BUTTON = true, 'RightButton'; HandleModifiedItemClick(link(2605)); ALT, MOUSE_BUTTON = false, 'LeftButton'
assert(UI.selected == 4305, 'a right-click is left alone')
HandleModifiedItemClick(link(2605)); assert(UI.selected == 4305, 'a plain click is left alone')
-- The modifier is configurable and saved, but not to the compare click's
SlashCmdList.ITEMINFO('click ctrl-alt'); assert(ItemInfoDB.lookup.modifier == 'alt', 'taken by compare')
assert(CHATLOG[#CHATLOG]:find(ns.L['That click already adds items to compare.'], 1, true), 'told why')
SlashCmdList.ITEMINFO('compareclick shift-alt'); assert(ItemInfoDB.lookup.compare == 'shift-alt')
SlashCmdList.ITEMINFO('click ctrl-alt'); assert(ItemInfoDB.lookup.modifier == 'ctrl-alt')
ALT = true; HandleModifiedItemClick(link(2605)); ALT = false
assert(UI.selected == 4305, 'alt no longer looks up')
ALT, CTRL = true, true; HandleModifiedItemClick(link(2605)); ALT, CTRL = false, false
assert(UI.selected == 2605, 'ctrl-alt looks up')
SlashCmdList.ITEMINFO('click nonsense'); assert(ItemInfoDB.lookup.modifier == 'ctrl-alt', 'unknown modifier ignored')
print('click> ' .. CHATLOG[#CHATLOG])
-- The tooltip tells which click to use, and nothing when it's off
local function hint() for _, line in ipairs(ShowItemTooltip(4305)) do if line:find('ItemInfo', 1, true) then return line end end end
assert(hint() and hint():find('Ctrl-Alt', 1, true), 'hint names the modifier'); print('hint> ' .. hint())
assert(#ShowItemTooltip(100001) == 0, 'no hint where there is nothing else')
SlashCmdList.ITEMINFO('click off'); assert(hint() and hint():find('Shift-Alt', 1, true) and not hint():find('Ctrl-Alt', 1, true), 'compare hint alone')
SlashCmdList.ITEMINFO('compareclick off'); assert(hint() == nil, 'no hint when off')
ALT, CTRL = true, true; HandleModifiedItemClick(link(5764)); ALT = true; CTRL = false; HandleModifiedItemClick(link(5764)); ALT = false
assert(UI.selected == 2605, 'off looks nothing up')
SlashCmdList.ITEMINFO('click'); SlashCmdList.ITEMINFO('click alt'); assert(ItemInfoDB.lookup.modifier == 'alt')
SlashCmdList.ITEMINFO('compareclick alt'); assert(ItemInfoDB.lookup.compare == 'off', 'alt is taken')
SlashCmdList.ITEMINFO('compareclick ctrl-alt'); assert(ItemInfoDB.lookup.compare == 'ctrl-alt')

-- A shift-click fills the search box only while it has focus
SHIFT = true; HandleModifiedItemClick(link(5764)); SHIFT = false
assert(UI.selected == 2605 and #INSERTED == 1, 'a shift-click links in chat as usual')
UI.editBox:SetFocus()
SHIFT = true; HandleModifiedItemClick(link(5764)); SHIFT = false
assert(UI.selected == 5764 and UI.editBox:GetText() == 'Green Silk Pack', 'shift-click fills the search box')
local history = #UI.history
Tick(1); SHIFT = true; HandleModifiedItemClick(link(5764)); SHIFT = false
assert(#UI.history == history, 'the same link twice changes nothing')
FOCUS = nil

-- Comparing items: the button adds and removes, a second item opens the window
INVTYPE_FINGER, ITEM_UNIQUE = 'Finger', 'Unique'
local Compare, CompareFrame = ns.Compare, ns.CompareFrame
Compare:Clear()
SlashCmdList.ITEMINFO('compare'); assert(not CompareFrame:IsShown(), 'nothing to compare')
UI:Select(19384)
assert(UI.compareButton:IsShown() and UI.compareButton.label:GetText():find(ns.L['Compare'], 1, true), 'compare button')
local chats = #CHATLOG
UI.compareButton.scripts.OnClick(UI.compareButton)
assert(Compare:Has(19384) and not CompareFrame:IsShown(), 'one item waits for another')
assert(#CHATLOG == chats + 1, 'the first one is told in chat'); print('chat> ' .. CHATLOG[#CHATLOG])
assert(UI.compareButton.label:GetText() == ns.L['Comparing (%d)']:format(1), 'labeled as in')
UI:Select(19382); UI.compareButton.scripts.OnClick(UI.compareButton)
assert(CompareFrame:IsShown() and #CompareFrame.columns == 2, 'a second item opens the window')
assert(#CHATLOG == chats + 1, 'the second one is not told')

-- The stats line up, the slot and other lines are left out
local function rowWith(text)
  for index, row in ipairs(CompareFrame.rows) do
    for _, cell in pairs(row.cells) do if cell.text:find(text, 1, true) then return row, index end end
  end
end
for _, row in ipairs(CompareFrame.rows) do
  assert(row.key ~= 'tip:Finger' and row.key ~= 'tip:Unique', 'left out: ' .. row.key)
  local texts = {}
  for index = 1, #CompareFrame.columns do texts[#texts + 1] = CompareFrame:GetCellText(row, index) end
  print('compare> ' .. (row.label or '') .. ' | ' .. table.concat(texts, ' | '))
end
local hit, hitAt = rowWith('chance to hit')
local stamina, staminaAt = rowWith('Stamina')
assert(hit.cells[1].value == 1 and hit.cells[2].value == 11, 'hit lines up')
assert(staminaAt < hitAt, 'in the order of the tooltip')
assert(CompareFrame:GetCellText(hit, 2):find('|cff20ff20+10|r', 1, true), 'better in green')
assert(stamina.cells[2] == nil and CompareFrame:GetCellText(stamina, 2) == '', 'an empty cell, without a difference')
assert(rowWith('Finger').key == 'kind', 'the slot is in the kind row')
assert(Compare:FormatDifference({ cells = { { value = 2.6 }, { value = 2.9 } } }, 2) == '|cff909090+0.3|r', 'neutral decimals')
assert(Compare:FormatDifference({ cells = { { text = 'Classes: Mage' }, { text = 'Classes: Mage' } } }, 2) == nil, 'text rows have none')

-- More items than fit: the reference stays, the others page
ALT, CTRL = true, true; HandleModifiedItemClick(link(19383)); ALT, CTRL = false, false
assert(Compare:GetCount() == 3 and CompareFrame.columns[2] == 2, 'ctrl-alt-click adds')
assert(CompareFrame.nextButton:IsShown(), 'paging shown')
CompareFrame:SetColumnOffset(5); assert(CompareFrame.columns[1] == 1 and CompareFrame.columns[2] == 3, 'paged and clamped')
assert(rowWith('hit points every'), 'a stat of the third item')

-- What follows the name of a set is left out, as is the appearance
TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN = "You haven't collected this appearance"
add(900717, 'Wildheart Gloves', { class = 4, sub = 2, typeName = 'Armor', subName = 'Leather', slot = 'INVTYPE_HAND',
  lines = { 'Hands', '105 Armor', '+9 Intellect', TRANSMOGRIFY_TOOLTIP_APPEARANCE_UNKNOWN, 'Wildheart Raiment (0/8)',
            'Wildheart Belt', '  Wildheart Boots', '', '(2) Set: +200 Armor.', 'Sell Price: 1 19 37' } })
local tries = 0
while ns.GetItemInfo(900717) == nil do Tick(0.3); tries = tries + 1; assert(tries < 20, 'gloves never arrive') end
Compare:Add(900717)
assert(rowWith('105 Armor') and rowWith('+9 Intellect'), 'the stats before the set')
assert(not rowWith('Wildheart') and not rowWith('Set:') and not rowWith('appearance'), 'set and appearance left out')
Compare:Remove(900717)

-- Thousands separators, decimal points, and the period ending a sentence
add(900800, 'Plate A', { class = 4, sub = 4, typeName = 'Armor', subName = 'Plate',
  lines = { '1,027 Armor', 'Equip: Increased Defense +13.', 'Speed 2.60', '+1.234 Spirit' } })
add(900801, 'Plate B', { class = 4, sub = 4, typeName = 'Armor', subName = 'Plate',
  lines = { '985 Armor', 'Equip: Increased Defense +6.', 'Speed 2,90', '+12,345.5 Spirit' } })
local rows = Compare:BuildRows({ 900800, 900801 })
local function rowOf(text) for _, row in ipairs(rows) do if row.cells[1] and row.cells[1].text:find(text, 1, true) then return row end end end
assert(rowOf('Armor').cells[1].value == 1027 and rowOf('Armor').cells[2].value == 985, 'thousands')
assert(Compare:FormatDifference(rowOf('Armor'), 2) == '|cffff4040-42|r', 'armor difference')
assert(rowOf('Defense').cells[2] and rowOf('Defense').cells[2].value == 6, 'a period ends the sentence')
assert(Compare:FormatDifference(rowOf("Speed"), 2) == "|cff909090+0.3|r", "decimals either way, speed neither better nor worse")
assert(rowOf('Spirit').cells[1].value == 1234 and rowOf('Spirit').cells[2].value == 12345.5, 'both separators')
ALT, CTRL = true, true; HandleModifiedItemClick(link(19383)); ALT, CTRL = false, false
assert(Compare:GetCount() == 3, 'not added twice')

-- Another reference, from the header's right-click
CompareFrame:SetColumnOffset(0)
CompareFrame.headers[2].scripts.OnClick(CompareFrame.headers[2], 'RightButton')
assert(Compare:GetItems()[1] == 19382, 'reference changed')
hit = rowWith('chance to hit')
assert(CompareFrame:GetCellText(hit, 2):find('|cffff4040-10|r', 1, true), 'against the new reference')
CompareFrame.headers[1].scripts.OnClick(CompareFrame.headers[1], 'LeftButton')
assert(UI.selected == 19382, 'a click shows the item')

-- Sharing the comparison in chat
do
  local Share = ns.Share
  local before = {}
  for index, itemId in ipairs(Compare:GetItems()) do before[index] = itemId end

  Compare:Clear()
  ITEMS[900900] = { name = 'Old Belt', class = 4, ilvl = 20, lines = { '30 Armor', '+3 Agility', '+2 Stamina', 'Equip: Improves your chance to hit by 1%.', 'Speed 2.60' } }
  ITEMS[900901] = { name = 'New Belt', class = 4, ilvl = 23, lines = { '41 Armor', '+3 Stamina', '+4 Strength', 'Use: Restores 70 to 90 health.', 'Speed 2.90' } }
  -- The stub server drops some queries, ask until answered
  for _ = 1, 5 do ns.GetItemInfo(900900); ns.GetItemInfo(900901); Tick(1) end

  Compare:Add(900900)
  assert(not Share:Send('guild') and #SAID == 0, 'one item is not shared')
  Compare:Add(900901)
  assert(CompareFrame.shareButton:IsShown(), 'share button')

  local messages = Share:BuildMessages(Compare:GetItems())
  for _, message in ipairs(messages) do print('share> ' .. message) end
  assert(#messages == 2 and messages[1]:find('Old Belt', 1, true), 'the reference, then the other')
  for _, part in ipairs({ 'New Belt', '+3 ' .. ns.L['Item level'], '+11 Armor', '+1 Stamina', '-3 Agility', '+4 Strength',
                          '+0.3 Speed', '- Improves your chance to hit by 1%', '+ Restores 70 to 90 health' }) do
    assert(messages[2]:find(part, 1, true), 'told: ' .. part)
  end

  assert(not Share:Send('party') and not Share:Send('raid') and not Share:Send('whisper', ''), 'no channel')
  IN_GUILD = false; assert(not Share:Send('guild'), 'no guild'); IN_GUILD = true
  assert(#SAID == 0)

  SlashCmdList.ITEMINFO('compare share g')
  assert(#SAID == 2 and SAID[1][2] == 'GUILD', 'shared with the guild')
  assert(not Share:Send('guild') and #SAID == 2, 'not twice in a row')
  Tick(6)
  SlashCmdList.ITEMINFO('compare share w Friend-Realm')
  assert(#SAID == 4 and SAID[3][2] == 'WHISPER' and SAID[3][3] == 'Friend-Realm', 'whispered, the name as typed')
  SlashCmdList.ITEMINFO('compare share'); assert(#SAID == 4, 'usage')

  -- The menu of the button
  Tick(6)
  CompareFrame.shareButton.scripts.OnClick(CompareFrame.shareButton)
  assert(CompareFrame.shareMenu:IsShown(), 'menu')
  CompareFrame.shareMenu.buttons.guild.scripts.OnClick()
  assert(#SAID == 6 and not CompareFrame.shareMenu:IsShown(), 'shared from the menu')

  -- Many items and long lines are split to fit a message, five items at most
  local lines = {}
  for index = 1, 30 do lines[index] = '+' .. index .. ' Resistance to the school number ' .. string.rep('x', index) end
  ITEMS[900902] = { name = 'Long Belt', class = 4, lines = lines }
  for _ = 1, 5 do ns.GetItemInfo(900902); Tick(1) end
  local many = Share:BuildMessages({ 900900, 900902, 900901, 900901, 900901, 900901, 900901 })
  for _, message in ipairs(many) do assert(#message <= 255, #message) end
  assert(#many > 6 and many[#many]:find(ns.L['%d more items not shown']:format(2), 1, true), 'split and capped')

  Compare:Clear()
  for _, itemId in ipairs(before) do Compare:Add(itemId) end
end

-- A compare click in the window's lists adds too
SlashCmdList.ITEMINFO('Linen Bag')
ALT, CTRL = true, true; UI.results.rows[1].scripts.OnClick(UI.results.rows[1]); ALT, CTRL = false, false
assert(Compare:Has(UI.resultRefs[1]) and Compare:GetCount() == 4, 'added from the results')

-- A ctrl-click tries an item on: the selected one, a column of the
-- comparison, but not what can't be worn, which the click then opens
DRESSED = {}
UI:ShowItem(19382)
CTRL = true; UI.details.rows[1].scripts.OnClick(UI.details.rows[1]); CTRL = false
assert(DRESSED[1] == 19382 and UI.selected == 19382, 'the selected item tried on')
CTRL = true; CompareFrame.headers[1].scripts.OnClick(CompareFrame.headers[1], 'LeftButton'); CTRL = false
assert(#DRESSED == 2 and DRESSED[2] == CompareFrame.headers[1].itemId, 'a compared item tried on')
UI:ShowItem(4305)
CTRL = true; UI.details.rows[1].scripts.OnClick(UI.details.rows[1]); CTRL = false
assert(#DRESSED == 2, 'cloth is not tried on')

-- Taking them out, down to none, closes the window
CompareFrame.headers[1].remove.scripts.OnClick(CompareFrame.headers[1].remove)
assert(not Compare:Has(19382) and CompareFrame:IsShown(), 'removed')
CompareFrame.clearButton.scripts.OnClick(CompareFrame.clearButton)
assert(Compare:GetCount() == 0 and not CompareFrame:IsShown(), 'cleared')
UI:Select(19382); assert(UI.compareButton.label:GetText():find(ns.L['Compare'], 1, true), 'out again')

-- A long name leaves the buttons their icons alone, and stops short of them
assert(UI.starButton.label:IsShown() and UI.compareButton.label:IsShown(), 'labels beside a short name')
UI.measure.GetStringWidth = function() return 400 end
UI:Select(19384)
assert(not UI.starButton.label:IsShown() and not UI.compareButton.label:IsShown(), 'icons only beside a long name')
assert(UI.detailLines[1].rightInset == 18 * 2 + 14, 'the name stops short: ' .. tostring(UI.detailLines[1].rightInset))
UI.measure.GetStringWidth = nil
UI:Select(19382); assert(UI.starButton.label:IsShown(), 'labels again')

-- The key binding looks up the hovered item, or toggles the window
TIP_ITEM = 12037; ItemInfo.LookUpHovered(); assert(UI.selected == 12037, 'binding looks up the hovered item')
TIP_ITEM = nil; local shown = UI.frame:IsShown(); ItemInfo.LookUpHovered()
assert(UI.frame:IsShown() ~= shown, 'binding toggles the window with nothing hovered')
assert(BINDING_NAME_ITEMINFO_LOOKUP and BINDING_HEADER_ITEMINFO == 'ItemInfo')

-- Creature tooltips: the notable drops, the creature's own loot first
local Creature, Wishlist = ns.Creature, ns.Wishlist
-- The second login above registered the tooltip hooks again, as the game never does
UNIT_CALLS = { UNIT_CALLS[#UNIT_CALLS] }
local busyNpc, busyCount = nil, 0
for npcId, drops in pairs(Creature:_Index()) do
  if #drops > busyCount or (#drops == busyCount and npcId < busyNpc) then busyNpc, busyCount = npcId, #drops end
end
assert(busyCount > 20, 'a creature with many drops: ' .. busyCount)
local guid = 'Creature-0-1-2-3-' .. busyNpc .. '-0000ABCDEF'
-- Its drops become known items of mixed quality: plate, cloth and junk
local drops = Creature:GetDrops(busyNpc)
for index, itemId in ipairs(drops) do
  local kind = index % 4
  ITEMS[itemId] = { name = 'Drop ' .. itemId, class = kind == 0 and 15 or 4, sub = kind == 1 and 4 or 1 }
  ns.Scanner.db.quality[itemId] = kind == 0 and 0 or (index % 3) + 2
end
local notable, total = Creature:GetNotable(busyNpc)
assert(total == busyCount and #notable > 3 and #notable < busyCount, 'junk is not notable: ' .. #notable .. '/' .. total)
-- Plate is pushed down for a mage, below cloth of the same quality and rarity
local plateRank, clothRank = {}, {}
for rank, itemId in ipairs(notable) do
  local key = ns.Scanner.db.quality[itemId] .. ':' .. ns.Data.drops[itemId][1]
  if ITEMS[itemId].sub == 4 then plateRank[key] = plateRank[key] or rank else clothRank[key] = clothRank[key] or rank end
end
for key, rank in pairs(plateRank) do assert(clothRank[key] == nil or clothRank[key] < rank, 'cloth before plate ' .. key) end

local function lineWith(lines, text) for index, line in ipairs(lines) do if line:find(text, 1, true) then return index, line end end end
local lines = ShowUnitTooltip(guid)
local header = lineWith(lines, ns.L['Drops'] .. ' (' .. busyCount .. ')')
assert(header, 'drops header')
for index = header, #lines do print('creature> ' .. lines[index]) end
assert(#lines == header + 4 and lines[header + 4]:find(ns.L['Hold Shift for %d more']:format(#notable - 3), 1, true), 'three drops, then a fold')
assert(lines[header + 1]:find(ns.DB:GetName(notable[1]), 1, true), 'the best drop first')
-- Shift unfolds, release folds again
TIP_OWNER = CreateFrame('Frame'); ShowUnitTooltip(guid)
SHIFT = true; FireEvent('MODIFIER_STATE_CHANGED', 'LSHIFT', 1)
assert(#TIP == header + math.min(#notable, 15) + (#notable > 15 and 1 or 0), 'shift unfolds the drops: ' .. #TIP)
SHIFT = false; FireEvent('MODIFIER_STATE_CHANGED', 'LSHIFT', 0)
assert(#TIP == header + 4, 'release folds the drops')
-- The key binding is named when one is set
BINDING_KEY = 'F5'; lines = ShowUnitTooltip(guid); BINDING_KEY = nil
assert(lines[#lines]:find('F5', 1, true), 'binding hint')
-- Players, objects and creatures with no known drops add nothing
assert(#ShowUnitTooltip('Player-1-0ABC') == 0 and #ShowUnitTooltip('Creature-0-1-2-3-1-0000') == 0, 'nothing to add')

-- The wishlist: always shown, starred, whatever the rank
local wanted = notable[#notable]
Wishlist:Toggle(wanted)
lines = ShowUnitTooltip(guid)
assert(lines[header + 1]:find(Wishlist.STAR, 1, true) and lines[header + 1]:find(ns.DB:GetName(wanted), 1, true), 'wishlist first')
assert(#lines == header + 5, 'wishlist on top of the three')
SlashCmdList.ITEMINFO('creature wishlist'); lines = ShowUnitTooltip(guid)
assert(#lines == header + 1 and lines[#lines]:find(Wishlist.STAR, 1, true), 'wishlist only')
SlashCmdList.ITEMINFO('creature off'); assert(#ShowUnitTooltip(guid) == 0, 'creature tooltips off')
SlashCmdList.ITEMINFO('creature nonsense'); assert(ns.Tooltip:GetCreatureMode() == 'off', 'unknown mode ignored')
SlashCmdList.ITEMINFO('creature all'); print('mode> ' .. CHATLOG[#CHATLOG])
SlashCmdList.ITEMINFO('tooltip'); assert(#ShowUnitTooltip(guid) == 0, 'tooltips off hides creatures too')
SlashCmdList.ITEMINFO('tooltip')
-- Item tooltips tell an item is on the wishlist
assert(lineWith(ShowItemTooltip(wanted), ns.L['On your wishlist']), 'wishlist line in item tooltip')

-- Alerts: targeting a creature that drops a wanted item, once in a while
local chats = #CHATLOG
UNIT_GUIDS.target = guid; FireEvent('PLAYER_TARGET_CHANGED')
assert(#CHATLOG == chats + 1 and CHATLOG[#CHATLOG]:find(ns.DB:GetName(wanted), 1, true), 'target alert')
print('alert> ' .. CHATLOG[#CHATLOG])
FireEvent('PLAYER_TARGET_CHANGED'); assert(#CHATLOG == chats + 1, 'not twice in a row')
NOW = NOW + 301; FireEvent('PLAYER_TARGET_CHANGED'); assert(#CHATLOG == chats + 2, 'again after a while')
SlashCmdList.ITEMINFO('alerts'); NOW = NOW + 301; chats = #CHATLOG
FireEvent('PLAYER_TARGET_CHANGED'); assert(#CHATLOG == chats, 'alerts off')
SlashCmdList.ITEMINFO('alerts'); chats = #CHATLOG
-- A vendor that sells a wanted item
Wishlist:Add(5772); UNIT_GUIDS.npc = nil
FireEvent('MERCHANT_SHOW'); assert(CHATLOG[#CHATLOG]:find('Pattern: Red Woolen Bag', 1, true), 'vendor alert')
print('alert> ' .. CHATLOG[#CHATLOG])
-- Getting one takes it off the list, having had some before counts the next
ITEM_COUNTS[2605] = 3; Wishlist:Add(2605); FireEvent('BAG_UPDATE_DELAYED')
assert(Wishlist:Has(2605) and Wishlist:Has(5772), 'nothing obtained yet')
ITEM_COUNTS[5772] = 1; ITEM_COUNTS[2605] = 4; FireEvent('BAG_UPDATE_DELAYED')
assert(not Wishlist:Has(5772) and not Wishlist:Has(2605) and Wishlist:Has(wanted), 'obtained items are off the list')
print('alert> ' .. CHATLOG[#CHATLOG])

-- The window: the wishlist category, the star and a creature's full loot
SlashCmdList.ITEMINFO('wishlist')
assert(UI.selectedNode == 'wishlist' and #UI.resultRefs == 1 and UI.resultRefs[1] == wanted, 'wishlist category')
UI:Select(4305); assert(UI.starButton:IsShown(), 'star for an item')
NOW = NOW + 1; UI.starButton.scripts.OnClick(UI.starButton)
assert(Wishlist:Has(4305) and #UI.resultRefs == 2 and UI.resultRefs[1] == 4305, 'star adds, newest first')
UI.starButton.scripts.OnEnter(UI.starButton)
UI.starButton.scripts.OnClick(UI.starButton); assert(not Wishlist:Has(4305) and #UI.resultRefs == 1, 'star removes')
UI:Select(-1328948); assert(not UI.starButton:IsShown(), 'no star for a spell')
assert(ItemInfo.ToggleWishlist(2605) == true and ItemInfoCharDB.wishlist[2605], 'API and per-character storage')
ItemInfo.ToggleWishlist(2605)
-- The key binding over a creature lists all it drops, the notable first
TIP_ITEM = nil; UNIT_GUIDS.mouseover = guid; ItemInfo.LookUpHovered()
assert(UI.filter.npc == busyNpc and #UI.resultRefs == busyCount and UI.resultRefs[1] == wanted, 'creature loot in the window')
local npcNode; for _, node in ipairs(UI.nodes) do if node.key == 'npc' then npcNode = node end end
assert(npcNode and npcNode.selected, 'creature node'); print('status> ' .. UI.status:GetText())
UI.editBox:SetText(ns.DB:GetName(wanted)); UI:Search()
assert(#UI.resultRefs == 1 and UI.resultRefs[1] == wanted and UI.filter.npc == busyNpc, 'search within the loot')
UNIT_GUIDS.mouseover = 'Player-1-0ABC'; local shown = UI.frame:IsShown(); ItemInfo.LookUpHovered()
assert(UI.frame:IsShown() ~= shown, 'a player toggles the window')
UNIT_GUIDS.target = 'Player-1-0ABC'; SlashCmdList.ITEMINFO('target')
assert(CHATLOG[#CHATLOG]:find(ns.L['Nothing is known to drop from your target.'], 1, true), 'nothing for a player')
UNIT_GUIDS.target = guid; SlashCmdList.ITEMINFO('target'); assert(UI.filter.npc == busyNpc, '/ii target')
for _, node in ipairs(UI.nodes) do if node.key == 'all' then UI:_OnTreeClick(node) end end
for _, node in ipairs(UI.nodes) do assert(node.key ~= 'npc', 'the creature node leaves with another category') end

-- What's new: never on a fresh install, once after an update, not in combat
local WhatsNew = ns.WhatsNew
local newest = WhatsNew.NOTES[1].version
assert(ItemInfoWhatsNewFrame == nil and ItemInfoDB.whatsNew == newest, 'a fresh install shows nothing')
ItemInfoDB.whatsNew = '1.4.0'
FireEvent('PLAYER_LOGIN'); Tick(2)
assert(ItemInfoWhatsNewFrame == nil, 'not before the chat settles')
Tick(3)
assert(ItemInfoWhatsNewFrame and ItemInfoWhatsNewFrame:IsShown() and ItemInfoDB.whatsNew == newest, 'shown after an update')
assert(WhatsNew.title:GetText():find(newest, 1, true) and WhatsNew.lines >= 2, 'title and notes')
for index = 1, WhatsNew.lines do print('news> ' .. WhatsNew.texts[index]:GetText()) end
-- The last four versions by their summaries, the newest unfolded
assert(WhatsNew.versions == 4 and WhatsNew.expanded == newest, 'four versions, the newest unfolded')
for index = 1, WhatsNew.versions do
  local header, notes = WhatsNew.headers[index], WhatsNew.NOTES[index]
  print('version> ' .. header.text:GetText())
  assert(header:IsShown() and header.text:GetText():find(notes.version, 1, true), 'version ' .. index)
  assert(header.text:GetText():find(ns.L[notes.sections[1].title], 1, true), 'summary ' .. index)
end
local newestLines = WhatsNew.lines
WhatsNew.headers[2]:GetScript('OnClick')(WhatsNew.headers[2])
assert(WhatsNew.expanded == WhatsNew.NOTES[2].version and WhatsNew.lines > 0, 'a click unfolds another version')
assert(WhatsNew.texts[1]:GetText():find(ns.L[WhatsNew.NOTES[2].sections[1].title], 1, true), 'its notes')
WhatsNew.headers[2]:GetScript('OnClick')(WhatsNew.headers[2])
assert(WhatsNew.expanded == nil and WhatsNew.lines == 0, 'a second click folds it')
WhatsNew:Show(); assert(WhatsNew.expanded == newest and WhatsNew.lines == newestLines, 'shown again, the newest unfolded')
ItemInfoWhatsNewFrame:Hide()
FireEvent('PLAYER_LOGIN'); Tick(5)
assert(not ItemInfoWhatsNewFrame:IsShown(), 'only once')
-- An update noticed in combat waits for it to end
ItemInfoDB.whatsNew = '1.4.0'; COMBAT = true
FireEvent('PLAYER_LOGIN'); Tick(5)
assert(not ItemInfoWhatsNewFrame:IsShown() and ItemInfoDB.whatsNew == '1.4.0', 'not in combat')
COMBAT = false; FireEvent('PLAYER_REGEN_ENABLED')
assert(ItemInfoWhatsNewFrame:IsShown() and ItemInfoDB.whatsNew == newest, 'after combat')
ItemInfoWhatsNewFrame:Hide(); FireEvent('PLAYER_REGEN_ENABLED')
assert(not ItemInfoWhatsNewFrame:IsShown(), 'once after combat too')
-- Asked for, it shows again
SlashCmdList.ITEMINFO('news'); assert(ItemInfoWhatsNewFrame:IsShown(), '/iteminfo news')
-- Every note has a translation in every language, but those not translated yet
local ENGLISH_ONLY = { ['1.18.0'] = true, ['1.19.0'] = true, ['1.20.1'] = true, ['1.21.0'] = true, ['1.22.0'] = true, ['1.22.1'] = true, ['1.23.0'] = true, ['1.23.1'] = true, ['1.24.0'] = true, ['1.25.0'] = true, ['1.26.0'] = true, ['1.26.1'] = true, ['1.27.0'] = true }
for _, notes in ipairs(WhatsNew.NOTES) do
  for _, section in ipairs(notes.sections) do
    assert(ns.L[section.title] ~= nil)
    for _, line in ipairs(section.lines) do assert(TEST_LOCALE == 'enUS' or ENGLISH_ONLY[notes.version] or ns.L[line] ~= line, 'untranslated: ' .. line) end
  end
end

-- Texture paths keep their backslashes, a lone one is eaten by Lua
UI:Select(4305)
assert(UI.starButton:IsShown() and UI.starButton.label:GetText():find(ns.L['Add to wishlist'], 1, true), 'labeled star')
for _, node in ipairs(UI.nodes) do if node.key == 'wishlist' then assert(node.icon:find('TargetingFrame\\UI', 1, true), 'star texture path: ' .. node.icon) end end

-- Adding and removing tell so in chat, with the item's link
local chats = #CHATLOG
UI.starButton.scripts.OnClick(UI.starButton)
assert(#CHATLOG == chats + 1 and CHATLOG[#CHATLOG]:find(ns.L['%s added to your wishlist.']:format(select(2, ns.GetItemInfo(4305))), 1, true), 'added in chat')
print('chat> ' .. CHATLOG[#CHATLOG])
UI.starButton.scripts.OnClick(UI.starButton)
assert(#CHATLOG == chats + 2 and CHATLOG[#CHATLOG]:find('Bolt of Silk Cloth', 1, true), 'removed in chat')
print('chat> ' .. CHATLOG[#CHATLOG])
ns.Wishlist:Remove(4305); assert(#CHATLOG == chats + 2, 'nothing to remove, nothing said')

-- Map pins: a world map that loads after ItemInfo, as the game's map framework draws them
MapCanvasDataProviderMixin = {
  OnAdded = function(self, map) self.owningMap = map end,
  GetMap = function(self) return self.owningMap end,
}
MapCanvasPinMixin = {
  SetPosition = function(self, x, y) self.px, self.py = x, y end,
  UseFrameLevelType = function(self, levelType) self.levelType = levelType end,
}
WorldMapFrame = CreateFrame('Frame'); WorldMapFrame.pins = {}
-- The map knows the topmost level of pins
function WorldMapFrame:GetPinFrameLevelsManager()
  return { GetValidFrameLevel = function(_, levelType) return levelType == 'PIN_FRAME_LEVEL_TOPMOST' and 900 or nil end }
end
function WorldMapFrame:AddDataProvider(provider) self.provider = provider; provider:OnAdded(self) end
function WorldMapFrame:GetMapID() return MAP_ID end
function WorldMapFrame:RemoveAllPinsByTemplate(template) assert(template == 'ItemInfoMapPinTemplate'); self.pins = {} end
-- Another addon's pin, with an icon a level up, as Questie draws creatures
local function leveled(level, children)
  local frame = CreateFrame('Frame'); frame.level = level
  function frame:GetFrameLevel() return self.level end
  function frame:SetFrameLevel(level) self.level = level end
  function frame:GetChildren() return unpack(children or {}) end
  return frame
end
local questieIcon = leveled(950)
local canvasChildren = { leveled(800, { questieIcon }), leveled(20) }
local canvas = CreateFrame('Frame')
function canvas:GetChildren() local all = { unpack(canvasChildren) }; for _, pin in ipairs(WorldMapFrame.pins) do all[#all + 1] = pin end; return unpack(all) end
function WorldMapFrame:GetCanvas() return canvas end
function WorldMapFrame:AcquirePin(template, ...)
  local pin = leveled(500)
  for key, value in pairs(ItemInfoMapPinMixin) do pin[key] = value end
  pin:OnLoad(); pin:OnAcquired(...)
  self.pins[#self.pins + 1] = pin
  return pin
end
-- Every map ID is a zone named as the area of the same ID, 9000 is a continent
C_Map.GetMapInfo = function(id)
  if id == 9000 then return { name = 'Continent', mapType = 2 } end
  if id <= 5000 then return { name = 'Zone' .. id, mapType = 3 } end
end
C_Map.GetMapRectOnMap = function() return 0.2, 0.6, 0.1, 0.5 end

local MapPins = ns.MapPins
FireEvent('ADDON_LOADED', 'Blizzard_WorldMap')
assert(MapPins.isAdded and WorldMapFrame.provider ~= nil, 'added once the world map loads')
local wantedNpcs = {}
for _, npcId in ipairs(ns.DB:GetDrops(wanted)) do
  local npc = ns.Data.npcs[npcId]
  if npc and npc[2] > 0 and npc[2] <= 5000 and npc[3] >= 0 then wantedNpcs[#wantedNpcs + 1] = npcId end
end
assert(#wantedNpcs > 0, 'creatures with a position')
local npc = ns.Data.npcs[wantedNpcs[1]]
MAP_ID = npc[2]
WorldMapFrame.provider:RefreshAllData()
-- A zone map has a star at each place a creature spawns at
local function spawnCount(npcId) local spawns = ns.Data.spawns[npcId]; return spawns and #spawns / 2 or 1 end
local inZone = 0
for _, npcId in ipairs(wantedNpcs) do if ns.Data.npcs[npcId][2] == MAP_ID then inZone = inZone + spawnCount(npcId) end end
assert(#WorldMapFrame.pins == inZone, 'the zone map pins its creatures: ' .. #WorldMapFrame.pins .. '/' .. inZone)
local pin
for _, p in ipairs(WorldMapFrame.pins) do if p.npcId == wantedNpcs[1] then pin = pin or p end end
assert(pin and math.abs(pin.px - npc[3] / 100) < 1e-9 and math.abs(pin.py - npc[4] / 100) < 1e-9, 'pinned where the creature is')
assert(pin.itemIds[1] == wanted, 'the pin knows the items')
assert(pin.levelType == 'PIN_FRAME_LEVEL_TOPMOST', 'the topmost level of the map')
assert(pin.level == 951, 'stars above the icons of other addons: ' .. pin.level)
-- Icons drawn right after the map opened are covered a moment later
questieIcon.level = 1200; Tick(0.3)
assert(pin.level == 1201, 'lifted above icons drawn later: ' .. pin.level)
-- One star failing leaves the others
local acquire = WorldMapFrame.AcquirePin
local calls = 0
WorldMapFrame.AcquirePin = function(self, ...) calls = calls + 1; if calls == 1 then error('boom') end; return acquire(self, ...) end
local handled = geterrorhandler
local reported
geterrorhandler = function() return function(message) reported = message end end
WorldMapFrame.provider:RefreshAllData()
assert(reported and reported:find('boom') and #WorldMapFrame.pins == inZone - 1, 'the other stars stay: ' .. #WorldMapFrame.pins)
WorldMapFrame.AcquirePin, geterrorhandler = acquire, handled
WorldMapFrame.provider:RefreshAllData(); assert(#WorldMapFrame.pins == inZone, 'all back')
TIP = {}; pin:OnMouseEnter(); pin:OnMouseLeave()
print('pin> ' .. table.concat(TIP, ' | '))
-- A continent map shows every creature, placed within its zone
MAP_ID = 9000; WorldMapFrame.provider:RefreshAllData()
assert(#WorldMapFrame.pins == #wantedNpcs, 'continent pins: ' .. #WorldMapFrame.pins)
for _, p in ipairs(WorldMapFrame.pins) do
  local n = ns.Data.npcs[p.npcId]
  assert(math.abs(p.px - (0.2 + n[3] / 100 * 0.4)) < 1e-9 and math.abs(p.py - (0.1 + n[4] / 100 * 0.4)) < 1e-9, 'placed in the zone')
end
-- Another zone shows none of them
MAP_ID = MAP_ID == 4999 and 4998 or 4999
local other = 0
for _, npcId in ipairs(wantedNpcs) do if ns.Data.npcs[npcId][2] == MAP_ID then other = other + spawnCount(npcId) end end
WorldMapFrame.provider:RefreshAllData(); assert(#WorldMapFrame.pins == other, 'other zone')
-- The pins follow the wishlist and the option, while the map is open
MAP_ID = 9000; WorldMapFrame:Show(); WorldMapFrame.provider:RefreshAllData()
SlashCmdList.ITEMINFO('map'); assert(#WorldMapFrame.pins == 0 and not ItemInfoDB.mapPins.enabled, 'map pins off')
print('map> ' .. CHATLOG[#CHATLOG])
SlashCmdList.ITEMINFO('map'); assert(#WorldMapFrame.pins == #wantedNpcs, 'map pins on')
ItemInfo.ToggleWishlist(wanted); assert(#WorldMapFrame.pins < #wantedNpcs or #wantedNpcs == 0, 'removed from the wishlist, off the map')
ItemInfo.ToggleWishlist(wanted); assert(#WorldMapFrame.pins == #wantedNpcs, 'back on the map')

-- A creature that roams has a star at each of its places, the first where it is known to be
local roamer, roamerSpawns
for npcId, spawns in pairs(ns.Data.spawns) do
  local npc = ns.Data.npcs[npcId]
  if npc and npc[2] > 0 and npc[2] <= 5000 and #spawns >= 6 and (roamer == nil or npcId < roamer) then roamer, roamerSpawns = npcId, spawns end
end
assert(roamer and #roamerSpawns <= 20, 'creatures with up to ten spawns')
local roamerNpc = ns.Data.npcs[roamer]
assert(roamerSpawns[1] == roamerNpc[3] and roamerSpawns[2] == roamerNpc[4], 'the first spawn is the known one')
local roamerItem
for itemId, drop in pairs(ns.Data.drops) do
  for index = 2, #drop do if drop[index] == roamer then roamerItem = roamerItem or itemId end end
end
for itemId in pairs(Wishlist.items) do Wishlist.items[itemId] = nil end
Wishlist:Add(roamerItem); MAP_ID = roamerNpc[2]; WorldMapFrame.provider:RefreshAllData()
local roamerPins = 0
for _, p in ipairs(WorldMapFrame.pins) do if p.npcId == roamer then roamerPins = roamerPins + 1 end end
assert(roamerPins == #roamerSpawns / 2, 'a star per spawn: ' .. roamerPins)
MAP_ID = 9000; WorldMapFrame.provider:RefreshAllData()
roamerPins = 0
for _, p in ipairs(WorldMapFrame.pins) do if p.npcId == roamer then roamerPins = roamerPins + 1 end end
assert(roamerPins == 1, 'one star on the continent')
Wishlist:Remove(roamerItem)

-- Recipes: whether the player and the other characters know them or can learn them
local L, Professions = ns.L, ns.Professions
-- The logins above registered the item tooltip hook again, as the game never does
TOOLTIP_CALLS = { TOOLTIP_CALLS[#TOOLTIP_CALLS] }
local function tipText(itemId) return table.concat(ShowItemTooltip(itemId), '\n') end
SKILL_LINES = { { 'Professions', header = true, expanded = true }, { 'Tailoring', 120, 225 } }
FireEvent('SKILL_LINES_CHANGED')
-- Pattern: Green Silk Pack needs Tailoring 140, Pattern: Red Woolen Bag 90
assert(Professions:GetStatus(6693) == 'later' and Professions:GetStatus(6688) == 'learnable', 'by skill')
local text = tipText(5774)
assert(text:find(L['You can learn this recipe at %s %d (you have %d)']:format('Tailoring', 140, 120), 1, true), text)
assert(tipText(5772):find(L['You can learn this recipe'], 1, true), 'learnable')
-- The profession window lists what is known, by name or by the recipe's link
TRADE = { { 'Tailoring', 'header' }, { 'Spell 6688', 'optimal' }, { 'Something else', 'easy', '|Henchant:3757|h' } }
FireEvent('TRADE_SKILL_SHOW')
assert(Professions:GetStatus(6688) == 'known' and Professions:GetStatus(3757) == 'known', 'known from the window')
assert(tipText(5772):find(L['You already know this recipe'], 1, true), 'known in the tooltip')
-- Learning a recipe, as the chat tells
SKILL_LINES[2][2] = 180; FireEvent('SKILL_LINES_CHANGED')
assert(Professions:GetStatus(6693) == 'learnable', 'skill raised')
FireEvent('CHAT_MSG_SYSTEM', ERR_LEARN_RECIPE_S:format('Spell 6693'))
assert(Professions:GetStatus(6693) == 'known', 'learnt')
-- Other characters of the realm with the profession
ItemInfoDB.characters.Testrealm.Alty = { class = 'PRIEST', skills = { [8] = { 120, 150 } }, known = {} }
ItemInfoDB.characters.Testrealm.Brewer = { class = 'WARRIOR', skills = { [6] = { 50, 75 } }, known = {} }
ItemInfoDB.characters.Otherrealm = { Faraway = { skills = { [8] = { 300, 300 } }, known = {} } }
local alts = Professions:GetAlts(6688)
assert(#alts == 1 and alts[1].name == 'Alty' and alts[1].status == 'learnable', 'alts of the realm with the profession')
text = tipText(5774)
assert(text:find(L['%s can learn it at %d (has %d)']:format('Alty', 140, 120), 1, true), text)
print('recipe> ' .. (text:gsub('\n', ' | ')))
-- A collapsed header hides lines, a profession is only forgotten once all are shown
SKILL_LINES = { { 'Professions', header = true, expanded = false } }; FireEvent('SKILL_LINES_CHANGED')
assert(Professions:GetStatus(6693) == 'known', 'kept under a collapsed header')
SKILL_LINES = { { 'Professions', header = true, expanded = true } }; FireEvent('SKILL_LINES_CHANGED')
assert(Professions:GetStatus(6693) == 'none', 'profession dropped')
assert(tipText(5774):find(L['Not one of your professions (%s %d)']:format('Tailoring', 140), 1, true), 'not a profession')
-- The same on the modern client, where C_SkillInfo and C_TradeSkillUI replace the globals
do
  local legacy = { GetNumSkillLines, GetSkillLineInfo, GetNumTradeSkills, GetTradeSkillLine }
  GetNumSkillLines, GetSkillLineInfo, GetNumTradeSkills, GetTradeSkillLine = nil, nil, nil, nil
  -- By ID, the name is in another language
  local lines = { { name = 'Berufe', isHeader = true, isCollapsed = false },
    { name = 'Schneiderei', skillID = 197, rank = 120, maxRank = 225 } }
  C_SkillInfo = { GetNumSkillLines = function() return #lines end, GetSkillLineInfo = function(i) return lines[i] end }
  FireEvent('SKILL_LINES_CHANGED')
  assert(Professions:GetStatus(6693) == 'later' and Professions:GetStatus(6688) == 'learnable', 'modern skill')
  local linked, ready, learned = true, true, { [6688] = true }
  C_TradeSkillUI = { IsTradeSkillLinked = function() return linked end, IsTradeSkillReady = function() return ready end,
    GetBaseProfessionInfo = function() return { professionID = 197 } end,
    GetAllRecipeIDs = function() return { 6688, 3757 } end,
    GetRecipeInfo = function(id) return { recipeID = id, name = 'Recipe ' .. id, learned = learned[id] or false } end }
  FireEvent('TRADE_SKILL_SHOW')
  assert(Professions:GetStatus(6688) == 'learnable', 'not from a linked window')
  linked, ready = false, false; FireEvent('TRADE_SKILL_SHOW')
  assert(Professions:GetStatus(6688) == 'learnable', 'not before it is ready')
  ready = true; FireEvent('TRADE_SKILL_LIST_UPDATE'); Tick(1)
  assert(Professions:GetStatus(6688) == 'known', 'modern window')
  assert(Professions:GetStatus(3757) ~= 'known', 'listed but not learnt')
  FireEvent('NEW_RECIPE_LEARNED', 3757); assert(Professions:GetStatus(3757) == 'known', 'modern learnt')
  FireEvent('NEW_RECIPE_LEARNED', 999999999)
  local saved = lines
  lines = {}; FireEvent('SKILL_LINES_CHANGED'); assert(Professions:GetStatus(6688) == 'known', 'lines not loaded')
  lines = { { name = 'Berufe', isHeader = true, isCollapsed = true } }; FireEvent('SKILL_LINES_CHANGED')
  assert(Professions:GetStatus(6688) == 'known', 'modern collapsed')
  lines = { saved[1] }; FireEvent('SKILL_LINES_CHANGED'); assert(Professions:GetStatus(6688) == 'none', 'modern dropped')
  C_SkillInfo, C_TradeSkillUI = nil, nil
  GetNumSkillLines, GetSkillLineInfo, GetNumTradeSkills, GetTradeSkillLine = unpack(legacy, 1, 4)
end
-- Crafted items tell the same under their recipe, without 'not one of your professions'
text = tipText(5764)
assert(text:find(L['%s can learn it at %d (has %d)']:format('Alty', 140, 120), 1, true), text)
assert(not text:find(L['Not one of your professions (%s %d)']:format('Tailoring', 140), 1, true), text)
SKILL_LINES = { { 'Professions', header = true, expanded = true }, { 'Tailoring', 130, 225 } }; FireEvent('SKILL_LINES_CHANGED')
text = tipText(5764)
assert(text:find(L['You can learn this recipe at %s %d (you have %d)']:format('Tailoring', 140, 130), 1, true), text)
print('crafted> ' .. (text:gsub('\n', ' | ')))
SKILL_LINES = { { 'Professions', header = true, expanded = true } }; FireEvent('SKILL_LINES_CHANGED')
-- Items that teach nothing are left alone
assert(not tipText(5764):find(L['You can learn this recipe'], 1, true))

-- Reagents of the crafted items on the wishlist
local W = ns.Wishlist
for itemId in pairs(W.items) do W.items[itemId] = nil end
W.reagentCounts = nil; ITEM_COUNTS[4305], ITEM_COUNTS[4234], ITEM_COUNTS[2321], ITEM_COUNTS[2605] = 2, 0, 0, 0
FireEvent('BAG_UPDATE_DELAYED')
local chatCount = #CHATLOG
FireEvent('BAG_UPDATE_DELAYED'); assert(#CHATLOG == chatCount, 'nothing new in the bags')
W:Add(5764); assert(#CHATLOG == chatCount + 1, 'what the bags hold already is not news')
text = tipText(4305)
assert(text:find(L['Wanted for %s: %s']:format(DB:GetColoredName(5764), W:FormatProgress(2, 5)), 1, true), text)
print('reagent> ' .. (text:gsub('\n', ' | ')))
-- Looting one tells how many there are now
ITEM_COUNTS[4305] = 3; FireEvent('BAG_UPDATE_DELAYED')
assert(#CHATLOG == chatCount + 2 and CHATLOG[#CHATLOG]:find(W:FormatProgress(3, 5), 1, true), CHATLOG[#CHATLOG])
print('reagent chat> ' .. CHATLOG[#CHATLOG])
ITEM_COUNTS[4305] = 4; FireEvent('BAG_UPDATE_DELAYED'); assert(#CHATLOG == chatCount + 3)
-- Beyond what is needed is not news
ITEM_COUNTS[4305] = 5; FireEvent('BAG_UPDATE_DELAYED'); assert(#CHATLOG == chatCount + 4)
ITEM_COUNTS[4305] = 6; FireEvent('BAG_UPDATE_DELAYED'); assert(#CHATLOG == chatCount + 4, 'enough already')
-- The last reagents: their progress, then that every one is there
ITEM_COUNTS[4234], ITEM_COUNTS[2321], ITEM_COUNTS[2605] = 3, 3, 1; FireEvent('BAG_UPDATE_DELAYED')
assert(#CHATLOG == chatCount + 8, 'three reagents and the craft: ' .. (#CHATLOG - chatCount))
local _, packLink = ns.GetItemInfo(5764)
assert(CHATLOG[#CHATLOG]:find(L['You have every reagent for %s.']:format(packLink or DB:GetColoredName(5764)), 1, true), CHATLOG[#CHATLOG])
print('reagent chat> ' .. CHATLOG[#CHATLOG])
-- The window shows how many of each reagent there are
SlashCmdList.ITEMINFO('5764')
local progressLines = 0
for _, line in ipairs(UI.detailLines) do if line.right == W:FormatProgress(6, 5) or line.right == W:FormatProgress(3, 3) then progressLines = progressLines + 1 end end
assert(progressLines >= 3, 'reagent progress in the window: ' .. progressLines)
-- With the alerts off, the chat is left alone
SlashCmdList.ITEMINFO('alerts'); chatCount = #CHATLOG
ITEM_COUNTS[4305] = 1; FireEvent('BAG_UPDATE_DELAYED'); ITEM_COUNTS[4305] = 2; FireEvent('BAG_UPDATE_DELAYED')
assert(#CHATLOG == chatCount, 'alerts off')
SlashCmdList.ITEMINFO('alerts')
-- Crafting it takes it off the list, and its reagents off the tooltips
ITEM_COUNTS[5764] = 1; FireEvent('BAG_UPDATE_DELAYED')
assert(not W:Has(5764) and not tipText(4305):find(L['Wanted for %s: %s']:format(DB:GetColoredName(5764), ''), 1, true), 'crafted')

-- Quest items: the quests asking for them, those in the log first
local questItem, questIds
for itemId, quests in pairs(ns.Data.questObjectives) do
  local usable = 0
  for _, questId in ipairs(quests) do local q = ns.Data.quests[questId]; if q and q[4] ~= 'A' then usable = usable + 1 end end
  if usable >= 2 and ns.Data.drops[itemId] and #ns.Data.drops[itemId] > 1 and (questItem == nil or itemId < questItem) then questItem, questIds = itemId, quests end
end
assert(questItem, 'an item two quests ask for, dropped by known creatures')
ITEMS[questItem] = { name = 'Quest Thing', class = 12 }
ns.Scanner.db.quality[questItem] = 1
local usable = ns.DB:GetUsableQuestObjectives(questItem)
local last = usable[#usable]
ACTIVE_QUESTS[last] = true
usable = ns.DB:GetUsableQuestObjectives(questItem)
assert(usable[1] == last, 'the quest in the log first')
text = tipText(questItem)
assert(text:find(L['Needed for a quest'], 1, true) and text:find(L['In your quest log'], 1, true), text)
print('quest> ' .. (text:gsub('\n', ' | ')))
-- A creature that drops it lists it while the quest is in the log, even if it's a common item
local dropper = ns.Data.drops[questItem][2]
local notable = Creature:GetNotable(dropper)
assert(notable[1] == questItem, 'quest item first: ' .. tostring(notable[1]))
ACTIVE_QUESTS[last] = nil
notable = Creature:GetNotable(dropper)
for _, itemId in ipairs(notable) do assert(itemId ~= questItem, 'a common item without the quest is not notable') end

-- Quest items no longer needed: every quest using one is completed by this
-- character, an Orc Mage
do
  local Data = ns.Data
  local FINISHED = L['No longer needed for quests']
  local function cache(id)
    for _ = 1, 100 do if ns.GetItemInfo(id) then return end Tick(0.3) end
    error('never cached: ' .. id)
  end
  local function bit(mask, value) return math.floor(mask / value) % 2 == 1 end
  local function forMe(questId)
    local rule = Data.questRules[questId]
    return rule ~= nil and (rule[1] == 0 or bit(rule[1], 2)) and (rule[2] == 0 or bit(rule[2], 128))
  end
  local function forOthers(questId)
    local rule = Data.questRules[questId]
    return rule ~= nil and rule[1] > 0 and not bit(rule[1], 2) and rule[2] == 0
  end
  local function plain(questId) return Data.questRules[questId][3] == 0 end
  local function pick(test)
    local found
    for itemId, quests in pairs(Data.questItems) do
      if not DB:GetUsedIn(itemId) and (found == nil or itemId < found) and test(itemId, quests) then found = itemId end
    end
    assert(found, 'no quest item to test with')
    ITEMS[found] = { name = 'Leftover ' .. found, class = 12, bind = 4 }
    cache(found)
    return found, Data.questItems[found]
  end
  local function finished(itemId) return tipText(itemId):find(FINISHED, 1, true) ~= nil end

  -- One quest uses it, which hands nothing out
  local item, quests = pick(function(itemId, qs)
    return #qs == 1 and forMe(qs[1]) and plain(qs[1]) and Data.quests[qs[1]] ~= nil and Data.questObjectives[itemId] ~= nil
      and Data.questItemGivers[itemId] == nil
  end)
  local questId = quests[1]
  assert(not finished(item), 'not finished before the quest is')
  COMPLETED_QUESTS[questId] = true
  text = tipText(item)
  assert(text:find(FINISHED, 1, true) and text:find(L['Completed: %s']:format(DB:GetQuest(questId)), 1, true), text)
  assert(text:find('[' .. L['Completed'] .. ']', 1, true), 'the quest marked completed in the list: ' .. text)
  print('finished> ' .. (text:gsub('\n', ' | ')))
  ACTIVE_QUESTS[questId] = true
  assert(not finished(item), 'in the quest log'); ACTIVE_QUESTS[questId] = nil
  ITEMS[item].quality = 3; assert(not finished(item), 'rare'); ITEMS[item].quality = nil
  ITEMS[item].bind = 2; assert(not finished(item), 'tradeable'); ITEMS[item].bind = 4
  ITEMS[item].class = 15; assert(not finished(item), 'not a quest item'); ITEMS[item].class = 12
  SlashCmdList.ITEMINFO('questitems'); assert(not finished(item), 'turned off')
  SlashCmdList.ITEMINFO('questitems'); assert(finished(item), 'turned on again')
  COMPLETED_QUESTS[questId] = nil

  -- Quests of another race do not count, but one of this character's must be done
  item, quests = pick(function(itemId, qs)
    local mine, others = 0, 0
    for _, q in ipairs(qs) do
      if forMe(q) and plain(q) then mine = mine + 1 elseif forOthers(q) then others = others + 1 else return false end
    end
    return mine >= 1 and others >= 1 and Data.questItemGivers[itemId] == nil
  end)
  for _, q in ipairs(quests) do COMPLETED_QUESTS[q] = forOthers(q) or nil end
  assert(not finished(item), 'only the quests of others done')
  for _, q in ipairs(quests) do COMPLETED_QUESTS[q] = forMe(q) or nil end
  assert(finished(item), 'the quests of this character done')
  for _, q in ipairs(quests) do COMPLETED_QUESTS[q] = nil end

  -- A repeatable quest always needs it
  item, quests = pick(function(itemId, qs)
    return #qs == 1 and forMe(qs[1]) and not plain(qs[1]) and Data.questItemGivers[itemId] == nil
  end)
  COMPLETED_QUESTS[quests[1]] = true
  assert(not finished(item), 'repeatable'); COMPLETED_QUESTS[quests[1]] = nil

  -- Handed out by a quest, it may be needed by the next one in the chain
  local giver
  item, quests = pick(function(itemId, qs)
    local givers = Data.questItemGivers[itemId]
    if givers == nil or #givers ~= 1 or not forMe(givers[1]) or Data.questRules[givers[1]][4] == 0 then return false end
    for _, q in ipairs(qs) do if not forMe(q) or not plain(q) then return false end end
    giver = givers[1]
    return true
  end)
  giver = Data.questItemGivers[item][1]
  local nextId = Data.questRules[giver][4]
  for _, q in ipairs(quests) do COMPLETED_QUESTS[q] = true end
  COMPLETED_QUESTS[giver] = true
  assert(not finished(item), 'the next quest of the chain is not done')
  COMPLETED_QUESTS[nextId] = true
  assert(finished(item), 'the chain is done')
  COMPLETED_QUESTS = {}
end

-- Drop rates of the bosses
local ratedItem, ratedNpc, rate
for itemId, rates in pairs(ns.Data.dropRates) do
  local drop = ns.Data.drops[itemId]
  if drop and #drop == 2 and drop[2] == rates[1] and (ratedItem == nil or itemId < ratedItem) then ratedItem, ratedNpc, rate = itemId, rates[1], rates[2] end
end
assert(ratedItem, 'an item a single boss drops, with its rate')
assert(ns.DB:GetDropRate(ratedItem, ratedNpc) == rate and ns.DB:GetDropRate(ratedItem, ratedNpc + 1) == nil)
assert(ns.DB:FormatDropRate(56.07) == '56%' and ns.DB:FormatDropRate(3.91) == '3.9%' and ns.DB:FormatDropRate(0.25) == '0.25%')
ITEMS[ratedItem] = { name = 'Boss Loot', class = 4, sub = 1 }
text = tipText(ratedItem)
assert(text:find('[' .. ns.DB:FormatDropRate(rate) .. ']', 1, true), text)
print('rate> ' .. (text:gsub('\n', ' | ')))
ns.Scanner.db.quality[ratedItem] = 4
local unitLines = table.concat(ShowUnitTooltip('Creature-0-1-2-3-' .. ratedNpc .. '-0000ABCDEF'), ' | ')
assert(unitLines:find('[' .. ns.DB:FormatDropRate(rate) .. ']', 1, true), unitLines)
-- The window too
SlashCmdList.ITEMINFO(tostring(ratedItem))
local rated = false
for _, line in ipairs(UI.detailLines) do if line.right == ns.DB:FormatDropRate(rate) then rated = true end end
assert(rated, 'the rate in the window')

-- Mage scrolls: what an undeciphered one may turn into, and the other way around
local scrollSeen = {}
for _, tier in ipairs(ns.Data.scrollTiers) do
  for _, list in ipairs({ tier.from, tier.into }) do
    for _, id in ipairs(list) do
      assert(not scrollSeen[id], 'scroll listed twice: ' .. id)
      scrollSeen[id] = true
      ITEMS[id] = { name = 'Scroll ' .. id, class = 0 }
      ns.Scanner.db.quality[id] = 1
    end
  end
end
local intoTitle, fromTitle = L['May be deciphered into one of'], L['May be deciphered from']
text = tipText(211787)
assert(text:find(intoTitle .. ' (5)', 1, true) and not text:find(fromTitle, 1, true), text)
text = tipText(277490)
assert(text:find(fromTitle .. ' (4)', 1, true) and not text:find(intoTitle, 1, true), text)
-- A long list folds
assert(tipText(213543):find(L['Hold Shift for %d more']:format(5), 1, true), 'folded scrolls')
assert(ns.Tooltip.folded and ns.Tooltip.folded.itemId == 213543, 'can be unfolded')
assert(not tipText(4234):find(intoTitle, 1, true), 'no scroll')
-- The window links them
SlashCmdList.ITEMINFO('211787')
local links = 0
for _, line in ipairs(UI.detailLines) do if line.ref and DB:GetDecipheredFrom(line.ref) and not line.static then links = links + 1 end end
assert(links == 5, 'scroll links: ' .. links)

-- Guild crafters: the ItemInfo users of a guild share the recipes of their characters
do
  local Guild = ns.Guild
  local function sent(pattern, channel)
    local found = {}
    for _, m in ipairs(SENT) do
      if m[2]:find(pattern) and (channel == nil or m[3] == channel) then found[#found + 1] = m end
    end
    return found
  end
  local function hear(text, channel, sender)
    FireEvent('CHAT_MSG_ADDON', 'ItemInfo', text, channel or 'GUILD', sender or 'Friend-Realm')
  end
  function GetGuildInfo() return 'Testguild' end
  local roster = { { 'Friend-Realm', true }, { 'Offline-Realm', false } }
  function GetNumGuildMembers() return #roster end
  function GetGuildRosterInfo(i) return roster[i][1], nil, nil, nil, nil, nil, nil, nil, roster[i][2] end
  FireEvent('GUILD_ROSTER_UPDATE')

  -- Many recipes, so that they are sent in parts
  local spells = {}
  for spellId in pairs(ns.Data.spells) do spells[#spells + 1] = spellId end
  table.sort(spells)
  local many = { [6688] = true, [6693] = true }
  for index = 1, 80 do many[spells[index]] = true end
  local chars = ItemInfoDB.characters.Testrealm
  chars['Test Vendor'].known = { [8] = { [6693] = true } }
  chars.Alty.known = { [8] = many }; chars.Alty.guild = 'Testguild'
  -- An alt of another guild is not shared
  chars.Brewer.known = { [6] = { [2550] = true } }; chars.Brewer.guild = 'Otherguild'

  -- After login, the characters in the guild are announced to it, once
  SENT = {}
  Tick(20); FireEvent('PLAYER_GUILD_UPDATE'); Tick(5)
  local announce = sent('^S1;', 'GUILD')
  assert(#announce == 1 and announce[1][2]:find('^S1;Alty=%w+,Test Vendor=%w+$'), 'announced: ' .. tostring(announce[1] and announce[1][2]))
  print('guild> ' .. announce[1][2])

  -- Another client's announcement: its characters are asked for, it is told about ours
  SENT = {}
  hear('S1;Friend=abc,Test Vendor=zzz')
  Tick(3)
  local asked = sent('^Q1;', 'WHISPER')
  assert(#asked == 1 and asked[1][2] == 'Q1;Friend' and asked[1][4] == 'Friend-Realm', 'asked for its characters')
  assert(#sent('^S1;Alty=', 'WHISPER') == 1, 'answered with ours')
  -- Asked again when the data never came, a few times
  SENT = {}; Tick(50)
  assert(#sent('^Q1;Friend', 'WHISPER') == 1, 'asked again')
  SENT = {}; Tick(50)
  assert(#sent('^Q1;Friend', 'WHISPER') == 1, 'and once more')
  SENT = {}; Tick(100)
  assert(#sent('^Q1;') == 0, 'then given up')
  -- Missing characters are asked for again once in a while, a few times in all
  SENT = {}; Tick(300)
  assert(#sent('^Q1;Friend', 'WHISPER') == 1, 'asked for again later')
  Tick(50); Tick(50)
  Guild.pending = {} -- Friend's data never comes in this test, the clock jumps later on
  -- A message the game refuses for sending too much is sent again
  Enum.SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3, ChannelThrottle = 4 }
  local realSend, refusals = C_ChatInfo.SendAddonMessage, 2
  C_ChatInfo.SendAddonMessage = function(...)
    if refusals > 0 then refusals = refusals - 1; return 3 end
    return realSend(...)
  end
  SENT = {}
  hear('Q1;Alty', 'WHISPER')
  for _ = 1, 20 do Tick(4) end
  C_ChatInfo.SendAddonMessage = realSend
  Enum.SendAddonMessageResult = nil
  assert(#sent('^D1;', 'GUILD') >= 2, 'the refused messages went out in the end')
  SENT = {}
  -- A whisper is not answered, nor asked for again so soon
  SENT = {}
  hear('S1;Friend=abc', 'WHISPER'); Tick(3)
  assert(#SENT == 0, 'whisper not answered')

  -- Asked for a character, its recipes go to the guild in parts, and only once in a while
  SENT = {}
  hear('Q1;Alty,Brewer,Nobody', 'WHISPER'); Tick(10)
  local parts = sent('^D1;', 'GUILD')
  assert(#parts >= 2, 'recipes in parts: ' .. #parts)
  for _, m in ipairs(parts) do assert(m[2]:find('^D1;Alty;'), 'only the shared character: ' .. m[2]) end
  SENT = {}
  hear('Q1;Alty', 'WHISPER'); Tick(10)
  assert(#sent('^D1;') == 0, 'not again so soon')

  -- The same recipes from another member, the parts in any order
  for index = #parts, 1, -1 do hear((parts[index][2]:gsub('^D1;Alty;', 'D1;Friend;'))) end
  local crafters = Guild:GetCrafters(6693)
  assert(#crafters == 1 and crafters[1].name == 'Friend' and crafters[1].class == 'PRIEST' and crafters[1].online, 'received')
  -- An alt shared by Friend, offline
  for _, m in ipairs(parts) do hear((m[2]:gsub('^D1;Alty;', 'D1;Offline;'))) end
  -- A broken part is thrown away
  local broken = parts[1][2]:gsub('^D1;Alty;', 'D1;Broken;'):gsub(';(%d+);(%d+);', ';1;1;', 1)
  hear(broken)
  -- So are recipes of a character of our own
  for _, m in ipairs(parts) do hear((m[2]:gsub('^D1;Alty;', 'D1;Brewer;'))) end
  crafters = Guild:GetCrafters(6693)
  assert(#crafters == 2 and crafters[1].name == 'Friend' and crafters[2].name == 'Offline' and not crafters[2].online
    and crafters[2].by == 'Friend', 'online first')

  -- The tooltips of the recipe and of the item it makes
  local text = tipText(5774)
  assert(text:find(L['Known in your guild by'] .. ': Friend, |cff909090Offline|r', 1, true), text)
  print('guild recipe> ' .. (text:gsub('\n', ' | ')))
  text = tipText(5764)
  assert(text:find(L['Made in your guild by'] .. ': Friend, |cff909090Offline|r', 1, true), text)
  -- The window, a click whispers them, or the owner of an alt
  SlashCmdList.ITEMINFO('5764')
  local whispers = {}
  for _, line in ipairs(UI.detailLines) do if line.whisper then whispers[#whispers + 1] = line.whisper end end
  assert(#whispers == 2 and whispers[1] == 'Friend' and whispers[2] == 'Friend', 'window: ' .. #whispers)

  -- A recipe of a profession the members share, that none of them knows
  local profession = DB:GetSpell(6693)
  local missing
  for _, spellId in ipairs(DB:GetProfessionSpells(profession)) do
    if not many[spellId] and DB:GetRecipeItems(spellId) then missing = spellId break end
  end
  assert(missing, 'a recipe nobody knows')
  local lacking = Guild:GetLacking(missing)
  assert(#lacking == 2 and lacking[1].name == 'Friend' and lacking[2].name == 'Offline', 'lacking: ' .. #lacking)
  assert(#Guild:GetLacking(6693) == 0, 'all of them know it')
  text = tipText(DB:GetRecipeItems(missing)[1])
  assert(text:find(L["Guild members who don't know it"] .. ': Friend, |cff909090Offline|r', 1, true), text)

  -- The guild's professions, the player's own characters in the guild included
  local members, unknown = Guild:GetProfession(profession)
  local names = {}
  for _, member in ipairs(members) do names[member.name] = member end
  assert(names.Friend and names.Offline and names.Alty and names.Alty.isOwn and not names.Brewer, 'members')
  local isUnknown = false
  for _, spellId in ipairs(unknown) do
    assert(spellId ~= 6693 and DB:GetRecipeItems(spellId), 'only unknown ones taught by an item')
    isUnknown = isUnknown or spellId == missing
  end
  assert(isUnknown, 'listed as unknown')

  -- Its window, the unknown recipes fold out
  local Frame = ns.GuildFrame
  if Frame.frame then Frame.frame:Hide() end
  SlashCmdList.ITEMINFO('professions')
  assert(Frame.frame:IsShown(), 'opened')
  local count, fold = #Frame.lines, nil
  for _, line in ipairs(Frame.lines) do if line.action and not line.ref then fold = fold or line end end
  fold.action()
  assert(#Frame.lines > count, 'unfolded recipes')
  SlashCmdList.ITEMINFO('professions')
  assert(not Frame.frame:IsShown(), 'closed')

  -- A tab on the game's guild window opens it, added once that is loaded
  FireEvent('ADDON_LOADED', 'Blizzard_Communities')
  assert(Frame.tab == nil, 'no guild window yet')
  CommunitiesFrame = { RosterTab = CreateFrame('Button'), GuildInfoTab = CreateFrame('Button') }
  FireEvent('ADDON_LOADED', 'Blizzard_Communities')
  local tab = Frame.tab
  assert(tab, 'tab added')
  FireEvent('ADDON_LOADED', 'Blizzard_Communities')
  assert(Frame.tab == tab, 'only once')
  tab:GetScript('OnEnter')(tab)
  tab:GetScript('OnLeave')(tab)
  tab:GetScript('OnClick')(tab)
  assert(Frame.frame:IsShown(), 'opened by the tab')
  tab:GetScript('OnClick')(tab)
  assert(not Frame.frame:IsShown(), 'and closed')
  Frame = ns.GuildWishlistFrame
  if Frame.frame then Frame.frame:Hide() end
  Frame.tab:GetScript('OnClick')(Frame.tab)
  assert(Frame.frame:IsShown(), 'the second tab')
  Frame.tab:GetScript('OnClick')(Frame.tab)
  CommunitiesFrame = nil

  -- Wishlists are shared the same way, and only once changed
  SENT = {}
  ns.Wishlist:Add(5764); Tick(31)
  hear('A1;Test Vendor', 'WHISPER'); Tick(10)
  local lists = sent('^L1;Test Vendor;', 'GUILD')
  assert(#lists == 1, 'wishlist sent: ' .. #lists)
  SENT = {}
  hear('W1;Friend=abc'); Tick(3)
  assert(#sent('^A1;Friend$', 'WHISPER') == 1, 'asked for a wishlist')
  hear((lists[1][2]:gsub('^L1;Test Vendor;', 'L1;Friend;')))
  local wanting = Guild:GetWanting(5764)
  assert(#wanting == 1 and wanting[1].name == 'Friend', 'wanting: ' .. #wanting)
  text = tipText(5764)
  assert(text:find(L['Wanted in your guild by'] .. ': Friend', 1, true), text)
  local wishlists = Guild:GetWishlists()
  assert(wishlists[1].name == 'Friend' and wishlists[1].items[1] == 5764, 'listed')

  local Lists = ns.GuildWishlistFrame
  if Lists.frame then Lists.frame:Hide() end
  SlashCmdList.ITEMINFO('wishlists')
  assert(Lists.frame:IsShown() and Lists.lines[1].header and Lists.lines[2].ref == 5764, 'the window')
  SlashCmdList.ITEMINFO('wishlists')

  -- An emptied list is told too
  SENT = {}; NOW = NOW + 100
  ns.Wishlist:Remove(5764); Tick(31)
  assert(#sent('^W1;', 'GUILD') == 1, 'announced when emptied')
  hear('A1;Test Vendor', 'WHISPER'); Tick(10)
  local empty = sent('^L1;Test Vendor;', 'GUILD')
  hear((empty[1][2]:gsub('^L1;Test Vendor;', 'L1;Friend;')))
  assert(#Guild:GetWanting(5764) == 0, 'no longer wanted')

  -- The same digest is not asked for again, a new one is
  SENT = {}; NOW = NOW + 200
  local digest = parts[1][2]:match('^D1;Alty;(%w+);')
  hear('S1;Friend=' .. digest); Tick(3)
  assert(#sent('^Q1;') == 0, 'known already')
  hear('S1;Friend=other'); Tick(3)
  assert(#sent('^Q1;Friend') == 1, 'asked for the new recipes')

  -- Many crafters fold, Shift unfolds them
  for _, name in ipairs({ 'Aa', 'Bb', 'Cc', 'Dd' }) do
    for _, m in ipairs(parts) do hear((m[2]:gsub('^D1;Alty;', 'D1;' .. name .. ';'))) end
  end
  text = tipText(5764)
  assert(text:find('|cff909090+2|r', 1, true) and ns.Tooltip.folded, 'folded: ' .. text)
  SHIFT = true; text = tipText(5764); SHIFT = false
  assert(not text:find('+2', 1, true), 'unfolded')

  -- A member that stops sharing: only its own characters are forgotten
  hear('X1;Offline', 'GUILD', 'Aa-Realm')
  assert(#Guild:GetCrafters(6693) == 6, 'not by another member')
  hear('X1;Offline,Aa')
  assert(#Guild:GetCrafters(6693) == 4, 'withdrawn')

  -- Learning a recipe announces the characters again
  SENT = {}
  chars.Alty.known[8][spells[81]] = true
  FireEvent('NEW_RECIPE_LEARNED', spells[81]); Tick(31)
  assert(#sent('^S1;Alty=', 'GUILD') == 1, 'announced after learning')
  SENT = {}
  FireEvent('NEW_RECIPE_LEARNED', spells[81]); Tick(31)
  assert(#sent('^S1;') == 0, 'nothing new')

  -- Sharing off: the guild is told to forget ours, and nothing is sent any more
  SENT = {}
  SlashCmdList.ITEMINFO('guild'); Tick(3)
  assert(#sent('^X1;Alty,Test Vendor$', 'GUILD') == 1, 'withdrawn from the guild')
  SENT = {}
  NOW = NOW + 100
  hear('Q1;Alty', 'WHISPER'); hear('S1;Friend=' .. digest); Tick(10)
  assert(#sent('^D1;') == 0 and #sent('^S1;') == 0, 'nothing shared')
  assert(#Guild:GetCrafters(6693) == 4, 'still shown')
  SlashCmdList.ITEMINFO('guild'); Tick(3)
  assert(#sent('^S1;Alty=', 'GUILD') == 1, 'sharing again')

  -- The settings turn each sharing, and the tabs, on their own
  ns.TooltipSettings:Show()
  local function click(check, isOn)
    function check:GetChecked() return isOn end
    check:GetScript('OnClick')(check)
  end
  local settings = ns.TooltipSettings
  SENT = {}; NOW = NOW + 100
  click(settings.wishlistCheck, false); Tick(5)
  assert(not Guild:IsSharingWishlist() and Guild:IsSharingRecipes(), 'only the wishlist')
  assert(#sent('^Y1;', 'GUILD') == 1 and #sent('^X1;') == 0, 'the wishlist withdrawn')
  SENT = {}
  hear('A1;Test Vendor', 'WHISPER'); Tick(5)
  assert(#sent('^L1;') == 0, 'not sent')
  click(settings.wishlistCheck, true); Tick(5)
  assert(#sent('^W1;', 'GUILD') == 1, 'announced again')
  click(settings.recipesCheck, false); Tick(5)
  assert(not Guild:IsSharingRecipes() and Guild:IsSharingWishlist(), 'only the recipes')
  click(settings.recipesCheck, true); Tick(5)
  click(settings.tabsCheck, false)
  assert(not Guild:HasTabs() and not ns.GuildFrame.tab:IsShown(), 'tabs hidden')
  click(settings.tabsCheck, true)
  assert(ns.GuildFrame.tab:IsShown() and ns.GuildWishlistFrame.tab:IsShown(), 'tabs back')
  ns.TooltipSettings.frame:Hide()

  -- Characters are shared by first name, the full name is shown: the sender's,
  -- or the roster's by class and then by the sender's surname
  roster = {
    { 'Ton Yukuk', true, 'WARRIOR' }, { 'Alt Yukuk', true, 'MAGE' },
    { 'Emre Stone', false, 'MAGE' }, { 'Emre Rock', true, 'PRIEST' },
  }
  function GetGuildRosterInfo(i)
    return roster[i][1], nil, nil, nil, nil, nil, nil, nil, roster[i][2], nil, roster[i][3]
  end
  FireEvent('GUILD_ROSTER_UPDATE')
  local full, online = Guild:_Resolve('Ton', 'WARRIOR', 'Ton Yukuk')
  assert(full == 'Ton Yukuk' and online, 'the sender itself: ' .. full)
  full, online = Guild:_Resolve('Alt', 'MAGE', 'Ton Yukuk')
  assert(full == 'Alt Yukuk' and online, 'an alt from the roster: ' .. full)
  full, online = Guild:_Resolve('Emre', 'MAGE', 'Ton Yukuk')
  assert(full == 'Emre Stone' and not online, 'by class: ' .. full)
  assert(Guild:_Resolve('Emre', nil, 'Ton Rock') == 'Emre Rock', 'by surname')
  assert(Guild:_Resolve('Emre', nil, 'Ton Yukuk') == 'Emre', 'not guessed')
  assert(Guild:_Resolve('Nobody', nil, nil) == 'Nobody', 'not in the roster')

  -- Forgotten after a month without being announced
  NOW = NOW + 31 * 24 * 60 * 60
  Guild:Init(ItemInfoDB)
  assert(#Guild:GetCrafters(6693) == 0, 'pruned')
  GetGuildInfo = nil
end

-- The wishlist grouped by zone, the player's zone first
do
  local W = ns.Wishlist
  -- An item a vendor of a known zone sells
  local sold, soldZone
  for itemId, vendors in pairs(ns.Data.vendors) do
    local zone = select(2, DB:GetNpc(vendors[1]))
    if zone ~= nil and not DB:GetCreatedBy(itemId) and not DB:GetDrops(itemId) and (sold == nil or itemId < sold) then
      sold, soldZone = itemId, zone
    end
  end
  assert(sold, 'an item sold in a known zone')
  for itemId in pairs(W.items) do W.items[itemId] = nil end
  W:Add(sold); W:Add(5764); W:Add(5774)
  local zones = W:GetZones(sold)
  assert(#zones >= 1 and zones[1] == soldZone, 'zones of a sold item')

  ZONE = 'Elsewhere'
  UI:ShowWishlist()
  local function headers()
    local found = {}
    for index, row in ipairs(UI.resultRows) do if type(row) == 'table' then found[#found + 1] = { index, row.header } end end
    return found
  end
  local groups = headers()
  local function find(title) for _, h in ipairs(groups) do if h[2]:find(title, 1, true) == 1 then return h end end end
  assert(find(soldZone) and find(L['Crafted']) and find(L['World drop']), 'groups: ' .. #groups)
  assert(UI.resultRows[find(soldZone)[1] + 1] == sold, 'the item under its zone')
  assert(not groups[1][2]:find(L['You are here'], 1, true), 'not here')
  -- The crafted and world drop groups come after the zones
  assert(find(L['Crafted'])[1] > find(soldZone)[1] and find(L['World drop'])[1] > find(L['Crafted'])[1], 'order')
  assert(#UI.resultRefs == 3 and UI.status:GetText():find('3', 1, true), 'counted once: ' .. UI.status:GetText())
  -- Header rows are not entries to click
  local entry = UI.results.GetEntry and UI.results:GetEntry(groups[1][1]) or nil
  if entry then assert(entry.header and entry.static, 'header row') end

  -- Arriving in the zone puts it first
  ZONE = soldZone; FireEvent('ZONE_CHANGED_NEW_AREA')
  groups = headers()
  assert(groups[1][2]:find(soldZone, 1, true) == 1 and groups[1][2]:find(L['You are here'], 1, true), 'here first: ' .. groups[1][2])
  print('wishlist> ' .. groups[1][2] .. ' | ' .. groups[#groups][2])
  -- A search within the wishlist keeps the groups
  UI.editBox:SetText(DB:GetName(sold)); UI:Search()
  assert(#UI.resultRefs == 1 and #headers() >= 1, 'searched')
  UI.editBox:SetText('')
  for itemId in pairs(W.items) do W.items[itemId] = nil end
  UI:Search()
  assert(UI.resultRows == nil and #UI.resultRefs == 0, 'empty')
  ZONE = nil
end

-- Search filters: item qualities and the range of required levels
do
  local L = ns.L
  local db = ns.Scanner.db
  local function typeLevel(box, text) box:SetText(text); box.scripts.OnTextChanged(box, true); Tick(0.5) end

  -- A database from before levels were kept has them asked for again
  ITEMS[7065].minLevel, ITEMS[5764].minLevel = 25, 10
  db.level[7065], db.level[5764] = nil, nil

  UI:Show(); UI:ResetFilters()
  UI.selectedNode, UI.filter = 'all', nil
  UI.editBox:SetText('green')
  typeLevel(UI.minLevelBox, '20')
  assert(UI.filterButton:GetText():find('(1)', 1, true), 'one filter: ' .. UI.filterButton:GetText())

  ns.Scanner:StartBackfill()
  assert(ns.Scanner:IsBackfilling() and ns.Scanner:GetBackfillProgress() < 1, 'backfill started')
  UI:_RefreshStatus()
  assert(UI.status:GetText():find(L['Loading item details... %d%%']:match('^[^%%]+'), 1, true), 'level loading shown')

  -- Items the client has need no answer from the server, nor a wait for one
  local n = 0
  while ns.Scanner:IsBackfilling() do
    Tick(0.1); n = n + 1; assert(n < 500, 'backfill never finished')
  end
  assert(n <= 2, 'finished without waiting: ' .. n)
  assert(db.backfilled ~= nil, 'remembered as finished')
  Tick(0.6)
  assert(ns.Scanner:GetLevel(7065) == 25 and ns.Scanner:GetLevel(5764) == 10, 'levels filled')
  assert(has(UI.resultRefs, 7065) and not has(UI.resultRefs, 5764), 'minimum level')

  -- Qualities, and every item listed without a text
  UI.qualityChecks[2].scripts.OnClick(UI.qualityChecks[2])
  assert(UI.filterButton:GetText():find('(2)', 1, true), 'two filters')
  UI.editBox:SetText(''); UI:Search()
  assert(has(UI.resultRefs, 7065) and not has(UI.resultRefs, 4305) and not has(UI.resultRefs, 5764), 'listed without a text')

  typeLevel(UI.minLevelBox, ''); typeLevel(UI.maxLevelBox, '15')
  assert(has(UI.resultRefs, 5764) and has(UI.resultRefs, 5774) and not has(UI.resultRefs, 7065), 'maximum level')
  for _, ref in ipairs(UI.resultRefs) do assert(ref > 0 and db.quality[ref] == 2, 'uncommon only') end

  -- Recipes that make no item have no quality
  UI.editBox:SetText('Spell 1328948'); UI:Search()
  assert(#UI.resultRefs == 0 and UI.status:GetText() == L['No results with these filters.'], 'enchants excluded')

  -- Filters hold within a category
  UI.editBox:SetText(''); UI.filter = { class = 4 }; UI:Search()
  assert(#UI.resultRefs == 0, 'armor above the maximum level')
  typeLevel(UI.maxLevelBox, '')
  assert(has(UI.resultRefs, 7065) and #UI.resultRefs == 1, 'uncommon armor: ' .. #UI.resultRefs)

  UI:ResetFilters()
  assert(not UI.filterButton:GetText():find('(', 1, true) and DB:CountRefinement(UI.refine) == 0, 'reset')
  UI.filter = nil; UI:Search()
  assert(#UI.resultRefs == 0 and UI.status:GetText() == L['Type a name to search, or pick a category.'], 'no filters, no text')
  print('filters> ok')
end

-- Orders: by a detail of the items, reversed when picked again
do
  local L = ns.L
  local function names() local t = {} for i, ref in ipairs(UI.resultRefs) do t[i] = DB:GetName(ref) end return table.concat(t, ', ') end
  local function pick(key)
    UI.sortButton.scripts.OnClick(UI.sortButton)
    assert(UI.sortPanel:IsShown(), 'sort panel shown')
    for _, row in ipairs(UI.sortRows) do
      if row:IsShown() and row.key == key then row.scripts.OnClick(row); return end
    end
    error('no order ' .. tostring(key))
  end
  local function offers(key) for _, order in ipairs(UI:_GetOrders()) do if order.key == key then return true end end end

  -- Bags tell their slots, a database from before learns them
  assert(ns.Scanner:GetSlots(4245) == 14 and ns.Scanner:GetSlots(4305) == nil, 'slots kept')
  ns.Scanner.db.slots[4238] = nil
  ns.Scanner:StartBackfill(); n = 0
  while ns.Scanner:IsBackfilling() do Tick(0.1); n = n + 1; assert(n < 500) end
  assert(ns.Scanner:GetSlots(4238) == 6, 'slots filled')

  UI:Show(); UI:ResetFilters(); UI.editBox:SetText('')
  UI.selectedNode, UI.filter = 'class1', { class = 1 }; UI:Search()
  assert(names() == 'Green Silk Pack, Large Sack, Linen Bag', 'by name: ' .. names())
  assert(UI.sortButton:GetText():find(L['Name'], 1, true), UI.sortButton:GetText())
  assert(offers('slots') and not offers('name'), 'bag orders')

  pick('slots')
  assert(names() == 'Large Sack, Green Silk Pack, Linen Bag', 'most slots first: ' .. names())
  assert(UI.sortButton:GetText():find(L['Bag slots'], 1, true) and UI.sortButton.arrow:IsShown(), 'order shown')
  pick('slots')
  assert(names() == 'Linen Bag, Green Silk Pack, Large Sack', 'reversed: ' .. names())

  -- Trade goods have no slots, their own order stands in
  UI.selectedNode, UI.filter = 'class7', { class = 7 }; UI:Search()
  assert(not offers('slots') and UI.sortButton:GetText():find(L['Name'], 1, true), 'no slots for trade goods')
  assert(DB:GetName(UI.resultRefs[1]) == 'Bolt of Silk Cloth', names())
  pick('price')
  local first = { UI.resultRefs[1], UI.resultRefs[2], UI.resultRefs[3] }
  assert(first[1] == 4305 and first[2] == 12037 and first[3] == 2605, 'highest price first: ' .. names())
  assert(UI.resultRefs[#UI.resultRefs] == 4234 or ns.Scanner:GetSellPrice(UI.resultRefs[#UI.resultRefs]) == nil, 'unpriced last')

  -- Back with bags, by price now
  UI.selectedNode, UI.filter = 'class1', { class = 1 }; UI:Search()
  assert(names() == 'Green Silk Pack, Large Sack, Linen Bag', 'bags by price: ' .. names())

  -- Quality within a search, and the orders of a profession
  UI.selectedNode, UI.filter = 'all', nil; UI.editBox:SetText('green'); pick('quality')
  assert(ns.Scanner:GetQuality(UI.resultRefs[1]) == 2, 'best quality first: ' .. names())
  UI.selectedNode, UI.filter = 'prof8', { prof = 8 }; UI.editBox:SetText(''); pick(nil)
  assert(UI.sortButton:GetText():find(L['Skill'], 1, true) and offers('name'), 'profession orders')
  assert(UI.resultSkills[UI.resultRefs[1]] <= UI.resultSkills[UI.resultRefs[#UI.resultRefs]], 'by skill')
  pick('name')
  assert(DB:GetLowerName(UI.resultRefs[1]) <= DB:GetLowerName(UI.resultRefs[#UI.resultRefs]), 'profession by name')

  UI:SetOrder(nil); UI.selectedNode, UI.filter = 'all', nil; UI:Search()
  print('orders> ok')
end

-- Tier sets: the pieces of each set, of a class or every class
do
  local L = ns.L
  local tiers = DB:GetTiers()
  assert(#tiers == 6 and tiers[2] == 'T0.5' and tiers[3] == 'T0.5 roles' and tiers[4] == 'T1' and tiers[6] == 'PvP Epic', 'tiers: ' .. table.concat(tiers, ' '))
  assert(DB:GetLatestTier() == 4 and not DB:IsPvpTier(4) and DB:IsPvpTier(5), 'raid tiers, then PvP')
  for index = 1, #tiers do
    local sets = DB:GetTierSets(index, nil, 'H')
    assert(#sets >= 9, tiers[index] .. ' has ' .. #sets .. ' sets')
    for _, set in ipairs(sets) do assert(#DB:GetSetItems(set.setId) >= 4, 'pieces of ' .. set.setId) end
  end
  assert(DB:GetSetName(2098) == 'Manaflare Regalia' and DB:GetTierSets(4, 'MAGE')[1].setId == 2098, 'T1 mage')

  -- Pieces go by where they are worn, those of unknown slots after
  ITEMS[280455] = { name = 'Manaflare Crown', class = 4, sub = 1, slot = 'INVTYPE_HEAD', quality = 4 }
  ITEMS[280454] = { name = 'Manaflare Leggings', class = 4, sub = 1, slot = 'INVTYPE_LEGS', quality = 4 }
  ITEMS[280450] = { name = 'Manaflare Boots', class = 4, sub = 1, slot = 'INVTYPE_FEET', quality = 4 }

  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI.setsButton.scripts.OnClick(UI.setsButton)
  assert(UI.setPanel:IsShown() and UI.selectedNode == 'tier', 'tier view opened')
  assert(UI.filter.tier == 4 and UI.filter.class == 'MAGE' and UI.filter.faction == 'H', 'latest raid tier, own class and faction')
  local node; for _, nd in ipairs(UI.nodes) do if nd.key == 'tier' then node = nd end end
  assert(node and node.selected and node.text:find('T1', 1, true), 'tree node')

  UI.tierChoices[4].scripts.OnClick(UI.tierChoices[4])
  assert(UI.filter.tier == 4 and UI.filter.class == 'MAGE', 'T1, class kept')
  assert(#UI.resultRefs == 6 and UI.resultRefs[1] == 280455 and UI.resultRefs[2] == 280454 and UI.resultRefs[3] == 280450, 'by slot')
  assert(type(UI.resultRows[1]) == 'table' and UI.resultRows[1].header:find('Manaflare Regalia', 1, true) == 1, 'set header')
  assert(UI.sortButton:GetText():find(L['Slot'], 1, true), UI.sortButton:GetText())

  -- Every class: a group for each
  for _, choice in ipairs(UI.classChoices) do
    if choice.class == false then choice.scripts.OnClick(choice) end
  end
  assert(UI.filter.tier == 4 and UI.filter.class == nil, 'every class')
  local headers = 0
  for _, row in ipairs(UI.resultRows) do if type(row) == 'table' then headers = headers + 1 end end
  assert(headers == 18 and #UI.resultRefs >= 108, 'groups: ' .. headers .. ', ' .. #UI.resultRefs)

  -- Searching within the sets, once the names arrived
  Tick(1)
  UI.editBox:SetText('manaflare'); UI:Search()
  assert(#UI.resultRefs == 3 and #UI.resultRows == 4, 'searched: ' .. #UI.resultRefs)
  -- Orders and filters apply as anywhere
  UI:SetOrder('name')
  assert(UI.resultRefs[1] == 280450 and UI.resultRefs[2] == 280455 and UI.resultRefs[3] == 280454, 'by name')
  UI:SetOrder(nil)

  -- The tier and class are remembered
  UI.selectedNode, UI.filter = 'all', nil; UI.editBox:SetText(''); UI:Search(); UI.setPanel:Hide()
  UI.setsButton.scripts.OnClick(UI.setsButton)
  assert(UI.filter.tier == 4 and UI.filter.class == nil, 'remembered')
  UI.setPanel:Hide(); UI.selectedNode, UI.filter = 'all', nil; UI:Search()
  print('sets> ok')
end

-- Set upgrades: the Dungeon Set 1 piece a Dungeon Set 2 piece's quest takes,
-- worn in the same place, and the other way around
do
  local L, Config = ns.L, ns.TooltipConfig

  -- Every T0.5 piece is rewarded by a quest that takes a piece of the same
  -- class's T0 set
  local t0 = {}
  for _, set in ipairs(DB:GetTierSets(1)) do
    for _, itemId in ipairs(ns.Data.sets[set.setId][2]) do t0[itemId] = set.class end
  end
  local pieces = 0
  for _, set in ipairs(DB:GetTierSets(2)) do
    for _, itemId in ipairs(ns.Data.sets[set.setId][2]) do
      local found = false
      for _, questId in ipairs(ns.Data.questRewards[itemId] or {}) do
        for asked, quests in pairs(ns.Data.questObjectives) do
          for _, other in ipairs(quests) do
            if other == questId and t0[asked] == set.class then found = true end
          end
        end
      end
      assert(found, 'no T0 piece for ' .. itemId)
      pieces = pieces + 1
    end
  end
  assert(pieces == 72, 'T0.5 pieces: ' .. pieces)

  -- Druid: bracers alone, belt and gloves together, a vest and a robe
  local function piece(id, name, slot) ITEMS[id] = { name = name, class = 4, sub = 2, slot = slot, quality = 3 } end
  piece(16714, 'Wildheart Bracers', 'INVTYPE_WRIST'); piece(22108, 'Feralheart Bracers', 'INVTYPE_WRIST')
  piece(16716, 'Wildheart Belt', 'INVTYPE_WAIST'); piece(22106, 'Feralheart Belt', 'INVTYPE_WAIST')
  piece(16717, 'Wildheart Gloves', 'INVTYPE_HAND'); piece(22110, 'Feralheart Gloves', 'INVTYPE_HAND')
  piece(16706, 'Wildheart Vest', 'INVTYPE_CHEST'); piece(22113, 'Feralheart Vest', 'INVTYPE_ROBE')
  -- Their names are asked for, and arrive
  for _, id in ipairs({ 16714, 22108, 16716, 22106, 16717, 22110, 16706, 22113 }) do ns.GetItemInfo(id) end
  Tick(1)

  local function same(list, ...)
    local want = { ... }
    if list == nil then return #want == 0 end
    if #list ~= #want then return false end
    for index, id in ipairs(want) do if list[index] ~= id then return false end end
    return true
  end
  assert(same(DB:GetUpgradedFrom(22108), 16714) and same(DB:GetUpgradedInto(16714), 22108), 'bracers')
  assert(same(DB:GetUpgradedFrom(22110), 16717) and same(DB:GetUpgradedFrom(22106), 16716), 'belt and gloves apart')
  assert(same(DB:GetUpgradedInto(16717), 22110), 'gloves into gloves')
  assert(same(DB:GetUpgradedFrom(22113), 16706), 'chest and robe alike')
  assert(DB:GetUpgradedFrom(4305) == nil and DB:GetUpgradedInto(4305) == nil, 'not a set piece')
  -- A piece whose slot isn't known is not guessed
  assert(DB:GetUpgradedFrom(22109) == nil, 'unknown slot')

  local function lineWith(lines, text)
    for _, line in ipairs(lines) do if line:find(text, 1, true) then return line end end
  end
  local line = lineWith(ShowItemTooltip(22108), L['Upgraded from'])
  assert(line and line:find('Wildheart Bracers', 1, true) and not line:find(L['(you have it)'], 1, true), tostring(line))
  ITEM_COUNTS[16714] = 1
  line = lineWith(ShowItemTooltip(22108), L['Upgraded from'])
  assert(line:find(L['(you have it)'], 1, true), 'owned: ' .. line)
  Config:SetDetail('upgrade', 'owned', false)
  assert(not lineWith(ShowItemTooltip(22108), L['(you have it)']), 'owned left out')
  Config:SetDetail('upgrade', 'owned', true)
  ITEM_COUNTS[16714] = nil
  line = lineWith(ShowItemTooltip(16714), L['Upgrades into'])
  assert(line and line:find('Feralheart Bracers', 1, true), tostring(line))
  print('upgrade> ' .. line)

  Config:SetShow('upgrade', 'off')
  assert(not lineWith(ShowItemTooltip(22108), L['Upgraded from']), 'off')
  Config:SetShow('upgrade', 'always')
  assert(Config:GetPreset() == 'default', 'back to the default')
end

-- T0.5 roles: Forever's quests offer a Dungeon Set 2 piece for each role,
-- from a box the data doesn't open, for the class's Dungeon Set 1 piece
do
  local L = ns.L

  -- Every class has such a set, whose quests take its T0 set's pieces
  local t0 = {}
  for _, set in ipairs(DB:GetTierSets(1)) do t0[set.class] = set.setId end
  for _, set in ipairs(DB:GetTierSets(3)) do
    assert(ns.Data.setBases[set.setId] == t0[set.class], 'base of ' .. set.setId)
    assert(DB:GetSetName(set.setId) ~= 'Set #' .. set.setId, 'name of ' .. set.setId)
  end
  assert(DB:GetSetName(1667) == 'Feralheart Raiment' and #ns.Data.sets[1667][2] == 32, 'druid: 4 roles of 8')

  -- Druid legs, a choice of four for the Wildheart Kilt, and the bracers
  local function piece(id, name, slot) ITEMS[id] = { name = name, class = 4, sub = 2, slot = slot, quality = 3 } end
  piece(16719, 'Wildheart Kilt', 'INVTYPE_LEGS')
  piece(226779, 'Feralheart Kilt', 'INVTYPE_LEGS'); piece(226787, 'Feralheart Pants', 'INVTYPE_LEGS')
  piece(226791, 'Feralheart Trousers', 'INVTYPE_LEGS'); piece(226799, 'Feralheart Legguards', 'INVTYPE_LEGS')
  piece(226775, 'Feralheart Wraps', 'INVTYPE_WRIST'); piece(226796, 'Feralheart Wristguards', 'INVTYPE_WRIST')
  piece(226774, 'Feralheart Galoshes', 'INVTYPE_FEET')
  for _, id in ipairs({ 16719, 226779, 226787, 226791, 226799, 226775, 226796, 226774 }) do ns.GetItemInfo(id) end
  Tick(1)

  local function same(list, ...)
    local want = { ... }
    if list == nil then return #want == 0 end
    if #list ~= #want then return false end
    for index, id in ipairs(want) do if list[index] ~= id then return false end end
    return true
  end
  -- The quests taking the kilt, not those of the Classic chain
  assert(same(DB:GetQuestRewards(226799), 84179, 84187), 'legs quests')
  assert(same(DB:GetUsableQuestRewards(226799), 84187), 'the horde quest')
  assert(same(DB:GetQuestRewards(226796), 84147, 84155), 'bracers quests')
  -- Boots go with the same quest as the legs, but the base boots aren't
  -- known to be boots here: nothing is guessed
  assert(DB:GetQuestRewards(226774) == nil, 'unknown base slot')
  assert(same(DB:GetUpgradedFrom(226799), 16719), 'from the kilt')
  assert(same(DB:GetUpgradedFrom(226775), 16714), 'from the bracers')
  local into = DB:GetUpgradedInto(16719)
  for _, id in ipairs({ 226779, 226787, 226791, 226799 }) do assert(has(into, id), 'into ' .. id) end
  assert(not has(into, 226775) and not has(into, 226774), 'other slots left out')
  assert(same(DB:GetOtherChoices(226779), 226787, 226791, 226799), 'other roles')
  assert(same(DB:GetOtherChoices(226775), 226796), 'other bracers')
  assert(DB:GetOtherChoices(16719) == nil and DB:GetOtherChoices(22108) == nil, 'not a role choice')

  local function lineWith(lines, text)
    for _, line in ipairs(lines) do if line:find(text, 1, true) then return line end end
  end
  local lines = ShowItemTooltip(226779)
  local line = lineWith(lines, L['Other roles'])
  assert(line and line:find('Feralheart Legguards', 1, true) and not line:find('Feralheart Kilt', 1, true), tostring(line))
  assert(lineWith(lines, (DB:GetQuest(84187))), 'the quest')
  line = lineWith(lines, L['Upgraded from'])
  assert(line and line:find('Wildheart Kilt', 1, true), tostring(line))
  ITEM_COUNTS[226799] = 1
  assert(lineWith(ShowItemTooltip(226779), L['Other roles']):find(L['(you have it)'], 1, true), 'owned choice')
  ITEM_COUNTS[226799] = nil
  line = lineWith(ShowItemTooltip(16719), L['Upgrades into'])
  assert(line and line:find('Feralheart Legguards', 1, true), tostring(line))
  print('roles> ' .. lineWith(ShowItemTooltip(226779), L['Other roles']))

  -- The tooltip settings leave the other roles out, the rest staying
  local Config = ns.TooltipConfig
  Config:SetDetail('upgrade', 'roles', false)
  lines = ShowItemTooltip(226779)
  assert(not lineWith(lines, L['Other roles']) and lineWith(lines, L['Upgraded from']), 'roles left out')
  Config:SetDetail('upgrade', 'roles', true)
  Config:SetShow('upgrade', 'off')
  assert(not lineWith(ShowItemTooltip(226779), L['Other roles']), 'section off')
  Config:SetShow('upgrade', 'always')
  assert(Config:GetPreset() == 'default', 'back to the default')

  -- The window lists the four roles' pieces by slot
  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI.setsButton.scripts.OnClick(UI.setsButton)
  UI.tierChoices[3].scripts.OnClick(UI.tierChoices[3])
  for _, choice in ipairs(UI.classChoices) do if choice.class == 'DRUID' then choice.scripts.OnClick(choice) end end
  assert(UI.filter.tier == 3 and UI.filter.class == 'DRUID' and #UI.resultRefs == 32, 'druid roles: ' .. #UI.resultRefs)
  assert(UI.resultRows[1].header:find('Feralheart Raiment', 1, true) == 1, 'header')
  assert(UI.tierChoices[3].name == L['T0.5 roles'], 'tier name')
  UI.setPanel:Hide(); UI.selectedNode, UI.filter = 'all', nil; UI:Search()
end

-- PvP sets: of the faction chosen, several for some classes
do
  local L = ns.L
  local function headers()
    local found = {}
    for _, row in ipairs(UI.resultRows or {}) do if type(row) == 'table' then found[#found + 1] = row.header end end
    return found
  end

  -- Each class has a set of each faction, none of the other's
  for _, faction in ipairs({ 'A', 'H' }) do
    for tier = 5, 6 do
      local classes = {}
      for _, set in ipairs(DB:GetTierSets(tier, nil, faction)) do
        assert(set.faction == faction, 'set of the other faction')
        classes[set.class] = true
      end
      local count = 0; for _ in pairs(classes) do count = count + 1 end
      assert(count == 9, 'classes with PvP sets: ' .. count)
    end
  end
  assert(DB:GetSetName(391) == "Warlord's Threads" and DB:GetSetName(392) == "Field Marshal's Threads", 'epic warlock sets')

  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI.setsButton.scripts.OnClick(UI.setsButton)
  UI.tierChoices[6].scripts.OnClick(UI.tierChoices[6])
  for _, choice in ipairs(UI.classChoices) do if choice.class == 'WARLOCK' then choice.scripts.OnClick(choice) end end
  assert(UI.filter.tier == 6 and UI.filter.class == 'WARLOCK' and UI.filter.faction == 'H', 'Horde warlock, epic')
  local found = headers()
  assert(#found == 1 and found[1]:find("Warlord's Threads", 1, true) == 1, 'horde set: ' .. tostring(found[1]))

  UI.factionChoices[1].scripts.OnClick(UI.factionChoices[1])
  found = headers()
  assert(UI.filter.faction == 'A' and #found == 1 and found[1]:find("Field Marshal's Threads", 1, true) == 1, 'alliance set')
  local node; for _, nd in ipairs(UI.nodes) do if nd.key == 'tier' then node = nd end end
  assert(node.text:find(L['PvP Epic'], 1, true) and node.text:find(L['Alliance'], 1, true), 'tree node: ' .. node.text)

  -- Some classes have more than one, e.g. priests in Forever
  for _, choice in ipairs(UI.classChoices) do if choice.class == 'PRIEST' then choice.scripts.OnClick(choice) end end
  assert(#headers() == 2, 'two priest sets: ' .. #headers())

  -- Raid tiers list the same whichever the faction
  UI.tierChoices[4].scripts.OnClick(UI.tierChoices[4])
  assert(#headers() == 2 and headers()[1]:find('Vestments of Conviction', 1, true) == 1, 'T1 priest for the alliance')
  UI.setPanel:Hide(); UI.selectedNode, UI.filter = 'all', nil; UI:Search()
  print('pvp sets> ok')
end

-- Searching the text of tooltips: words on one line, numbers whole
do
  local L = ns.L
  local db = ns.Scanner.db
  assert(ns.Scanner:GetText(19384):find('improves your chance to hit by 1%.', 1, true), 'text kept')
  assert(ns.Scanner:GetText(4305) == nil, 'no text for trade goods')

  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI.selectedNode, UI.filter = 'all', nil
  local function search(text) UI.editBox:SetText(text); UI:Search(); return UI.resultRefs end

  for _, text in ipairs({ 'hit 1%', '1% hit', 'HIT 1%', 'hit by 1%.' }) do
    local refs = search(text)
    assert(has(refs, 19384) and not has(refs, 19382) and not has(refs, 19383), text .. ': ' .. #refs)
  end
  assert(type(UI.resultRows[1]) == 'table' and UI.resultRows[1].header:find(L['Found by their text'], 1, true) == 1, 'text header')
  assert(has(search('11%'), 19382) and not has(UI.resultRefs, 19384), 'numbers whole')
  assert(has(search('+14 stamina'), 19384), 'stats')
  assert(has(search('14 slot'), 4245) and #UI.resultRefs == 1, '14 slot bags')
  assert(#search('4 slot') == 0, 'no 4 slot bags')

  -- Names first, then the text, each in the chosen order
  local refs = search('band')
  -- (the loot of the raids, named by their data, has bands as well)
  local at1, at2
  for index, ref in ipairs(refs) do
    if ref == 19383 then at1 = index elseif ref == 19382 then at2 = index end
  end
  assert(at1 and at2 and at1 < at2, 'names: ' .. tostring(refs[1]))
  search('finger')
  assert(#UI.resultRefs == 2 and type(UI.resultRows[1]) == 'table', 'all by text')
  UI.selectedNode, UI.filter = 'class1', { class = 1 }; search('slot'); UI:SetOrder('slots')
  assert(UI.resultRefs[1] == 4245 and UI.resultRefs[#UI.resultRefs] == 4238, 'bags by slots: ' .. #UI.resultRefs)
  UI:SetOrder(nil); UI.selectedNode, UI.filter = 'all', nil

  -- Turned off in the filter panel
  UI.textCheck.scripts.OnClick(UI.textCheck)
  assert(UI.inText == false and #search('hit 1%') == 0, 'names only')
  UI.textCheck.scripts.OnClick(UI.textCheck)
  assert(UI.inText and has(search('hit 1%'), 19384), 'on again')

  -- A database from before reads the tooltips in the background
  db.text[19384] = nil
  assert(not has(search('hit 1%'), 19384), 'not read yet')
  ns.Scanner:StartBackfill(); n = 0
  while ns.Scanner:IsBackfilling() do Tick(0.1); n = n + 1; assert(n < 500) end
  Tick(0.6)
  assert(has(UI.resultRefs, 19384), 'found once read')

  -- Items the client has are read at once, only queries to the server wait
  for id = 100001, 100400 do if db.names[id] then db.level[id] = nil end end
  ns.Scanner:StartBackfill()
  Tick(0.05)
  local read = 0
  for id = 100001, 100400 do if db.names[id] and db.level[id] ~= nil then read = read + 1 end end
  assert(read >= 100, 'read in one frame: ' .. read)
  n = 0; while ns.Scanner:IsBackfilling() do Tick(0.1); n = n + 1; assert(n < 500) end

  -- A finished backfill is not looked for again at login, nor are tooltips
  -- read again after a patch
  local reads, GetItemByID = 0, C_TooltipInfo.GetItemByID
  C_TooltipInfo.GetItemByID = function(id) reads = reads + 1; return GetItemByID(id) end
  ns.Scanner.db.build = ns.Scanner.build - 1
  FireEvent('PLAYER_LOGIN')
  db = ns.Scanner.db
  assert(not ns.Scanner:IsBackfilling(), 'no backfill after one finished')
  assert(db.text[19384] ~= nil, 'texts kept across a patch')

  -- The client receiving a known item reads no tooltip, a missing detail does
  FireEvent('GET_ITEM_INFO_RECEIVED', 19384, true)
  assert(reads == 0, 'known item read again: ' .. reads)
  db.text[19384] = nil
  FireEvent('GET_ITEM_INFO_RECEIVED', 19384, true)
  assert(reads == 1 and db.text[19384] ~= nil, 'missing text read on receipt')
  C_TooltipInfo.GetItemByID = GetItemByID

  -- A hotfix changed the price of a known item: it is taken over on receipt
  local price = ITEMS[19384].price
  ITEMS[19384].price = 4321
  FireEvent('GET_ITEM_INFO_RECEIVED', 19384, true)
  assert(ns.Scanner:GetSellPrice(19384) == 4321, 'price taken over: ' .. tostring(ns.Scanner:GetSellPrice(19384)))
  ITEMS[19384].price = price
  FireEvent('GET_ITEM_INFO_RECEIVED', 19384, true)

  UI.editBox:SetText(''); UI:Search()
  print('item text> ok')
end

-- Used in: the search names a reagent, and what is made with it is listed
do
  local L = ns.L
  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI.selectedNode, UI.filter = 'all', nil
  local function search(text) UI.editBox:SetText(text); UI:Search(); return UI.resultRefs end

  UI.usedInCheck.scripts.OnClick(UI.usedInCheck)
  assert(UI.refine.usedIn, 'turned on')
  assert(UI.filterButton:GetText():find('(1)', 1, true), 'counted: ' .. UI.filterButton:GetText())

  local refs = search('bolt of silk cloth')
  assert(has(refs, 5764) and has(refs, 7065) and not has(refs, 4305), 'made with silk: ' .. #refs)
  for _, ref in ipairs(refs) do
    local found = false
    for _, spellId in ipairs(DB:GetUsedIn(4305)) do found = found or DB:GetSpellRef(spellId) == ref end
    assert(found, 'not made with silk: ' .. ref)
  end
  assert(#search('BOLT OF SILK CLOTH') == #refs, 'any case')
  assert(has(search('silk cloth'), 5764), 'part of a name')
  assert(#search('mystery meat') > 0 and not has(UI.resultRefs, 5764), 'another reagent')
  assert(#search('no such reagent') == 0 and UI.status:GetText() == L['No results with these filters.'], 'none')
  assert(#search('') == 0, 'a reagent is needed')

  -- Within a category, and with the other filters
  UI.selectedNode, UI.filter = 'class1', { class = 1 }
  refs = search('bolt of silk cloth')
  assert(has(refs, 5764) and not has(refs, 7065), 'bags only')
  UI.selectedNode, UI.filter = 'prof8', { prof = 8 }
  refs = search('bolt of silk cloth')
  assert(has(refs, 5764) and has(refs, 7065) and UI.resultSkills[5764] ~= nil, 'tailoring with skills')
  UI.selectedNode, UI.filter = 'all', nil
  UI.qualityChecks[2].scripts.OnClick(UI.qualityChecks[2])
  refs = search('bolt of silk cloth')
  assert(has(refs, 5764) and has(refs, 7065), 'uncommon')
  for _, ref in ipairs(refs) do assert(ns.Scanner:GetQuality(ref) == 2, 'uncommon only') end

  -- Off again, and reset with the rest
  UI.qualityChecks[2].scripts.OnClick(UI.qualityChecks[2])
  UI.usedInCheck.scripts.OnClick(UI.usedInCheck)
  assert(not UI.refine.usedIn and has(search('bolt of silk cloth'), 4305), 'names again')
  UI.usedInCheck.scripts.OnClick(UI.usedInCheck)
  UI:ResetFilters()
  assert(not UI.refine.usedIn, 'reset')
  UI.editBox:SetText(''); UI:Search()
  print('used in> ok')
end

-- Raids: a category of their own, the loot listed boss by boss; loot the
-- client never answers for is found by the name the raid data gives it
do
  local raids = DB:GetRaids()
  assert(#raids == 3 and raids[1] == 'Hyjal Summit', 'raids: ' .. table.concat(raids, ', '))
  local bosses = DB:GetRaidBosses(1)
  assert(bosses[1].name == 'Bandalar' and has(bosses[1].items, 278210), 'bosses')

  assert(ns.Scanner:GetName(278210) == 'Moonwake Bands' and has(DB:Search('moonwake'), 278210), 'hidden loot is found')
  ns.Scanner:GetName(278210)

  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI.expanded.raids = true; UI:_RefreshTree()
  local node; for _, nd in ipairs(UI.nodes) do if nd.key == 'raid1' then node = nd end end
  assert(node and node.filter.raid == 1, 'raid node')
  UI:_OnTreeClick(node)
  assert(UI.selectedNode == 'raid1' and UI.filter.raid == 1, 'raid selected')
  local headers = {}
  for _, row in ipairs(UI.resultRows) do if type(row) == 'table' then headers[#headers + 1] = row.header end end
  assert(#headers >= 5 and headers[1]:find('Bandalar', 1, true) == 1, 'a header for each boss: ' .. #headers)
  assert(UI.resultRows[2] == 278210, 'in the order of the boss')

  UI.editBox:SetText('moonwake'); UI:Search()
  assert(#UI.resultRefs == 1 and UI.resultRefs[1] == 278210 and #UI.resultRows == 2, 'searched within the raid')
  UI.selectedNode, UI.filter = 'all', nil; UI.editBox:SetText(''); UI:Search()
  print('raids> ok')
end

-- The filter by the type of weapon or armor: daggers, cloth and the like, in
-- every category
do
  ITEMS[600001] = { name = 'Typed Dirk', class = 2, sub = 15 }
  ITEMS[600002] = { name = 'Typed Robe', class = 4, sub = 1 }
  ITEMS[600003] = { name = 'Typed Wand', class = 2, sub = 19 }
  for _, id in ipairs({ 600001, 600002, 600003 }) do ns.Scanner:Add(id) end
  Tick(2)

  assert(#DB:Search('typed') == 3, 'three typed items')
  local daggers = DB:Search('typed', nil, { qualities = {}, types = { [2015] = true } })
  assert(#daggers == 1 and daggers[1] == 600001, 'daggers only')
  assert(#DB:Search('typed', nil, { qualities = {}, types = { [2015] = true, [4001] = true } }) == 2, 'daggers and cloth')
  assert(#DB:Search('typed', nil, { qualities = {}, types = {} }) == 3, 'no type keeps all')
  assert(DB:CountRefinement({ qualities = {}, types = { [2015] = true } }) == 1, 'a type is a filter')

  local choices = DB:GetTypeChoices()
  assert(#choices == 2 and choices[1].types[1] ~= nil, 'weapons and armor to choose from')
  local keys = {}
  for _, choice in ipairs(choices) do for _, kind in ipairs(choice.types) do keys[kind.key] = true end end
  assert(keys[2015] and keys[4001], 'the types of the items')

  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI:_RefreshTypePanel()
  local check = UI.typePanel.checks[2015]
  assert(check, 'a row for daggers')
  check.scripts.OnClick(check)
  assert(UI.refine.types[2015] and UI.filterButton:GetText():find('(1)', 1, true), 'the filter is counted')
  UI.editBox:SetText('typed'); UI:Search()
  assert(#UI.resultRefs == 1 and UI.resultRefs[1] == 600001, 'listed by type')

  -- Within a category too
  UI.editBox:SetText(''); UI:_RefreshTree()
  local node; for _, nd in ipairs(UI.nodes) do if nd.key == 'pvp2' then node = nd end end
  UI:_OnTreeClick(node)
  for _, ref in ipairs(UI.resultRefs) do assert(ref == 600001 or false, 'only daggers in the PvP gear') end

  UI:ResetFilters()
  assert(next(UI.refine.types) == nil and UI.typeButton:GetText() == ns.L['Item type'], 'reset')
  UI.selectedNode, UI.filter = 'all', nil; UI.editBox:SetText(''); UI:Search()
  print('types> ok')
end

-- The tree is told in groups by lines with a title
do
  UI:Show(); UI:ResetFilters(); UI:_RefreshTree()
  local order, seen = {}, {}
  for index, node in ipairs(UI.nodes) do
    if node.separator then
      assert(node.static and node.text ~= '', 'a separator is static and titled')
      order[#order + 1] = node.key
      seen[node.key] = index
    end
  end
  assert(table.concat(order, ',') == 'separatorItems,separatorLoot,separatorPvp,separatorReputation,separatorCrafting,separatorGathering,separatorCamping', 'separators: ' .. table.concat(order, ','))
  local function IndexOf(key) for index, node in ipairs(UI.nodes) do if node.key == key then return index end end end
  assert(IndexOf('all') < seen.separatorItems and IndexOf('wishlist') < seen.separatorItems, 'the lists lead')
  assert(seen.separatorItems < IndexOf('class2') and IndexOf('class2') < seen.separatorLoot, 'items before the loot')
  assert(seen.separatorLoot < IndexOf('raids') and IndexOf('dungeons') < seen.separatorPvp, 'loot before the PvP')
  assert(seen.separatorPvp < IndexOf('pvp1') and IndexOf('pvp2') < seen.separatorReputation, 'the honor gear first')
  assert(seen.separatorReputation < IndexOf('pvp3') and IndexOf('pvp4') < seen.separatorCrafting, 'reputation before the crafting')
  assert(seen.separatorCrafting < IndexOf('professions'), 'crafting last')
  local before = UI.selectedNode
  UI.tree:SetOffset(0)
  local row
  for _, candidate in ipairs(UI.tree.rows) do if candidate.entry and candidate.entry.key == 'separatorItems' then row = candidate end end
  assert(row, 'the separator is shown')
  row.scripts.OnClick(row)
  assert(UI.selectedNode == before, 'a separator ignores clicks: ' .. tostring(UI.selectedNode) .. ' vs ' .. tostring(before))
  print('separators> ok')
end

-- The tokens of the new Tier 1 upgrade into the set pieces worn where they
-- belong, those of the player's class
do
  -- Mage, Hunter and Druid heads of the Tier 1 sets, and a shoulder of the Mage
  ITEMS[280455] = { name = 'Mage Hood', class = 4, sub = 1, slot = 'INVTYPE_HEAD' }
  ITEMS[280898] = { name = 'Wildstalker Helm', class = 4, sub = 3, slot = 'INVTYPE_HEAD' }
  ITEMS[280977] = { name = 'Grovekeeper Cover', class = 4, sub = 2, slot = 'INVTYPE_HEAD' }
  ITEMS[280454] = { name = 'Mage Mantle', class = 4, sub = 1, slot = 'INVTYPE_SHOULDER' }
  ITEMS[279031] = { name = 'Corrupted Helm of the Warden', class = 12 }
  for _, id in ipairs({ 279031, 280455, 280898, 280977, 280454 }) do ns.Scanner:Add(id) end
  Tick(6)
  DB.tokenPieces = nil

  local oldClass = UnitClass
  UnitClass = function() return 'Mage', 'MAGE' end
  local into = DB:GetUpgradedInto(279031)
  assert(into and #into == 1 and into[1] == 280455, 'a mage gets the mage head')
  assert(DB:GetUpgradedFrom(280455)[1] == 279031, 'and the head is had for the token')

  UnitClass = function() return 'Rogue', 'ROGUE' end
  into = DB:GetUpgradedInto(279031)
  assert(has(into, 280455) and has(into, 280898) and has(into, 280977) and not has(into, 280454),
    'another class sees every head the token becomes')
  -- The window shows it beside the drop, as the tooltip does
  UnitClass = function() return 'Mage', 'MAGE' end
  DB.tokenPieces = nil
  UI:ShowItem(279031)
  local listed
  for index, line in ipairs(UI.detailLines) do
    if line.header and line.text:find(ns.L['Upgrades into'], 1, true) then listed = index end
  end
  assert(listed and UI.detailLines[listed + 1].ref == 280455, 'the window lists what the token becomes')
  UnitClass = oldClass
  DB.tokenPieces = nil
  print('tokens> ok')
end

-- An Emboldened Seal turns a rare piece of the PvP vendors into its epic one
do
  local seal, rare, epic = 275238, 272739, 272786
  ITEMS[seal] = { name = 'Premier Emboldened Chest Seal', class = 12 }
  ITEMS[rare] = { name = 'Premier Plate Chestguard', class = 4, sub = 4, slot = 'INVTYPE_CHEST' }
  ITEMS[epic] = { name = 'Premier Field Marshal\'s Plate Armor', class = 4, sub = 4, slot = 'INVTYPE_CHEST' }
  for _, id in ipairs({ seal, rare, epic }) do ns.Scanner:Add(id) end
  Tick(6)

  local oldClass = UnitClass
  UnitClass = function() return 'Warrior', 'WARRIOR' end
  local faction = UnitFactionGroup('player')
  assert(DB:GetUpgradedInto(rare)[1] == epic, 'the rare piece becomes the epic one')
  local from = DB:GetUpgradedFrom(epic)
  assert(from[1] == rare and from[2] == seal, 'made of the piece and the seal')
  assert(DB:GetSealFor(rare)[1] == seal and DB:GetSealFor(epic) == nil, 'the seal of the rare piece')
  UI:ShowItem(rare)
  local with
  for _, line in ipairs(UI.detailLines) do
    if line.ref == seal then with = true end
  end
  assert(with, 'the window names the seal')
  local into = DB:GetUpgradedInto(seal)
  assert(into and #into == 1 and (faction == 'Horde' or into[1] == epic), 'the seal lists the own piece')
  local rank, honor = DB:GetSealCost(rare)
  assert(rank == 13 and honor == 2650, 'rank and honor of the seal')
  assert(DB:GetSealCost(5764) == nil, 'no seal cost elsewhere')

  local cost = ns.L['Seal: PvP rank %d, %d Honor']:format(13, 2650)
  UI:ShowItem(seal)
  local shown
  for _, line in ipairs(UI.detailLines) do
    if line.text and line.text:find(cost, 1, true) then shown = true end
  end
  assert(shown, 'the window shows what the seal takes')
  local tooltip = false
  for _, line in ipairs(ShowItemTooltip(seal)) do
    if line:find(cost, 1, true) then tooltip = true end
  end
  UnitClass = oldClass
  assert(tooltip, 'the tooltip shows what the seal takes')

  -- The PvP vendors' weapons say the rank they take, their armor does not
  ITEMS[272693] = { name = 'Premier Grand Marshal\'s Longsword', class = 2, sub = 7, slot = 'INVTYPE_WEAPON' }
  ns.Scanner:Add(272693); Tick(6)
  assert(DB:GetWeaponRank(272693) == 14 and DB:GetWeaponRank(epic) == nil, 'weapon rank')
  local said = false
  for _, line in ipairs(ShowItemTooltip(272693)) do
    if line:find(ns.L['PvP rank %d']:format(14), 1, true) then said = true end
  end
  assert(said, 'the tooltip shows the weapon rank')
  UI:ShowItem(272693)
  said = false
  for _, line in ipairs(UI.detailLines) do
    if line.text and line.text:find(ns.L['PvP rank %d']:format(14), 1, true) then said = true end
  end
  assert(said, 'the window shows the weapon rank')
  TIP_ITEM = nil
  print('seals> ok')
end

-- Dungeons: the loot of each, boss by boss, the new loot among it
do
  local dungeons = DB:GetDungeons()
  local index
  for i, name in ipairs(dungeons) do if name == 'Ragefire Chasm' then index = i end end
  assert(#dungeons >= 30 and index, 'dungeons: ' .. #dungeons)
  local bosses = DB:GetDungeonBosses(index)
  assert(bosses[1].name == 'Oggleflint' and has(bosses[1].items, 272999), 'dungeon bosses')
  local tooth
  for i = 1, #dungeons do
    for _, boss in ipairs(DB:GetDungeonBosses(i)) do if has(boss.items, 280021) then tooth = true end end
  end
  assert(tooth, 'the Tooth of the Matriarch is listed')

  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI.expanded.dungeons = true; UI:_RefreshTree()
  local node; for _, nd in ipairs(UI.nodes) do if nd.key == 'dungeon' .. index then node = nd end end
  assert(node and node.filter.dungeon == index, 'dungeon node')
  UI:_OnTreeClick(node)
  assert(UI.selectedNode == 'dungeon' .. index and UI.filter.dungeon == index, 'dungeon selected')
  assert(type(UI.resultRows[1]) == 'table' and UI.resultRows[1].header:find('Oggleflint', 1, true) == 1, 'a header for each boss')
  UI.selectedNode, UI.filter = 'all', nil; UI.editBox:SetText(''); UI:Search()
  print('dungeons> ok')
end

-- PvP gear: the honor gear of each faction, a header for each section
do
  assert(table.concat(DB:GetPvpFactions(), ',') == 'Alliance,Horde,Alliance reputation,Horde reputation',
    'pvp factions')
  local rep = DB:GetPvpSections(4)
  assert(rep[1].title == 'Frostwolf Clan: Exalted' and has(rep[1].items, 19029), 'reputation: ' .. tostring(rep[1].title))
  -- A battleground of a reputation group lists its own standings only
  local grounds = DB:GetPvpBattlegrounds(4)
  assert(#grounds == 4 and grounds[1].factionId == 729 and grounds[1].name == 'Zone2597' and grounds[4].name == 'Darkspear Islands', 'battlegrounds')
  assert(#DB:GetPvpBattlegrounds(1) == 0, 'none for the honor gear')
  assert(#DB:GetPvpSections(4, 889) == 4 and DB:GetPvpSections(4, 889)[1].title:find('Warsong', 1, true) == 1, 'one faction')
  UI:Show(); UI:_RefreshTree()
  local function find(key) for _, nd in ipairs(UI.nodes) do if nd.key == key then return nd end end end
  UI:_OnTreeClick(find('pvp4'))
  assert(find('pvp4-729') and find('pvp4-889'), 'the group unfolds its battlegrounds')
  UI:_OnTreeClick(find('pvp4-889'))
  assert(UI.filter.battleground == 889 and UI.selectedNode == 'pvp4-889', 'battleground chosen')
  UI:_OnTreeClick(find('pvp4'))
  UI.expanded.pvp4 = nil; UI:_RefreshTree()
  local sections = DB:GetPvpSections(1)
  local function titled(list, rank)
    for _, section in ipairs(list) do
      if section.title == ns.L['PvP rank %d']:format(rank) then return section.items end
    end
    return {}
  end
  assert(sections[1].title == ns.L['PvP rank %d']:format(8), 'the lowest rank first: ' .. tostring(sections[1].title))
  for _, section in ipairs(sections) do
    if section.title ~= nil then
      assert(not has(section.items, 275240) and not has(section.items, 275229), 'no seal among the ranks')
    elseif section.name == 'Premier Emboldened Seals' then
      assert(#section.items == 8 and section.items[1] == 275240 and section.items[2] == 275244, 'the seals by rank')
    end
  end
  -- the rare pieces a seal upgrades are at its rank
  assert(has(titled(DB:GetPvpSections(2), 8), 272551), 'the rare wrists')
  assert(has(titled(sections, 14), 272843), 'alliance weapons')
  assert(has(titled(DB:GetPvpSections(2), 14), 272681) and not has(titled(DB:GetPvpSections(2), 14), 272843), 'horde weapons')
  -- the epic pieces are at their seal's rank, a class sees its own, what has no rank stays apart
  local all = titled(DB:GetPvpSections(2), 12)
  assert(has(all, 272509) and has(all, 272533) and not has(all, 272789), 'every class\'s piece of the faction')
  local warrior = DB:GetPvpSections(2, nil, 'WARRIOR')
  assert(has(titled(warrior, 12), 272509) and not has(titled(warrior, 12), 272533), 'the own piece only')
  local rest = {}
  for _, section in ipairs(warrior) do
    if section.title == nil then
      rest[#rest + 1] = section.name
    end
  end
  assert(table.concat(rest, ',') == 'Premier Emboldened Seals,Premier Armor and Cloaks,Premier Insignia',
    'without a rank: ' .. table.concat(rest, ','))
  ITEMS[272843] = { name = 'Premier Grand Marshal\'s Dirk', class = 2 }
  ITEMS[272681] = { name = 'Premier High Warlord\'s Battle Mace', class = 2 }
  ns.Scanner:Add(272843); ns.Scanner:Add(272681); Tick(2)

  UI:Show(); UI:ResetFilters(); UI:SetOrder(nil)
  UI:_RefreshTree()
  local node; for _, nd in ipairs(UI.nodes) do if nd.key == 'pvp2' then node = nd end end
  assert(node and node.filter.pvp == 2 and node.text:sub(3) == ns.L['Horde'] and node.expandable, 'pvp node: ' .. tostring(node and node.text))
  UI:_OnTreeClick(node)
  assert(UI.selectedNode == 'pvp2' and UI.filter.pvp == 2, 'pvp selected')
  assert(type(UI.resultRows[1]) == 'table' and UI.resultRows[1].header:find(ns.L['PvP rank %d']:format(8), 1, true) == 1,
    'a header for each section')
  assert(UI.resultRows[2] == DB:GetPvpSections(2)[1].items[1], 'in the order of the section')

  UI.editBox:SetText('battle mace'); UI:Search()
  assert(#UI.resultRefs == 1 and UI.resultRefs[1] == 272681, 'searched within the gear')
  UI.selectedNode, UI.filter = 'all', nil; UI.editBox:SetText(''); UI:Search()

  -- A class under a faction narrows its gear to what that class can wear
  local classes = 0
  for _, nd in ipairs(UI.nodes) do if nd.key:find('^pvp2%-') then classes = classes + 1 end end
  assert(classes == 9, 'the faction unfolds its classes: ' .. classes)
  local function listed(class)
    local ids = {}
    for _, section in ipairs(DB:GetPvpSections(2, nil, class)) do
      for _, id in ipairs(section.items) do ids[id] = true end
    end
    return ids
  end
  -- wrists of the warlock and the druid, a plate headguard of the warrior
  assert(listed('WARLOCK')[272551] and not listed('DRUID')[272551], 'another class\'s piece is left out')
  assert(listed('DRUID')[272582] and listed('WARRIOR')[272480], 'the own pieces stay')
  assert(listed('PRIEST')[275229] and listed('PRIEST')[274444], 'seals and insignia are anyone\'s')
  ITEMS[272595] = { name = 'Premier High Warlord\'s Crossbow', class = 2, sub = 18 }
  ITEMS[272591] = { name = 'Premier High Warlord\'s Shield Wall', class = 4, sub = 6 }
  assert(listed('HUNTER')[272595] and not listed('MAGE')[272595], 'weapons by what the class can use')
  ITEMS[272602] = { name = 'Premier High Warlord\'s Pig Sticker', class = 2, sub = 6 }
  assert(listed('DRUID')[272602] and not listed('SHAMAN')[272602], 'druids take polearms in Forever')
  assert(listed('SHAMAN')[272591] and not listed('ROGUE')[272591], 'shields likewise')

  UI:_OnTreeClick((function() for _, nd in ipairs(UI.nodes) do if nd.key == 'pvp2-WARRIOR' then return nd end end end)())
  assert(UI.filter.wearer == 'WARRIOR' and UI.selectedNode == 'pvp2-WARRIOR', 'class chosen')
  for _, ref in ipairs(UI.resultRefs) do assert(ref ~= 272551, 'the listed gear follows the class') end
  local pieces = DB:GetUpgradedInto(275229, 'WARRIOR', 'H')
  assert(#pieces == 1 and pieces[1] == 272509, 'a seal\'s piece of the class asked for')
  UI:ShowItem(275229)
  local shown
  for _, line in ipairs(UI.detailLines) do
    if line.ref == 272509 then shown = true end
  end
  assert(shown, 'the window shows the piece of the listed class')
  UI.expanded.pvp2 = nil
  UI.selectedNode, UI.filter = 'all', nil; UI:_RefreshTree(); UI:Search()
  print('pvp> ok')
end

-- The text size scales the windows, and the main one is resized
do
  local Window, UI = ns.Window, ns.UI
  local width, height = 1365, 768
  function UIParent:GetWidth() return width end
  function UIParent:GetHeight() return height end

  UI:Show()
  Window:SetTextSize(100); UI:_ApplySize()
  local rows, details = UI.results.visible, UI.detailsWidth
  assert(UI.frame:GetScale() == 1 and rows == math.floor((560 - 92) / 18), 'default size: ' .. rows)

  UI:_Layout(1100, 700)
  assert(UI.results.visible > rows and UI.detailsWidth == details + 180, 'the lists follow the size')
  assert(#UI.results.rows == UI.results.visible, 'rows are made to fit')
  UI:_Layout(780, 440)
  for index = UI.results.visible + 1, #UI.results.rows do
    assert(not UI.results.rows[index]:IsShown(), 'the rows that no longer fit hide')
  end

  Window:SaveSize(1000.4, 600); UI:_ApplySize()
  assert(UI.detailsWidth == details + 80, 'the saved size is used')
  Window:SetTextSize(200)
  assert(Window:GetTextSize() == 150 and UI.frame:GetScale() == 1.5, 'text size is capped')
  assert(UI.detailsWidth == details - 10 and UI.results.visible == math.floor((512 - 92) / 18), 'fits on screen')
  Window:SetTextSize(100)
  assert(UI.detailsWidth == details + 80 and ItemInfoDB.windowWidth == 1000, 'the saved size returns')

  local Settings = ns.TooltipSettings
  Settings:Show(); Settings.textSize.scripts.OnMouseWheel(Settings.textSize, 1)
  assert(Settings.textSize.text:GetText() == '110%' and Settings.frame:GetScale() == 1.1, 'stepper')
  Window:SetTextSize(100)
  print('window> ok')
end

-- Gathering, places on the map and the shopping list
do
  local DB, UI, Shopping, MapPins = ns.DB, ns.UI, ns.Shopping, ns.MapPins

  -- Silverleaf grows on its own node, in zones the map can show
  local nodes = DB:GetNodes(765)
  assert(nodes ~= nil, 'silverleaf is gathered')
  local _, profession, skill = DB:GetNode(nodes[1])
  assert(profession == DB.HERBALISM and skill == 1, 'its node')
  assert(#DB:GetNodeZones(nodes[1]) > 0, 'its zones')

  -- Every herb is gathered from its own node, linked by the source or not
  for itemId, herb in pairs({ [13463] = 'Dreamfoil', [13465] = 'Mountain Silversage', [13468] = 'Black Lotus' }) do
    local own = false
    for _, node in ipairs(DB:GetNodes(itemId) or {}) do own = own or DB:GetNode(node) == herb end
    assert(own or TEST_LOCALE ~= 'enUS', herb .. ' is gathered from its node')
  end

  local herbs, skills = DB:GetGathered(DB.HERBALISM)
  assert(#herbs > 20 and skills[765] == 1, 'herbs listed by skill')
  for index = 2, #herbs do assert(skills[herbs[index - 1]] <= skills[herbs[index]], 'easiest first') end

  local tip = table.concat(ShowItemTooltip(765), '\n')
  assert(tip:find(ns.L['Gathered from'], 1, true), 'tooltip tells where it is gathered')

  UI:Show(); UI:_RefreshTree()
  for _, node in ipairs(UI.nodes) do if node.key == 'gather5' then UI:_OnTreeClick(node) end end
  assert(#UI.resultRefs == #herbs, 'gathering category: ' .. #UI.resultRefs .. '/' .. #herbs)

  -- A click on a zone shows the node there, a second one takes it off
  MAP_ID = 9000
  UI:ShowItem(765)
  local zoneLine
  for _, line in ipairs(UI.detailLines) do
    if line.action and line.indent == 2 then zoneLine = zoneLine or line end
  end
  if zoneLine then
    zoneLine.action(); assert(MapPins.shown ~= nil, 'node shown')
    zoneLine.action(); assert(MapPins.shown == nil, 'node taken off')
  end

  -- Bolts are crafted first, thread a vendor sells is bought
  ITEM_COUNTS, BANK_COUNTS = {}, {}
  Shopping:Clear()
  local spellId = DB:GetCreatedBy(5764)[1]
  Shopping:Change(spellId, 2)
  local materials, parts = Shopping:GetMaterials()
  local byId = {}
  for _, material in ipairs(materials) do byId[material.itemId] = material end
  assert(#parts > 0 and byId[4306] ~= nil, 'bolts broken down into silk cloth')
  local cloth = byId[4306].missing

  -- What the bags hold of a part is taken off
  ITEM_COUNTS[parts[1].itemId] = parts[1].crafts * parts[1].made
  local after = 0
  for _, material in ipairs((Shopping:GetMaterials())) do
    if material.itemId == 4306 then after = material.missing end
  end
  assert(after < cloth, 'owned parts need no cloth: ' .. after .. '/' .. cloth)
  ITEM_COUNTS = {}

  -- A part can be bought instead
  local part = parts[1].itemId
  Shopping:SetBought(part, true)
  local isBought = false
  for _, material in ipairs((Shopping:GetMaterials())) do isBought = isBought or material.itemId == part end
  assert(isBought, 'bought as it is')

  if ns.ShoppingFrame.frame then ns.ShoppingFrame.frame:Hide() end
  SlashCmdList.ITEMINFO('shop')
  local Frame = ns.ShoppingFrame
  assert(Frame.frame:IsShown() and #Frame.lines > 3, 'the window lists it')
  local planned
  for _, line in ipairs(Frame.lines) do if line.rightAction and line.right and line.right:find('+ / -', 1, true) then planned = line end end
  planned.rightAction(); assert(Shopping:GetPlanned(spellId) == 1, 'one less')
  planned.rightAction(); assert(Shopping:GetCount() == 0, 'none left')
  Frame.frame:Hide()

  -- The auction house opens the list when there is something to make
  FireEvent('AUCTION_HOUSE_SHOW'); assert(not Frame.frame:IsShown(), 'nothing to make, nothing opens')
  Shopping:Change(spellId, 1)
  FireEvent('AUCTION_HOUSE_SHOW'); assert(Frame.frame:IsShown(), 'opens with the auction house')
  FireEvent('AUCTION_HOUSE_CLOSED'); assert(not Frame.frame:IsShown(), 'and closes with it')
  Frame:Show()
  FireEvent('AUCTION_HOUSE_SHOW'); FireEvent('AUCTION_HOUSE_CLOSED')
  assert(Frame.frame:IsShown(), 'a list open before stays')
  Frame.frame:Hide()

  -- The settings can keep it closed
  ns.TooltipSettings:Show()
  local check = ns.TooltipSettings.auctionCheck
  function check:GetChecked() return false end
  check:GetScript('OnClick')(check)
  assert(ItemInfoDB.shoppingAtAuctions == false, 'turned off')
  FireEvent('AUCTION_HOUSE_SHOW'); assert(not Frame.frame:IsShown(), 'stays closed')
  Shopping:SetOpensAtAuctions(true)
  ns.TooltipSettings.frame:Hide()
  Shopping:Clear()

  -- The guild is asked for what is missing and no vendor sells
  Shopping:Change(spellId, 40)
  local wanted = Shopping:GetWanted()
  assert(#wanted > 0, 'something to ask for')
  for _, material in ipairs(wanted) do assert(not ns.Data.vendors[material.itemId], 'not what vendors sell') end
  local getInfo = ns.GetItemInfo
  ns.GetItemInfo = function(id) return 'Item', '|cffffffff|Hitem:' .. id .. '|h[Item ' .. id .. ']|h|r' end
  SAID = {}
  assert(Shopping:AskGuild(), 'asked')
  assert(#SAID >= 1 and SAID[1][2] == 'GUILD' and SAID[1][1]:find(wanted[1].missing .. 'x ', 1, true), 'in guild chat')
  local sent = #SAID
  assert(not Shopping:AskGuild() and #SAID == sent, 'not again so soon')
  local many = {}
  for index = 1, 30 do many[index] = { itemId = 4306, missing = 100 } end
  local messages = Shopping:BuildRequest(many)
  assert(#messages == 4, 'cut after a few messages: ' .. #messages)
  for _, message in ipairs(messages) do assert(#message <= 255) end
  ns.GetItemInfo = function() return nil end
  assert(Shopping:BuildRequest(wanted) == nil, 'waits for the links')
  ns.GetItemInfo = getInfo
  Shopping:Clear()

  -- Every recipe can be broken down, none goes round in circles
  for id in pairs(ns.Data.spells) do Shopping:Change(id, 1) end
  Shopping:GetMaterials()
  Shopping:Clear()
  print('gathering & shopping> ok')
end

-- Themes: every window is built again with the other look
do
  local Theme = ns.Theme
  local saved = {}
  Theme:Init(saved)
  assert(Theme:Get() == 'classic' and not Theme:NeedsReload(), 'classic by default')
  Theme:Set('nonsense'); assert(saved.theme == nil, 'unknown themes are refused')
  Theme:Set('modern'); assert(saved.theme == 'modern' and Theme:NeedsReload(), 'waits for a reload')
  Theme:Init(saved); assert(not Theme:NeedsReload(), 'taken after it')
  ns.TooltipSettings:_Create(); ns.TooltipSettings:_Update()
  ns.ShoppingFrame:_Create()
  ns.GuildFrame:_Create()
  ns.WhatsNew:_Create()
  ns.UI:_Create()
  Theme:Init({ theme = 'forever' })
  ns.TooltipSettings:_Create(); ns.TooltipSettings:_Update()
  ns.ShoppingFrame:_Create()
  ns.WhatsNew:_Create()
  ns.UI:_Create()
  Theme:Init({})
  print('themes> ok')
end

-- What the characters own: bags, bank, mail and what is worn
do
  local Inventory, UI = ns.Inventory, ns.UI
  local realm = ItemInfoDB.inventory.Testrealm
  local item = 2589
  local function Owner(name) for _, owner in ipairs(Inventory:GetOwners(item)) do if owner.name == name then return owner end end end

  BAGS = { [0] = { { item, 5 }, { item, 2 } }, [1] = {} }
  WORN = { [1] = 16060 }
  FireEvent('BAG_UPDATE_DELAYED'); FireEvent('PLAYER_EQUIPMENT_CHANGED')
  assert(Owner('Test Vendor').bags == 7, 'bags')
  assert(Inventory:GetOwners(16060)[1].worn == 1, 'worn')

  -- The bank is only read while it is open, and kept after
  BAGS[-1] = { { item, 20 } }; BAGS[5] = { { item, 1 } }
  FireEvent('BAG_UPDATE_DELAYED'); assert(Owner('Test Vendor').bank == 0, 'closed')
  FireEvent('BANKFRAME_OPENED'); assert(Owner('Test Vendor').bank == 21, 'bank')
  FireEvent('BANKFRAME_CLOSED')
  BAGS[-1], BAGS[5] = nil, nil
  FireEvent('BAG_UPDATE_DELAYED'); assert(Owner('Test Vendor').bank == 21, 'kept')

  -- Mail, but not what is to be paid for on delivery
  INBOX = { { { item, 3 } }, { { item, 100 }, cod = 500 } }
  FireEvent('MAIL_INBOX_UPDATE'); assert(Owner('Test Vendor').mail == 0, 'not open')
  FireEvent('MAIL_SHOW'); FireEvent('MAIL_INBOX_UPDATE')
  assert(Owner('Test Vendor').mail == 3, 'mail')
  FireEvent('MAIL_CLOSED')
  assert(Inventory:Describe(Owner('Test Vendor')) == ns.L['Bags %d']:format(7) .. ', ' .. ns.L['Bank %d']:format(21) .. ', ' .. ns.L['Mail %d']:format(3), 'described')

  -- Mailed to another character, it is counted there right away
  realm.Banker = { class = 'WARRIOR', bags = {}, bank = {}, mail = {}, worn = {} }
  OUTBOX = { { item, 4 } }
  SendMail('banker', 'x'); FireEvent('MAIL_SEND_SUCCESS')
  assert(Owner('Banker').mail == 4, 'on the way')
  SendMail('Banker-Elsewhere', 'x'); FireEvent('MAIL_SEND_SUCCESS')
  SendMail('Stranger', 'x'); FireEvent('MAIL_SEND_SUCCESS')
  SendMail('Banker', 'x'); FireEvent('MAIL_FAILED'); FireEvent('MAIL_SEND_SUCCESS')
  assert(Owner('Banker').mail == 4 and realm.Stranger == nil, 'only what was sent')

  -- The tooltip and the window
  local lines = {}
  local tooltip = { AddLine = function(_, t) lines[#lines + 1] = t end,
                    AddDoubleLine = function(_, a, b) lines[#lines + 1] = a .. ' | ' .. tostring(b) end }
  ns.Tooltip:_OnItem(tooltip, item)
  local text = table.concat(lines, '\n')
  assert(text:find(ns.L['Your characters'], 1, true) and text:find('Banker', 1, true) and text:find('| 35', 1, true), text)

  UI:Show(); UI:ResetFilters(); UI.selectedNode, UI.filter = 'owned', { owned = true }
  UI.editBox:SetText(''); UI:Search(); UI:_RefreshTree(); UI:Select(item)
  assert(#UI.resultRefs == 2, 'everything owned: ' .. #UI.resultRefs)
  local found
  for _, line in ipairs(UI.detailLines) do if line.text and line.text:find('Banker', 1, true) then found = line end end
  assert(found and found.right == ns.L['Mail %d']:format(4), 'the details tell where')

  -- A recipe in the window names the other characters that know it
  local spellId = ns.DB:GetCreatedBy(2996)[1]
  local profession = ns.DB:GetSpell(spellId)
  ItemInfoDB.characters.Testrealm.Tailor = { class = 'PRIEST', skills = { [profession] = { 300, 300 } },
                                            known = { [profession] = { [spellId] = true } } }
  UI:Select(2996)
  local knows
  for _, line in ipairs(UI.detailLines) do if line.text and line.text:find('Tailor', 1, true) then knows = line end end
  assert(knows and knows.text:find(ns.L['%s knows it']:format('Tailor'), 1, true), 'the alt that knows it')
  ItemInfoDB.characters.Testrealm.Tailor = nil

  SlashCmdList.ITEMINFO('forget banker')
  assert(realm.Banker == nil and #Inventory:GetOwners(item) == 1, 'forgotten')
  SlashCmdList.ITEMINFO('forget Test Vendor'); assert(realm['Test Vendor'], 'the one logged in stays')
  UI.selectedNode, UI.filter = 'all', nil; UI:Search()
  print('inventory> ok')
end

-- Items looted from objects that are not herbs or veins are pinned too
do
  local held = DB:GetObjects(12938)
  assert(held and DB:GetObjectName(held[1]), 'Blood of Heroes object')
  local zones = DB:GetObjectZones(held[1])
  assert(#zones > 0, 'its zones')
  ns.Wishlist:Add(12938)
  local found
  for _, place in pairs(MapPins:_GetPlaces()) do
    if place.kind == 'object' then found = found or place.itemIds[1] == 12938 end
  end
  ns.Wishlist:Remove(12938)
  assert(found, 'pinned from the wishlist')
  print('object pins ok')
end

-- Recipes AtlasLoot lacks come from the generator's own list: the dyes are made by alchemists
do
  local made = DB:GetCreatedBy(249431)
  assert(made and #made == 1, 'Viridian Dye is created by one recipe')
  local ref = DB:GetSpellRef(made[1])
  assert(ref, 'its recipe is known')
  local used = {}
  for _, reagent in ipairs(ns.Data.spells[made[1]][6]) do used[reagent] = true end
  assert(used[249274] and used[8925], 'it takes two of the herb and a Crystal Vial')
  assert(DB:GetCreatedBy(249409) and DB:GetCreatedBy(249430), 'the other two dyes too')
  assert(DB:GetCreatedBy(250326) and DB:GetCreatedBy(279956), 'and potions and starter recipes')
  print('extra recipes ok')
end

-- Reagents only a limited stock of is sold have no vendor price, and the camp
-- objects of the gathering professions are recipes
do
  local DB, Prices = ns.DB, ns.Prices
  assert(ns.Data.buyPrices[13463], 'the item table prices Dreamfoil')
  assert(DB:GetVendors(13463) and not DB:IsSoldUnlimited(13463), 'only the Darkmoon Faire sells Dreamfoil')
  assert(Prices:GetVendorPrice(13463) == nil, 'so no vendor price counts for it')
  assert(DB:IsSoldUnlimited(2605) and Prices:GetVendorPrice(2605), 'what ordinary vendors sell is priced')
  ItemInfoDB.limited[2605] = {}
  for _, npcId in ipairs(DB:GetVendors(2605)) do ItemInfoDB.limited[2605][npcId] = true end
  assert(Prices:GetVendorPrice(2605) == nil, 'vendors seen with a limited stock do not count')
  ItemInfoDB.limited[2605] = nil
  for _, spell in ipairs({ 1229745, 1229705, 1230161, 1229517 }) do
    assert(ns.Data.spells[spell], 'camp recipe ' .. spell)
  end
  for _, npcId in ipairs({ 14844, 14845, 14846, 14847, 14860 }) do
    ItemInfoDB.limited[1] = nil
  end
  assert(not DB:IsSoldUnlimited(11026), 'Flik, of the Darkmoon Faire, has a limited stock')

  Auctionator = { API = { v1 = {
    GetAuctionPriceByItemID = function(_, id) return id == 2605 and 900 or nil end,
    GetVendorPriceByItemID = function() return nil end,
  } } }
  local price, source = Prices:GetPrice(2605)
  assert(price == 900 and source == 'auction', 'the auction price counts even when a vendor asks less')
  Auctionator = nil

  -- The Camping category lists the camp objects of each profession
  UI.filter = { camp = true }
  local groups = DB:GetGroups(UI.filter)
  assert(#groups > 5 and groups[1].name == 'Alchemy', 'a group for each profession')
  local results = DB:Search('', { camp = true })
  assert(has(results, 279967) and has(results, 279990), 'the Fish Bowl and the Alchemy Laboratory are listed')
  print('limited vendors and camp recipes ok')
end

-- A vendor whose faction holds the player in honor asks less, which shows
-- beside the full price
do
  local DB, Prices = ns.DB, ns.Prices
  local DYE, FULL, LOWERED = 2605, 100, 90
  local ORGRIMMAR, BOOTY_BAY = 76, 21
  local standings = {}
  local data, seen = C_Reputation, ItemInfoDB.soldBy[DYE]
  ITEMS[DYE] = ITEMS[DYE] or { name = 'Green Dye' }
  ItemInfoDB.soldBy[DYE] = nil
  assert(ns.Data.buyPrices[DYE] == FULL, 'price of the dye')

  local function Money(copper) return ns.FormatMoney(copper) end

  -- Returns the title of Sold by, and how many vendors under it show a price
  local function SoldBy()
    SHIFT = true
    local title, count
    for _, line in ipairs(ShowItemTooltip(DYE)) do
      if line:find(ns.L['Sold by'] .. ' (', 1, true) then
        title, count = line, 0
      elseif count ~= nil and line:find('[' .. Money(LOWERED) .. ']', 1, true) then
        count = count + 1
      end
    end
    SHIFT = false
    return title, count
  end

  local function AssertFull(reason)
    assert(DB:GetDiscount(DYE) == nil and DB:GetPlayerPrice(DYE) == FULL, reason)
    local title, count = SoldBy()
    assert(title:find('[' .. Money(FULL) .. ']', 1, true) and count == 0, reason .. ': ' .. title)
  end

  C_Reputation = nil
  AssertFull('no reputation API')
  GetFactionInfoByID = function(id) return 'Faction', '', id == ORGRIMMAR and 6 or 4 end
  assert(DB:GetPlayerPrice(DYE) == LOWERED, 'the older API tells the standing too')
  GetFactionInfoByID = nil

  C_Reputation = { GetFactionDataByID = function(id) return standings[id] and { reaction = standings[id] } end }
  AssertFull('unknown standings')
  standings[ORGRIMMAR] = 5
  AssertFull('Friendly is not enough')

  for standing = 6, 8 do
    standings[ORGRIMMAR] = standing
    local lowest, price = DB:GetPlayerPrice(DYE)
    assert(lowest == LOWERED and price == FULL, 'the same discount from Honored on')
  end

  -- Only the vendors of that faction ask less
  local discounted = DB:GetDiscount(DYE)
  local count = 0
  for _, npcId in ipairs(DB:GetVendors(DYE)) do
    local isLowered = ns.Data.vendorFactions[npcId] == ORGRIMMAR
    assert((discounted[npcId] or false) == isLowered, 'vendor ' .. npcId)
    count = count + (isLowered and 1 or 0)
  end
  assert(count > 0 and count < #DB:GetVendors(DYE), 'some vendors of the dye are of Orgrimmar')

  local title, shown = SoldBy()
  assert(title:find('[' .. Money(LOWERED) .. ' |cff909090(' .. Money(FULL) .. ')|r]', 1, true), title)
  assert(shown > 0 and shown <= count, 'vendors with a discount show their price: ' .. shown)
  print('discount> ' .. title)

  -- The main window tells the same, and a craft costs what the player pays
  UI:ShowItem(DYE)
  local buy, rows = nil, 0
  for _, line in ipairs(UI.detailLines) do
    if line.text == ns.L['Buy price'] .. ':' then buy = line.right end
    if line.right == Money(LOWERED) then rows = rows + 1 end
  end
  assert(buy == DB:FormatBuyPrice(DYE) and rows == count, 'main window: ' .. tostring(buy) .. ', ' .. rows)
  assert(Prices:GetVendorPrice(DYE) == LOWERED, 'crafting cost')

  -- Hiding the price hides all of it
  ns.TooltipConfig:SetDetail('soldBy', 'price', false)
  title, shown = SoldBy()
  assert(not title:find('[', 1, true) and shown == 0, 'hidden: ' .. title)
  ns.TooltipConfig:SetDetail('soldBy', 'price', true)

  -- What another character paid changes nothing, a raised price is not lowered:
  -- it may have the discount already, as may one only known from a vendor
  ItemInfoDB.soldBy[DYE] = { [1] = LOWERED }
  assert(DB:GetPlayerPrice(DYE) == LOWERED and select(2, DB:GetPlayerPrice(DYE)) == FULL, 'seen with the discount')
  ItemInfoDB.soldBy[DYE] = { [1] = 250 }
  assert(DB:GetPlayerPrice(DYE) == 250, 'seen for more')
  ItemInfoDB.soldBy[DYE] = nil
  ns.Data.buyPrices[DYE] = nil
  ItemInfoDB.soldBy[DYE] = { [next(discounted)] = LOWERED }
  assert(DB:GetPlayerPrice(DYE) == LOWERED and DB:GetDiscount(DYE) == nil, 'not lowered twice')
  ns.Data.buyPrices[DYE] = 1
  ItemInfoDB.soldBy[DYE] = nil
  assert(DB:GetPlayerPrice(DYE) == 1, 'nothing is free')
  ns.Data.buyPrices[DYE] = FULL

  -- A vendor of the other faction does not count
  standings[ORGRIMMAR], standings[72] = 4, 8
  AssertFull('Stormwind does not sell to the Horde')

  -- An API that fails, or tells a secret, leaves the full price
  C_Reputation.GetFactionDataByID = function() error('changed API') end
  AssertFull('failing API')
  C_Reputation.GetFactionDataByID = function() return { reaction = 'secret' } end
  issecretvalue = function(value) return value == 'secret' end
  AssertFull('secret standing')
  issecretvalue = nil

  for npcId, factionId in pairs(ns.Data.vendorFactions) do
    assert(ns.Data.npcs[npcId] and type(factionId) == 'number', 'vendor ' .. npcId)
  end
  assert(ns.Data.vendorFactions[1347] == 72 and ns.Data.vendorFactions[2663] == BOOTY_BAY, 'known vendors')

  C_Reputation, ItemInfoDB.soldBy[DYE] = data, seen
  print('reputation discount ok')
end
