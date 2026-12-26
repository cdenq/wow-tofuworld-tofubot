# TofuBot

One bar to control your playerbots on the Tofu Worldview server (World of Warcraft 3.3.5a), with windows for their gear, spells, jobs, roles, professions, and invites. The server side is the module [mod-tofubots-adjustments](https://github.com/cdenq/wow-tofuworld-tofubots-adjustments), so the buttons work only on that server, and only for your own altbots, class bots, and grouped autonomous alts (random bots ignore them).

## Commands

| Command | What it does |
|---|---|
| `/tofubot` or `/tb` | Shows or closes the bar |
| `/tbc <id>` | Runs one button by its id in `TofuBot/Commands.lua` (for example `/tbc 99` for Sync Quests) |

## The bar

The short bar shows slots 1 to 9, Travel to Vehicle. The small arrow at the far right shows slots 10 to 16 and hides them again. The red X closes every bot window with a left click and the bar itself with a right click. Per character, the bar stays short or full, and shown or closed, as you left it (saved variable `TofuBotCharConfig`); drag it by its edge to move it. It hides with the rest of the interface (a new character's intro, a full-screen map, Alt-Z) and comes back with it. Key bindings of hidden slots keep working.

Every button's tooltip has, top to bottom: its name, its kind (Setting, Order, or Control), how to target, what it does, details in grey, and the clicks.

Every slot and button is defined once, in `TofuBot/Commands.lua` (`TofuBotSlots`, `TofuBotCommands`); `TofuBot.lua` builds the bar from it. Left click on a slot runs its quick command; right click opens its menu (flyout), where right click on a button makes it the slot's quick command (saved per account by slot name). Each slot has a keybind (Key Bindings, TofuBot, "Slot n: name").

"Targeted bot, or group" buttons: with one of your bots targeted they whisper only that bot; with no target (or a target that is not one of your bots) they go to party chat, which reaches every bot of yours in the group, party or raid. Set Group Online, Set Group Offline, and Initialize ClassBots work the same way through the server's `.playerbot bot` commands said in /say: the targeted bot by name, or `*` for every member of your group. An offline bot stays in your party or raid, so you can target it from its frame.

| Slot | Buttons |
|---|---|
| 1 Travel | Summon (`summon`) |
| 2 Stance | Defensive (`co -passive,-pacifist`, `nc -passive,-pacifist,-grind`), Aggressive (`co -passive,-pacifist`, `nc -passive,-pacifist,+grind`) |
| 3 Pacifist and Passive | Pacifist (`co +pacifist,-passive`, `nc +pacifist,-passive,-grind`), Passive (`co +passive,-pacifist`, `nc +passive,-pacifist,-grind`) |
| 4 Follow | Follow (`nc +follow,-stay,-hold ground`, `co -stay,-hold ground`) |
| 5 Stay | Stay (`nc +stay,-follow,-hold ground`, `co +stay,-follow,-hold ground`), Guard (`nc +hold ground,-follow,-stay`, `co +hold ground,-stay,-follow`) |
| 6 Attack | Group Attack Target (`attack`), Tanks Attack Target (`@tank attack`), DPS Attack Target (`@dps attack`), Healers Attack Target (`@heal attack`), Melee Attack Target (`@melee attack`), Ranged Attack Target (`@ranged attack`), Group Mark (`mark`), Group Tag (`tag`) |
| 7 Prep and Recover | Combat Setup (not built yet) (`combat setup`), Re-Buff (`rebuff`), Rest Up (`eat`), Revive at Corpse (`reclaim`), Revive via Spell or Item (`revive party`), Release Spirit (`release`) |
| 8 Quests | Interact with Target (`qnpc`), Use Quest Item on Target (`qitem`), Choose Quest Item (window) |
| 9 Vehicle | Get On Vehicle (`ride`), Leave Vehicle (`leave vehicle`), Repeat Vehicle Spells (`vcast ?`), Vehicle Spell 1 (`vcast 1`), Vehicle Spell 2 (`vcast 2`), Vehicle Spell 3 (`vcast 3`), Vehicle Spell 4 (`vcast 4`), Vehicle Spell 5 (`vcast 5`), Vehicle Spell 6 (`vcast 6`) |
| 10 Profession | Stop Action (`stop`), Profession (window), Purchase Gathering Tools (`buy tools`) |
| 11 Gear Up | Manage Inventory (window), Manage Auto-Behaviors (window), Sell and Restock (`sell and restock`), Deposit to Guild Bank (`deposit guild bank`), Collect Mail (`collect mail`), Sync Hearthstone (`sync hearthstone`), Loot Nearby (`add all loot`), Initialize ClassBots (`.playerbot bot init=auto *`) |
| 12 Behavior | Cast Spells (window), Strategy Editor (window), Reception On (`reception on`), Reception Off (`reception off`), Manage Talent Points (not built yet), Learn Class Spells (`trainer learn`), Train Riding (`train riding`), Self Buffs (not built yet) (`self buffs`) |
| 13 Formation | Single Follow (`formation single close`), Phalanx (`formation line close`), Horizontal Line (`formation row close`), Half Circle (`formation near close`), Circle (`formation circle close`), Single File (`formation queue close`), Arrow (`formation arrow close`), Ranks (`formation ranks close`), Split (`formation split close`), Distance (`formation close` or `formation wide`; every formation button sends the distance with its name) |
| 14 Mount | Auto Mount (`set mount auto`), Ground Mount (`set mount ground`), Flying Mount (`set mount flying`), Travel Form (`set mount form`), On Foot (`set mount foot`) |
| 15 Grouping | Set Group Online (`.playerbot bot add *`), Set Group Offline (`.playerbot bot remove *`), Invite ClassBots (window), Invite Altbots (window) |
| 16 Check and Sync | Sync Quests (`qsync`), Wipe Quests (`qhard`), Check Skills (`skills`), Check Group Roles (`role all`), Check Cooldowns (not built yet) (`cooldowns`), Check Mailbox (`check mail`), Check Behavior (`.autoalt bot`) |

## The windows

Profession window (`TofuBot/Profession.lua`): two settings at the top, Ply (shown first) and Train. Train levels a profession (`train <profession>`); Lockpicking is not built yet there, and rows that have no training are grey. Ply uses it, one button per action: Craft and Enchant (not built yet) and Smelt (not built yet) on the left, everything else on the right. Pick, Mine, Skin, and Gather take what is near (`harvest herbs`, `harvest ore`, `harvest skins`, `harvest` for all three), and Fish fishes (`fish`). Disenchant, Prospect, Mill, Combine (leather scraps, or motes and essences), Pick Locks, and Open work through guild bank tabs 1 and 2 (`disenchant`, `prospect`, `mill`, `combine leather`, `combine motes`, `pick locks`, `open containers`); the first three destroy items and ask first. The buttons go to the targeted bot, or to the group.

Inventory window (`TofuBot/Inventory.lua`, Manage Inventory): the targeted bot's worn gear, bags, and bank side by side, kept up to date by the server. Every bag has its own line with its icon (its name in the tooltip) and how many slots are in use, over all its slots; a click on the line hides or shows them, until logout or `/reload`. Three modes, each explained in its tooltip: Normal (right-click equips, opens, or uses), Sell (right-click marks a stack for the next Sell and Restock), and Destroy (right-click destroys a stack after a Yes/No). In every mode an item can be dragged, or picked up and dropped with left clicks, between gear slots and any slot in the bags and bank: equal items stack, others swap places, and on a bag's line it goes to that bag's first free slot. Needs mod-tofubots-adjustments (`.tofubag`).

Manage Auto-Behaviors window (`TofuBot/AutoBehaviors.lua`): what the bots do by themselves, one row each, for the targeted bot or for the group. Most rows are on or off (Train Riding starts off). Equip Better Items has four settings (Off, Soulbound, + Traded, Anything) and Roll for Loot three (Upgrades, Greedy, Unneeding); each click moves to the next.

Movement (Follow, Stay, Guard) and stance (Defensive, Aggressive, Pacifist, Passive) are separate, like pet controls: the buttons send only the strategy changes of their own family instead of the stock `follow`, `stay`, `flee`, and `grind` shortcuts, which change both. An Order runs over both until it is done.

Strategy Editor window (`TofuBot/StrategyEditor.lua`): the job (Normal, Dailies, or Gathering for paladins) and the role (Auto, Tank, Healer, Melee DPS, or Ranged DPS) of one of your bots, or of all your bots of one class. A job or role the class does not have is grey. It says when a role does not fit the talents, and Reset to Defaults puts back Normal, Auto, Defensive, and Follow. The server keeps the settings (`.tofuedit`).

Cast Spells window (`TofuBot/Spellbook.lua`): the targeted bot's spellbook, with rank, cooldown, and profession skill; the window stays on that bot when you change target. It starts with only the spells you can have it cast, those that need no target; ground spells land at its feet (`selfcast <spell>`). Show all spells adds the rest in grey, each with the reason.

## Installation

Tofu Worldview players get TofuBot with the launcher's addon pack, which keeps it up to date. By hand: put the `TofuBot` and `YssBossLoot` folders of this repo (branch `tofu`) in `Interface/AddOns` and restart the game. TofuBot needs YssBossLoot, a separate addon, for item tooltips.

---

TofuBot is our improved 2.0 version of the original [Unbot](https://github.com/liyunfan1223/unbot-addon), inspired by it and still partly built on its code.
