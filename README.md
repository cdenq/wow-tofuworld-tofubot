# UnBot for AzerothCore Module

A bot control plugin modified from UnBot, designed as a companion plugin for AzerothCore bot modules to help players control bots.

## 🌍 English Localization Complete!

This plugin has been completely localized from Chinese to English, including:
- All UI interface elements and tooltips
- Command help text (89 entries)
- Error messages and notifications
- Window titles and descriptions
- Button labels and action descriptions

## Tofu Worldview fork

This fork (`cdenq/wow-tofuworld-unbot`, branch `tofu`) reorganizes the bar into named slots, adds buttons for the bot commands of the Tofu Worldview server's `mod-tofubots-adjustments` module, and reworks the strategy editor. The Tofu commands work only on that server, and only for your own altbots, addclass bots, and grouped autonomous alts (random bots ignore them). Every button's tooltip has, top to bottom: its name, its kind (Setting, Order, or Control), how to target, what it does, details in grey, and the clicks. Shipped to Tofu Worldview players in the launcher's addon pack.

Every slot and button is defined once, in `UnBot/Commands.lua` (`UnBotSlots`, `UnBotCommands`); `UnBot.lua` builds the bar from it. Left click on a slot runs its quick command; right click opens its menu (flyout), where right click on a button makes it the slot's quick command (saved per account by slot name). Each slot has a keybind (Key Bindings, UnBot Controller Bar, "Slot n: name").

"Targeted bot, or group" buttons: with one of your bots targeted they whisper only that bot; with no target (or a target that is not one of your bots) they go to party chat, which reaches every bot of yours in the group, party or raid. Set Group Online, Set Group Offline, and Initialize ClassBots work the same way through the server's `.playerbot bot` commands said in /say: the targeted bot by name, or `*` for every member of your group. An offline bot stays in your party or raid, so you can target it from its frame.

| Slot | Buttons |
|---|---|
| 1 Travel | Summon (`summon`) |
| 2 Stance | Defensive (`co -passive,-pacifist`, `nc -passive,-pacifist,-grind`), Aggressive (`co -passive,-pacifist`, `nc -passive,-pacifist,+grind`) |
| 3 Pacifist and Passive | Pacifist (`co +pacifist,-passive`, `nc +pacifist,-passive,-grind`), Passive (`co +passive,-pacifist`, `nc +passive,-pacifist,-grind`) |
| 4 Follow | Follow (`nc +follow,-stay,-hold ground`, `co -stay,-hold ground`) |
| 5 Stay | Stay (`nc +stay,-follow,-hold ground`, `co +stay,-follow,-hold ground`), Guard (`nc +hold ground,-follow,-stay`, `co +hold ground,-stay,-follow`) |
| 6 Attack | Group Attack Target (`attack`), Tanks Attack Target (`@tank attack`), DPS Attack Target (`@dps attack`), Healers Attack Target (`@heal attack`), Melee Attack Target (`@melee attack`), Ranged Attack Target (`@ranged attack`), Group Mark (`mark`), Group Tag (`tag`) |
| 7 Prep and Recover | Combat Setup (not built yet) (`combat setup`), Check Cooldowns (not built yet) (`cooldowns`), Re-Buff (`rebuff`), Rest Up (`eat`), Revive at Corpse (`reclaim`), Revive via Spell or Item (`revive party`), Release Spirit (`release`) |
| 8 Quests | Sync Quests (`qsync`), Wipe Quests (`qhard`), Interact with Target (`qnpc`), Use Quest Item on Target (`qitem`), Choose Quest Item (window) |
| 9 Vehicle | Get On Vehicle (`ride`), Leave Vehicle (`leave vehicle`), Repeat Vehicle Spells (`vcast ?`), Vehicle Spells Window (window), Vehicle Spell 1 (`vcast 1`), Vehicle Spell 2 (`vcast 2`), Vehicle Spell 3 (`vcast 3`), Vehicle Spell 4 (`vcast 4`), Vehicle Spell 5 (`vcast 5`), Vehicle Spell 6 (`vcast 6`) |
| 10 Profession | Stop Action (`stop`), Profession (window), Check Skills (`skills`), Purchase Gathering Tools (`buy tools`) |
| 11 Gear Up | Manage Inventory (window), Sell and Restock (`sell and restock`), Deposit to Guild Bank (`deposit guild bank`), Sync Hearthstone (`sync hearthstone`), Learn from Trainer (`trainer learn`), Train Riding (`train riding`), Loot Nearby (`add all loot`), Self Buffs (not built yet) (`self buffs`), Manage Auto-Behaviors (window), Initialize ClassBots (`.playerbot bot init=auto *`) |
| 12 Behavior | Bot Strategy Editor (window), Bot Cast Spells (window), Check Role (`role`), Reset AI (`reset botAI`), Reset Action (`reset`) |
| 13 Formation | Single Follow (`formation single close`), Phalanx (`formation line close`), Horizontal Line (`formation row close`), Half Circle (`formation near close`), Circle (`formation circle close`), Single File (`formation queue close`), Arrow (`formation arrow close`), Ranks (`formation ranks close`), Split (`formation split close`), Distance (`formation close` or `formation wide`; every formation button sends the distance with its name) |
| 14 Mount | Auto Mount (`set mount auto`), Ground Mount (`set mount ground`), Flying Mount (`set mount flying`), Travel Form (`set mount form`), On Foot (`set mount foot`) |
| 15 Grouping | Set Group Online (`.playerbot bot add *`), Set Group Offline (`.playerbot bot remove *`), Invite ClassBots (window), Invite Altbots (window) |
| 16 Admin | Teleport to Player (GM) (`.appear`), Reset Talents (GM) (`.reset talents`), Inspect Behavior (GM) (`.autoalt bot`), Show All Icons (window) |

Profession window (`UnBot/Profession.lua`): two settings at the top. Train levels a profession (`train <profession>`); the gathering professions, Lockpicking, and Opening are grey there. Ply uses it: Herbalism and Mining gather (`harvest`, which takes herbs, ore, and skins alike), Fishing fishes (`fish`), and the buttons marked WIP are not built yet and send nothing: Craft, Enchant, Disenchant, Combine, Prospect, Mill, Smelt, Pick Locks, and Open All. The buttons go to the targeted bot, or to the group.

Inventory window (`UnBot/Inventory.lua`, Manage Inventory): the targeted bot's worn gear, bags, and bank side by side, kept up to date by the server. Three modes, each explained in its tooltip: Normal (right-click equips, opens, or uses), Sell (right-click marks a stack for the next Sell and Restock), and Destroy (right-click destroys a stack after a Yes/No). In every mode an item can be dragged, or picked up and dropped with left clicks, between gear slots, bags, and bank. Needs mod-tofubots-adjustments (`.tofubag`).

Manage Auto-Behaviors window (`UnBot/AutoBehaviors.lua`): what the bots do by themselves, one row each, for the targeted bot or for the group. Most rows are on or off (Train Riding starts off). Equip Better Items has four settings (Off, Soulbound, + Traded, Anything) and Roll for Loot three (Upgrades, Greedy, Unneeding); each click moves to the next.

Movement (Follow, Stay, Guard) and stance (Defensive, Aggressive, Pacifist, Passive) are separate, like pet controls: the buttons send only the strategy changes of their own family instead of the stock `follow`, `stay`, `flee`, and `grind` shortcuts, which change both. An Order runs over both until it is done.

Strategy editor (Bot Strategy Editor button): a larger window (600 by 480) with one-line rows (long titles end in "..."; the tooltip has the full text), only the strategies registered for the bot's class in the Tofu playerbots fork (names checked against `wow-tofuworld-playerbots`; upstream names the fork no longer has were dropped, and `conserve mana` became `save mana`), death knight rotations, a Dailies (Tofu) row for every class, and Gathering: Defensive and Gathering: Aggressive (Tofu) rows for paladins. Dailies is toggled with the `dailies` whisper, and the server picks the mode for the bot's class and spec; it reads as on when any of the bot's strategies starts with `dailies `, and while a Frost or Unholy death knight runs it, the strategies it runs itself (Blood, Frost, Frost AoE, Unholy, Unholy AoE, Tank, Tank Assist, DPS Assist) are grey and refuse clicks. A Gathering row whispers `gathering defensive` or `gathering aggressive`, or `gathering off` when that mode is on; the server keeps one mode at a time and turns Dailies off when Gathering goes on (and the reverse). While Gathering is on, the paladin aura rows (Devotion Aura, Speed, the resistance auras) and Looting are grey, because Gathering picks the aura itself and never loots.

Closing the bar (its close button, or `/unbot` while it is open) is remembered per character: the bar stays hidden at later logins until you type `/unbot` again (saved variable `UnBotCharConfig`). Without the launcher, install by hand: replace the `UnBot` folder in `Interface/AddOns` with this repo's `UnBot` folder; `YssBossLoot` is unchanged.

## Installation

1. Place `UnBot` and `YssBossLoot` folders in your `Interface/AddOns/` directory
2. Restart World of Warcraft
3. Enable the addon in your addon list

## Features

- **Complete English Interface**: All text elements fully translated to English
- **Bot Command Interface**: Intuitive interface with tooltips for all bot commands
- **Equipment Management**: Easy equipment viewing and management for bots
- **AI Strategy Editor**: Detailed combat and non-combat strategy configuration
- **Quest & Status Viewing**: Monitor bot quests, experience, and inventory
- **Formation Control**: Multiple formation patterns for party management
- **Multi-Bot Support**: Supports random bots, account bots, and NPC bots

## Interface Preview

**Main Bot Control Panel:**
![](docs/display.png)

**Add Specific Class Bots:**
![](docs/addclass.png)

## Bot Commands

The plugin provides access to 90 different bot commands organized in categories:

### Basic Commands
- **Initialize**: Reset and configure bots for your level
- **Summon**: Teleport bots to your location
- **Follow/Flee**: Movement control and positioning
- **Attack**: Target acquisition and combat initiation

### Management Commands
- **Equipment**: View and manage bot inventories
- **Talents**: Reset and configure bot talent trees
- **Strategy**: Access detailed AI strategy editor
- **Status**: View bot statistics and information

### Advanced Features
- **Formations**: Multiple tactical formations (arrow, circle, shield, etc.)
- **Class-specific**: Druid forms, Paladin auras and blessings
- **Utility**: Friends management, ready checks, grinding automation

## Compatibility

- **Client**: World of Warcraft 3.3.5a (Wrath of the Lich King)
- **Server**: AzerothCore with bot modules enabled
- **Language**: English (fully localized)
- **Bot Types**: Random bots, account bots, NPC bots

## Troubleshooting

If you encounter display issues with garbled characters ("?" or overlapping text), ensure you have the English client selected. All Chinese characters have been completely removed from the plugin.

## Contributing

This plugin is a localized version of the original UnBot addon. All Chinese text has been professionally translated to provide a seamless English experience for WoW players.

## Version History

- **v0.4**: Complete English localization implementation
- **Previous versions**: Chinese-only interface

---

*Note: This plugin requires the YssBossLoot addon to function properly.*