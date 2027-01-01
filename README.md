# Chest Finder

A mod for [Dungeon Rampage Haxe](https://github.com/Tutez64/Dungeon-Rampage-Haxe) that searches a dungeon for the chests you want.

<!-- drh:show -->
Pick your chests, press **Find Chests**, and the mod restarts the dungeon until floor 1 holds them. Then the run is yours to play.

- **Find Chests button:** open a dungeon on the world map; the button sits next to Battle. The mod enters a private run, reads the chests and restarts until they match. The normal Battle button never restarts anything.
- **Choose your chests:** Royal, Small, Rare, Uncommon or Common. Add a second chest, or leave it on **Disabled**. Picking the same chest twice asks for two of them.
- **Two-floor dungeons:** only floor 1 is searched. With two chests selected, the mod asks first: **Accept** stops on a run with one of them, **Cancel** does nothing.
- **Skip co-op chests** (on by default): chests in rooms where two or more players must hold pressure plates do not count.
- **Auto restart** (default off): after a found run, once no chest is left on the results screen and its windows are closed, the mod searches again. **Restart after** sets the wait, from 0 to 30 seconds (default 6).
- **Stop at any time:** press the on-screen **STOP** button or **F2**. The key can be changed in Settings > Controls.

Settings are in Settings > Mods.

**Good to know**

- A search makes at most 30 tries, then stops. Press **Find Chests** again to go on.
- At least 5 seconds pass between entering two runs, so a search is never faster than restarting by hand.
- Boss dungeons have a fixed reward, so they have no Find Chests button.
- Legendary chests cannot be searched.
- The search enters and leaves runs on the game servers automatically. Use it at your own risk.

**Based on another mod**

The restart method is adapted from [Auto Dungeon / Loot Manager](https://github.com/Drandoxy/DRH-Mod-Auto-Dungeon-Loot-Manager). Chest Finder does not replace it. The two have not been tested together: if you enable both, turn off its **Auto Next / Restart** while using Auto restart here.
<!-- /drh:show -->

## Settings

| Option | Default | What it does |
| --- | --- | --- |
| Auto restart | Off | Searches again after you finish a found run. |
| Restart after | 6 seconds | How long Auto restart waits: 0 to 30 seconds. |
| First chest | Royal | The chest to search for. |
| Second chest | Disabled | A second chest to search for. |
| Skip co-op chests | On | Ignores chests behind plates that need more than one player. |

## Compatibility

DRH 21 and Mod API 1.8 or a compatible later 1.x. This mod uses game internals (`extends`) and can need updates after a game change.

The following have not been tested together with Chest Finder:

- [Auto Dungeon / Loot Manager](https://github.com/Drandoxy/DRH-Mod-Auto-Dungeon-Loot-Manager): both can act on the results screen. Turn off its **Auto Next / Restart** while you use this mod's Auto restart.
- [Party Auto Join](https://github.com/Drandoxy/DRH-Mod-Party-Auto-Join): pause it while searching, since joining a leader stops the search.

## License and credits

Licensed under GPL-3.0; see [LICENSE](LICENSE).

The restart method comes from [Auto Dungeon / Loot Manager](https://github.com/Drandoxy/DRH-Mod-Auto-Dungeon-Loot-Manager) by Drandox, with Danny and iClawSuit (MIT). The MIT notice is kept in the source files that use it.
