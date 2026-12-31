# Free Data Bars — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

## Free Data Bars 0.6.1

- **New icon**: the whole Free suite has new icons, one object per addon in the same colours, easier to tell apart in the AddOns list and in Free Hub.

## Free Data Bars 0.6.0

- **Free UI layout**: a new "Free UI" profile starts with the Free Hub button in the bar.
- **Drop-down lists in Free Hub**: clicking a line of an open list works again.

## Free Data Bars 0.5.0

- **XP bar in segments**: blue for the XP you have, purple for how far your rested XP reaches, green for the finished quests you still have to hand in. The tooltip gives each figure in its colour.
- The green segment can be switched off, and the former colours are still there (Game › XP bar). Bars that used "Blue when rested", the former default, move to the segments once.
- New text preset "Quests to hand in and rested", and {quests} / {questsPct} for your own text.
- **Narrower options**: rows, tabs and the side list are tighter, so the options fit in a much smaller Free Hub window.

## Free Data Bars 0.4.1

- **Audit fixes**: hidden Blizzard frames lose the mouse at once, even in combat, when they are not protected; durability reacts to the alert event and once more a second later; a friend that cannot be read is skipped instead of raising an error.

## Free Data Bars 0.4.0

- **Lighter bar**: the bar repaints on game events and timers instead of every frame.

## Free Data Bars 0.3.2

- **Profiles under your full name**: names have a space on this server and the game gave the first name only, so two characters with the same first name (Decard Exe, Decard Cainn) shared their profile. Each character is now known by its full name and takes over the profile it had (its own copy when it was its old personal profile).
- **Windows in combat**: the options window closes when a fight starts and opens again when it ends (open in a fight, it could not be closed and Escape only emptied it).
- **Unlock all**: this addon's move mode now also opens and closes with Free Hub's "Unlock all frames" button (or /free unlock, /free lock); its own unlock stays as before.

## Free Data Bars 0.3.1

- **Blocks page**: one row per block in the bar's order, with its icon, on / off, arrows to move it, and **what a click on it opens** (its usual window, nothing, bags, character, spellbook, talents, quest log, map, guild, Free Guild, friends, group finder, collections, achievements, shop, game menu, the game's menu buttons, stopwatch, Free Hub, reload).
- **Bar on the left or right edge**: a column of icons, each with its short value (free bag slots, gold, durability, FPS...); width and block height can be set.
- Top / bottom bar: blocks can show text, icon and text, or icon and short value.
- Tooltips say what your own click does.
- **XP bar text presets**: percent, values, to the next level, rested, XP per hour and time to level, everything, or your own text with {tokens} (Game › XP bar).
- **XP per hour** on the bar and in its tooltip (XP of the session, level-ups included); right-click the bar to count again.
- XP bar colour: purple, blue while you have rested XP, or red to green with your progress.
- Fix: the Menu block's micro menu could not be clicked on some buttons (Shop, Legacy...): the hidden bag bar, invisible, still caught the mouse over them. `/fdb menu` prints what the game says about each button.
- The Bags block opens Free Bags directly (it could open and close in the same click).

## Free Data Bars 0.3.0

- **Options window**: a side list (blocks, place and size, plugins, game bars, XP bar, profiles), one column, every control aligned.
- **Menu**: a click shows the game's own micro menu above the bar (it hides again when the mouse leaves). The list of 0.3 opened the game's windows from addon code: the character window then failed on secret values, and the Adventure Guide entry did nothing.
- Durability and Friends open the game's windows through the game's own buttons (no more "execution tainted by FreeDataBars" errors).
- Profiles: a character whose realm the game never gives (seen on this server) keeps its own profile; the Free UI layout could land on a profile shared by such characters.
- **Thin XP bar** of its own at the top of the screen (rested part, reputation at the top level), width and height in the "Game bars" tab.
- Free UI can put the data bar and the XP bar in their places in one go.
- **The game's own bars hidden**: XP and reputation bars, micro menu and bag bar (each can be shown again: "Game bars" tab). Free Data Bars already shows the same information.
- **Menu** block: opens the character, spellbook, talents, quests, guild, group finder and game menu windows (what the micro menu did).
- A block added in a new version now goes into existing profiles at its place (lists are no longer merged item by item).

## Free Data Bars 0.2.0

- **Repair cost** in the durability tooltip (equipped items, when the game gives the price).

## Free Data Bars 0.1.0

First version.

- A thin bar at the bottom (or top) of the screen, or anywhere you drag it (`/fdb unlock`).
- Blocks, each can be turned off: **gold** (with every character's gold and this session's gold per hour on hover), **durability** (lowest item, colour-coded; per slot on hover), **bag space**, **ammo** (or soul shards for warlocks), **XP** with rested bonus (or your watched reputation at max level), **guild online** (who and where on hover), **friends online**, **location** with coordinates, **FPS**, **latency**, **clock** (realm time on hover).
- Clicks open the matching window: bags, character, guild (Free Guild when installed), friends, map, stopwatch.
- **LibDataBroker plugins** from other addons can be added at the end of the bar.
- Width, height, font size and background opacity are yours to set. Options in Free Hub (or `/fdb`), per-character profiles.

## Free Data Bars 0.3.1

- **Blocks page**: one row per block in the bar's order, with its icon, on / off, arrows to move it, and **what a click on it opens** (its usual window, nothing, bags, character, spellbook, talents, quest log, map, guild, Free Guild, friends, group finder, collections, achievements, shop, game menu, the game's menu buttons, stopwatch, Free Hub, reload).
- **Bar on the left or right edge**: a column of icons, each with its short value (free bag slots, gold, durability, FPS...); width and block height can be set.
- Top / bottom bar: blocks can show text, icon and text, or icon and short value.
- Tooltips say what your own click does.
- **XP bar text presets**: percent, values, to the next level, rested, XP per hour and time to level, everything, or your own text with {tokens} (Game › XP bar).
- **XP per hour** on the bar and in its tooltip (XP of the session, level-ups included); right-click the bar to count again.
- XP bar colour: purple, blue while you have rested XP, or red to green with your progress.
- Fix: the Menu block's micro menu could not be clicked on some buttons (Shop, Legacy...): the hidden bag bar, invisible, still caught the mouse over them. `/fdb menu` prints what the game says about each button.
- The Bags block opens Free Bags directly (it could open and close in the same click).

## Free Data Bars 0.3.0

- **Options window**: a side list (blocks, place and size, plugins, game bars, XP bar, profiles), one column, every control aligned.
- **Menu**: a click shows the game's own micro menu above the bar (it hides again when the mouse leaves). The list of 0.3 opened the game's windows from addon code: the character window then failed on secret values, and the Adventure Guide entry did nothing.
- Durability and Friends open the game's windows through the game's own buttons (no more "execution tainted by FreeDataBars" errors).
- Profiles: a character whose realm the game never gives (seen on this server) keeps its own profile; the Free UI layout could land on a profile shared by such characters.
- **Thin XP bar** of its own at the top of the screen (rested part, reputation at the top level), width and height in the "Game bars" tab.
- Free UI can put the data bar and the XP bar in their places in one go.
- **The game's own bars hidden**: XP and reputation bars, micro menu and bag bar (each can be shown again: "Game bars" tab). Free Data Bars already shows the same information.
- **Menu** block: opens the character, spellbook, talents, quests, guild, group finder and game menu windows (what the micro menu did).
- A block added in a new version now goes into existing profiles at its place (lists are no longer merged item by item).
