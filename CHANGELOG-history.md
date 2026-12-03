# Free Data Bars — changelog

Newest first. Each release's notes come from `CHANGELOG.md` at the time it was published.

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
