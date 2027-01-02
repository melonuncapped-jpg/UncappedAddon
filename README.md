# Uncapped Addon

The guild addon of **Uncapped** (World of Warcraft: Forever).

**This is a test version.** It works by itself, there is nothing to press. Type `/uncapped` to see everything it knows.

> **Still in testing.** We are building this right now, so updates come very often, sometimes several a day. You don't have to get every single one, but the newest one has the latest fixes.

## Only get it from here

- **[CurseForge](https://www.curseforge.com/wow/addons/uncapped)** or the **[Releases](https://github.com/melonuncapped-jpg/UncappedAddon/releases)** on this page. Nowhere else.
- Don't install a copy that somebody sends you in Discord, in a whisper or on another website, even if you know them. It could be old, or changed.
- It is only ever a zip with a folder inside. There is no installer and no .exe, and it never asks for your password.

## Install

**Windows**

1. Close the game.
2. Download the newest `UncappedAddon-...-forever.zip` from [Releases](https://github.com/melonuncapped-jpg/UncappedAddon/releases).
3. Unzip it. You get a folder named `UncappedAddon`.
4. Put that folder in `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns`.
5. Start the game and type `/uncapped`.

**Mac**

1. Close the game.
2. Download the newest `UncappedAddon-...-forever.zip` from [Releases](https://github.com/melonuncapped-jpg/UncappedAddon/releases). It is the same file as for Windows.
3. Unzip it (Safari may do that by itself). You get a folder named `UncappedAddon`.
4. In Finder, open **Applications → World of Warcraft → `_forever_` → Interface → AddOns** and put the folder in there.
5. Start the game and type `/uncapped`.

**Doesn't show up in the game?**

- The folder has to be named exactly `UncappedAddon`, not `UncappedAddon 2` or `UncappedAddon-0.18.2-forever`.
- `UncappedAddon.toc` has to be directly inside it, not in a second folder.
- It has to be in `_forever_`, not `_retail_` or `_classic_`.
- No `AddOns` folder? Make one inside `Interface`.

**With WowUp:** choose WoW Forever → Get Addons → Install from URL, and paste `https://github.com/melonuncapped-jpg/UncappedAddon`. While this is a test version, set the addon's channel to Beta.

## What it does

- **All guild raids in game:** officers copy the published raids from uncapped.win into the search box, the addon passes them on. Search them by item, boss, raid or raider.
- **Search:** who can make an item or do an enchant, what it needs, if buying it is cheaper than crafting it, the BiS list, people, bosses and loot.
- **Copy a raid for the website:** officers open Past raids, Copy to the website, and copy all the missing ones at once. For a single one open the raid, press Copy for the website, and paste it on uncapped.win (Loot Log, Add a raid). It holds bosses, who was there and the loot, nothing else.
- **Minimap button:** click to open the window, drag to move it. Hide it in Settings.
- **Raids:** saves bosses, pulls, who was in the raid, drops, and who each item was handed to (trades and disenchants).
  Your file also keeps /roll results, greens and blues, and the loot method. Those are not shared in game.
- **Raiders for the website:** the same officers' copy also has the guild members at level 60: class, rank, addon version, spec, item level and professions. Never who is online or when, never alts. On uncapped.win everybody sees who has the addon, officers see a spec that doesn't match the roster.
- **Dungeons** (My runs): saves the same: bosses, loot, rolls and who was in the group. This stays on your PC. It is never shared in game, and the website doesn't read it (only practice runs, and those are guild groups).
- **Do I have it?** The addon looks in your gear, bags and bank for items on the BiS list, and tells you on the item and in your BiS list. Apart from raid loot (next point) and the three attunement items, if you say yes to that, none of this is shared: not with the guild, not with officers, not with the website. For the bank it remembers the rare and better items from your last visit, on your PC.
- **Command center** (officers and raid leaders only): most of the raid numbers are in our public Warcraft Logs too, one raid at a time. Officers see them added up over many raids, for everybody, next to flasks, attendance and loot. The logs alone don't show it like that. In there: loot and win limits, where raid loot went afterwards, attendance of the last 10 weeks, who is often at the bottom in damage, healing or parses, who dies a lot, who often has no flask, and the disenchants. It needs several raids, one bad night never shows. All of it is put together from the things on this page.
- **What officers see about me:** Overview, My raid check. The same page officers open about you: parses, deaths, flask and food with the pulls where something was missing, attendance with excused misses, and your raid loot. Other raiders can't open it.
- **Bring the logs in:** officers and whoever led the raid get one pop-up a day after a guild raid, until its parses are in the addon, with the three steps. It is off together with Raid alerts in Settings.
- **For disenchant:** when an officer or the raid leader marks a raid drop for disenchant, or confirms who keeps it, the raid's copies hear which item and who holds it. After the raid it goes to the guild's copies instead. For disenchant doesn't count as a win for that person.
- **Raid loot:** we track where raid loot and raid materials go, openly, to keep it fair for everyone: who won it, and if it was traded, sold to a vendor or disenchanted later. Only items that dropped in our own guild raids, nothing you win in a pug and nothing else from your bags. You see your own list in Overview. Officers and raid leaders see everyone's, and who came to our raids.
- **People you ran with** (People I ran with): the names of everyone in your dungeons. You can mark them cool, avoid or ninja looter and write a note, and you get a line in your own chat when you group with them again. Only on your PC, nobody else can see it.
- **Runs:** every raid under Past raids, your own dungeons under My runs. Click one to see all of it: each boss with its loot, rolls and who has the item now, the group in class colors, damage and healing. Point at an item for its tooltip, shift-click to link it.
- **Your numbers:** damage, healing and deaths per boss from the game's own meter. Guild raids are shared with guild members who have this addon, dungeons stay on your PC.
- **Who plays what** (Current raid, officers and the raid leader): the talent points of everybody in a guild raid. People with the addon share theirs, the others are looked at like with Inspect. That stays on the PC until logout. It's only there to notice a wrong spec on the roster, it never changes who gets loot.
- **Sharing:** your class, spec, talent points per tree, level, gear, enchants, professions, the recipes you know and what they need, durability, raid lockouts, dungeon and raid boss kills, the weekly dungeon quest and what came out of your weekly satchels with their auction price that day go to guild members who have this addon. In a raid it also shares trades and disenchants of items that dropped in that raid. It also shows which addon version you have.
- **Joined and left** (Command center, officers only): who joined or left the guild and when, and who invited or removed them. It comes from the game's own guild log, the game's lines in chat and the guild list. It stays on the officer's PC and isn't sent or uploaded.
- **Guild list** (officers only): an officer's copy writes the guild list into its own file: name, rank, level, class, when somebody was last online, professions. It is for uncapped.win. No notes and no zones, and it isn't sent in game.
- **Soft reserves** (Home): the soft reserve list from uncapped.win. An officer pastes it once, everyone gets it. It also has the bonus for people who lost a reserved item before (+20 each time), the website counts that. Somebody reserved an item that isn't on their list? It counts as a Side grade: BiS and Strong always go first.
- **Points**: who has how much on which item, for everybody. On the item page, in tooltips and on the Soft reserves page. It comes with the raid times an officer pastes, and goes to the guild.
- **Best enchants** (My BiS): the best enchant for every slot of your spec, by SixtySim, and who in the guild can make it.
- **What I use up** (Overview): your potions, flasks, food and oils, how often you used them and what they cost at auction prices. Everything you use outside of raids stays on your PC, never sent. **Our raiders, Boss pulls and Right now** on the same page show what people used in the guild raids you were in, guests too: flasks and elixirs as everybody in the raid can see them, potions and runes from people with the addon, with today's auction price, the average per boss pull and per raid night. In the raid everybody can look up what anybody has on. Officers and the raid leader get it sorted, with who misses something on top. The same stands in our public Warcraft Logs. When a price is missing it asks the guild's copies for that item and fills it in later, marked with ~.
- **This is an alt** (Connect Discord / Links): who your raider is, so your alt isn't asked about Discord and soft reserves. Only on your PC, never sent.
- **Ask the search box**: type a question like "what is my best trinket" or "when is the next raid". The answer comes from what the addon knows already, nothing goes to the internet. If it doesn't know, "Ask the guild" writes your question in guild chat, only when you press it.
- **Repair line**: after a repair, one line in your own chat says what it cost and if you or the guild bank paid. It isn't saved or sent.
- **Your own missing buffs**: at a ready check in a guild raid a pop-up shows only you what you miss and who to ask. It isn't saved or sent. Settings turns it off.
- **Raid buffs** (Current raid, officers and the raid leader): who has Fortitude, Mark of the Wild, Intellect, Spirit and blessings on right now. Anybody in the raid can see that in the game too. It isn't saved.
- **Soft reserve test**: when soft reserves are tried out for a real raid, only officers' copies get that list. They see what would have been different. It changes nobody's place in line.
- **Flasks and food** (Home): who had a flask, elixirs and food on before each pull, in guild raids and practice runs. The addon looks between fights, because the game hides buffs in a fight. Officers see who had nothing, everyone else only their own line. What people did use is open to everybody who was in the raid (What I use up, Boss pulls). After a boss your copy also tells the raid which potions and runes you used and if your weapon had an oil or stone. It stays on the PCs in the raid, the website doesn't read it.
- **Finished guild raids** (bosses, who was there, loot, trades) go to guild members who have this addon.
- **Raiding right now:** while a guild raid is running, everyone else with the addon sees its progress: bosses down, wipes and the last pull. Sent after each pull, without names of who died or did what.
- **Bosses and your BiS:** every raid boss with its drops. BiS and Strong for your spec are marked, with what you already have and who reserved it.
- **Home:** the first page. Your next raid, more raids, what waits for you, what the guild did today, and who is online and where (the game's own guild list shows that to everybody in the guild too). When a guild raid runs it is on top, one click shows its page: bosses, wipes, what dropped and who has it. All of that comes from what the raid's copies share anyway.
- **Next raids:** when the next raids are and who signed up, from the guild's Raid-Helper sign-ups on uncapped.win. An officer pastes them once, everyone gets them. You get a pop-up 1 hour and 15 minutes before a raid you signed up for. You can turn it off in Settings.
- **Who a drop is BiS for:** when somebody in your raid opens a boss, everyone in that raid with the addon sees the drops and who in the group has them as BiS (or Strong) on uncapped.win. Only you see it, only in your own raid. It never says who won. You can turn it off in Settings.
- **Disenchants:** when you disenchant something that dropped in your guild raid, your raid's copies get what came out and your last Auctionator price for it. Officers and the raid leader see it on the Disenchants page. Crystals you already had are never shown. When an officer opens that page, copies with Auctionator also answer with the lowest and highest price of those few mats in the last 7 days.
- **Auction prices:** search an item or drag it into the search box. Everyone online with Auctionator answers with their last price for that one item, how old it is, and the lowest and highest of the last 7 days. Nobody gets your whole list. You can turn it off in Settings. It goes both ways: if you don't share yours, you only see your own scans.
- **Guild bank:** when an officer opens the guild bank, the addon reads the game's own bank log. Everyone in the guild sees what went in and what was taken out, repairs too (who, what, how many, and gold). Nothing is deleted, and officers copy it to an archive on uncapped.win that only logged-in raiders can see. Officers can write a short note on a line, like what the gold was for, and everyone sees it.
- **Spend the gold:** officers can compare what raid gold could buy for the raiders in their group. It uses the gear people already share and the guild's auction prices.
- **Soft reserves (beta test):** you pick them on uncapped.win. "Copy my picks for the addon" there gives your own copy a receipt. What you picked stays on your PC and never decides loot. Your guildmates only see that you're locked in and for which raid, not for what. The addon shows when soft reserves lock, and compares your receipt with the final list.
- **Score card:** when every boss is down, one page with the raid in short, the top three in damage and healing, and your own numbers. It never shows who was last.
- **Roll window (in testing):** the loot master can turn it on for a raid. Whoever is in line gets Roll and Pass. Your copy tells the raid that the window opened and if you pass, the roll is the game's own and only when you press it. The loot master's copy keeps who was asked, rolls and passes. The addon never hands an item over in a raid.
- **How often you beat a place:** one line in your own chat when you enter a dungeon or raid, and a list on the Overview. From the game's Statistics page, only for you. Settings turns the line off.
- **Pointless numbers:** hearths, falls, hugs and other totals from the game's Statistics page, plus steps, jumps, emotes and conjured waters traded away, counted by the addon. Guildmates with the addon see them under Settings, Statistics. You can stop sharing yours there.
- **PvP** (Members, PvP, or type "pvp"): your rank, who wants company for battlegrounds, world PvP or duels, today's kills and battlegrounds, and the weekly PvP quest. Shared with the guild: your PvP rank and when you reached it, today's honorable kills and the place with the most of them, today's battlegrounds and wins (also by battleground), which weekly PvP quest you're on, and which guildmates are in your group when you queue for a battleground or play one. The same button that stops the pointless numbers turns all of that off. "Want company?" is only shared when you press it, for two hours at most.
- **Attunement** (Members, Attunement, or type "attunement"): who can open Onyxia, UBRS and the prison in Barrow Deeps. Off until you say yes. Then guild members with this addon see if the Drakefire Amulet, the Seal of Ascension and the Brooch of the Wardens are with you, in your bank or neither. It looks for these three items only, nothing else in your bags is shared.
- **Cooldown ready:** a sound and a line in your own chat when a crafting cooldown of any of your characters on this account is ready. It knows them from opening your profession window. Only on your PC, never sent. Settings turns it off.
- **Test results:** what the game lets the addon read, for example the name of a creature you target or what killed you, and which pages open slowly. Mostly on officers' copies, only on your PC, never sent, and gone with every new version.
- **Sounds:** nearly all of them are the game's own, the addon only tells your game to play them. The two sound files in here, `confirm.ogg` and `cooldown_ready.ogg`, were made by us from plain tones. Settings has two switches: Menu sounds and Fun sounds. It remembers when some of them last played, only on your PC. When your raid kills The Wild King or Umbrinoth, or a very rare item drops, the guild's copies make a sound: they hear about boss kills and drops already, nothing new is sent.
- **Duel tournaments** (PvP side, Duels): anybody can host. The host sets name, best of 1 or 3 and a prize as text, others press "I'm in", the host can add people from outside the guild. The bracket goes to everybody in the guild with the addon. Winners come from the game's own duel line in chat, seen by whoever stands close. Shared: who plays, results, and for your own duels the time and the health you had left. The host can say no engineering, no potions or no bandages. When one of the two duelists uses something that isn't allowed, their copy tells the host, and only the host. Nobody is thrown out by itself. The addon never hands over a prize.
- **Today in Uncapped** (Overview): raids that run or finished today, new PvP ranks, who reached level 60, who finished the weekly dungeon quest together, rare raid drops, new best times, who wants company. Three lines at most, the rarest first, gone after a day. Never who won which item. Shared for this: that you finished the weekly's dungeons, when, and which guildmates were in your group (off with "Weekly quest" in Settings).
- **Boss kills:** when another guild raid kills a boss, you get one line in your own chat and a small pop-up with what dropped. Never during a fight, and it never says who won them. You can turn off the drops, or all of it, in Settings.
- **Updates:** if a guild member has a newer version, yours tells you with one line in your chat, once a day, never a pop-up. Officers can ask everyone with an old version to update.
- **Members:** shows everyone's professions, item level and weekly dungeon quest, and marks enchanters. Point at a name to see their boss kills.
- **Practice run:** a dungeon with a practice list from uncapped.win and only guild members in the group (Scholomance with 5, Upper Blackrock Spire with up to 10). It is recorded like a raid, with names. When the loot master (an officer) opens the loot, the roll windows open by themselves. If somebody reserved the item, only they can roll. If none of them rolls, it opens for everybody. All drops are rolled at the same time. The winner gets the item by itself, from the loot master's copy, only for items that were just rolled for. The loot master can switch that off. The addon never rolls for you. Everyone gets a small window with Roll and Pass. Lose the roll on your reserve and you see how many points you have on it for the next run.
- It is on for every character in the guild, right after installing. It tells you in chat the first time.
- It is closed for anyone who is not in the guild.

## Why we look at raid loot after the raid

Raid is a team sport, not a personal farming device.

When you win an item, somebody else didn't. A whole raid gave up its evening for that drop. If it goes to a vendor for a few gold, or turns into a crystal you sell, the person who would have worn it went home without it.

- **What we look for:** loot handed to a friend after the raid, and loot that was only won to sell or disenchant it. The same goes for officers.
- **What we don't care about:** you got an upgrade and disenchanted the old piece. That's normal.
- **What happens then:** if something looks odd, an officer asks you first.
- **"It's my loot, why do you care?"** Tell us why a few gold for you is worth more than hours of somebody else's time. If you have a good answer, we'll listen.

## What it never does

- It never reads your whispers, your mail or what people write in chat. It only reads the game's own lines about loot and /roll.
- It never clicks, trades or writes in chat by itself. It only rolls when you press the Roll button. Four exceptions: in a practice run the loot master's copy gives the item to whoever won the roll, and when an officer or the raid leader presses "Tell the raid", the missing buffs go to raid chat, and when you press "Welcome" on the Links page, one line with our Discord and addon links goes to guild chat, and when you press "Ask the guild" in the search, your question does.
- The pages decide who sees what, but there is no lock on files: somebody who opens their own addon file could also find more of it, like flasks of others. Best parses per boss are on everybody's page, they come from our public Warcraft Logs.
- It can't reach the internet. Nothing gets from here to the website unless someone picks the file there. The website itself also reads Blizzard's armory and our public Warcraft Logs, for gear, professions and parses.
