# Changelog

## 1.11.0

- **Loot helper:** when someone in your group loots gear they can trade, a chat line says who it's an upgrade for and by how much: *Ironhide looted [Fervent Signet] (Ring, 678), they can trade it. Upgrade for: Barkheal +13 (BiS), Frostbolt +6.* It only counts players whose spec can use the item, and compares against the gear each player had when they were last checked. Loot that's an upgrade for the person who got it can't be traded, so it stays quiet then. Only you see it, nothing is posted.
- **BiS from Recommended Stats:** with Recommended Stats installed, the loot helper also marks an item that's on a player's BiS list for their spec (or the second choice), for raids or Mythic+ depending on where you are.
- **Gear by slot is shared:** group members on 1.11 send their item level per slot, and anyone one of you inspects is shared the same way, so the loot helper knows more of the group. `/ilvlcheck loot` lists the tradeable upgrades seen this session, `loot test` shows an example line and `loot off` turns it off.
- **Key check:** each player's highest timed key this season is compared with the key you're running. Strong specs get more room and weaker specs less, based on how high the top Warcraft Logs players of each spec time their keys this season. When it looks like a stretch, *key stretch* shows after their score. Hover their name for the details. It's never posted to chat.

## 1.10.0

- **Look up a player's runs:** `/ilvlcheck runs Name` lists every key you remember running with them, newest first, and how many were timed. The realm is optional.
- **Runs by dungeon:** `/ilvlcheck runs dungeons` shows each dungeon's runs, how many were timed and your highest timed key there.
- **12.1.5 dropped:** patch 12.1.7 is live, so the addon no longer lists 12.1.5 as a supported version.

## 1.9.0

- **WoW Forever:** the ready check window now works on WoW Forever, ready for its raids. It checks Forever's own buffs (Mark of the Wild, Power Word: Fortitude, Arcane Intellect, Battle Shout and the paladin Blessings, raid-wide versions included), Well Fed, a flask or elixir and your weapon oil or stone, and flags missing enchants on the neck, back, chest, wrists, hands, feet and weapons (a shield too). The group bar shows interrupts, dispels, battle res and Bloodlust from Forever's classes. Mythic+ scores and keys are hidden there. Raid mode works for 10, 20 and 40 players.
- Ready for patch 12.1.7.

## 1.8.0

- **Shared durability:** group members who run Party iLvl Check now send their durability, so you see theirs as well as your own. It shows in the gear check tooltip ("Durability: 87%"), and anyone under 20% gets a repair icon on the ready check window, so you can ask them to repair before the pull. It's sent on a ready check and when it changes by 10 points or drops under 50% or 20%. Players on older versions just don't show it.

## 1.7.1

- **Update checks in addon managers:** the addon now carries its CurseForge project ID, so addon managers that read it can match it to CurseForge and tell you when an update is out.

## 1.7.0

- **Ran with before:** every Mythic+ key you finish is remembered, so you can see who you've run with and how it went. A player's row in the window shows *2 timed, 1 over*, and when you list a key, applicants you know show *ran 3x*, with the split and the last date in their tooltip.
- **You choose how much:** it keeps your latest 1000 runs, on your own computer, and drops the oldest first. `/ilvlcheck runs` shows your latest runs, `runs min 10` only remembers keys from +10 up, `runs max 500` changes the limit and `runs clear` forgets everything.

## 1.6.0

- **A small window on the ready check:** when a ready check starts, a compact window pops up instead of the full one: one line per player with their ready check icon (ready, not ready or still waiting), item level (orange when under your minimum) and only what's missing, plus who's ready, your durability and any group utility nobody brings. Click it for the full window.
- **It gets out of the way:** it fades out a few seconds after the ready check ends. A pull timer (`/pull`, `/countdown`, or an addon's pull timer) hides it at once, and it stays away for the pull and the fight.
- **Put it where you like:** drag it anywhere, and it stays there. The **Test Mini** button in the full window (or `/ilvlcheck mini`) shows it so you can place it, `/ilvlcheck mini reset` puts it back.
- **Raids:** off by default. `/ilvlcheck raidpopup on` turns it on, and a raid lists only the people who aren't ready or are missing something.
- **The full window** shows the ready check icons too, and its top line counts who's ready.
- **Prefer the old way?** `/ilvlcheck popup dungeon` opens the full window entering a dungeon again, `popup both` does both and `popup off` leaves it to you. `/ilvlcheck popup` says which is on.
- **Your durability:** shown at the top of both windows, your gear's average, green, amber under 50% and red under 20%. The game only shares durability for your own character.
- **Augment runes:** a new icon in the buff strip shows who has an augment rune active. Not many people use them, so a missing rune shows grey, never red.
- **Test M+ and Test Raid** give the made-up players ready check icons too, so you can see how both windows look.

## 1.5.0

- **Faster with friends:** when others in your group also run Party iLvl Check, they send you their own item level, spec, tier pieces and enchant and gem check straight away, so they don't need inspecting at all. Anyone one of you inspects is shared with the rest, so in a raid the group splits the inspecting instead of everyone inspecting all twenty. Hover a player's gear icon to see where their data came from.
- Shared data is only used for people in your group, nobody can send data for someone else, and your own inspect results are never replaced. Nothing is sent during boss encounters or Mythic+ runs.
- **See who has it:** a small Party iLvl Check icon follows the names of everyone in your group who has the addon (and yours), and the top of the window says how many of you have it.
- The window is a little wider, so the item level on the right has room. Name, score and spec no longer run under the buff icons; the best run in this dungeon now sits on the spec line.
- **Well Fed fixed:** food buffs now count whatever they're called, including *Hearty Well Fed* and plain *Well Fed*.
- **Test M+ and Test Raid:** Test Mode is now two buttons that work like radio buttons. *Test M+* shows a made-up five-player group and *Test Raid* a made-up raid in raid mode. Click the ticked one again to leave test mode.
- **Resizable window:** drag the grip in the bottom-right corner to make the window smaller or bigger (50% to 200%), or type `/ilvlcheck scale 0.8`. `/ilvlcheck scale reset` brings back the normal size. The size is remembered.

## 1.4.1

- **Scans don't get stuck in raids:** people standing right next to you could stay on "Scanning..." or "Not inspectable". A roster change (someone joining, zoning or being moved) started the whole scan again, so the people at the end of the list were never reached. Now people already scanned keep their result and only the rest are scanned.
- **Failed inspects are tried again:** when the game doesn't answer (often because another addon inspected someone at the same time) or their gear hasn't loaded yet, Party iLvl Check tries again a moment later, up to 3 times, and then every 20 seconds while the window is open.
- Scanning no longer empties Blizzard's inspect window when you have it open.

## 1.4.0

- **Their best run in this dungeon:** each row shows the player's best key in the dungeon you're in, green when timed, orange when over time, or "none here". Outside a dungeon it uses your own keystone's dungeon, named at the top of the window.
- **Group utility bar:** interrupts, magic, curse, poison and disease dispels, battle res and Bloodlust for the whole group at a glance. Hover an icon for who brings it.
- **Everyone's keys:** the group bar counts the keystones in your group; hover for each player's key. Your own always shows; other players' show when an addon that shares keys (like BigWigs) is installed.
- **Tier set count** in the gear icon's tooltip.
- **Post button:** a short summary of the group check to party or instance chat (`/ilvlcheck post` works too).
- **Raid mode:** in a raid group the window lists everyone as compact rows in a scrolling list, with item level, spec, the buff and gear icons and the group utility bar. Open it with `/ilvlcheck` or the minimap button; it doesn't pop up by itself in raids. `/ilvlcheck testraid` shows a made-up raid.
- **Group finder applicants:** when you list a Mythic+ key, each applicant's row shows their best run in your dungeon, and their item level turns orange when it's under your Min iLvl.

## 1.3.0

- **Enchant and gem check:** a new icon in each player's strip flags missing enchants and empty sockets. Hover it to see which slots.
- **Out of range players are checked again** automatically once they come close.
- **Weapon oil check** for your own weapon. Other players' weapon oils aren't shared by the game, so their slot stays blank.

## 1.2.0

- Raid buff, food and flask checks per player.
- *Hearty* (the reduced buff from someone else's feast) counts as Well Fed.
- Minimum item level with raid warning alerts, summary tiles, Scan iLvl chat output, Test Mode and a minimap button.
