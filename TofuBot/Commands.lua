-- Tofu Worldview: the bar's slots and every command button, in one place.
-- TofuBotSlots is the bar from left to right. TofuBotCommands lists each button once: its row id (kept stable for /tbc <id> and the bag windows), its slot, its icon (index into TofuBotCommandIconsPath in IconsFilename.lua), title, tooltip texts, what it sends, and how it sends it. A slot's flyout lists its buttons in the order they appear here, from the bottom up. A slot's "default" is the button on the bar until the player pins another (without one, its first button).
-- Tooltip, top to bottom: title; family (grey), what kind of button it is: "Setting: ..." (changes how the bot behaves from now on), "Order" (the bot does something a character can do itself, over its settings, until it is done), or "Control" (the server does it: summon, stop, sync, reports, windows); how to target (teal; set per type in TofuBot.lua, "targeting" replaces it); help (white): what the player sees happen, one or two short sentences; detail (grey): the family's rule and technical details; the clicks.
-- send: one chat line, or a list of lines sent one after the other.
-- type: 1 say; 2 whisper the targeted bot (it must be in your group); 3 party chat, needs a target; 4 party chat to the whole group; 5 targeted bot, or Group (whisper the target when it is one of your bots, else party chat); 6 targeted bot, or group, as a server command said in /say (sendTarget with the bot's name in place of %s when the target is one of your bots, else send).
-- sendTarget: type 6 only, the line said for a targeted bot; %s becomes its name.
-- Never reuse a retired id (a saved quick command would load the new button). Retired ids include 2, 5, 9, 11, 22, 41, 44, 45, 46, 64 to 68, 71, 72, 73, 78, 79, 81, 84, 85, 86, 87, 102, 104, 107, 123 to 127, 134, 138, 139, 143, 151, 153, 162, 169, 171, 172, 175, 179, and 181; take a new id above the highest one in use.
-- realize: the name of a global function that runs instead of sending (ExecuteCommand.lua, or the window's own file).
-- window: true for a button of the Profession window (Profession.lua), which has no place in its slot's flyout; label is its short text there.
-- todo: true for a button whose server command does not exist yet: it is grey, and a click only says so. Remove the flag when the command is there.
-- confirm: a Yes/No question asked before the command runs ("%s" becomes the targeted bot or every bot in your group).
-- clickText: the tooltip's left-click text when it is neither sending nor opening a window.
-- shape: true for a formation that the Distance button (id 182) applies to.
-- badge: short text printed on the icon's corner (vehicle slot numbers, roles).
-- Party chat reaches every bot of the whole group, raid included: the playerbots fork's group chat hook runs the command for every bot in the group.

TofuBotShortBarSlots = 9; -- the short bar shows slots 1 to this one; the arrow at its right end shows the rest

TofuBotSlots = {
	{key = "travel", name = "Travel"},
	{key = "stance", name = "Stance"},
	{key = "passive", name = "Pacifist and Passive"},
	{key = "follow", name = "Follow"},
	{key = "stay", name = "Stay"},
	{key = "attack", name = "Attack"},
	{key = "prep", name = "Prep and Recover", default = 166},
	{key = "quests", name = "Quests", default = 92},
	{key = "vehicle", name = "Vehicle"},
	{key = "profession", name = "Profession", default = 191},
	{key = "gearup", name = "Gear Up"},
	{key = "behavior", name = "Behavior"},
	{key = "formation", name = "Formation", default = 155},
	{key = "mount", name = "Mount"},
	{key = "grouping", name = "Grouping", default = 83},
	{key = "check", name = "Check and Sync", default = 99},
};

local ONE_STANCE = "Only one stance can be selected at a time. A stance never changes the movement.";
local ONE_MOVEMENT = "Only one movement can be selected at a time. A movement never changes the stance.";
local MOVEMENT_ENDS = " Also ends looting, profession work, a quest giver errand, and a corpse run.";
local FIGHT_ENDS = " A fight ends it too: press the button again afterwards.";
local ONE_MOUNT = "Only one mount setting can be selected at a time.";
local MOUNT_NOTE = " They get off to loot, rest up, heal, cure, work, and fight.";
local ONE_FORMATION = "Only one formation can be selected at a time.";
local SHAPE_NOTE = ONE_FORMATION.." Takes shape when you stop moving, out of combat only.";
local OWN_TARGETS = " Any level and rank, elites and bosses too, within 40 yards of you; on Stay and Guard, near their spot.";
local OVERRIDE_NOTE = "Runs over the stance until the target is dead, then the stance returns. Follow, Pacifist, and Passive call it off, and so does moving more than 100 yards away. Bots on Stay fight only what is in reach; bots on Guard stay within 10 yards of their spot.";
local TARGET_ENEMY = "Target an enemy first. Sent to the whole group.";

local function Attack(id, role, who, badge)
	local send = "attack";
	if (role ~= nil) then
		send = "@"..role.." attack";
	end
	return {id = id, slot = "attack", icon = 86, badge = badge, type = 3, family = "Order",
		title = who.." Attack Target", targeting = TARGET_ENEMY,
		help = (role == nil and "Every bot" or who).." in your group attack"..(role == nil and "s" or "").." your target.",
		detail = OVERRIDE_NOTE.." Healers heal and cure as usual.",
		send = send};
end

local function VehicleSpell(id, n)
	local detail = "Repeat Vehicle Spells lists what each slot is.";
	if (n == 1) then
		detail = detail.." While you drive the same kind of vehicle, your bots copy your vehicle spells without this button.";
	end
	return {id = id, slot = "vehicle", icon = 417, badge = tostring(n), type = 4, family = "Order",
		title = "Vehicle Spell "..n, targeting = "Target what the spell is for first. Sent to the whole group.",
		help = "Your bots in vehicles cast their vehicle's spell "..n.." on your target.", detail = detail, send = "vcast "..n};
end

local WORK_ENDS = " Follow, Stay, Guard, or Stop Action ends it."..FIGHT_ENDS;

-- Profession window, Train. goal is the window's short form of why.
local function Train(id, profession, icon, target, goal, why)
	return {id = id, slot = "profession", window = true, icon = icon, type = 5, family = "Order",
		title = "Train "..profession, label = "To "..target..": "..goal,
		help = "Target bot(s) level "..profession.." to "..target.." at the guild hub.",
		detail = "Goal: "..why..". The bot first gets its tools, then uses materials from its bags and guild bank tabs 1 and 2, trains at the hub, and puts leftovers back. Missing gold, a recipe, or materials: it waits at the guild bank and says what it needs."..WORK_ENDS,
		send = "train "..string.lower(profession)};
end

-- Profession window, Ply: a bot's recipes of one profession. Not built yet.
local function Craft(id, profession, icon)
	return {id = id, slot = "profession", window = true, icon = icon, type = 2, todo = true, family = "Order",
		title = profession..": Craft", label = "Craft",
		help = "Opens one bot's "..profession.." recipes to craft from.",
		detail = "The bot will take materials from its bags and guild bank tabs 1 and 2, buy the rest from vendors, and keep what it makes.",
		send = "craftlist "..string.lower(profession)};
end

-- Profession window, Ply: picks, mines, or skins what is near the bot.
local function Gather(id, title, label, icon, help, send)
	return {id = id, slot = "profession", window = true, icon = icon, type = 5, family = "Order",
		title = title, label = label, help = help,
		detail = "Each bot needs the skill and its tool, and returns to what it was doing afterwards."..WORK_ENDS, send = send};
end

-- Profession window, Ply: works through what lies in guild bank tabs 1 and 2. ask: the Yes/No question, for work that destroys something.
local function Process(id, title, label, icon, help, send, ask)
	return {id = id, slot = "profession", window = true, icon = icon, type = 5, family = "Order",
		title = title, label = label, help = help,
		detail = "Target bot(s) walk to the nearest guild vault, take what they need from guild bank tabs 1 and 2, and put the results back there, until nothing is left. Several bots share the work. What binds on pickup stays with the bot."..WORK_ENDS,
		confirm = ask and (ask.." in guild bank tabs 1 and 2 with %s?\n\nThis cannot be undone.") or nil, send = send};
end

TofuBotCommands = {
	-- S1 Travel
	{id = 13, slot = "travel", icon = 5945, type = 5, family = "Control", title = "Summon",
		help = "Target bot(s) teleport to you, even in combat. Dead party members come too, but are not revived.",
		detail = "Works on every stance and movement and interrupts nothing: a bot goes on with its fight or its work where it lands, so it may walk off again. On Stay and Guard the new place is its spot. A vehicle the bot steers comes along; a bot in one it cannot steer stays in it. If a bot cannot come, it says why.",
		send = "summon"},

	-- S2 Stance
	{id = 120, slot = "stance", icon = 22, type = 5, family = "Setting: Stance", title = "Defensive",
		help = "Target bot(s) fight once anyone in the group near them attacks, gets hit, or has a spell cast on them.",
		detail = ONE_STANCE.." This is the default. An enemy that only chases someone does not count until it hits.",
		send = {"co -passive,-pacifist", "nc -passive,-pacifist,-grind"}},
	{id = 209, slot = "stance", icon = 463, type = 5, family = "Setting: Stance", title = "Reactive",
		help = "Target bot(s) fight only once they themselves attack, get hit, or have a spell cast on them.",
		detail = ONE_STANCE.." They ignore the group's fights, and heal no one who is in one.",
		send = "set stance reactive"},
	{id = 121, slot = "stance", icon = 326, type = 5, family = "Setting: Stance", title = "Aggressive",
		help = "Target bot(s) also attack every hostile enemy near you.",
		detail = ONE_STANCE..OWN_TARGETS.." Hostile town guards count.",
		send = {"co -passive,-pacifist", "nc -passive,-pacifist,+grind"}},
	{id = 210, slot = "stance", icon = 435, type = 5, family = "Setting: Stance", title = "Belligerent",
		help = "Target bot(s) also attack everything near you they can, neutral or hostile.",
		detail = ONE_STANCE..OWN_TARGETS.." They leave neutral town guards alone.",
		send = "set stance belligerent"},
	{id = 211, slot = "stance", icon = 921, type = 5, family = "Setting: Stance", title = "Driven",
		help = "Target bot(s) also attack every mob near you that they or you still need for a quest.",
		detail = ONE_STANCE..OWN_TARGETS.." Neutral mobs count too. Mind quests where a mob must stay alive.",
		send = "set stance driven"},

	-- S3 Pacifist and Passive
	{id = 156, slot = "passive", icon = 380, type = 5, family = "Setting: Stance", title = "Pacifist",
		help = "Target bot(s) never start or join fights, but still heal, cure, and buff.",
		detail = ONE_STANCE.." They do not fight back when hit. An attack command still works: they fight that target, then return to this stance.",
		send = {"co +pacifist,-passive", "nc +pacifist,-passive,-grind"}},
	{id = 122, slot = "passive", icon = 5796, type = 5, family = "Setting: Stance", title = "Passive",
		help = "Target bot(s) do nothing on their own.",
		detail = ONE_STANCE.." No fighting, healing, buffs, food, or drink. They still move and mount, and loot only when told. An attack command still works: they fight that target, then return to this stance.",
		send = {"co +passive,-pacifist", "nc +passive,-pacifist,-grind"}},

	-- S4 Follow, S5 Stay
	{id = 15, slot = "follow", icon = 399, type = 5, family = "Setting: Movement", title = "Follow",
		help = "Target bot(s) follow you in formation.",
		detail = ONE_MOVEMENT.." Also ends an attack, looting, profession work, a quest giver errand, and a corpse run. A bot that cannot walk to you says so and follows again once it can.",
		send = {"nc +follow,-stay,-hold ground", "co -stay,-hold ground"}},
	{id = 47, slot = "stay", icon = 5812, type = 5, family = "Setting: Movement", title = "Stay",
		help = "Target bot(s) stand still and fight only what is in reach.",
		detail = ONE_MOVEMENT.." They never take a step, not even out of fire, and use no movement spells. Summon moves the spot."..MOVEMENT_ENDS,
		send = {"nc +stay,-follow,-hold ground", "co +stay,-follow,-hold ground"}},
	{id = 157, slot = "stay", icon = 448, type = 5, family = "Setting: Movement", title = "Guard",
		help = "Target bot(s) stay within 10 yards of their spot.",
		detail = ONE_MOVEMENT.." Inside that area they fight and dodge as usual, and they walk back to the spot after the fight. While they wait they stand with their weapons ready. Summon moves the spot."..MOVEMENT_ENDS,
		send = {"nc +hold ground,-follow,-stay", "co +hold ground,-stay,-follow"}},

	-- S6 Attack
	Attack(32, nil, "Group", nil),
	Attack(33, "tank", "Tanks", "Tank"),
	Attack(34, "dps", "DPS", "DPS"),
	Attack(35, "heal", "Healers", "Heal"),
	Attack(36, "melee", "Melee", "Mel"),
	Attack(37, "ranged", "Ranged", "Rng"),
	{id = 158, slot = "attack", icon = 178, type = 3, family = "Order", title = "Group Mark", targeting = TARGET_ENEMY,
		help = "One hunter in your group puts Hunter's Mark on your target.",
		detail = "The mark does not pull. The hunter with the best mark casts it. If none can, the Playerbots channel says why.",
		send = "mark"},
	{id = 159, slot = "attack", icon = 5737, type = 3, family = "Order", title = "Group Tag", targeting = TARGET_ENEMY,
		help = "One bot in your group pulls your target without damaging it.",
		detail = "A tank's taunt goes first, then a debuff such as Faerie Fire, then another taunt. The bot then stops attacking and its stance decides. If none can, the Playerbots channel says why.",
		send = "tag"},

	{id = 212, slot = "attack", icon = 99, type = 5, family = "Order", title = "Round Up",
		help = "Target bot(s) pull a pack of mobs, kill it, and go for the next.",
		detail = "Only on Follow, and not on Passive or Pacifist. They skip elites, stay within 80 yards of you, and rest when they are low. Bots on Gathering take skinnable mobs first. Ends with Stop Action, a movement button, or another order.",
		send = "round up"},

	-- S7 Prep and Recover (before and after fights); the flyout shows the last button at the top
	{id = 166, slot = "prep", icon = 5423, type = 5, todo = true, family = "Order", title = "Combat Setup",
		help = "Target bot(s) get ready for a big fight.",
		detail = "For example Army of the Dead or a potion just before the pull.",
		send = "combat setup"},
	{id = 165, slot = "prep", icon = 5595, type = 5, family = "Order", title = "Re-Buff",
		help = "Target bot(s) refresh every buff that is not near its full duration.",
		detail = "Out of combat only. They keep at it for up to 2 minutes and buff before they heal. Bots on Dailies skip their group buffs out of combat, and bots on Passive skip every buff.",
		send = "rebuff"},
	{id = 167, slot = "prep", icon = 1722, type = 5, family = "Order", title = "Rest Up",
		help = "Target bot(s) sit down until their health and mana are full.",
		detail = "Out of combat only. Undead bots eat a corpse within 15 yards instead when Cannibalize is ready, which is faster. A fight, Stop Action, or any movement ends it. Manage Auto-Behaviors has a switch that does this for them at half health or mana.",
		send = "eat"},
	{id = 163, slot = "prep", icon = 5650, type = 5, family = "Order", title = "Revive at Corpse",
		help = "Ghosts among the target bot(s) revive at their body if their death timer is done.",
		detail = "Use Release Spirit first. While you are alive they run to their body; while you are dead they stay with you. If the timer still runs, the Playerbots channel says how long, and you press this again.",
		send = "reclaim"},
	{id = 168, slot = "prep", icon = 5639, type = 5, family = "Order", title = "Revive via Spell or Item",
		help = "Target bot(s) revive the dead of your group within 30 yards of them, with a spell or else with an item.",
		detail = "Those who can revive others come first, and players before bots. Bots drink when they are short of mana, and bots revived on the way help. Accept your own revive. The Playerbots channel says who was revived and why a bot had to stop.",
		send = "revive party"},
	{id = 18, slot = "prep", icon = 569, type = 5, family = "Order", title = "Release Spirit",
		help = "Dead target bot(s) release their spirit.",
		detail = "Ghosts follow you like living bots when they are on Follow. They revive only when told to.",
		send = "release"},

	-- S8 Quests
	{id = 105, slot = "quests", icon = 3730, type = 3, family = "Order", title = "Interact with Target", targeting = "Target a quest giver or flight master first. Sent to the whole group.",
		help = "Your bots walk to your target, turn in their finished quests, take the quests you have, and learn the flight path there.",
		detail = "Quests you do not have are left there. Bots on Stay or Guard go only if it is in reach of their spot. A bot in combat waits until the fight ends. Creatures only, not wanted posters.",
		send = "qnpc"},
	{id = 92, slot = "quests", icon = 1967, type = 4, family = "Order", title = "Use Quest Item on Target", targeting = "Target the mob or NPC first, or stand next to it with no target. Sent to the whole group.",
		help = "Your bots use their matching quest item on your target.",
		detail = "With no target, the bots look within 8 yards of you. To pick the item yourself, use Choose Quest Item. A bot finishes using the item before it follows you or joins a fight. Stop, or any other order, ends it.",
		send = "qitem"},
	{id = 103, slot = "quests", icon = 4437, type = 2, realize = "CommandTofuQuestItems", family = "Order", title = "Choose Quest Item",
		help = "Opens a window with the quest items one bot can use.",
		detail = "Then target the mob or NPC and click an item: that bot uses it on your target.",
		send = "qitem "},

	-- S9 Vehicle
	{id = 90, slot = "vehicle", icon = 412, type = 5, family = "Order", title = "Get On Vehicle", targeting = "Target a vehicle to send the whole group there, or one bot to send only that bot to its nearest vehicle.",
		help = "Target bot(s) enter a vehicle or click-to-ride NPC.",
		detail = "With no target, each bot takes the nearest one within 40 yards. The Playerbots channel lists who got on and the vehicle's spells.",
		send = "ride"},
	{id = 91, slot = "vehicle", icon = 406, type = 5, family = "Order", title = "Leave Vehicle",
		help = "Target bot(s) leave their vehicle.", send = "leave vehicle"},
	{id = 101, slot = "vehicle", icon = 416, type = 5, family = "Control", title = "Repeat Vehicle Spells",
		help = "Lists the vehicle spells of target bot(s), numbered 1 to 6.",
		detail = "One list per kind of vehicle and seat. The numbers match the Vehicle Spell buttons.",
		send = "vcast ?"},
	VehicleSpell(93, 1),
	VehicleSpell(94, 2),
	VehicleSpell(95, 3),
	VehicleSpell(96, 4),
	VehicleSpell(97, 5),
	VehicleSpell(98, 6),

	-- S10 Profession: the flyout (the first button is the lowest, next to the slot)
	{id = 170, slot = "profession", icon = 5912, type = 5, family = "Control", title = "Stop Action",
		help = "Target bot(s) drop everything: their target, cast, and any task, such as training, fishing, gathering, reviving, or resting.",
		detail = "Also gets a stuck bot going again. They return to their stance and movement, so a bot on a stance that attacks may do so again.",
		send = "stop"},
	{id = 191, slot = "profession", icon = 330, type = 5, realize = "CommandShowProfession", family = "Order", title = "Profession",
		targeting = "Its buttons go to the target bot only, or to the whole group if no target.",
		help = "Opens a window to put your bots' professions to use or train them.",
		detail = "Ply crafts, gathers, and processes with a profession. Train levels it.",
		send = "profession"},
	{id = 108, slot = "profession", icon = 2051, type = 5, family = "Order", title = "Purchase Gathering Tools",
		help = "Target bot(s) get the gathering tools they are missing.",
		detail = "Skinning Knife, Mining Pick, and Fishing Pole, each only with that skill. The bot looks in its bags, its bank, and the guild bank before it buys one. Follow, Stay, Guard, or Stop Action ends it.",
		send = "buy tools"},

	-- S10 Profession: the window's Train buttons
	Train(130, "Alchemy", 5988, 435, "Northrend flasks", "the Northrend flasks"),
	Train(131, "Blacksmithing", 5989, 400, "bracer and glove sockets", "Socket Bracer and Socket Gloves"),
	Train(132, "Enchanting", 5992, 400, "ring enchants", "the ring enchants; it enchants its own gear on the way"),
	Train(133, "Engineering", 5991, 410, "every tinker", "every tinker up to Mind Amplification Dish"),
	Train(135, "Inscription", 2374, 400, "shoulder enchants", "the Master's Inscription shoulder enchants"),
	Train(136, "Jewelcrafting", 3430, 375, "Dalaran dailies", "the Dalaran jewelcrafting dailies. Also enough skill for the Dragon's Eye cuts; the designs cost daily tokens, and the bot does not buy them itself"),
	Train(137, "Leatherworking", 5995, 400, "fur linings", "the fur linings"),
	Train(140, "Tailoring", 5997, 420, "embroideries", "the embroideries"),
	Train(141, "Cooking", 3325, 350, "Dalaran dailies", "the Dalaran cooking dailies"),
	Train(142, "First Aid", 5662, 400, "best bandages", "the best bandages; it may stop a little short of 400"),
	{id = 220, slot = "profession", window = true, icon = 5762, type = 5, todo = true, family = "Order", title = "Train Lockpicking", label = "Train",
		help = "Train on nearby lockboxes.", send = "train lockpicking"},

	-- S10 Profession: the window's Ply buttons
	{id = 106, slot = "profession", window = true, icon = 5993, type = 5, family = "Order", title = "Fish", label = "Fish",
		help = "Target bot(s) fish.",
		detail = "The bot gets a pole if it has none, walks to water, opens what it catches, and sells and banks when its bags fill up. It trains no ranks."..WORK_ENDS,
		send = "fish"},
	Gather(214, "Herbalism: Pick", "Pick", 5994, "Picks every herb within 40 yards.", "harvest herbs"),
	Gather(215, "Mining: Mine", "Mine", 5996, "Mines every ore vein within 40 yards.", "harvest ore"),
	Gather(216, "Skinning: Skin", "Skin", 3783, "Skins every skinnable corpse within 40 yards.", "harvest skins"),
	Gather(150, "All Gathering", "Gather", 2894, "Picks herbs, mines ore, and skins corpses within 40 yards, all in one order. Each bot does only what it has the skill and tool for.", "harvest"),
	Craft(192, "Blacksmithing", 5989),
	Craft(193, "Leatherworking", 5995),
	Craft(194, "Tailoring", 5997),
	Craft(195, "Jewelcrafting", 3430),
	Craft(196, "Engineering", 5991),
	Craft(197, "Alchemy", 5988),
	Craft(198, "Inscription", 2374),
	Craft(199, "Cooking", 3325),
	Craft(200, "First Aid", 5662),
	{id = 174, slot = "profession", window = true, icon = 5992, type = 2, todo = true, family = "Order", title = "Enchanting: Enchant", label = "Enchant",
		help = "Opens one bot's enchants for your gear.",
		detail = "Pick an enchant, then your item, and the bot trades you to cast it.",
		send = "enchantlist"},
	Process(201, "Enchanting: Disenchant", "Disenchant", 1798, "Destroys green, blue, and epic gear for enchanting materials.", "disenchant", "Disenchant all green, blue, and epic gear"),
	Process(202, "Leatherworking: Combine", "Combine", 3622, "Turns leather scraps into whole leather. Does not make heavier leather.", "combine leather"),
	Process(203, "Jewelcrafting: Prospect", "Prospect", 3429, "Destroys ore, 5 at a time, for a chance at gems.", "prospect", "Prospect all ore"),
	Process(204, "Inscription: Mill", "Mill", 216, "Destroys herbs, 5 at a time, for pigments.", "mill", "Mill all herbs"),
	{id = 205, slot = "profession", window = true, icon = 5493, type = 5, todo = true, family = "Order", title = "Mining: Smelt", label = "Smelt",
		help = "Turns ore into bars.", send = "smelt"},
	Process(206, "Lockpicking: Pick Locks", "Pick Locks", 5762, "Picks every lockbox the bot has the skill for, and banks what is inside.", "pick locks"),
	Process(207, "Containers: Open", "Open", 1460, "Opens every clam, crate, and unlocked box, and banks what is inside. Locked boxes need Pick Locks.", "open containers"),
	Process(217, "Motes and Essences: Combine", "Combine", 1785, "Combines motes, crystallized elements, lesser essences, and small dream shards into their bigger form.", "combine motes"),

	-- S11 Gear Up
	{id = 176, slot = "gearup", icon = 2888, type = 2, realize = "CommandShowInventory", family = "Control", title = "Manage Inventory",
		help = "Opens one bot's gear, bags, and bank.",
		detail = "Equip, open, use, or move its items, mark them for the next Sell and Restock, or destroy them. One bot at a time, never the whole group.",
		send = "c"},
	{id = 185, slot = "gearup", icon = 3421, type = 5, realize = "CommandShowAutoBehaviors", family = "Setting: Auto-Behaviors", title = "Manage Auto-Behaviors",
		targeting = "Opens for the target bot only, or for the whole group if no target.",
		help = "Opens a window to turn what your bots do by themselves on or off.",
		detail = "Guild bank deposits, selling and restocking, hearthstone, class spells, riding, talent points, better gear, resting, looting, and loot rolls. Riding is off until you turn it on.",
		send = "auto behaviors"},
	{id = 183, slot = "gearup", icon = 3057, type = 5, family = "Order", title = "Sell and Restock",
		help = "Target bot(s) walk to a vendor, sell their junk, repair, and buy ammo and reagents.",
		detail = "They pay with their own gold and go on to a second vendor when the first does not sell what they need. They also do this by themselves when you open a vendor, unless Manage Auto-Behaviors turns it off. Follow, Stay, Guard, or Stop Action ends it.",
		send = "sell and restock"},
	{id = 173, slot = "gearup", icon = 1688, type = 5, family = "Order", title = "Deposit to Guild Bank",
		help = "Target bot(s) walk to a guild vault and deposit their items and gold.",
		detail = "They keep what they need: gear they would wear, reagents, ammo, tools, some potions and bandages, and their own gold allowance. They also do this by themselves when you open the guild bank, unless Manage Auto-Behaviors turns it off. Follow, Stay, Guard, or Stop Action ends it.",
		send = "deposit guild bank"},
	{id = 219, slot = "gearup", icon = 2690, type = 5, family = "Order", title = "Collect Mail",
		help = "Target bot(s) walk to the nearest mailbox and take every item and all gold.",
		detail = "They never pay cash on delivery, and what does not fit in their bags stays there. Letters are kept; only a mailbox with 100 or more loses its oldest letters that hold nothing. Follow, Stay, Guard, or Stop Action ends it.",
		send = "collect mail"},
	{id = 184, slot = "gearup", icon = 3839, type = 5, family = "Control", title = "Sync Hearthstone",
		help = "Target bot(s) set their hearthstone to the same inn as yours.",
		detail = "Works from anywhere. They also do this by themselves when you set yours, unless Manage Auto-Behaviors turns it off.",
		send = "sync hearthstone"},
	{id = 24, slot = "gearup", icon = 2212, type = 5, family = "Order", title = "Loot Nearby",
		help = "Target bot(s) loot every corpse, chest, and quest object within 40 yards of them.",
		detail = "Works in every loot method, Free For All too, and takes all the bot may take. Only quest objects its own quests need. No herbs, ore, or skins: use Gather. Follow, Stay, Guard, or Stop Action ends it."..FIGHT_ENDS.." Manage Auto-Behaviors has a switch that does this for corpses and quest objects.",
		send = "add all loot"},
	{id = 3, slot = "gearup", icon = 1178, type = 6, family = "Control", title = "Initialize ClassBots",
		help = "Rebuilds target class bot(s) at your level.",
		detail = "Works only on class bots, never on your own characters. Their gear, bags, spells, quests, and talents are wiped and made new for your level and item level.",
		confirm = "Wipe and rebuild the class bots among: %s?\n\nGear, bags, spells, quests, and talents are replaced.",
		send = ".playerbot bot init=auto *", sendTarget = ".playerbot bot init=auto %s"},

	-- S12 Behavior
	{id = 69, slot = "behavior", icon = 3003, type = 2, realize = "CommandShowSpellbook", family = "Order", title = "Cast Spells",
		help = "Opens one bot's spellbook. Click a spell and that bot casts it.",
		detail = "For spells that need no target. Ground spells land at the bot's feet. The window stays on this bot when you change target.",
		send = "selfcast"},
	{id = 54, slot = "behavior", icon = 5678, type = 2, realize = "CommandShowStrategyEditor", family = "Setting: Job and Role", title = "Strategy Editor", targeting = "Your bots in the group. Opens on your target when it is one of them.",
		help = "Sets the job and the role of one bot, or of all your bots of one class.",
		detail = "Jobs: Normal, Dailies, and Gathering. Roles: Auto follows the talents; Tank, Healer, Melee DPS, or Ranged DPS overrides them. Talents and gear are never changed.",
		send = "role"},
	{id = 221, slot = "behavior", icon = 3132, type = 5, family = "Setting: Reception", title = "Reception On",
		help = "Target bot(s) listen to you again.",
		detail = "This is the default, and it comes back each time they log in. They take up their settings again: a bot on Follow comes to you from wherever it is.",
		send = "reception on"},
	{id = 222, slot = "behavior", icon = 5672, type = 5, family = "Setting: Reception", title = "Reception Off",
		help = "Target bot(s) ignore everything you say and do until Reception On.",
		detail = "Orders, settings, summons, Stop Action, and quests you accept or share. What they are doing goes on, however far away you are: a fishing bot keeps fishing, and a bot on Stay stays. A task that ends or is interrupted puts them back on their settings, so a bot on Follow then comes to you. They still defend themselves by their stance.",
		send = "reception off"},
	{id = 213, slot = "behavior", icon = 214, type = 2, todo = true, family = "Control", title = "Manage Talent Points",
		help = "Opens a window to see and spend one bot's talent points.",
		send = "talents"},
	{id = 17, slot = "behavior", icon = 3006, type = 4, family = "Order", title = "Learn Class Spells", targeting = "Target a trainer first. Sent to the whole group.", help = "Your bots learn everything your target can teach them.", send = "trainer learn"},
	{id = 161, slot = "behavior", icon = 281, type = 5, family = "Order", title = "Train Riding",
		help = "Target bot(s) learn riding up to your skill, then buy the mounts for it.",
		detail = "They walk to the trainer and the vendor, pay with their own gold, and say how much more they need. Follow, Stay, Guard, or Stop Action ends it.",
		send = "train riding"},
	{id = 177, slot = "behavior", icon = 5439, type = 5, todo = true, family = "Order", title = "Self Buffs",
		help = "Target bot(s) put on their own lasting upgrades.",
		detail = "For example runeforging, poisons, and weapon stones.",
		send = "self buffs"},

	-- S13 Formation (shape: the line sent ends in the distance the Distance button shows, "close" or "wide")
	{id = 155, slot = "formation", icon = 163, type = 4, family = "Setting: Formation", shape = true, title = "Single Follow", help = "Every bot stands on one spot straight behind you, like a pet.", detail = ONE_FORMATION.." This is the default. On Wide the bots hang back for scouting: they stand still until you are 25 yards ahead, then trail about 20 yards behind. Out of combat only.", send = "formation single"},
	{id = 42, slot = "formation", icon = 474, type = 4, family = "Setting: Formation", shape = true, title = "Phalanx", help = "Your bots stand in a tight block around you, tanks in front and healers at the back.", detail = SHAPE_NOTE.." You stand in the front row of your own role, in the middle. Off-tanks stand right behind the tanks.", send = "formation line"},
	{id = 152, slot = "formation", icon = 4666, type = 4, family = "Setting: Formation", shape = true, title = "Horizontal Line", help = "Your bots stand in one row, with you in the middle.", detail = SHAPE_NOTE.." With more bots the row gets tighter, not longer.", send = "formation row"},
	{id = 40, slot = "formation", icon = 5587, type = 4, family = "Setting: Formation", shape = true, title = "Half Circle", help = "Your bots stand in a half circle behind you.", detail = SHAPE_NOTE.." Tanks stand at the ends.", send = "formation near"},
	{id = 43, slot = "formation", icon = 5571, type = 4, family = "Setting: Formation", shape = true, title = "Circle", help = "Your bots stand in one closed circle around you.", detail = SHAPE_NOTE.." Tanks stand in front, melee at the sides, ranged and healers behind.", send = "formation circle"},
	{id = 39, slot = "formation", icon = 5517, type = 4, family = "Setting: Formation", shape = true, title = "Single File", help = "Your bots stand in one line behind you.", detail = SHAPE_NOTE, send = "formation queue"},
	{id = 38, slot = "formation", icon = 1158, type = 4, family = "Setting: Formation", shape = true, title = "Arrow", help = "Your bots form a V with you at the point.", detail = SHAPE_NOTE.." Tanks stand nearest to you, healers at the back.", send = "formation arrow"},
	{id = 109, slot = "formation", icon = 837, type = 4, family = "Setting: Formation", shape = true, title = "Ranks", help = "Your bots stand in rows by role: tanks in front, then melee, then ranged and healers.", detail = SHAPE_NOTE.." You stand in the row of your own role.", send = "formation ranks"},
	{id = 180, slot = "formation", icon = 444, type = 4, family = "Setting: Formation", shape = true, title = "Split", help = "Tanks and melee stand side by side with you, ranged and healers 20 yards behind.", detail = SHAPE_NOTE, send = "formation split"},
	{id = 182, slot = "formation", icon = 3868, type = 4, family = "Setting: Formation", realize = "CommandToggleFormationDistance", clickText = "Left-click to switch", title = "Distance", help = "Switches your bots between Close and Wide, in the formation they are in.", detail = "Wide puts circles, Arrow, and Single File twice as far out, spreads rows to 8 yards between bots, and makes Single Follow hang back. The button shows the setting for every formation you pick next. Starts at Close each time you log in.", send = "formation wide"},

	-- S14 Mount
	{id = 186, slot = "mount", icon = 134, type = 5, family = "Setting: Mount", title = "Auto Mount",
		help = "Target bot(s) ride when you ride, on the best match for your mount.",
		detail = ONE_MOUNT.." This is the default. They get off when you do.", send = "set mount auto"},
	{id = 187, slot = "mount", icon = 281, type = 5, family = "Setting: Mount", title = "Ground Mount",
		help = "Target bot(s) stay on a ground mount.",
		detail = ONE_MOUNT.." They stay on the ground when you fly."..MOUNT_NOTE.." Without a ground mount they use a flying mount on the ground, then their travel form.", send = "set mount ground"},
	{id = 188, slot = "mount", icon = 247, type = 5, family = "Setting: Mount", title = "Flying Mount",
		help = "Target bot(s) stay on a flying mount.",
		detail = ONE_MOUNT.." Where they cannot fly, or without a flying mount, they use a ground mount, then their travel form."..MOUNT_NOTE, send = "set mount flying"},
	{id = 189, slot = "mount", icon = 77, type = 5, family = "Setting: Mount", title = "Travel Form",
		help = "Druids stay in Travel Form and shamans in Ghost Wolf.",
		detail = ONE_MOUNT.." Every other class goes on foot."..MOUNT_NOTE, send = "set mount form"},
	{id = 190, slot = "mount", icon = 1391, type = 5, family = "Setting: Mount", title = "On Foot",
		help = "Target bot(s) never mount.",
		detail = ONE_MOUNT.." They stay on foot even when you ride or fly.", send = "set mount foot"},

	-- S15 Grouping
	{id = 83, slot = "grouping", icon = 3596, type = 6, family = "Control", title = "Set Group Online", help = "Offline target bot(s) log in.", detail = "Click an offline bot's party or raid frame to target it.", send = ".playerbot bot add *", sendTarget = ".playerbot bot add %s"},
	{id = 82, slot = "grouping", icon = 402, type = 6, family = "Control", title = "Set Group Offline", help = "Target bot(s) log out.", detail = "They stay in your party or raid and come back with Set Group Online.", send = ".playerbot bot remove *", sendTarget = ".playerbot bot remove %s"},
	{id = 77, slot = "grouping", icon = 5760, type = 1, realize = "CommandShowInviteClassBot", family = "Control", title = "Invite ClassBots", help = "Opens a window to invite a bot by class and role.", detail = "It comes at your level with random gear.", send = "class bots"},
	{id = 74, slot = "grouping", icon = 3513, type = 1, realize = "CommandShowInviteAltbots", family = "Control", title = "Invite Altbots", help = "Opens a window with every character you can bring in as a bot.", detail = "Left-click a name to log it in and invite it; right-click to uninvite it and log it out.", send = "altbots"},

	-- S16 Check and Sync
	{id = 99, slot = "check", icon = 926, type = 5, family = "Control", title = "Sync Quests",
		help = "Target bot(s) get every quest in your quest log that they can take.",
		detail = "With your progress and quest items. The Playerbots channel lists what each bot got, and what it still needs for the rest. With a full quest log, a bot moves a quest to its quest shelf.",
		send = "qsync"},
	{id = 160, slot = "check", icon = 925, type = 5, family = "Control", title = "Wipe Quests",
		help = "Target bot(s) will abandon all quests in their quest log and quest shelf.",
		detail = "Asks you first. This cannot be undone.",
		send = "qhard", sendGroup = "qhard all",
		confirm = "Wipe the quests of %s?\n\nEvery quest in the quest log and on the quest shelf is abandoned. This cannot be undone."},
	{id = 154, slot = "check", icon = 3006, type = 5, family = "Control", title = "Check Skills",
		help = "Lists the professions of target bot(s), with the bots that have each one.",
		detail = "One line per skill, the highest first: skill and rank cap, then the specialization. Primary professions, Cooking, First Aid, Fishing, Riding (with yours to compare), and Lockpicking.", send = "skills"},
	{id = 178, slot = "check", icon = 3512, type = 4, family = "Control", title = "Check Group Roles",
		help = "Counts your group's tanks, healers, melee DPS, and ranged DPS, and names who is what.",
		detail = "Shown in your Bots tab. Players are counted by their talents, bots by the role they play. Off-tanks are melee DPS whose class can tank; on the job Dailies, only Unholy death knights. Off-healers are ranged DPS whose class can heal.",
		send = "role all"},
	{id = 164, slot = "check", icon = 3796, type = 5, todo = true, family = "Control", title = "Check Cooldowns",
		help = "Target bot(s) report their big cooldowns and the debuffs that block them.",
		detail = "For example Bloodlust and Sated, Avenging Wrath, Innervate, and combat resurrections.",
		send = "cooldowns"},
	{id = 218, slot = "check", icon = 2687, type = 5, family = "Control", title = "Check Mailbox",
		help = "Counts the letters with items or gold that wait for target bot(s).",
		detail = "Works from anywhere and takes nothing. Cash on delivery is listed on its own with what it costs. Letters with only text do not count.",
		send = "check mail"},
	{id = 208, slot = "check", icon = 3867, type = 1, family = "Control", title = "Check Behavior", targeting = "Target a random bot first.",
		help = "Tells you what your target is up to: its role, temperament, PvP flag, and mode.",
		detail = "Random bots only, not your own.", send = ".autoalt bot"},
};

-- The button at the right end of the bar: left click closes every TofuBot window, right click closes the bar.
TofuBotCloseCommand = {id = 0, texture = [[Interface\RaidFrame\ReadyCheck-NotReady]], type = 0, realize = "CommandTofuBotSetting", title = "Close Windows", help = "Closes every open bot window and menu.", detail = "After closing the bar, type /tofubot to show it again."};

-- Lookups built from the lists above.
TofuBotCommandById = {};
TofuBotSlotByKey = {};
TofuBotExecuteCommand = {};

for i, slot in ipairs(TofuBotSlots) do
	slot.index = i;
	slot.commands = {};
	TofuBotSlotByKey[slot.key] = slot;
	_G["BINDING_NAME_CLICK TofuBotCommandButton"..i..":LeftButton"] = "Slot "..i..": "..slot.name;
end

TofuBotCommandById[0] = TofuBotCloseCommand;
for _, command in ipairs(TofuBotCommands) do
	local slot = TofuBotSlotByKey[command.slot];
	if (slot == nil) then
		error("TofuBot: command "..command.id.." names an unknown slot "..tostring(command.slot));
	end
	if (TofuBotCommandById[command.id] ~= nil) then
		error("TofuBot: command id "..command.id.." is used twice");
	end
	if (type(command.send) == "string") then
		command.lines = {command.send};
	else
		command.lines = command.send;
	end
	-- Tofu: sendGroup is what a targeted-or-group command sends to the whole group when it differs from the whisper.
	if (command.sendGroup ~= nil) then
		command.groupLines = {command.sendGroup};
	end
	TofuBotCommandById[command.id] = command;
	TofuBotExecuteCommand[command.id] = command.lines[1];
	if (not command.window) then
		table.insert(slot.commands, command);
	end
end

-- The formation distance: which one the Distance button shows, and what every formation button sends with its name. Starts at close, as every bot does at its login.
TofuBotFormationWide = false;

function TofuBotSetFormationWide(wide)
	TofuBotFormationWide = wide;
	local word = wide and "wide" or "close";
	for _, command in ipairs(TofuBotCommands) do
		if (command.shape) then
			command.lines = {command.send.." "..word};
			TofuBotExecuteCommand[command.id] = command.lines[1];
		end
	end
	local distance = TofuBotCommandById[182];
	distance.title = "Distance: "..(wide and "Wide" or "Close");
	distance.badge = wide and "Wide" or "Close";
end
TofuBotSetFormationWide(false);

for _, slot in ipairs(TofuBotSlots) do
	if (slot.default == nil and slot.commands[1] ~= nil) then
		slot.default = slot.commands[1].id;
	end
end
