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

This fork (`cdenq/wow-tofuworld-unbot`, branch `tofu`) adds buttons for the bot commands of the Tofu Worldview server's `mod-tofubots-adjustments` module and reworks the strategy editor. The Tofu commands work only on that server, and only for your own altbots, addclass bots, and grouped autonomous alts (random bots ignore them). Every button's tooltip says how to use it. Shipped to Tofu Worldview players in the launcher's addon pack.

"Targeted bot, or party" buttons: with one of your party's bots targeted they whisper only that bot; with nothing (or a non-bot) targeted they go to party chat, so every bot of yours in your party (your subgroup in a raid) acts.

Vehicle menu (group 11):

| Button | Sends | To |
|---|---|---|
| Get On Vehicle | `ride` | targeted bot, or party. A targeted vehicle or NPC is what the bots get on; a targeted bot (or no target) gets on the vehicle nearest to it |
| Leave Vehicle | `leave vehicle` | targeted bot, or party |
| Repeat Vehicle Spells | `vcast ?` | targeted bot, or party; bots whisper `Vehicle spells (<vehicle>): 1 <link> ...` (they also do this on their own when they get in) |
| Vehicle Spells Window | `vcast ?`, then `vcast <spell ID>` | the targeted bot: a window of its vehicle spells as icons; a click casts that spell on your current target |
| Vehicle Spell 1 to 6 | `vcast 1` to `vcast 6` | party; cast on your target |

Quest menu (group 8, after Quest Status):

| Button | Sends | To |
|---|---|---|
| Sync Quests | `qsync` | targeted bot, or party; either way a read-only check of all your bots: for each of your quests a bot lacks, the Playerbots channel names the step it needs (an earlier chain quest to turn in or finish, or its giver and zone), then how many bots match your quest log |
| Use Quest Item on Target | `qitem` | party; with a target, each bot picks the quest item that fits it; with no target, the bots find what their quest items are for within 8 yards of you and all use the same one |
| Choose Quest Item | `qitem ?`, then `qitem <link>` | the targeted bot: a window of its usable quest items; a click uses that item on your current target |
| Quest Giver | `qnpc` | party (every bot of yours in the group or raid), with the quest giver targeted: each bot walks to it, turns in what it has finished there, and picks up there the quests you have or have turned in; refuses with no target |

Strategy editor (Bot Strategy Editor button): a larger window (600 by 480) with one-line rows (long titles end in "..."; the tooltip has the full text), only the strategies registered for the bot's class in the Tofu playerbots fork (names checked against `wow-tofuworld-playerbots`; upstream names the fork no longer has were dropped, and `conserve mana` became `save mana`), death knight rotations, a Dailies (Tofu) row for every class, and Gathering: Defensive and Gathering: Aggressive (Tofu) rows for paladins. Dailies is toggled with the `dailies` whisper, and the server picks the mode for the bot's class and spec; it reads as on when any of the bot's strategies starts with `dailies `, and while a Frost or Unholy death knight runs it, the strategies it runs itself (Blood, Frost, Frost AoE, Unholy, Unholy AoE, Tank, Tank Assist, DPS Assist) are grey and refuse clicks. A Gathering row whispers `gathering defensive` or `gathering aggressive`, or `gathering off` when that mode is on; the server keeps one mode at a time and turns Dailies off when Gathering goes on (and the reverse). While Gathering is on, the paladin aura rows (Devotion Aura, Speed, the resistance auras) and Looting are grey, because Gathering picks the aura itself and never loots.

Closing the bar (its close button, or `/unbot` while it is open) is remembered per character: the bar stays hidden at later logins until you type `/unbot` again (saved variable `UnBotCharConfig`). The Tofu buttons' group has its own keybind (Key Bindings, UnBot Controller Bar, Bot Command ActionButton 11). Without the launcher, install by hand: replace the `UnBot` folder in `Interface/AddOns` with this repo's `UnBot` folder; `YssBossLoot` is unchanged.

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