-- Strategy rows for the strategy editor: {strategy name, title, description, classes (class tokens, nil = every class), special}.
-- Names checked against the strategy contexts of the Tofu playerbots fork (wow-tofuworld-playerbots f74b4a4, 2026-12-06); class lists are the classes whose context registers the name.
ClassStrategyCO = {};
ClassStrategyNC = {};

-- Dailies (mod-tofubots-adjustments, every class): Dailies reads as on when any of the bot's combat strategies starts with "dailies " (so a new mode needs no change here). Per mode, the strategies it switches off or manages itself while on (greyed out); "dailies assist" adds to the stock strategies and replaces none.
UnBotDailiesPrefix = "dailies ";
UnBotDailiesManaged = {
	["dailies frost"] = {"blood", "frost", "frost aoe", "unholy", "unholy aoe", "tank", "tank assist", "dps assist"},
	["dailies unholy"] = {"blood", "frost", "frost aoe", "unholy", "unholy aoe", "tank", "tank assist", "dps assist"},
	["dailies offtank"] = {"blood", "frost", "frost aoe", "unholy", "unholy aoe", "tank", "tank assist", "dps assist"},
};

-- Gathering (mod-tofubots-adjustments, paladins only): "gathering defensive" or "gathering aggressive" is in the bot's strategies while on (at most one, and the server turns Dailies off when it turns Gathering on, and the reverse). While on, the module zeroes every stock paladin aura action and the stock loot actions, so these rows are greyed out.
UnBotGatheringPrefix = "gathering ";
UnBotGatheringManaged = {"barmor", "bspeed", "rshadow", "rfrost", "rfire", "loot"};

function InitializeStrategy()
	ClassStrategyCO = {
		[1] = {"grind", "Autonomous Activity", "Looks for targets in sight and attacks them when it has no target in combat.", nil},
		[2] = {"tank", "Tank", "Holds enemies on itself as the group's tank.", "DEATHKNIGHT,DRUID,PALADIN,WARLOCK,WARRIOR"},
		[3] = {"tank assist", "Tank Assist", "Picks targets as a tank does: loose enemies first.", nil},
		[4] = {"dps", "DPS", "Plays as a damage dealer.", "DRUID,PALADIN,PRIEST,SHAMAN"},
		[5] = {"dps aoe", "DPS AoE", "Attacks the enemy with the most health.", nil},
		[6] = {"dps assist", "DPS Assist", "Attacks the enemies the party is fighting.", nil},
		[7] = {"dps debuff", "Damage Debuffs", "Keeps damage-over-time debuffs on targets.", "PRIEST"},
		[8] = {"heal", "Heal", "Heals the party in combat instead of dealing damage.", "DRUID,PALADIN,PRIEST,SHAMAN"},
		[9] = {"aoe", "AoE", "Uses its class's area attacks in combat.", "DRUID,HUNTER,MAGE,PRIEST,ROGUE,SHAMAN,WARLOCK,WARRIOR"},
		[10] = {"threat", "Threat Control", "Holds back damage so it does not pull aggro.", nil},
		[11] = {"save mana", "Save Mana", "Spends mana carefully, at some cost to output.", nil},
		[12] = {"avoid aoe", "Avoid AoE", "Steps out of harmful ground effects.", nil},
		[13] = {"boost", "Boost", "Uses its damage cooldowns in combat.", "DRUID,HUNTER,MAGE,PALADIN,PRIEST,ROGUE,SHAMAN,WARLOCK"},
		[14] = {"cc", "Crowd Control", "Uses its crowd control on extra enemies.", "DRUID,HUNTER,MAGE,PALADIN,PRIEST,ROGUE,WARLOCK"},
		[15] = {"blood", "Blood", "Death knight Blood rotation.", "DEATHKNIGHT"},
		[16] = {"frost", "Frost", "Frost rotation (death knight or mage).", "DEATHKNIGHT,MAGE"},
		[17] = {"frost aoe", "Frost AoE", "Death knight Frost area rotation.", "DEATHKNIGHT"},
		[18] = {"unholy", "Unholy", "Death knight Unholy rotation.", "DEATHKNIGHT"},
		[19] = {"unholy aoe", "Unholy AoE", "Death knight Unholy area rotation.", "DEATHKNIGHT"},
		[20] = {"dailies", "Dailies (Tofu)", "Tofu Worldview's dailies mode, picked by the server for the bot's class and main talent tree. Frost or Unholy death knight: its dailies rotation in Unholy Presence; while you are dead, one Unholy dailies bot tanks for you until you are back. Everyone else, healers and Blood death knights included: plays its normal spec and helps with your fights. On Aggressive (Autonomous Activity on outside combat), every bot also goes after the mobs its quests need. The choice is kept across logouts and restarts.", nil, "dailies"},
		[21] = {"fire", "Fire", "Mage Fire rotation.", "MAGE"},
		[22] = {"arcane", "Arcane", "Mage Arcane rotation.", "MAGE"},
		[23] = {"shadow", "Shadow", "Priest Shadow rotation.", "PRIEST"},
		[24] = {"shadow aoe", "Shadow AoE", "Priest Shadow area rotation.", "PRIEST"},
		[25] = {"shadow debuff", "Shadow Debuffs", "Keeps Shadow damage-over-time debuffs on targets.", "PRIEST"},
		[26] = {"melee", "Melee", "Fights in melee range.", "SHAMAN"},
		[27] = {"caster", "Caster", "Fights with ranged spells.", "SHAMAN"},
		[28] = {"bear", "Bear Form", "Fights in Bear or Dire Bear Form.", "DRUID"},
		[29] = {"cat", "Cat Form", "Fights in Cat Form.", "DRUID"},
		[30] = {"rshadow", "Shadow Resistance", "Keeps Shadow Resistance up.", "PALADIN,PRIEST"},
		[31] = {"rfrost", "Frost Resistance Aura", "Keeps Frost Resistance Aura up.", "PALADIN"},
		[32] = {"rfire", "Fire Resistance Aura", "Keeps Fire Resistance Aura up.", "PALADIN"},
		[33] = {"barmor", "Devotion Aura", "Keeps the armor aura up.", "PALADIN"},
		[34] = {"bspeed", "Speed", "Keeps its movement speed aura or aspect up.", "HUNTER,PALADIN"},
		[35] = {"rnature", "Nature Resistance", "Keeps its Nature resistance aspect up.", "HUNTER"},
		[36] = {"bmana", "Mana Buffs", "Buffs itself and the party for mana.", "MAGE"},
		[37] = {"bdps", "Damage Buffs", "Buffs itself and the party for damage.", "HUNTER,MAGE"},
		[38] = {"potions", "Potions", "Drinks potions in combat when needed.", nil},
		[39] = {"loot", "Looting", "Loots nearby corpses.", nil},
		[40] = {"naxx", "Naxxramas", "Naxxramas boss tactics (only inside Naxxramas).", nil},
		[41] = {"gathering defensive", "Gathering: Defensive (Tofu)", "Tofu Worldview's escort mode for a paladin on gathering trips: stays on its fastest mount and follows you, in combat too, in Crusader Aura. It gets off only when it is knocked off in a fight, or when you are on foot and in combat; then it tanks your attackers in Devotion Aura (Righteous Fury, taunts off other group members) and mounts again after the fight. Never loots, eats, or drinks. Kept across logouts and restarts.", "PALADIN", "gathering"},
		[42] = {"gathering aggressive", "Gathering: Aggressive (Tofu)", "Tofu Worldview's skinning-farm mode for a paladin: rides to nearby skinnable non-elite mobs in Crusader Aura, tags as many as it can keep inside their leash (ranged spells first), then fights them all at once with its spec rotation in Retribution Aura, so you can skin the corpses. Stops pulling at low health, at the pull limit, or when a mob would leash. Never loots; eats and drinks between pulls. Pulls only while it has Follow on. Kept across logouts and restarts.", "PALADIN", "gathering"},
	};

	ClassStrategyNC = {
		[1] = {"grind", "Autonomous Activity", "Looks for targets in sight and attacks them out of combat.", nil},
		[2] = {"follow", "Follow", "Follows you out of combat.", nil},
		[3] = {"stay", "Stay", "Stands still out of combat.", nil},
		[4] = {"move random", "Random Movement", "Wanders when idle.", nil},
		[5] = {"quest", "Questing", "Accepts and turns in quests with the NPC you are talking to.", nil},
		[6] = {"food", "Rest", "Eats and drinks after combat when needed.", nil},
		[7] = {"loot", "Looting", "Loots nearby corpses after combat.", nil},
		[8] = {"bmana", "Mana Buffs", "Buffs itself and the party for mana out of combat.", "MAGE"},
		[9] = {"bdps", "Damage Buffs", "Buffs itself and the party for damage out of combat.", "HUNTER,MAGE"},
		[10] = {"emote", "Emotes", "Emotes when idle.", nil},
		[11] = {"naxx", "Naxxramas", "Naxxramas tactics (only inside Naxxramas).", nil},
	};
end
