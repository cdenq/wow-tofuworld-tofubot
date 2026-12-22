-- Tofu Worldview: the bar's slots and every command button, in one place.
-- UnBotSlots is the bar from left to right. UnBotCommands lists each button once: its row id (kept stable for /ubc <id> and the bag windows), its slot, its icon (index into UnBotCommandIconsPath in IconsFilename.lua), title, help text, what it sends, and how it sends it. A slot's flyout lists its buttons in the order they appear here.
-- send: one chat line, or a list of lines sent one after the other.
-- type: 1 say; 2 whisper the targeted bot (it must be in your group); 3 party chat, needs a target; 4 party chat to the whole group; 5 targeted bot, or Group (whisper the target when it is one of your bots, else party chat); 6 targeted bot, or group, as a server command said in /say (sendTarget with the bot's name in place of %s when the target is one of your bots, else send).
-- sendTarget: type 6 only, the line said for a targeted bot; %s becomes its name.
-- Never reuse a retired id (a saved quick command would load the new button). Retired ids include 2, 86, and 87 (0.5-tofu18), 41, 123 to 127, 134, 138, 139, and 143, and the upstream rows dropped in 0.5-tofu1.
-- realize: the name of a function in ExecuteCommand.lua that runs instead of sending.
-- badge: short text printed on the icon's corner (vehicle slot numbers, roles).
-- Party chat reaches every bot of the whole group, raid included: the playerbots fork's group chat hook runs the command for every bot in the group.

UnBotSlots = {
	{key = "travel", name = "Travel"},
	{key = "stance", name = "Stance"},
	{key = "passive", name = "Pacifist and Passive"},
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

local STANCE_NOTE = "Stance and movement are separate: Follow, Full Stay, and Hold Ground never change the stance (Defensive, Aggressive, Pacifist, or Passive), and a stance button never changes the movement. Each stance button turns the other three off.";
local QUIET_NOTE = "Attack still works on it as a one-off: it fights that target with its normal class rotation until the target dies, then goes back to this stance. Summon to Me, Mark, and Non-damaging Tag always work. Needs the server's stance feature; without it, a passive bot ignores most commands and Pacifist does nothing.";
local MOVE_NOTE = "Needs the server's movement feature; without it, Full Stay is the stock stay (no walking to targets, but it still dodges and backs off) and Hold Ground does nothing.";
local FORMATION_NOTE = "Out of combat only: once a fight starts, each bot positions by its class. The shape forms when you stop moving; while you run, bots trail behind you. Spacing is the server's formation spacing, wider while mounted.";

local function Attack(id, role, who, badge)
	local send = "attack";
	if (role ~= nil) then
		send = "@"..role.." attack";
	end
	return {id = id, slot = "attack", icon = 86, badge = badge, type = 3,
		title = who.." Attack Target",
		help = who.." in your group attack your current target. Target the enemy first. Bots on Pacifist or Passive attack it too, once: they fight it until it dies, then go back to their stance.",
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
	{id = 13, slot = "travel", icon = 5945, type = 5, title = "Summon to Me", help = "Bots teleport to you, whatever their stance and movement (Pacifist, Passive, Full Stay, and Hold Ground included).", send = "summon"},
	{id = 18, slot = "travel", icon = 5650, type = 5, title = "Release Spirit", help = "A dead bot releases its spirit. Use Summon to Me afterwards.", send = "release"},

	-- S2 Stance
	{id = 120, slot = "stance", icon = 22, type = 5, title = "Set Group Defensive (default)",
		help = "Bots go defensive, the normal bot behavior: they fight back when they, you, or anyone else in your group (party or raid, bots and players) is attacked, and otherwise leave mobs alone. Healers heal, and every bot that can cures curses, poisons, diseases, and magic, in and out of combat. Undoes Aggressive, Pacifist, and Passive. "..STANCE_NOTE,
		send = {"co -passive,-pacifist", "nc -passive,-pacifist,-grind"}},
	{id = 121, slot = "stance", icon = 326, type = 5, title = "Set Group Aggressive",
		help = "Bots go aggressive: everything Defensive does, and when they have no target out of combat they go after the nearest enemy (the playerbots grind strategy). Bots on Dailies go only after mobs your quests need. Undoes Pacifist and Passive. "..STANCE_NOTE,
		send = {"co -passive,-pacifist", "nc -passive,-pacifist,+grind"}},

	-- S3 Pacifist and Passive
	{id = 156, slot = "passive", icon = 5648, type = 5, title = "Set Group Pacifist (default)",
		help = "Bots go pacifist: they never fight, not even when a mob hits them or you, but they still heal, cure, buff, eat, drink, loot, mount, and answer every command. "..QUIET_NOTE.." "..STANCE_NOTE,
		send = {"co +pacifist,-passive", "nc +pacifist,-passive,-grind"}},
	{id = 122, slot = "passive", icon = 380, type = 5, title = "Set Group Passive",
		help = "Bots go fully passive: they do nothing on their own. No fighting, no heals, no cures, no buffs, no eating or drinking; they only follow or stay, mount with you, and answer commands. "..QUIET_NOTE.." "..STANCE_NOTE,
		send = {"co +passive,-pacifist", "nc +passive,-pacifist,-grind"}},

	-- S4 Follow, S5 Stay
	{id = 15, slot = "follow", icon = 399, type = 5, title = "Follow",
		help = "Bots follow you in their formation. A bot that cannot walk to you (you are on another map, or there is no path) stops and whispers once that it can't reach you, and follows again by itself once it can; use Summon to Me to bring it. Their stance stays as it is. "..STANCE_NOTE,
		send = {"nc +follow,-stay,-hold ground", "co -stay,-hold ground"}},
	{id = 47, slot = "stay", icon = 5812, type = 5, title = "Full Stay (default)",
		help = "Bots are locked to the spot where they stand: they turn to face their target but never take a step, not to dodge fire, back off, reach a target, or charge. They fight only what is in reach or range (melee bots only what stands next to them). Knocked off the spot, they walk back to it. Summon to Me and the fishing and training trips still move them. Their stance stays as it is. Click Follow to bring them back. "..MOVE_NOTE.." "..STANCE_NOTE,
		send = {"nc +stay,-follow,-hold ground", "co +stay,-follow,-hold ground"}},
	{id = 157, slot = "stay", icon = 448, type = 5, title = "Hold Ground",
		help = "Bots hold the area around the spot where they stand: within 10 yards of it they move as usual (step up to melee, back off to cast or shoot, dodge fire, walk over to heal), never flee, never chase anything farther out, and walk back to the spot after the fight (and during it, when they end up more than 13 yards off). Their stance stays as it is. Click Follow to bring them back. "..MOVE_NOTE.." "..STANCE_NOTE,
		send = {"nc +hold ground,-follow,-stay", "co +hold ground,-stay,-follow"}},

	-- S6 Attack
	Attack(32, nil, "Group", nil),
	Attack(33, "tank", "Tanks", "Tank"),
	Attack(34, "dps", "DPS", "DPS"),
	Attack(35, "heal", "Healers", "Heal"),
	Attack(36, "melee", "Melee", "Mel"),
	Attack(37, "ranged", "Ranged", "Rng"),
	{id = 158, slot = "attack", icon = 178, type = 3, title = "Mark Target",
		help = "One hunter bot in your group puts Hunter's Mark on your current target, the only mark that does not pull the mob. Target the enemy first. The hunter with the best mark does it (highest rank, then Improved Hunter's Mark, then the glyph); it walks into range unless it is on Full Stay, and casts even when the mob is already marked, so a better mark replaces a weaker one. When no hunter can, one line says why. Works in every stance. Needs the server's mark command.",
		send = "mark"},
	{id = 159, slot = "attack", icon = 5737, type = 3, title = "Non-damaging Tag",
		help = "One bot in your group pulls your current target with a spell that does no damage, then stops attacking; after that its stance decides (Aggressive attacks, Defensive fights once the mob hits someone in the group, Pacifist and Passive stay out). Target the enemy first. Nothing happens when your group is already fighting it. A tank's own taunt goes first (Taunt, Growl, Dark Command), then Faerie Fire, the warlock curses, Concussive Shot, Scorpid Sting, or Slow, then other taunts (Distracting Shot), and Death Grip last. When no one can, one line says why. Works in every stance. Needs the server's tag command.",
		send = "tag"},

	-- S7 Quests
	{id = 99, slot = "quests", icon = 926, type = 5, title = "Check Quests",
		help = "Checks your bots' quest logs against yours and changes nothing. For each of your quests a bot is missing, the Playerbots channel names the step it needs: the earlier quest of the chain to turn in or finish, where to pick it up (NPC and zone), or the level or quest log room it lacks. Bots with the same extra quests share one line, and a step every bot needs says all of them. Last: how many bots match your log. Every bot of yours in your group (the whole raid) is checked once, however you send it. To make bots match you instead, use Hard Sync Quests.",
		send = "qsync"},
	{id = 160, slot = "quests", icon = 925, type = 5, title = "Hard Sync Quests",
		help = "Makes your bots' quests match yours, after you confirm. Each bot drops every quest in its log and on its quest shelf (and the items it collected for them), then takes each quest in your log and on your shelf that it can: it skips quests it has already turned in, quests whose earlier steps it has not done, and quests its level, class, or race cannot take (a bot of another class or faction takes its own version). It gets your kill counts and the quest items you hold for them. The Playerbots channel gets one report: quests dropped, how many of your quests each set of bots took, and for any bot that could not take some, which and why; then how many bots match. From then on your bots shelve and take back quests with you.",
		send = "qhard", sendGroup = "qhard all",
		confirm = "Hard sync %s?\n\nEach bot drops every quest in its log and on its quest shelf, then takes your quests (with your progress)."},
	{id = 105, slot = "quests", icon = 3730, type = 3, title = "Quest Giver",
		help = "Bots turn in and pick up quests at a quest giver. How to use: target the NPC and click. Every bot of yours in your group (the whole raid, not just your subgroup) walks to it, turns in the quests it has finished there, and picks up the quests there that you have or have already turned in. Each bot says what it did in the Playerbots channel, then a count of how many are done. Works on creatures only, not on wanted posters or other objects. A bot that cannot reach the NPC within 45 seconds is listed as failed, and a bot in combat waits until the fight ends.",
		send = "qnpc"},
	{id = 92, slot = "quests", icon = 1967, type = 4, title = "Use Quest Item on Target",
		help = "Bots use a quest item. How to use: target the mob or NPC the quest item is for and click, or just stand next to it with no target and click: with no target the bots look within 8 yards of you for what their quest items are for and all use the same one. Each bot picks the quest item in its bags that fits, walks into range, and uses it (it says 'Using <item> on <target>.'). Items aimed at the ground land at your target; items aimed at an object use the best-fitting object near your target. To pick the item yourself, use Choose Quest Item.",
		send = "qitem"},
	{id = 103, slot = "quests", icon = 4437, type = 2, realize = "CommandTofuQuestItems", title = "Choose Quest Item",
		help = "Opens a window with one bot's usable quest items. How to use: target the bot and click. Then target the mob or NPC and click an item: that bot uses it on your target. Click Refresh after the bot's bags change.",
		send = "qitem "},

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
	{id = 161, slot = "professions", icon = 281, type = 5, title = "Train Riding",
		help = "The bot learns riding up to your own riding skill, and Cold Weather Flying if you have it, at the nearest riding trainer on its map (within 1500 yards), walking there. It pays with its own gold: it learns what it can afford, then says how much more it needs and which skills it did not train. It also says when its level is too low or no trainer is near. Give it the gold and click again. Needs the server's riding and mounts feature.",
		send = "train riding"},
	{id = 162, slot = "professions", icon = 247, type = 5, title = "Purchase Mount",
		help = "The bot checks that it has a mount for its riding skill, and buys and learns what is missing. Apprentice: a ground mount of 60%. Journeyman: a ground mount of 100%. Expert: a ground mount of 100% and a flying mount of 150%. Artisan: a ground mount of 100% and a flying mount of 280%. A druid's flight form counts as its flying mount. It buys the cheapest one sold on its map (within 1500 yards), walking there, with its own gold; short of gold, it says how much more it needs. Needs the server's riding and mounts feature.",
		send = "buy mount"},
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
	{id = 81, slot = "inventory", icon = 1758, type = 5, title = "Drink", help = "Bots drink to restore mana.", send = "drink"},
	{id = 24, slot = "inventory", icon = 2212, type = 5, title = "Loot Nearby", help = "Bots loot the corpses near them once.", send = "add all loot"},
	{id = 3, slot = "inventory", icon = 1178, type = 6, title = "Initialize Group", help = "Rebuilds the bots' gear and skills for their level and your item level.", send = ".playerbot bot init=auto *", sendTarget = ".playerbot bot init=auto %s"},

	-- S11 Behavior
	{id = 54, slot = "behavior", icon = 5678, type = 2, realize = "CommandShowStrategyFrame", title = "Bot Strategy Editor",
		help = "Opens the strategy editor for the targeted bot: the combat and out-of-combat strategies for its class, lit when on. Click a strategy to turn it on or off; hover one for what it does. Every class also gets Dailies (Tofu Worldview): the server picks a death knight rotation or a ride-along mode for the bot, and greys out the rows that mode runs itself. Paladins also get Gathering: Defensive and Gathering: Aggressive (Tofu Worldview), one at a time.",
		send = "strategy"},
	{id = 69, slot = "behavior", icon = 3003, type = 2, realize = "CommandUnBotSpells", title = "Bot Cast Spells", help = "Opens the targeted bot's spells: left click one to cast it, right click to hide it.", send = "cast "},
	{id = 22, slot = "behavior", icon = 3057, type = 5, title = "Bot Stats", help = "Bots say their experience, free bag slots, and money.", send = "stats"},
	{id = 17, slot = "behavior", icon = 3006, type = 4, title = "Learn from Trainer", help = "Target a trainer and click: every bot in your group learns what that trainer can teach it.", send = "trainer learn"},
	{id = 9, slot = "behavior", icon = 548, type = 5, title = "Reset AI", help = "Bots reset their strategies to their class defaults. Use it after changing a bot's talents.", send = "reset botAI"},
	{id = 85, slot = "behavior", icon = 2065, type = 5, title = "Reset Action", help = "Bots drop what they are doing.", send = "reset"},
	{id = 5, slot = "behavior", icon = 1125, type = 2, title = "Reset Talents (GM)", help = "Resets the targeted bot's talents. GM accounts only.", send = ".reset talents"},
	{id = 84, slot = "behavior", icon = 615, type = 5, title = "Naxxramas Tactics", help = "Bots turn on the Naxxramas boss tactics.", send = "naxx"},

	-- S12 Formation
	{id = 155, slot = "formation", icon = 163, type = 4, title = "Formation: Single Follow (default)", help = "The default formation: every bot follows you like a pet and stands on the same spot straight behind you, overlapping, just as one bot alone would; while you or the bots ride, the spot is a little farther back so the mounts do not overlap you. The bots keep up while you move and turn (sends 'formation single'). Out of combat only: once a fight starts, each bot positions by its class.", send = "formation single"},
	{id = 42, slot = "formation", icon = 4659, type = 4, title = "Formation: Phalanx", help = "Bots stand in a row through you, you in the middle, one spacing apart, two on each side; more rows of five form behind you; the rows turn as you turn (sends 'formation line'). "..FORMATION_NOTE, send = "formation line"},
	{id = 152, slot = "formation", icon = 445, type = 4, title = "Formation: Horizontal Line", help = "Every bot stands in one row through you, you in the middle, alternating left and right; unlike Phalanx it never starts a second row: as more bots join they stand closer together, so the row stays about as wide as Phalanx's front row until the bots are shoulder to shoulder; the row turns as you turn (sends 'formation row'). "..FORMATION_NOTE, send = "formation row"},
	{id = 40, slot = "formation", icon = 399, type = 4, title = "Formation: Half Circle", help = "Bots stand in a half circle behind you, two spacings out, tanks on the ends; the circle stays the same size however many bots you have, and more bots stand closer together on it; while mounted the spot straight behind you stays free for your camera (sends 'formation near'). "..FORMATION_NOTE, send = "formation near"},
	{id = 104, slot = "formation", icon = 134, type = 4, title = "Formation: Wide Half Circle", help = "The same half circle behind you, twice as far out; it also stays the same size however many bots you have (sends 'formation far'). "..FORMATION_NOTE, send = "formation far"},
	{id = 39, slot = "formation", icon = 4497, type = 4, title = "Formation: Single File", help = "Bots stand in one straight line behind you, one spacing apart, turning as you turn (sends 'formation queue'). "..FORMATION_NOTE, send = "formation queue"},
	{id = 38, slot = "formation", icon = 5089, type = 4, title = "Formation: Arrow", help = "Bots form a V with you at its point, tanks nearest you and healers at the tail, alternating left and right; the space straight behind you stays free (sends 'formation arrow'). "..FORMATION_NOTE, send = "formation arrow"},
	{id = 109, slot = "formation", icon = 461, type = 4, title = "Formation: Ranks", help = "Rows by role: tanks beside you in your row, melee one row behind, ranged and healers in the last row; each row centred, at most five per row; the rows rebuild when bots join or leave and turn as you turn (sends 'formation ranks'). "..FORMATION_NOTE, send = "formation ranks"},
	{id = 45, slot = "formation", icon = 372, type = 4, title = "Formation: Tanks Front", help = "Tanks stand in a row one spacing in front of you and every other bot in a row through you (or, when you tank, the tanks stand beside you and the rest one spacing behind); the rows turn as you turn (sends 'formation shield'). "..FORMATION_NOTE, send = "formation shield"},
	{id = 43, slot = "formation", icon = 565, type = 4, title = "Formation: Melee Ring", help = "Bots stand in a ring around your current target, or around you with nothing targeted: melee one spacing out, casters and healers farther back (sends 'formation circle'). "..FORMATION_NOTE, send = "formation circle"},
	{id = 44, slot = "formation", icon = 301, type = 4, title = "Formation: Scattered", help = "Bots stand loosely in a half circle behind you and shift a little every few seconds, never closer than one spacing (sends 'formation chaos'). "..FORMATION_NOTE, send = "formation chaos"},
	{id = 46, slot = "formation", icon = 562, type = 5, title = "Show Formation", help = "Each bot says which formation it is using.", send = "formation"},

	-- S13 Grouping
	{id = 83, slot = "grouping", icon = 3596, type = 6, title = "Set Group Online", help = "Offline bots log in. An offline bot stays in your party or raid, so you can still target it (click its party or raid frame).", send = ".playerbot bot add *", sendTarget = ".playerbot bot add %s"},
	{id = 82, slot = "grouping", icon = 402, type = 6, title = "Set Group Offline", help = "Bots log out. They stay in your party or raid and come back with Set Group Online.", send = ".playerbot bot remove *", sendTarget = ".playerbot bot remove %s"},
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
	-- Tofu: sendGroup is what a targeted-or-group command sends to the whole group when it differs from the whisper.
	if (command.sendGroup ~= nil) then
		command.groupLines = {command.sendGroup};
		command.sendText = command.sendText.." (your bot)  or  "..command.sendGroup.." (your group)";
	end
	if (command.sendTarget ~= nil) then
		command.sendText = string.format(command.sendTarget, "<bot>").."  or  "..command.sendText;
	end
	UnBotCommandById[command.id] = command;
	UnBotExecuteCommand[command.id] = command.lines[1];
	table.insert(slot.commands, command);
end

for _, slot in ipairs(UnBotSlots) do
	if (slot.default == nil and slot.commands[1] ~= nil) then
		slot.default = slot.commands[1].id;
	end
end
