# Changelog

## 0.84.1 (test version), Jan 2, 2027

- What I use up: click an item for its own page, with the price, the chart and where it comes from.
- A person's page shows their best parse per boss in our raids, from Warcraft Logs.
- Joined and left: people who left have their class color too, when we know it.
- On an alt, people are compared with your raider.

## 0.84.0 (test version), Jan 2, 2027

- PvP side, Battle room: everybody in a battleground, one row per group. Two Alterac Valleys at the same time show as two groups, with how long they've been in. Click one to see everybody in it. Groups are only known for people with this version, the others stand in a row of their own.
- PvP side: a click on a person opens their PvP page. Rank, honorable kills, killing blows, battlegrounds won, and today by battleground. The button "Full profile" opens gear and professions.
- Shared for it: which guildmates are in your group when you queue for a battleground or play one, and today's kills and wins by battleground. Off with the same button as the pointless numbers.
- What I use up has the whole raid now, guests too. **Boss pulls:** who used what on every pull you were in, with today's auction price. **Our raiders:** top 10 per boss pull, and every person next to you, item by item. **Right now** (in a raid): what everybody has on. Your old raids are in there already.
- Right now is open to everybody in the raid. Officers and the raid leader get it sorted: who has no flask, elixir or food on top, guests too, with a button to tell the raid.
- Testing: looks if the game lets the addon see potions of people without it.
- PvP side: buttons, lines and the scroll bar are red now too, no more purple in between.
- Fixed: a raid from two nights ago could stand under "Live now" on Home.

## 0.83.0 (test version), Jan 1, 2027

- **Reserve something that isn't on your list: it counts as a Side grade.** BiS and Strong always go first, even if they didn't reserve it. After that, whoever reserved it gets to roll. The roll window, tooltips, the item page and "Left with you" all know it.
- It only counts if you reserved it on uncapped.win. On nobody's list and nobody reserved it: still disenchant.
- BiS or Strong for your off-spec stays off-spec, and a Trial stays on the Trial spot.
- Right-click the minimap icon: straight to the PvP side. Click it again to close. A normal click always opens the normal side.

## 0.82.0 (test version), Jan 1, 2027
- New: Cooldown ready. When a crafting cooldown of any of your characters is ready, you hear our own little sound and your chat says which character and what. It waits while you are in a raid, a dungeon or a fight. Settings, Cooldown ready turns it off
- The Cooldowns page opens with the same sound, so you know what it means when you hear it
- Fixed: a click on a name in the boxes could get lost, like in Who's on and where. It opens their profile, and pointing at it shows the same as in Members
- Characters below level 60 aren't asked about soft reserves anymore
- "Is this an alt?" is on the Links page for everybody who isn't on the roster

## 0.81.0 (test version), Jan 1, 2027
- New first page: Home. Your next raid, more raids, what needs you, today in Uncapped, and who is on and where
- A guild raid is running? It's on top of Home. One click and you follow along: bosses down and left, wipes, what just dropped and who got it. Two raids at once? Switch between them with one click
- New Current raid page while you raid: your reserves, your open win, flask and food, the buff you miss, what just dropped and where you stand for it, the bosses that are left and what you want from them, and who got what
- The Overview is only your own stuff now. "Needs you" and "Today in Uncapped" moved to Home
- Soft reserves: you can paste your picks on any of your characters, they are saved for the right one
- Fixed: pasting picks that couldn't be loaded played the happy sound anyway

## 0.80.0 (test version), Jan 1, 2027
- New: ask the search box like a person. "What is my best trinket?", "When is the next raid?", "Who can make Flask of the Titans?", "How do soft reserves work?". The answer is on top, one click takes you to the page. Small typing mistakes are fine. It doesn't know? "Ask the guild" puts your question in guild chat, only when you press it
- Soft reserves: see who is locked in for which raid. What they picked stays hidden until the lock
- What I use up: missing prices get filled in later. Opening the page asks the guild for them, and a later price is marked with ~
- Alts: Connect Discord has "This is an alt". Say who your raider is, and the reminders about Discord and soft reserves are gone. Only on your PC, nobody sees it
- Bosses and loot opens faster, My BiS too
- Items for holding threat say why they are on the list
- The Guild bank has its own sound
- Old texts that said soft reserves are coming soon are gone
- Officers' copies check what the game lets an addon read, and which pages open slowly. It stays on that PC
- And a few more for you to find yourself

## 0.79.0 (test version), Jan 1, 2027
- New for officers: Command center, Joined and left. Who joined or left the guild, when, and who invited or removed them
- Fixed: an item page could show an error for an officer who had just been at the guild bank

## 0.78.0 (test version), Jan 1, 2027
- One more thing for you to find yourself
- A few sounds come a little less fast

## 0.77.0 (test version), Jan 1, 2027
- More pages have a voice now: Testing, Command center, Past raids, Pumpers, Soft reserves, My raid check and Connect Discord. All of them are the game's own sounds. Settings, Menu sounds turns them off
- A few more for you to find yourself. Settings, Fun sounds turns those off
- Typing in the search box plays the crafting sound only once per search, not for every letter
- New: Welcome somebody new (Connect Discord / Links). One press writes one line in guild chat: welcome to <Uncapped>, our Discord, and where to get the addon. It knows the name of whoever just joined
- Members: under level 60, missing enchants and the weekly stay empty

## 0.76.0 (test version), Jan 1, 2027
- Sounds! Clicks, pages, prices and crafting have their own now, and so do rolls: winning your reserved BiS, losing by 1, and a few you have to find yourself. Almost all of them are the game's own sounds. Two switches in Settings: Menu sounds and Fun sounds
- When a guild raid kills The Wild King or Umbrinoth, everybody hears it. In a fight it waits until you are out
- A very rare drop in a guild raid gives everybody a pop-up, only a chat line if you are in a raid fight. It never says who won it
- Fixed: the Twisted Bough of the World Tree said "nobody's list, gets disenchanted". It starts the legendary Taldramir. Now it says so, the roll window leaves it alone, and it can't be marked for disenchant
- Fixed: the lowest and highest price of the last 7 days could leave out the newest one

## 0.75.0 (test version), Jan 1, 2027
- New: Attunement (Members, Attunement, or type "attunement"). Who can open what: Onyxia (Drakefire Amulet), UBRS (Seal of Ascension) and the prison in Barrow Deeps (Brooch of the Wardens). It is off until you say yes, and it only looks for these three things
- The page of an Onyxia raid shows who can't go in yet, the page of a Barrow Deeps raid shows who has the Brooch. Signed up for Onyxia and your amulet isn't with you? Your Overview tells you
- Item tooltips and the boss pages say when something is BiS or Strong for your off-spec. My BiS has your off-spec's list one click away
- Balance Druids are called Boomkin now. Search knows more nicknames: boomkin, moonkin, bear, cat, spriest and so on

## 0.74.2 (test version), Dec 31, 2026
- Members: the sign for people with the addon stands in front of the name now. Long names cut it off before, so it looked like they didn't have it

## 0.74.1 (test version), Dec 31, 2026
- A new version only gets one line in your chat now, once a day. No pop-up any more
- Every pop-up has a small x, and Escape closes it. Neither opens anything

## 0.74.0 (test version), Dec 31, 2026
- Points for soft reserves, open for everybody: +20 for every time your reserved item went to somebody else. See who has how much on the item page, when you point at the item, and as a list on the Soft reserves page (or type "points"). The website counts them, they start with the raid week of January 5

## 0.73.0 (test version), Dec 31, 2026
- Soft reserves, beta test this weekend in all Barrow Deeps raids: the Overview counts down to the lock, Saturday, January 2, 7:25 PM Eastern, and shows if your picks are in. Pick 2 on uncapped.win, then Copy my picks and paste them into the search box. No +20 from this test
- Fixed: "First in line here" on tooltips and item pages, and the Command center, left out the soft reserves of real raids. Now they count once the list is locked
- "Reserved" on a drop shows who is in your raid, and how many reserved it in other groups
- What people reserved stays hidden until the lock. Before it, the addon only knows your own picks
- Soft reserves lock on Tuesday, 8:55 PM Eastern from now on, for all raids of the week

## 0.72.0 (test version), Dec 31, 2026
- Duel tournaments, on the PvP side: anybody can host. Name, best of 1 or 3, a prize if you like. The others click "I'm in", the host presses Start and everybody sees the bracket. The host can add people from outside the guild. The winner of a duel is filled in when somebody with the addon stands close, the host can always fix it by hand. Best duelists and a hall of fame
- House rules for duels: engineering, potions and bandages allowed or not. The addon tells the host when it sees one, the host decides who is thrown out
- Today in Uncapped shows more fun things: raid drops under 3%, our fastest kill of a boss yet, and guildmates who finished the weekly together. Still three lines, the rarest first, and never who won an item
- The Terminal look is off, everybody has the normal look now. The logo takes you to the Overview, or back from the PvP side
- Who was there: people who aren't in the guild have a small "pug" behind the name. Their class is filled in when you ran with them before
- Fixed: a click on the logo on the PvP side mixed up the two sides
- Fixed: the weekly PvP quest counted one week too few

## 0.71.0 (test version), Dec 31, 2026
- The Overview is cleaned up: "Needs you" shows only what is open, everything else is one line, a click opens it
- Today in Uncapped, on the Overview: raids that run or finished, new PvP ranks, new level 60s, who wants company. Three lines at most, gone after a day
- PvP has its own side now, with its own menu (Members, PvP, or type "pvp"): Battle room, Want company?, Ranks, Champions, My war record
- Want company?: pick Warsong Gulch, Arathi Basin, Darkspear Islands, Alterac Valley, any battleground, world PvP or duels. Somebody picks the same? You both get a small pop-up, and there is an Invite button
- Who is raking it up today and where, who can't stop queueing, and who is in a battleground right now
- The weekly PvP quest, Field of Honor: which one you're on, and who needs the same

## 0.70.0 (test version), Dec 31, 2026
- Guild bank: every line says if it was put in (green, +) or taken out (red, -)
- Recipe page: click the item's name or the "Finished" price for its auction house page, with the price chart and everybody's prices
- A quiet click when you open the window or switch pages in the left menu, the game's own sounds. Settings, Menu sounds turns it off

## 0.68.0 (test version), Dec 31, 2026
- PvP, first try (Members, PvP, or type "pvp"): your rank, how many points you can still get this week, the highest ranks in the guild, and who is up for battlegrounds right now. Press the button to be on that list, it turns itself off after two hours
- Price chart: Saturday and Sunday have a purple background

## 0.67.0 (test version), Dec 31, 2026
- Officers: "Addon to website" also copies the raiders: class, rank, addon version, spec, item level and professions of guild members at level 60. The website shows officers when somebody plays another spec than the roster says. It never changes a spec by itself
- Never in that copy: who is online or when they were, alts, bags, notes

## 0.66.0 (test version), Dec 31, 2026
- Who was there: the score card and running raids show everybody as tank, healer, melee or ranged, with the number of items they have. Point at a name for the spec and the loot, click it for the profile
- Another guild raid that is running has as much detail as our own now: who has each item, wipes, time, top damage and healing, every pull. It fills in as soon as somebody in that raid shared it
- A running raid is shared with the guild after every boss, not only at the end. "Raiding right now" and the raid in Past raids don't drift apart so much any more
- Raids shared by somebody else keep the classes of everybody, also of people who aren't in the guild
- Fixed: the number of bosses in a raid was too low for characters that never raided there, like "10 of 12" in Hyjal
- Officers: the two website lines have the same names as the yellow buttons on uncapped.win now, "Addon to website" and "Website to addon"

## 0.65.0 (test version), Dec 30, 2026
- The pop-up when another guild raid kills a boss: never while you are in a raid or dungeon yourself. New buttons on it: "Mute for 6 hours" and "Mute for good". Chat still has the kill and the drops, Settings turns the pop-up back on
- The roll window stays on after a /reload
- Raid completed! When every boss is down, a pop-up opens the score card: bosses, wipes, top damage and healing, hardest boss, your own numbers and loot, who got what. It is on Next raid and on every raid in Past raids, for everybody in the guild
- Boss kills of another guild raid are in chat right away now, the drops follow when the body is looted
- Search for recipes nobody in the guild knows yet, and where to get them. Raid recipes and some vendor formulas are built in, dungeon recipes come from the addon Dungeon Journal if you have it
- Officers: "Send to the website" and "Get from the website" on top of Next raid and Past raids
- Fixed: the mats of an enchant showed a price that was far too low
- Settings, "Our chat lines go to": pick the chat tab
- Fixed: the addon said soft reserves are locked before they were

## 0.64.0 (test version), Dec 30, 2026
- Buy or craft: green is a gain, red is a loss. One box if you need the item, one if you want to sell it, after the auction house cut, with the percent
- Price of an item: a small chart of the last 21 days from your own Auctionator scans. Green = up, red = down

## 0.63.0 (test version), Dec 30, 2026
- Soft reserves (beta test): Overview and Next raid show when they lock and if your picks are in, with a page that says how it works
- Pick on uncapped.win, press "Copy my picks for the addon" and paste it in the search box. That is your receipt. After the lock, the addon compares it with the final list and tells you if something doesn't match. The receipt stays on your PC and never decides loot
- One chat line when the lock is close and your picks aren't in, and a pop-up in the last hour. Settings, Raid alerts turns that off
- Fixed: without a soft reserve the addon said that rolls may not be available to you. In raids you can still roll, after the reserves

## 0.62.0 (test version), Dec 30, 2026
- Roll window for real raids, in testing. The loot master turns it on (Current raid, Roll window) and opens a body: the highest place in our loot order gets Roll and Pass, all pass = the next place. It stops at the name, the loot master gives the item by hand
- "Try it now" there: everybody gets a pretend window, so you see before the first pull who has it. It also lists who has no spec on the roster

## 0.61.0 (test version), Dec 30, 2026
- When you enter a dungeon or raid, one line in your own chat says how often you beat it. It comes from the game's Statistics page (how often the last boss died). Settings turns it off
- Overview: "Places you beat", with the whole list

## 0.60.0 (test version), Dec 30, 2026
- Loot order: Side grade goes before off-spec now. BiS, Strong, Side grade, off-spec, Trial, disenchant

## 0.59.0 (test version), Dec 30, 2026
- Gold, silver and copper are shown with the game's coin icons, in chat and in the window
- Soft reserves: "+20" next to a name when somebody else got their reserved item before. The website counts it, the addon only shows it. Soft reserves are not open for real raids yet

## 0.58.0 (test version), Dec 30, 2026
- Guild bank: nothing gets deleted any more. Before, lines were thrown away after 60 days
- Officers can copy the whole log to an archive on uncapped.win (Loot Log, Guild bank), for logged-in raiders

## 0.57.0 (test version), Dec 30, 2026
- Guild bank: everyone sees what was taken out now, not only what went in. Repairs paid by the guild are marked
- Officers can write what it was for, and everyone sees that note. When an officer takes something out, the addon asks
- Guild bank: filter by put in, taken out or one person, and a table by person that you can sort

## 0.56.0 (test version), Dec 30, 2026
- Who's in line: the item page shows everybody in your group in the order of our loot rules, BiS, Strong, off-spec, Side grade, Trial
- Off-specs come from the roster on uncapped.win. The line when you point at a drop knows them too
- Past raids, for officers: "Copy to the website" shows which raids are missing on uncapped.win, with one button for all of them
- For officers: soft reserves for a real raid can be loaded as a test. The Command center shows what would have been different. It changes nobody's place in line, and only officers get that list

## 0.55.0 (test version), Dec 30, 2026
- Weekly box: the bonus items of everybody's box and what they were worth at the auction house. The price is locked in when the box is opened. The best box of the week is on top, and the scoreboard counts treasure and bonus together. Boxes from before get today's price, marked with ~.

## 0.54.1 (test version), Dec 30, 2026
- Who got what: officers can confirm who keeps a drop. Click any drop, or use the Confirm button when a disenchanter or the loot master holds something that is on their own list.

## 0.54.0 (test version), Dec 30, 2026
- Statistics: "Water cooler", who trades away the most conjured water. Counts from this version on.

## 0.53.2 (test version), Dec 30, 2026
- Pasting parses works for every raid now. Before, only nights with one boss got through, the rest said "Part of the parses is missing".
- The answer after pasting is one short line for all the parses.

## 0.53.1 (test version), Dec 30, 2026
- Who can craft: a click on a name always opens the profile now, with the recipes of that profession in it. Before, some names opened a recipe list instead.
- Clicking a name opens the profile on the sign-up list (also people who aren't in the guild), Specs, Raid buffs, and the guild bank for raiders. For officers a click there still writes the note.

## 0.53.0 (test version), Dec 30, 2026
- Best enchants for every spec and slot, by SixtySim: My BiS, "Best enchants for this spec". Click one for who in the guild can make it. The item page says the best enchant for that slot too. Or type "enchants" in the search box.
- Next raid: point at a name on the sign-up list to see the spec, click it for gear and more.

## 0.52.1 (test version), Dec 30, 2026
- After the raid: Next raid shows "Your last raid", so Who got what and For DE still work for a day.
- Officers: "All for DE" marks everything you hold that nobody who was there needs for their main spec.

## 0.52.0 (test version), Dec 30, 2026
- Current raid, Specs: what everybody really plays, from their talent points, next to the spec on the roster. For officers and the raid leader. People with the addon share their talents, the others are looked at like with Inspect.
- Ready check: a pop-up tells you which buffs you miss (Fortitude, Mark, Intellect, Spirit, blessing, flask, food) and who to ask. Only you see it, Settings turns it off. Officers get the missing buffs of the whole raid in their own chat.
- Overview, What I use up: your potions, flasks, food and oils, how often, and what they cost at auction prices (tonight, 7 days, all together). Only on your PC.
- Repairs: one line in your own chat says what it cost and who paid, you or the guild bank. Settings turns it off.
- Current raid, Tonight's tops: the best three in damage and healing, the best one of the last pull, and your own place.
- Current raid: buttons for tonight's numbers and for the parses.
- Anara Chillwind and Sylvestris Dusksong show as down after the kill.
- Somebody who isn't on the roster counts with the spec they play, so tooltips know what they need.

## 0.51.1 (test version), Dec 30, 2026
- New lists for all healers. They go by SixtySim now, healing a group.

## 0.51.0 (test version), Dec 30, 2026
- Why an item is on our list: the item page says for every spec which of the five sites pick it and what the sims say, the tooltip has the short version. Plus how the list works, in four sentences.

## 0.50.2 (test version), Dec 29, 2026
- Item tooltips and drop lines: when no main spec in the group wants an item, they say who to ask for off-spec, by name. Before, it said "nobody here has it on their list", as if it was for nobody.

## 0.50.1 (test version), Dec 29, 2026
- Who got what: every drop says what it is on the list, also when somebody's spec isn't known or it's for another spec: "BiS for Prot", "BiS for Prot, off-spec", "nobody's list".

## 0.50.0 (test version), Dec 29, 2026
- Who got what: officers and the raid leader can mark a drop "For DE". Then it says "for disenchant" and who holds it, for everybody in the raid with this version, and it doesn't count as a win for the person who holds it. "Undo" takes it back.

## 0.49.1 (test version), Dec 29, 2026
- Raid gear that isn't BiS, Strong or Side grade for any spec says so loud and clear in red: NOBODY'S LIST. On the item page, on the tooltip, in the search and in the drop lines.
- Drop lines say by name whose spec isn't known, not only how many.

## 0.49.0 (test version), Dec 29, 2026
- Current raid, Raid buffs: who misses Fortitude, Mark of the Wild, Intellect, Spirit, blessings, flask or food. For officers and the raid leader. It only asks for what the classes in the group can give.
- Button "Tell the raid": writes the missing buffs in raid chat, one line per buff. Only when somebody presses it, never by itself.

## 0.48.1 (test version), Dec 29, 2026
- Current raid: "Who got what" shows every drop of tonight, newest first, with the boss and who has it. Trades count.
- Greens and blues show the items now, not only how many.

## 0.48.0 (test version), Dec 29, 2026
- In a group, item tooltips say by name who is first in line, by our loot rules: BiS, then Strong, then Side grade, only people who don't have it. In a guild raid, whoever already won something that night comes after the others.
- Drops that aren't gear have a line too: spell books, quest items, the mount, and for recipes who in the group could learn it.

## 0.47.8 (test version), Dec 29, 2026
- Item tooltips: who it is BiS for is much louder, with a star, capitals and class colors.
- Head of Onyxia: shows who it is BiS for, from the three rewards you can pick.

## 0.47.7 (test version), Dec 29, 2026
- Outside the guild the Links page only has the links, not the messages for friends.
- The menu says LIVE while a raid is running.
- Missing enchants: head, legs, neck and off hand count now. Before, it said "all done" without looking at them.

## 0.47.6 (test version), Dec 29, 2026
- Fixed: a character without a guild, or an officer of another guild, could open the officer pages. Now a character that isn't in Uncapped only sees the Links page.
- A raid leader sees the Command center only while a raid of ours is running, not in any raid group.
- No parses come with the addon any more. You get them from a guildmate's copy, in game.

## 0.47.5 (test version), Dec 29, 2026
- Under the hood: room for a tiny second addon that can bring the newest BiS list and parses along, so nobody has to paste them. It isn't out yet and nothing changes for you.

## 0.47.4 (test version), Dec 29, 2026
- Notes: while the note box is open, shift-click an item anywhere (chat, bags or the addon's window) and its name goes into the note.
- The note box can be moved, and it stays where you put it. Notes about people can be longer.
- People I ran with: a new mark, Ninja looter. You get a pop-up with a sound and your note when they are in your group again. Only you see it, it is never sent.

## 0.47.3 (test version), Dec 29, 2026
- Shift-click an item link in chat while the window is open: its name goes into the search box. It should work with both mouse buttons now.

## 0.47.2 (test version), Dec 29, 2026
- The menu says Members now, it was "Who's in".
- The version number at the bottom of the menu says "in testing".

## 0.47.1 (test version), Dec 29, 2026
- Fixed: "Share the weekly?" came up for people in your group who already have the quest.

## 0.47.0 (test version), Dec 29, 2026
- Search something people craft: what it needs, what the mats cost, and if it's cheaper to buy it or craft it. Prices come from the guild's newest auction scans, vials and thread from the vendor price.
- If you want to sell what you craft: the profit after the auction house's 5%.

## 0.46.1 (test version), Dec 29, 2026
- Watchlist: an x at the end of every line takes the item off.
- The title at the top (Overview, Who's in and so on) is clickable: it goes back to that page.
- Weekly page: people in your group are always right, "all three done" says to hand it in, and the lists catch up faster when somebody picks up the quest.
- Overview: the numbers on top count since the weekly reset, and This week says when the next one is.

## 0.46.0 (test version), Dec 29, 2026
- Overview, My raid check: your last raids with the pulls where you had no flask, elixir or food.
- What officers see about me: the same page officers open about you, with parses, deaths, flask and food, attendance and raid loot. Other raiders can't see it.
- Officers and raid leaders: a reminder after the raid to upload the log and bring the parses into the addon, with the three steps.
- If an officer excuses a miss, you see it too.

## 0.45.0 (test version), Dec 29, 2026
- Shift-click any item in the window while you are typing in chat, and its link goes into your message.
- Shift-click an item link in chat (or an item in your bags) while the window is open and you are not typing, and its page opens with prices and where it comes from. Shift + right click a chat link does it also while you are typing.
- Prices: how many were up on the auction house, next to every scan.
- Search "weekly" or "rotation": the four versions of the weekly quest with their dungeons, and what is in the box.
- Not your thing? Shift-click the title of a part of your Overview to hide it. Hiding the weekly box also stops counting and sharing yours, and you don't see the others'. Settings brings it back.
- Weekly box: boxes with only materials count too.
- Settings, What it saves and shares: rewritten, with everything officers see in the Command center.
- In a raid, only trades of items that dropped in that raid are shared. Before, other rare items you traded during a raid were in there too.
- Sharing auction prices goes both ways now. Don't want to share yours? Turn it off in Settings, and you only see your own scans.

## 0.44.2 (test version), Dec 29, 2026
- Command center, Performance: damage and healers have their own lists, tanks and off-tanks are in a folded list, and healers aren't judged on fights where they did damage.
- Command center, Parses: a raid night is split into tanks, healers, melee and ranged.
- The side buttons of your mouse go back and forward in the window, like in a browser.
- Point at somebody on Who's in to see which of the three weekly dungeons they did.

## 0.44.1 (test version), Dec 29, 2026
- Command center: the win limit counts BiS, Strong and Side grade, and the round robin looks at the highest spot that is there.

## 0.44.0 (test version), Dec 29, 2026
- My raid loot in Overview: what you won in our guild raids and what happened to it. We track where raid loot and raid materials go, openly, to keep it fair for everyone. Only items from our own guild raids, never what you win in a pug. Officers and raid leaders see everyone's list, everybody else only their own.
- Officers and raid leaders: a Command center at the bottom of the menu with loot, win limits, round robin, audit, attendance, performance, parses and disenchants. The rest of the menu is the same for everybody now.
- Fixed: after logging in, the kills of other guild raids that were running didn't show up (since 0.42.0).

## 0.43.0 (test version), Dec 29, 2026
- Who's in: a column with the blue swirl shows where everybody is with the weekly dungeon quest, and a Weekly button lists who has it, who doesn't and who is done.
- Weekly box: Overview shows what came out of your last five Undermine Satchels and your score. Point at one to see who got what this week, click for the scoreboard. The addon writes it down by itself while you open the box, starting with this version.

## 0.42.0 (test version), Dec 29, 2026
- Weekly dungeon quest: Overview shows this week's three dungeons and what you still need. One guild member with the addon and the quest is enough, then everybody sees them.
- Click it to see who in the guild has it and which dungeons they still need.
- In one of those dungeons, the people who have the quest get a private note when a guild member in the group doesn't, with a button to share it. It never shares by itself.
- A private reminder once a day while you don't have it. Settings, Weekly quest turns all of it off.

## 0.41.0 (test version), Dec 29, 2026
- Practice runs: a drop nobody reserved goes to the loot master, who gives it to somebody or lets everybody roll. The same when nobody who reserved it is there or rolls. Everybody sees who got it.
- Practice runs work in Stratholme, whatever the game calls it.

## 0.40.0 (test version), Dec 29, 2026
- Item pages: where an item comes from (bosses, quests, who can make it, how often it dropped in our runs), what it is, and what a vendor pays. Dungeon drops come from the addon Dungeon Journal, if you or somebody online has it.
- Search: the item the page is about is first in the price list.

## 0.39.1 (test version), Dec 29, 2026
- Damage and healing: the numbers stand in straight columns.
- Bosses and loot: click a raid to fold it. It stays folded until you click it again.

## 0.39.0 (test version), Dec 29, 2026
- Parses from Warcraft Logs, only our guild raids: your own in Overview, and a hall of fame with the orange and pink ones in Pumpers. New ones come in with a code, pasted in the search box.
- Pumpers: a list for tanks.
- Bosses and loot: side grades have a marker too, a moon.
- Overview: cooldowns of all your characters on this PC.
- Overview: says which enchants are missing.

## 0.38.2 (test version), Dec 29, 2026
- Who's in: pointing at a person shows Hyjal and Barrow too, not only Onyxia: this week's bosses, and kills in our guild raids.
- Who's in, Saved: people without the addon show up too, when they were in a guild raid this week. A question mark means nobody knows.
- Bosses and loot: the raid names stand out in the list.
- Watchlist: a line to add another item.

## 0.38.1 (test version), Dec 29, 2026
- Prices by name also work without Auctionator: the addon asks the guild for you.
- Fixed: the last stats in "Why this list" were gray, all of them are gold now.

## 0.38.0 (test version), Dec 29, 2026
- Watchlist in Overview: items you farm or want to buy, with the newest price from the guild. Press Watch on an item's price page.
- Search: auction items are always found now, before some only showed up now and then. The price comes right under who can make it.
- Search: words in any order, first letters (mmp) and small typos work.

## 0.37.0 (test version), Dec 29, 2026
- Damage, healing and deaths of guild raids are shared with the guild. You see them on alts too, and on pulls your own meter missed. Dungeons still stay on your PC.
- Who's in, Pumpers: the top 3 in damage and healing.
- Flasks and elixirs are counted separately.

## 0.36.1 (test version), Dec 29, 2026
- Who's in: pointing at a person shows only item level and raids. The Terminal look shows everything.
- Settings, This is my alt: type your raider's name and the guild sees it. Off unless you fill it in.
- Who's in: one Officers button instead of three.
- Fixed: profession and weapon skills were counted as boss kills.

## 0.36.0 (test version), Dec 29, 2026
- Big window: the square next to the X shows more at once. Click it again for the normal size.
- Settings, Statistics: completely pointless numbers and who in the guild has the most. You can stop sharing yours there.
- Terminal look: items show their number and name. The # button switches to only numbers or only names.
- Fixed: items that stayed on "loading item" until you opened the page again.

## 0.35.0 (test version), Dec 29, 2026
- Guild bank: officers can click a line and write where it came from or where it went. Everyone sees notes on deposits, only officers see notes on things taken out.
- Links page and README: only get the addon from CurseForge or our GitHub.

## 0.34.0 (test version), Dec 29, 2026
- Damage and healing per pull: every pull should have its numbers now, wipes too. Some pulls had none, and a few had the numbers of an older fight. Those wrong ones are removed.
- The scroll bars can be dragged.
- The window can be resized: drag the corner at the bottom right, right-click it for the normal size. Also in Settings.
- Connect Discord no longer shows up for people who are connected already.

## 0.33.4 (test version), Dec 28, 2026
- While you are in a raid, the first page is called Current raid and says live. After the raid it is Next raid again.

## 0.33.3 (test version), Dec 28, 2026
- My BiS has the "Why this list" text from the website: which stats count for your spec, best first, and the idea behind it. Click Hide to fold it.

## 0.33.2 (test version), Dec 28, 2026
- Next raid says that you sign up on Discord, with a button for the link. The page only shows who signed up there.

## 0.33.1 (test version), Dec 28, 2026
- When another guild raid kills a boss, what dropped is shown to everybody again, with the small pop-up. Turn it off in Settings.
- Settings: the explanations are no longer cut off.

## 0.33.0 (test version), Dec 28, 2026
- Past raids: open a boss to see a damage and healing meter for that one pull, wipes too. Everybody with a bar in class color, share, per second and total. Works for raids you recorded before.
- The lists over all pulls have the same bars. Bosses and their helpers are no longer in them.
- The raids you were in are softly tinted in the list.

## 0.32.1 (test version), Dec 28, 2026
- Past raids: the consumables line is no longer cut off on the right. Long lines take the room they need.

## 0.32.0 (test version), Dec 28, 2026
- Guild bank page for everyone: who put in what, and for every raid what the disenchanter got and what went into the bank after. Officers also see what was taken out. The game's log is read when an officer opens the guild bank.
- Spend the gold (officers, on the Disenchants page): compares librams for everyone with one big item, and makes a plan for a budget. It reads what people wear and uses the guild's auction prices. Points are a rough guide.
- Testing page: a list of the new things that turns green when they worked in your game.

## 0.31.0 (test version), Dec 28, 2026
- Auction prices from the guild: search an item, or drag it into the search box, and everyone online with Auctionator shows their last price, how old it is, and the lowest and highest of the last 7 days.
- New in Settings: Share my auction prices (on). Only one item is asked for at a time, nobody gets your whole list.

## 0.30.0 (test version), Dec 28, 2026
- Disenchants page: lowest and highest price of each mat in the last 7 days, from the Auctionator scans of everyone in the guild who is online. The total shows its range too.

## 0.29.0 (test version), Dec 28, 2026
- New page Disenchants, for officers and the raid leader: what was disenchanted in a raid, by whom, what came out and what it is worth, split in three (guild bank, raid, upgrades).
- Prices come from the last Auctionator scan of the person who disenchanted it. Without one, your own scan is used and the page says so.
- Pick who disenchants. When nobody rolls on a drop, the roll window says who it goes to: the picked person with the fewest so far.

## 0.28.8 (test version), Dec 28, 2026
- Bosses and loot: point at "4 ahead of you" on the right to see only the people, in class color with their spec. Point at the item on the left for the item itself.

## 0.28.7 (test version), Dec 28, 2026
- Bosses and loot: the boss list shows your Strong items next to your BiS, a gem next to the star.

## 0.28.6 (test version), Dec 28, 2026
- Bosses and loot: every drop says who it is BiS, Strong or a side grade for, and how many people have it higher on their list than you.
- Point at a drop to see the names: ahead of you, same as you, who has it already, and who reserved it once the reserves are loaded.
- Links: copy a ready message for a friend (Discord and website, or the addon) and paste it anywhere. The page always stays in the menu.

## 0.28.5 (test version), Dec 28, 2026
- Connect Discord has the link to join our Discord now, as step 1. Our website and the CurseForge page are there too.
- Connected already? The same spot in the menu is called Links and keeps all three.
- Next raid: melee and ranged are right now. Everybody who signed up as DPS was shown as ranged.

## 0.28.4 (test version), Dec 28, 2026
- The BiS list from uncapped.win comes with the addon now (Dec 28: BiS, Strong and side grades). No paste needed after an update. A newer list from an officer always wins.

## 0.28.3 (test version), Dec 28, 2026
- My BiS is never empty: it opens on the spec you looked at last, or on your own. Change spec opens a list with every spec, your class first.

## 0.28.2 (test version), Dec 28, 2026
- When another guild raid kills a boss, everyone gets one line in their own chat again. What dropped stays off: turn it on in Settings if you want to see it.

## 0.28.1 (test version), Dec 28, 2026
- My BiS works for characters that are not on the raid roster: pick your spec once, only on your PC. Every spec of your class is one click away.
- Long names in the menu are not cut off anymore, and the small black square in the corner is gone.

## 0.28.0 (test version), Dec 28, 2026
- New window, bigger and cleaner. The menu is always on the left, the info on the right.
- The bar on top never scrolls away: Back, where you are, and the search. Back goes to the page you came from, like in a browser.
- Past raids, My runs, Bosses and loot, Who can craft: the list stays next to what you opened.
- Next raid shows everything on one page: who signed up by role, who is online, your BiS in there, and if you are ready (enchants, durability).
- New: Who can craft. Every profession, who has it, and the recipes we know.
- New: Copy for the website. Open a raid you were in, copy it, paste it on uncapped.win (Loot Log, Add a raid).
- The guild list is one table now. Click a column to sort it.
- Both looks have the new window. The logo still switches between them.

## 0.27.0 (test version), Dec 28, 2026
- Officers' copies save the guild list for uncapped.win: rank names, level, class, last online, professions. No notes, no zones, nothing is sent in game.

## 0.26.0 (test version), Dec 28, 2026
- New spot in the BiS list: Side grade, right after Strong. You see it on item tooltips, in the BiS lists, on boss pages and when loot drops.
- The list on uncapped.win now counts five sites. 3 of 5 = BiS, 2 = Strong, 1 = Side grade.
- Older versions keep working, they just don't show the side grades.

## 0.25.0 (test version), Dec 28, 2026
- Reminder to connect your Discord on uncapped.win, with the link to copy. You need it for soft reserves, which are coming soon. A card on Runs and Me, and one small pop-up every third day at most. It goes away when you are connected, or when you press "I did it".
- Me, Settings, last line: "How it used to look!" opens Melon's first version. /uncapped old still works too.
- Practice runs: rolls wait until a boss fight is over and say so. Before, they could give up.
- Practice runs: an item that was handed out already isn't rolled for anymore.
- Practice runs: somebody else sees the loot first? The loot master gets a message to open that body, so no drop is missed.

## 0.24.6 (test version), Dec 27, 2026
- Raiding right now: the epics that dropped are filled in too when a kill message got lost. The raid needs one person with this version.
- Kill messages keep trying for 15 minutes instead of 3. Nobody sees any of it, no pop-ups and no chat lines.

## 0.24.5 (test version), Dec 27, 2026
- Raiding right now: the number of bosses down also comes from the guild card of the people in that raid. It is right even when a kill message got lost, with every version of the addon.

## 0.24.4 (test version), Dec 27, 2026
- The pop-ups sit lower, under the player and target frames. Drag one to move it, it remembers the spot.

## 0.24.3 (test version), Dec 27, 2026
- Raiding right now: a kill your copy missed (reload, or your own boss fight) is filled in after the next pull. The raid needs one person with this version.
- The number of bosses comes from the game's raid lockout.
- Somebody else's copy of a raid you are in yourself isn't listed twice anymore.
- Ravus and Darlissa show as down after the kill. The game calls that fight Torment of the Sayaad.

## 0.24.2 (test version), Dec 27, 2026
- Strong items are marked with a purple gem on the raid, boss and drop lists, next to the star for BiS.
- "Down" shows on every boss you killed tonight. Before, only on bosses with BiS for you.

## 0.24.1 (test version), Dec 27, 2026
- Search an item and click it: which specs it is BiS and Strong for, and who in the raid roster that is. People who wear it already say "has it".
- An empty BiS list from an older version is thrown away, and the search says that the list is missing.

## 0.24.0 (test version), Dec 27, 2026
- When a boss in your raid is looted, everyone in that raid with the addon sees right away who the drops are BiS for. People who wear it already are left out, nobody with it as BiS = it shows Strong. Off switch in Me, Settings.
- Tier tokens count for everyone whose tier piece is on the BiS list, also on the boss pages and tooltips.

## 0.23.2 (test version), Dec 27, 2026
- No more pop-ups and chat lines about other raids' kills and loot. Boss news is off for everybody now, you can turn it on in Me, Settings. The Runs tab still shows how the other raids are doing, only when you look.

## 0.23.1 (test version), Dec 27, 2026
- An empty BiS list can no longer replace a good one.
- In a raid without soft reserves the card doesn't talk about them. "Coming up" leaves out raids that already started while you are raiding.

## 0.23.0 (test version), Dec 27, 2026
- Raiding right now: how the other guild raids are doing, a few seconds after every pull. Bosses down, wipes, the last pull, and the epics that dropped. One person in that raid needs the addon.

## 0.22.0 (test version), Dec 27, 2026
- Bosses and your BiS: every raid boss with its drops. BiS and Strong for your spec are marked and on top, with what you have, who reserved it and which specs it is BiS for. Bosses that are down tonight are marked.
- The Guild tab shows who has the addon, with a button to see only them. Also on the "Who's in" page of a raid.
- No warning about missing soft reserves when nobody reserved anything.

## 0.21.0 (test version), Dec 27, 2026
- Next raids: when, how many signed up, who leads, and who's in by role, with who is online. The times come from the Raid-Helper sign-ups through uncapped.win, an officer pastes them once.
- A pop-up 1 hour and 15 minutes before a raid, only for people who signed up. Can be switched off in Me, Settings.
- A practice run that is over no longer stays on top.

## 0.20.3 (test version), Dec 27, 2026
- Practice rolls: when a roll is open for everybody, everybody is equal and the highest roll wins. Before, somebody with a reserve still came first.

## 0.20.2 (test version), Dec 27, 2026
- Practice rolls: drops are no longer skipped when somebody reloads at that moment, or when the item is new to the loot master's PC. Opening the loot again starts what is missing.
- Practice rolls: if rolls can't start, the loot master sees why.

## 0.20.1 (test version), Dec 27, 2026
- Practice rolls are shorter: 15 seconds, plus 3 for every extra item.

## 0.20.0 (test version), Dec 27, 2026
- Practice runs: all drops of a boss are rolled at the same time, in one window. Everybody in the group needs 0.20.0 for that, else it is one after the other like before.
- Practice runs: the winner gets the item by itself while the loot master has the loot open. Can be switched off on the Testing page.
- A roll ends as soon as everybody who may roll has rolled or passed.

## 0.19.2 (test version), Dec 27, 2026
- New look for the roll window and the small pop-ups: same clean style as the window, bigger Roll and Pass buttons, a countdown.
- Practice runs: officers get a reminder when loot is not on Master Looter yet.

## 0.19.1 (test version), Dec 27, 2026
- Practice rolls start by themselves when the loot master (an officer) opens the loot. First only people who reserved the item, then everybody if none of them rolled. One item after the other. Can be switched off on the Testing page.
- Practice rolls: a tie is rolled again only by the people who tied. When everybody who reserved it has rolled, it ends right away.
- Practice rolls: people far away in the dungeon get the roll window too.
- Practice rolls: if the window can't open for you, a chat line says why.
- Practice rolls: if they don't start by themselves, a small pop-up leads the officer to the page where they start.
- Reserved items show in their real color, and the card says how many more you reserved.
- The chat line about a new soft reserve list only shows for people on the list or in the group. Everybody still gets the list.

## 0.19.0 (test version), Dec 27, 2026
- Practice runs work in Upper Blackrock Spire with up to 10 guild members, also in a raid group.
- Dungeons done in a raid group are recorded as dungeons and stay on your PC.
- The update message says that we are still testing, so updates come often.

## 0.18.2 (test version), Dec 27, 2026
- Raids and the BiS list reach everyone faster and don't get stuck anymore. The search shows how far the BiS list is ("on its way: 70%").
- Fix: an item won with a Disenchant roll says "disenchanted", not that the person has it.
- Nexus Crystals, shards and Malleable Essence are not listed as drops anymore. Having them says nothing about where they came from.

## 0.18.1 (test version), Dec 27, 2026
- The version you have is always in the window: next to the logo (Simple) or at the bottom (Terminal). It turns red when a newer one is out, click it for the link.
- A person's page shows which version they have.

## 0.18.0 (test version), Dec 27, 2026
- Guild ranks in the Guild tab, in the search and on a person's page. Buttons on top show one rank at a time.

## 0.17.0 (test version), Dec 27, 2026
- Do I have it? Your BiS list and item tooltips show if you wear an item or have it in your bags or bank. None of this is shared with anyone.
- People you ran with (Me tab): everyone from your dungeons. Mark them cool or avoid, write a note, and get a line in your chat when you group with them again. Only you see it.
- Search shows which crafters haven't shared their recipes yet, and why. When it finds a recipe, it also lists people with the same profession who might know it.
- Recipes show the picture of the item they make.
- Fix: recipes whose name the game had not loaded yet could not be found in the search.
- One chat line when your recipes were read: "read 142 Tailoring recipes".
- Chat lines start with [Uncapped Addon], like other addons do.
- Search says it when nobody is known to make something, and how many people have shared their recipes.
- Crafters get one chat line at login until they have opened their profession window once.
- Fix: "Who wears it" shows you too.
- Fix: blue and green items have their real color in the search and in the gear list.

## 0.16.0 (test version), Dec 27, 2026
- New window with three tabs: Runs, Guild, Me. One search box on top finds items, enchants, recipes, people, bosses and specs.
- Two looks: Simple and Terminal. Click the logo to switch, or use Settings in the Me tab. Same size, same pages.
- Who can make what: open your profession window once, and the guild can find your recipes. Search "crusader", see who can do it and whisper them.
- BiS list in game: in the search, per spec, and on item tooltips. It comes from uncapped.win, officers paste it.
- Guild tab: who is online, spec, item level, professions, lockouts. Click someone for their gear and recipes.
- Me tab: your week, crafting cooldowns, lockouts and your dungeons. It stays on your PC. Your runs are now kept for good: the newest 20 raids and 40 dungeons with every detail, older ones as one line.
- No soft reserve for a locked run? The addon tells you when you walk in.
- Practice runs: if somebody reserved an item, only they can roll. Officers have a Testing button with a checklist and a report.
- The old window is still there: /uncapped old

## 0.15.1 (test version), Dec 27, 2026
- Always on: works right after installing, on every character in the guild and at any level. Before, it stayed asleep until your first dungeon or raid at 60, so nobody's raids showed up. You can still turn it off per character in the Me tab.
- Fix: logging in on a character outside the guild no longer deletes the raids and lists the guild shared with you.

## 0.15.0 (test version), Dec 27, 2026
- See what happened in every guild raid, also the ones you were not in. An officer copies the raids from uncapped.win, and the addon passes them on to everybody.
- Search in the Runs tab: type an item, a boss, a raid or a raider. Click a line to open that run at that boss.
- If you were in the raid yourself, your run has a line that opens the version the officers checked.
- Raids from the website are only accepted from officers.

## 0.14.0 (test version), Dec 27, 2026
- New round button at the minimap: click it to open the window, drag it anywhere around the map. Point at it to see if a run is being recorded. A small ! shows when a newer version is out.
- You can hide it with "Map icon" in the Me tab. Only members of the guild see it.

## 0.13.0 (test version), Dec 26, 2026
- New Consumes tab, for guild raids and practice runs: flask, food and elixirs of everyone, checked between fights. People far away or dead show as unknown, not as missing.
- Every pull keeps who was ready. Open a run to see it per boss and added up per person.
- Your own copy counts the potions, runes and healthstones you used on a boss and tells the raid.
- After a ready check, officers get one line only they can see: who has no flask or elixir, and who has no food.
- Officers see everybody, everyone else sees only themselves. Nothing of this goes to the website.

## 0.12.0 (test version), Dec 26, 2026
- The "Grats" window is gone. Nobody gets announced for winning an item.
- Boss news now has a small pop-up too: which boss died and what dropped. No names of winners. One switch in the Me tab turns off the pop-up and the chat line.

## 0.11.0 (test version), Dec 26, 2026
- Grats: when an epic from a guild raid is with its winner (rolled, traded or handed out), everyone sees a small "Grats, name! won item" for a few seconds. Waits until you are out of combat. Turn it off in the Me tab. In a practice run it also shows for blue items, only to your group.
- An item that is disenchanted right after the trade gets no grats.
- Old versions: a clearer notice with a link you can copy. The Guild tab shows who is behind, and officers get a button to ask them all to update.
- Fix: someone who logs in after the SR list was loaded now gets it too.
- Includes 0.9.0 and 0.10.0, which were never released on their own.

## 0.10.0 (test version), Dec 26, 2026
- Boss news: when a guild raid kills a boss, you see it in your chat with the raid, the time, the pull and the epic drops as links. Also when you are not in that raid. Turn it off in the Me tab.
- Includes everything from 0.9.0, which was never released on its own.

## 0.9.0 (test version), Dec 26, 2026
- New Runs tab: every raid and dungeon in one list with result, time, deaths, group and date. Buttons for all, raids or dungeons.
- Click a run and it opens in its own window. Names are in class colors, items have icons and tooltips, shift-click links them in chat.
- Click a boss to open it: every roll, who looted the item and who has it now, who died, interrupts and dispels.
- The group with item level and boss kills, greens and blues per person, damage and healing on bosses. Point at a name to see their card.
- Raids that others shared open in the same window.
- Dungeons now save the names of the group, on your PC only.

## 0.8.0 (test version), Dec 26, 2026
- Practice points: lose the roll on your reserve and you get +3 on that item for the next practice run. Win it and you are back to 0. If it doesn't drop, nothing changes.
- The points come with the list from uncapped.win and are added to your roll. Every window shows it, like "53 +3 = 56".
- SR tab in a practice run: everyone's reserves with their points, and what they have after this run.
- The points are only for practice runs. Real raids don't use them.
- Raids: your file also keeps every /roll with the time, greens and blues, and the loot method. These stay in your file and are not shared in game.

## 0.7.0 (test version), Dec 26, 2026
- Practice runs: load a practice list from uncapped.win and go into the dungeon with 5 guild members. Drops, rolls, trades and disenchants are recorded like in a raid.
- Rolls tab (practice runs only): an officer clicks a drop, everyone gets a small window with Roll and Pass for 20 seconds. Reserved goes first. It uses the game's own /roll, so nobody can fake a number. The loot master hands the item over by hand.
- Dungeon and raid boss kills from your Statistics page are on your guild card. Point at a name in the Guild tab.
- Weekly dungeon quest: 1/3, 2/3 or done, next to every raider.
- Highest item level seen, next to the current one.

## 0.6.0 (test version), Dec 26, 2026
- Finished guild raids are shared inside the guild. You also see the raids you were not in, and one file on the website can hold everybody's raids. Without damage and healing.
- Only items that dropped in the raid count as a raid disenchant. Your own gear doesn't.

## 0.5.0 (test version), Dec 26, 2026
- New SR tab: soft reserves and who has the item as BiS.
- Any officer can paste the list from uncapped.win, also when they are not in the raid. The newest one wins and goes to everyone by itself.
- Every list has a check code that has to match uncapped.win. Changes and wrong copies are called out in chat.

## 0.4.0 (test version), Dec 26, 2026
- One line in your chat at login with the version, and one when it starts recording a dungeon or raid.
- Damage, healing, interrupts, dispels and deaths per boss, from the game's own meter. They stay on your PC.
- Every roll on an item, how long a run took, and how often you died.
- The window uses the colors of uncapped.win.
- Lighter: the readability test only runs by itself in raids.

## 0.3.1 (test version), Dec 26, 2026
- Fix: characters are always saved with first name and surname.

## 0.3.0 (test version), Dec 26, 2026
- Works by itself. No more buttons to press.
- Shares gear, enchants, professions and raid lockouts inside the guild.
- Loot tab: every drop, who has it now, and whether both sides of a trade confirmed it. Disenchants show too.
- Guild tab: professions for everyone, with an Enchanter tag.
- New dark window.

## 0.2.1 (test version), Dec 26, 2026
- First public test version.
- Tests what an addon can read in town, dungeons and raids.
- Record raids: bosses, pulls, who was there and loot.
- Two testers can check if their copies reach each other.
