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

This fork (`cdenq/wow-tofuworld-unbot`, branch `tofu`) reorganizes the bar into named slots, adds buttons for the bot commands of the Tofu Worldview server's `mod-tofubots-adjustments` module, and reworks the strategy editor. The Tofu commands work only on that server, and only for your own altbots, addclass bots, and grouped autonomous alts (random bots ignore them). Every button's tooltip has, top to bottom: its name, its family if it has one (Stance, Movement, Formation, or Overriding Command), how to target, what it does, details in grey, and the clicks. Shipped to Tofu Worldview players in the launcher's addon pack.

Every slot and button is defined once, in `UnBot/Commands.lua` (`UnBotSlots`, `UnBotCommands`); `UnBot.lua` builds the bar from it. Left click on a slot runs its quick command; right click opens its menu (flyout), where right click on a button makes it the slot's quick command (saved per account by slot name). Each slot has a keybind (Key Bindings, UnBot Controller Bar, "Slot n: name").

"Targeted bot, or group" buttons: with one of your bots targeted they whisper only that bot; with no target (or a target that is not one of your bots) they go to party chat, which reaches every bot of yours in the group, party or raid. Set Group Online, Set Group Offline, and Initialize Group work the same way through the server's `.playerbot bot` commands said in /say: the targeted bot by name, or `*` for every member of your group. An offline bot stays in your party or raid, so you can target it from its frame.

| Slot | Buttons |
|---|---|
| 1 Travel | Summon (`summon`), Revive at Body (`reclaim`), Release Spirit (`release`) |
| 2 Stance | Defensive (`co -passive,-pacifist`, `nc -passive,-pacifist,-grind`), Aggressive (the same with `+grind`) |
| 3 Passive | Pacifist (`co +pacifist,-passive`, `nc +pacifist,-passive,-grind`), Passive (`co +passive,-pacifist`, `nc +passive,-pacifist,-grind`) |
| 4 Follow | Follow (`nc +follow,-stay,-hold ground`, `co -stay,-hold ground`) |
| 5 Stay | Full Stay (`nc +stay,-follow,-hold ground`, `co +stay,-follow,-hold ground`), Hold Ground (`nc +hold ground,-follow,-stay`, `co +hold ground,-stay,-follow`) |
| 6 Attack | Group, Tanks, DPS, Healers, Melee, or Ranged Attack Target (`attack`, `@tank attack`, ...), Group Mark (`mark`), Group Tag (`tag`) |
| 7 Quests | Sync Quests (`qsync`), Wipe Quests (`qhard` to the targeted bot, `qhard all` to the group, after a Yes/No popup), Talk to Quest Giver (`qnpc`), Use Quest Item on Target (`qitem`), Choose Quest Item (window) |
| 8 Vehicle | Get On Vehicle (`ride`), Leave Vehicle, Repeat Vehicle Spells (`vcast ?`), Vehicle Spells Window, Vehicle Spell 1 to 6 (`vcast 1` to `vcast 6`) |
| 9 Professions | Fish (`fish train`), Gather (`harvest`), Stop Profession (`stop profession`), Check Skills (`skills`), Purchase Gathering Tools (`buy tools`), Train Riding (`train riding`, which also buys the mounts), Train Alchemy, Blacksmithing, Enchanting, Engineering, Inscription, Jewelcrafting, Leatherworking, Tailoring, Cooking, and First Aid (`train <profession>`) |
| 10 Inventory | Inventory, Equipment, Equip, Use, Sell, Destroy windows, Drink, Loot Nearby, Initialize Group |
| 11 Behavior | Strategy Editor, Cast Spells, Stats, Learn from Trainer, Reset AI, Reset Action, Reset Talents (GM), Naxxramas Tactics |
| 12 Formation | the nine formations, Distance (`formation close` or `formation wide`; every formation button sends the distance with its name), and Show Formation |
| 13 Grouping | Set Group Online, Set Group Offline, Invite ClassBot, Invite Altbots |
| 14 Admin | Teleport to Player (GM), Show All Icons |

Movement (Follow, Full Stay, Hold Ground) and stance (Defensive, Aggressive, Pacifist, Passive) are separate, like pet controls: the buttons send only the strategy changes of their own family instead of the stock `follow`, `stay`, `flee`, and `grind` shortcuts, which change both. An Overriding Command runs over both until it is done.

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