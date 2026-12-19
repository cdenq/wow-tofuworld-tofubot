-- Tofu Worldview: the bar's slots and every command button, in one place.
-- UnBotSlots is the bar from left to right. UnBotCommands lists each button once: its row id (kept stable for /ubc <id> and the bag windows), its slot, its icon (index into UnBotCommandIconsPath in IconsFilename.lua), title, help text, what it sends, and how it sends it. A slot's flyout lists its buttons in the order they appear here.
-- send: one chat line, or a list of lines sent one after the other.
-- type: 1 say; 2 whisper the targeted bot (it must be in your group); 3 party chat, needs a target; 4 party chat to the whole group; 5 targeted bot, or Group (whisper the target when it is one of your bots, else party chat).
-- realize: the name of a function in ExecuteCommand.lua that runs instead of sending.
-- badge: short text printed on the icon's corner (vehicle slot numbers, roles).
-- Party chat reaches every bot of the whole group, raid included: the playerbots fork's group chat hook runs the command for every bot in the group.

UnBotSlots = {
	{key = "travel", name = "Travel"},
	{key = "stance", name = "Stance"},
	{key = "passive", name = "Passive"},
	{key = "follow", name = "Follow"},
	{key = "stay", name = "Stay"},
	{key = "attack", name = "Attack"},
	{key = "quests", name = "Quests"},
	{key = "vehicle", name = "Vehicle"},
	{key = "professions", name = "Professions"},
	{key = "inventory", name = "Inventory"},
	{key = "behavior", name = "Behavior"},
	{key = "formation", name = "Formation", default = 155},
	{key = "grouping", name = "Grouping"},
	{key = "admin", name = "Admin"},
};

local STANCE_NOTE = "Stance and movement are separate: Follow and Stay never change the stance, and a stance button never changes Follow or Stay.";
local PASSIVE_NOTE = "Like a pet on passive: it still answers every command (Attack included, and it fights that target), heals and buffs, and fights back when a mob attacks it. Needs the server's passive feature; without it, a passive bot ignores most commands (only Follow, Stay, the stance buttons, and the strategy editor reach it).";
local FORMATION_NOTE = "Out of combat only: once a fight starts, each bot positions by its class. The shape forms when you stop moving; while you run, bots trail behind you. Spacing is the server's formation spacing, wider while mounted.";

local function Passive(id, role, who, noun, badge)
	return {id = id, slot = "passive", icon = 380, badge = badge, type = 4,
		title = "Set "..who.." Passive",
		help = "The "..noun.." in your group go passive: they never start a fight (no assisting, pulling, or attacking on their own) and keep following or staying as they were. Your other bots keep their stance. "..PASSIVE_NOTE.." "..STANCE_NOTE,
		send = {"@"..role.." co +passive", "@"..role.." nc +passive,-grind"}};
end

local function Attack(id, role, who, badge)
	local send = "attack";
	if (role ~= nil) then
		send = "@"..role.." attack";
	end
	return {id = id, slot = "attack", icon = 86, badge = badge, type = 3,
		title = who.." Attack Target",
		help = who.." in your group attack your current target. Target the enemy first. Bots that are Passive ignore this.",
		send = send};
end

local function VehicleSpell(id, n)
	local help = "Every bot of yours in a vehicle casts its vehicle's spell in slot "..n.." on your target. How to use: target the enemy and click. Use Repeat Vehicle Spells to see what slot "..n.." is.";
	if (n == 1) then
		help = help.." While you drive the same kind of vehicle, your bots copy your vehicle spells without this button.";
	end
	return {id = id, slot = "vehicle", icon = 417, badge = tostring(n), type = 4,
		title = "Vehicle Spell "..n, help = help, send = "vcast "..n};
end

local function Train(id, profession, icon, target, why)
	return {id = id, slot = "professions", icon = icon, type = 5,
		title = "Train "..profession,
		help = "The bot levels "..profession.." to "..target.." ("..why..") at the GM Island guild hub, hands off until it gets there. It plans the cheapest way from what is in its bags and guild bank tabs 1 and 2, takes only the items and the gold that plan needs, trains only the ranks and recipes it uses, from the hub trainers first; only when no trainer recipe can raise the skill does it learn a pattern, plan, manual, formula, or design from its bags or tabs 1 and 2 and craft that (it never buys recipes), buys the rest from the hub vendors, crafts at the hub stations, and after each plan puts what it made, what it did not use, and the unused gold back into tabs 1 and 2. When it runs out of materials or gold it says once what it needs and waits: trade it to the bot or put it in tab 1 or 2, and it goes on by itself (it looks at the tabs every 30 seconds). Leaving the hub pauses it, and it goes on when it is back; after a relog or a restart it picks up again on its own. It stops and says why at its target, at a rank its level cannot train, or when it makes no progress. The bot must be at the hub and in your guild; your guild rank's tab rights and daily limits apply. Stop Training (or Follow) ends it. Needs the server's profession training feature.",
		send = "train "..string.lower(profession)};
end

UnBotCommands = {
	-- S1 Travel
	{id = 13, slot = "travel", icon = 5945, type = 5, title = "Summon to Me", help = "Bots teleport to you. Bots that are Passive ignore this.", send = "summon"},
	{id = 18, slot = "travel", icon = 5650, type = 5, title = "Release Spirit", help = "A dead bot releases its spirit. Use Summon to Me afterwards.", send = "release"},

	-- S2 Stance
	{id = 120, slot = "stance", icon = 22, type = 5, title = "Set Group Defensive",
		help = "Bots go defensive, the normal bot behavior: they fight what you and your group fight, defend themselves when attacked, heal, buff, eat, and loot, and never start a fight on their own. Undoes Passive and Aggressive. "..STANCE_NOTE,
		send = {"co -passive", "nc -passive,-grind"}},
	{id = 121, slot = "stance", icon = 326, type = 5, title = "Set Group Aggressive",
		help = "Bots go aggressive: everything Defensive does, and when they have no target out of combat they attack the nearest enemy in sight (the playerbots grind strategy). Undoes Passive. "..STANCE_NOTE,
		send = {"co -passive", "nc -passive,+grind"}},

	-- S3 Passive
	{id = 122, slot = "passive", icon = 380, type = 5, title = "Set Group Passive",
		help = "Bots go passive: they never start a fight (no assisting, pulling, or attacking on their own) and keep following or staying as they were (they still mount with you). "..PASSIVE_NOTE.." "..STANCE_NOTE,
		send = {"co +passive", "nc +passive,-grind"}},
	Passive(123, "tank", "Tanks", "tanks", "Tank"),
	Passive(124, "dps", "DPS", "damage dealers (not tanks or healers)", "DPS"),
	Passive(125, "heal", "Healers", "healers", "Heal"),
	Passive(126, "melee", "Melee", "melee bots", "Mel"),
	Passive(127, "ranged", "Ranged", "ranged bots", "Rng"),

	-- S4 Follow, S5 Stay
	{id = 15, slot = "follow", icon = 399, type = 5, title = "Follow",
		help = "Bots follow you in their formation. Their stance (Passive, Defensive, or Aggressive) stays as it is. "..STANCE_NOTE,
		send = {"nc +follow,-stay", "co -stay"}},
	{id = 47, slot = "stay", icon = 5812, type = 5, title = "Stay",
		help = "Bots stop where they are and stay there, in and out of combat; casters and healers still act from where they stand. After chasing something they do not walk back to the spot. Their stance stays as it is. Click Follow to bring them back. "..STANCE_NOTE,
		send = {"nc +stay,-follow", "co +stay,-follow"}},

	-- S6 Attack
	Attack(32, nil, "Group", nil),
	Attack(33, "tank", "Tanks", "Tank"),
	Attack(34, "dps", "DPS", "DPS"),
	Attack(35, "heal", "Healers", "Heal"),
	Attack(36, "melee", "Melee", "Mel"),
	Attack(37, "ranged", "Ranged", "Rng"),

	-- S7 Quests
	{id = 20, slot = "quests", icon = 928, type = 5, title = "Quest Status", help = "Bots list their quests, completed and not.", send = "quests"},
	{id = 99, slot = "quests", icon = 926, type = 5, title = "Sync Quests",
		help = "Checks your bots' quest logs against yours and changes nothing. For each of your quests a bot is missing, the Playerbots channel names the step it needs: the earlier quest of the chain to turn in or finish, where to pick it up (NPC and zone), or the level or quest log room it lacks. Then it lists quests a bot has that you do not, and how many bots match your log. Every bot of yours in your group is checked, whether or not you target one. To fix what it finds at a quest giver, use Quest Giver.",
		send = "qsync"},
	{id = 92, slot = "quests", icon = 1967, type = 4, title = "Use Quest Item on Target",
		help = "Bots use a quest item. How to use: target the mob or NPC the quest item is for and click, or just stand next to it with no target and click: with no target the bots look within 8 yards of you for what their quest items are for and all use the same one. Each bot picks the quest item in its bags that fits, walks into range, and uses it (it says 'Using <item> on <target>.'). Items aimed at the ground land at your target; items aimed at an object use the best-fitting object near your target. To pick the item yourself, use Choose Quest Item.",
		send = "qitem"},
	{id = 103, slot = "quests", icon = 4437, type = 2, realize = "CommandTofuQuestItems", title = "Choose Quest Item",
		help = "Opens a window with one bot's usable quest items. How to use: target the bot and click. Then target the mob or NPC and click an item: that bot uses it on your target. Click Refresh after the bot's bags change.",
		send = "qitem "},
	{id = 105, slot = "quests", icon = 3730, type = 3, title = "Quest Giver",
		help = "Bots turn in and pick up quests at a quest giver. How to use: target the NPC and click. Every bot of yours in your group (the whole raid, not just your subgroup) walks to it, turns in the quests it has finished there, and picks up the quests there that you have or have already turned in. Each bot says what it did in the Playerbots channel, then a count of how many are done. Works on creatures only, not on wanted posters or other objects. A bot that cannot reach the NPC within 45 seconds is listed as failed, and a bot in combat waits until the fight ends.",
		send = "qnpc"},

	-- S8 Vehicle
	{id = 90, slot = "vehicle", icon = 412, type = 5, title = "Get On Vehicle",
		help = "Puts bots on a vehicle or click-to-ride NPC. How to use: target the vehicle or NPC and click, and every bot in your group walks to it and gets on. Target one of your bots instead and click, and only that bot gets on the vehicle nearest to it. With nothing targeted, each bot gets on the vehicle nearest to itself (within 40 yards). Each bot whispers its vehicle's spells when it gets in.",
		send = "ride"},
	{id = 91, slot = "vehicle", icon = 406, type = 5, title = "Leave Vehicle", help = "Gets bots out of their vehicles.", send = "leave vehicle"},
	{id = 101, slot = "vehicle", icon = 416, type = 5, title = "Repeat Vehicle Spells",
		help = "Bots whisper their vehicle's spells with slot numbers 1 to 6, as links you can hover to read (bots not in a vehicle say so).",
		send = "vcast ?"},
	{id = 102, slot = "vehicle", icon = 413, type = 2, realize = "CommandTofuVehicleSpells", title = "Vehicle Spells Window",
		help = "Opens a window with one bot's vehicle spells as icons. How to use: target the bot and click. Then target the enemy and click a spell icon: that bot's vehicle casts it on your target. Click Refresh after the bot changes vehicle.",
		send = "vcast "},
	VehicleSpell(93, 1),
	VehicleSpell(94, 2),
	VehicleSpell(95, 3),
	VehicleSpell(96, 4),
	VehicleSpell(97, 5),
	VehicleSpell(98, 6),

	-- S9 Professions
	{id = 106, slot = "professions", icon = 5993, type = 5, title = "Fish",
		help = "The bot fishes where it stands: it saves its weapons and equips a fishing pole from its bags (it says so when it has none), switches to Stay, faces the nearest water 10 to 20 yards away, and starts Auto-Fishing. Clicking again changes nothing. While it fishes it stays out of fights: it does not attack, assist, heal, or buff when you or the group fight, and does not wander off to loot or eat, but it still answers every command. If a mob attacks the bot itself, it puts its weapons back on and fights. Follow does not move a bot that is fishing, so after Fish you can click Follow to bring along only the bots that could not start; they put their weapons back on by themselves. Click Stop Fishing to end it in place, then Follow to bring it along. A bot that cannot start says why: no water 10 to 20 yards away, or no Auto-Fishing (class bots never learn it, so they only equip the pole). Needs the server's fishing feature.",
		send = "fish"},
	{id = 107, slot = "professions", icon = 1890, type = 5, title = "Stop Fishing",
		help = "The bot stops fishing and puts its saved weapons back on (a bot still holding its pole puts on its best weapons from its bags). It stays on Stay where it is: click Follow to bring it back. Needs the server's fishing feature.",
		send = "stop fishing"},
	{id = 151, slot = "professions", icon = 5993, type = 5, title = "Train Fishing",
		help = "The bot trains Fishing to 450 hands off. It needs Fishing, Auto-Fishing, and a fishing pole. It fishes where it stands, or walks to the nearest water within 100 yards. When the next rank can be learned it walks to the nearest fishing trainer on its map (Marlin Brackwater at the guild hub), first to the nearest guild vault for gold it lacks (your guild rank's gold rights and daily limit apply); with no guild bank it asks you for the gold and keeps fishing until it can pay. It opens junk boxes and other unlocked loot (locked lockboxes stay shut), and when its bags are nearly full it sells junk at the nearest vendor and banks the rest, then goes back to fishing. If it cannot do a step (no pole, no trainer, no water, nowhere to empty its bags) it stops and says why. Fights pause it; Stop Fishing ends it; Follow ends it only while the bot is walking somewhere (while it fishes, it ignores Follow); Fish does not. At 450 it says so and stops. Needs the server's fishing feature.",
		send = "fish train"},
	{id = 108, slot = "professions", icon = 2051, type = 5, title = "Purchase Tools",
		help = "The bot buys the tools its professions need and it does not carry (Blacksmith Hammer, Mining Pick, Skinning Knife, Jeweler's Kit, Simple Grinder, Virtuoso Inking Set, Fishing Pole; never the Arclight Spanner, which no vendor sells) at the nearest vendor on its map that sells them, walking there. Short of gold, it says how much more it needs; any other failure it reports and stops. Needs the server's tools feature.",
		send = "buy tools"},
	{id = 150, slot = "professions", icon = 5994, type = 5, title = "Harvest",
		help = "The bot gathers every herb, ore node, and skinnable corpse within 40 yards of it that it has the skill and the tool for (a Mining Pick or a Skinning Knife), nearest first, loots them, then goes back to following or staying. It says when there is nothing it can harvest. It trains nothing. Needs the server's harvest feature.",
		send = "harvest"},
	{id = 153, slot = "professions", icon = 5420, type = 5, title = "Stop Training",
		help = "The bot stops leveling its profession at once (it sends 'train stop'). What it took from the guild bank stays in its bags. Follow also stops it. A bot that is not training says so. Needs the server's profession training feature.",
		send = "train stop"},
	{id = 154, slot = "professions", icon = 3006, type = 5, title = "Check Skills",
		help = "The bot lists its skills in two lines: its primary professions, then First Aid, Cooking, and Fishing, each as its skill out of 450 (without racial or item bonuses). A skill whose trained rank stops below 450 shows its rank cap, and a profession shows any specialization the bot has (for example Armorsmith, Transmutation Master, Goblin Engineer, Tribal Leatherworking, Spellfire Tailoring). Needs the server's skills command.",
		send = "skills"},
	Train(130, "Alchemy", 5988, 435, "the Northrend flasks, which Mixology boosts"),
	Train(131, "Blacksmithing", 5989, 400, "Socket Bracer and Socket Gloves, then trained"),
	Train(132, "Enchanting", 5992, 400, "the ring enchants, then trained; it enchants its own gear while it levels, overwriting enchants"),
	Train(133, "Engineering", 5991, 410, "every tinker up to Mind Amplification Dish, then trained"),
	Train(135, "Inscription", 2374, 400, "the Master's Inscription shoulder enchants, then trained"),
	Train(136, "Jewelcrafting", 3430, 375, "the Dalaran jewelcrafting dailies"),
	Train(137, "Leatherworking", 5995, 400, "the fur linings, then trained"),
	Train(140, "Tailoring", 5997, 420, "the embroideries, then trained"),
	Train(141, "Cooking", 3325, 350, "the Dalaran cooking dailies"),
	Train(142, "First Aid", 5662, 400, "no bonus; past 350 the trainer teaches only Frostweave Bandage, so it may stop a little short of 400"),

	-- S10 Inventory
	{id = 64, slot = "inventory", icon = 2888, type = 2, realize = "CommandUnBotItemList", title = "View Bot Inventory", help = "Opens a window with every item in the targeted bot's bags. Click Refresh to update it.", send = "c"},
	{id = 11, slot = "inventory", icon = 4, type = 2, realize = "CommandInspectFrame", title = "Bot Equipment", help = "Opens the targeted bot's equipment. Left click a slot to change it, right click to unequip.", send = "inspect"},
	{id = 66, slot = "inventory", icon = 900, type = 2, realize = "CommandUnBotEquipItem", title = "Bot Equip Items", help = "Opens the targeted bot's items: left click one to equip it, right click to hide it.", send = "e "},
	{id = 68, slot = "inventory", icon = 3966, type = 2, realize = "CommandUnBotUseItem", title = "Bot Use Items", help = "Opens the targeted bot's items: left click one to use it on your current target, right click to hide it.", send = "u "},
	{id = 67, slot = "inventory", icon = 4445, type = 2, realize = "CommandUnBotSellItem", title = "Bot Sell Items", help = "Opens the targeted bot's items: target a merchant, then left click one to sell it, right click to hide it.", send = "s "},
	{id = 65, slot = "inventory", icon = 5979, type = 2, realize = "CommandUnBotDestroyItem", title = "Bot Destroy Items", help = "Opens the targeted bot's items: left click one to destroy it, right click to hide it.", send = "destroy "},
	{id = 81, slot = "inventory", icon = 1758, type = 4, title = "Drink", help = "Every bot in your group drinks to restore mana.", send = "drink"},
	{id = 24, slot = "inventory", icon = 2212, type = 5, title = "Loot Nearby", help = "Bots loot the corpses near them once.", send = "add all loot"},
	{id = 2, slot = "inventory", icon = 1177, type = 2, title = "Initialize Bot", help = "Rebuilds the targeted bot's gear and skills for its level and your item level.", send = ".playerbot bot init=auto"},
	{id = 3, slot = "inventory", icon = 1178, type = 1, title = "Initialize Group", help = "Rebuilds the gear and skills of every bot in your group (party or raid) for their level and your item level.", send = ".playerbot bot init=auto *"},

	-- S11 Behavior
	{id = 54, slot = "behavior", icon = 5678, type = 2, realize = "CommandShowStrategyFrame", title = "Bot Strategy Editor",
		help = "Opens the strategy editor for the targeted bot: the combat and out-of-combat strategies for its class, lit when on. Click a strategy to turn it on or off; hover one for what it does. Every class also gets Dailies (Tofu Worldview): the server picks a death knight rotation or a ride-along mode for the bot, and greys out the rows that mode runs itself. Paladins also get Gathering: Defensive and Gathering: Aggressive (Tofu Worldview), one at a time.",
		send = "strategy"},
	{id = 69, slot = "behavior", icon = 3003, type = 2, realize = "CommandUnBotSpells", title = "Bot Cast Spells", help = "Opens the targeted bot's spells: left click one to cast it, right click to hide it.", send = "cast "},
	{id = 22, slot = "behavior", icon = 3057, type = 5, title = "Bot Stats", help = "Bots say their experience, free bag slots, and money.", send = "stats"},
	{id = 17, slot = "behavior", icon = 3006, type = 4, title = "Learn from Trainer", help = "Target a trainer and click: every bot in your group learns what that trainer can teach it.", send = "trainer learn"},
	{id = 9, slot = "behavior", icon = 548, type = 5, title = "Reset AI", help = "Bots reset their strategies to their class defaults. Use it after changing a bot's talents.", send = "reset botAI"},
	{id = 85, slot = "behavior", icon = 2065, type = 4, title = "Reset Action", help = "Every bot in your group drops what it is doing.", send = "reset"},
	{id = 5, slot = "behavior", icon = 1125, type = 2, title = "Reset Talents (GM)", help = "Resets the targeted bot's talents. GM accounts only.", send = ".reset talents"},
	{id = 84, slot = "behavior", icon = 615, type = 4, title = "Naxxramas Tactics", help = "Every bot in your group turns on the Naxxramas boss tactics.", send = "naxx"},

	-- S12 Formation
	{id = 155, slot = "formation", icon = 163, type = 4, title = "Formation: Single Follow (default)", help = "The default formation: every bot follows you like a pet and stands on the same spot straight behind you, overlapping, just as one bot alone would; while you or the bots ride, the spot is a little farther back so the mounts do not overlap you. The bots keep up while you move and turn (sends 'formation single'). Out of combat only: once a fight starts, each bot positions by its class.", send = "formation single"},
	{id = 42, slot = "formation", icon = 4659, type = 4, title = "Formation: Phalanx", help = "Bots stand in a row through you, you in the middle, one spacing apart, two on each side; more rows of five form behind you; the rows turn as you turn (sends 'formation line'). "..FORMATION_NOTE, send = "formation line"},
	{id = 152, slot = "formation", icon = 445, type = 4, title = "Formation: Horizontal Line", help = "Every bot stands in one row through you, you in the middle, alternating left and right; unlike Phalanx it never starts a second row: as more bots join they stand closer together, so the row stays about as wide as Phalanx's front row until the bots are shoulder to shoulder; the row turns as you turn (sends 'formation row'). "..FORMATION_NOTE, send = "formation row"},
	{id = 40, slot = "formation", icon = 399, type = 4, title = "Formation: Half Circle", help = "Bots stand in a half circle behind you, one spacing from you and from each other, tanks on the ends; while mounted the spot straight behind you stays free for your camera (sends 'formation near'). "..FORMATION_NOTE, send = "formation near"},
	{id = 104, slot = "formation", icon = 134, type = 4, title = "Formation: Wide Half Circle", help = "The same half circle behind you, four times as far out (sends 'formation far'). "..FORMATION_NOTE, send = "formation far"},
	{id = 39, slot = "formation", icon = 4497, type = 4, title = "Formation: Single File", help = "Bots stand in one straight line behind you, one spacing apart, turning as you turn (sends 'formation queue'). "..FORMATION_NOTE, send = "formation queue"},
	{id = 38, slot = "formation", icon = 5089, type = 4, title = "Formation: Arrow", help = "Bots form a V with you at its point, tanks nearest you and healers at the tail, alternating left and right; the space straight behind you stays free (sends 'formation arrow'). "..FORMATION_NOTE, send = "formation arrow"},
	{id = 109, slot = "formation", icon = 461, type = 4, title = "Formation: Ranks", help = "Rows by role: tanks beside you in your row, melee one row behind, ranged and healers in the last row; each row centred, at most five per row; the rows rebuild when bots join or leave and turn as you turn (sends 'formation ranks'). "..FORMATION_NOTE, send = "formation ranks"},
	{id = 45, slot = "formation", icon = 372, type = 4, title = "Formation: Tanks Front", help = "Tanks stand in a row one spacing in front of you and every other bot in a row through you (or, when you tank, the tanks stand beside you and the rest one spacing behind); the rows turn as you turn (sends 'formation shield'). "..FORMATION_NOTE, send = "formation shield"},
	{id = 43, slot = "formation", icon = 565, type = 4, title = "Formation: Melee Ring", help = "Bots stand in a ring around your current target, or around you with nothing targeted: melee one spacing out, casters and healers farther back (sends 'formation circle'). "..FORMATION_NOTE, send = "formation circle"},
	{id = 44, slot = "formation", icon = 301, type = 4, title = "Formation: Scattered", help = "Bots stand loosely in a half circle behind you and shift a little every few seconds, never closer than one spacing (sends 'formation chaos'). "..FORMATION_NOTE, send = "formation chaos"},
	{id = 46, slot = "formation", icon = 562, type = 4, title = "Show Formation", help = "Each bot in your group says which formation it is using.", send = "formation"},

	-- S13 Grouping
	{id = 83, slot = "grouping", icon = 3596, type = 1, title = "Group Online", help = "Every bot in your group (party or raid) that is offline logs in.", send = ".playerbot bot add *"},
	{id = 82, slot = "grouping", icon = 402, type = 1, title = "Group Offline", help = "Every bot in your group (party or raid) logs out. They stay in the group and come back with Group Online.", send = ".playerbot bot remove *"},
	{id = 87, slot = "grouping", icon = 3598, type = 2, title = "Bot Online", help = "The targeted bot logs in.", send = ".playerbot bot add"},
	{id = 86, slot = "grouping", icon = 74, type = 2, title = "Bot Offline", help = "The targeted bot logs out.", send = ".playerbot bot remove"},
	{id = 79, slot = "grouping", icon = 5639, type = 1, realize = "CommandFriendsInvite", title = "Invite All Friends", help = "Invites everyone on your friends list who is online. The party turns into a raid when it is full.", send = "friends invite"},
	{id = 78, slot = "grouping", icon = 5982, type = 1, realize = "CommandFriendsOnline", title = "All Friends Online", help = "Logs in every bot on your friends list.", send = "friends online"},
	{id = 77, slot = "grouping", icon = 598, type = 1, realize = "CommandShowNPCFrame", title = "Summon Class Bot", help = "Opens a window to summon a bot of a class you pick.", send = ".playerbot bot addclass"},
	{id = 74, slot = "grouping", icon = 3513, type = 1, realize = "CommandShowOnlineFrame", title = "Bring Bots Online", help = "Opens a window with your friends list and guild by class. Left click a name to log that bot in, right click to invite it.", send = "online"},
	{id = 71, slot = "grouping", icon = 169, type = 4, realize = "CommandUninvite", title = "Disband Group", help = "Everyone leaves your group. The bots are told to stay and switch to Aggressive first, so they keep busy where they stand.", send = "UninviteUnit "},

	-- S14 Admin
	{id = 73, slot = "admin", icon = 5946, type = 1, title = "Teleport to Player (GM)", help = "You teleport to the player you have targeted. GM accounts only.", send = ".appear"},
	{id = 72, slot = "admin", icon = 4662, type = 1, realize = "CommandListIcons", title = "Show All Icons", help = "Opens a window with every icon in the game, for picking button icons.", send = "ICONS"},
};

-- The button at the right end of the bar: left click closes every Unbot window, right click closes the bar.
UnBotCloseCommand = {id = 0, icon = 5983, type = 0, realize = "CommandUnBotSetting", title = "Close Windows", help = "Closes every open bot window and menu. Right click closes the whole bar; type /unbot in chat (or a macro) to show it again."};

-- Lookups built from the lists above.
UnBotCommandById = {};
UnBotSlotByKey = {};
UnBotExecuteCommand = {};

for i, slot in ipairs(UnBotSlots) do
	slot.index = i;
	slot.commands = {};
	UnBotSlotByKey[slot.key] = slot;
	_G["BINDING_NAME_CLICK UnBotCommandButton"..i..":LeftButton"] = "Slot "..i..": "..slot.name;
end

UnBotCommandById[0] = UnBotCloseCommand;
for _, command in ipairs(UnBotCommands) do
	local slot = UnBotSlotByKey[command.slot];
	if (slot == nil) then
		error("UnBot: command "..command.id.." names an unknown slot "..tostring(command.slot));
	end
	if (UnBotCommandById[command.id] ~= nil) then
		error("UnBot: command id "..command.id.." is used twice");
	end
	if (type(command.send) == "string") then
		command.lines = {command.send};
	else
		command.lines = command.send;
	end
	command.sendText = table.concat(command.lines, "  +  ");
	UnBotCommandById[command.id] = command;
	UnBotExecuteCommand[command.id] = command.lines[1];
	table.insert(slot.commands, command);
end

for _, slot in ipairs(UnBotSlots) do
	if (slot.default == nil and slot.commands[1] ~= nil) then
		slot.default = slot.commands[1].id;
	end
end
