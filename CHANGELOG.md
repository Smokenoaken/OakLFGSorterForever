## 1.2.0

- New modern look that matches OAK LFG Sorter on Retail and the OakUI window: icons down the side for Browse, List, Ratings, Help, Theme, Links, and Options, a forest header, and flat rows.
- New Theme panel with six styles, twelve accent colors including your class color or one you pick yourself, and a see-through background. Window size moved there too.
- Your accent color carries over. If you never picked one, it is now Oak Gold.
- The classic look keeps its title bar and colors. Switch in Theme, or from Options.
- The addon's version is at the bottom right of the window.
- Options is shorter and easier to read.
- Sharper logo, and a minimap button that is easier to read.

## 1.1.1

- Choose where Oak shows up on your quests. Options has separate switches for the quest log's right-click entry and for the quest tracker, including the small Oak icon in EllesmereUI's tracker.

## 1.1.0

- The tutorial is now Help, a menu of short topics you can take in any order: finding groups or players, listing yourself, reading the list, filters, ratings, and options. It opens the real panels as it explains them.
- Open Help any time from the title bar or with /sorter help. Finished topics get a check, and topics about new features are marked after this update.
- Filter by level range. Groups go by their leader's level, which the Level column now shows.
- Filter by playstyle.
- The Filters button lights up and counts everything narrowing the list, including roles and search text. Click its x to reset. If filters hide every listing, the list says so and offers a reset.
- When you're in a group, show only groups with room for all of you, including your group's picked roles.
- Hide a player or a group leader by right-clicking a row. Bring them back from Filters.
- Also search for listings in other languages.
- Listings with a friend or guildmate in them have a colored bar and say Friend or Guild under the name. Point at the row for details.
- Right-click a row to whisper, invite, or hide.
- Notes on listings are easier to read: larger, brighter, and on their own line across the row.
- With the GearScore (Forever) addon, point at a row to see the scores it knows. Turn on the GS column in Options to sort by GearScore. Groups go by their leader's score.
- Rate players with a thumbs up or down, and add a note. Only you can see your ratings, and they work on all your characters.
- After a dungeon, Oak asks how your group was. Turn it off in that window or under Ratings.
- New Ratings panel with people you grouped with recently and everyone you've rated.
- Rated players get a thumb beside their name in the list. Right-click a row to rate someone.
- Put the best rated first, or hide people you gave a thumbs down.
- Players' rows no longer spell out the class, since the name's color shows it. Point at a row to see the class.

## 1.0.0

- List yourself or your group from Oak: post, update, and remove a listing without opening Blizzard's window.
- List a group for a quest: right-click it in your quest log or tracker, or use From a quest in the listing panel. Oak picks the zone or dungeon and shows you the quest name to type in your note. EllesmereUI's quest tracker gets a small Oak button on each quest instead.
- Save listings you post often and pick them again later. WoW doesn't let addons fill in the note, so Oak reminds you what it said.
- Your filters, category, activities, and sorting are remembered for each character.
- Rows you've whispered or invited fade and get a check for two hours.
- Separate whisper messages for groups and players, with {role}, {activity}, {level}, {class}, and {name} filled in. Use example fills in a message to start from.
- Filters, Options, and the listing panel open beside the window, so they no longer cover the list. Turn it off in the Filters panel.
- The tutorial now covers filters, listing yourself, notes, and saved whispers. Replay it from Options.
- Left-clicking Blizzard's LFG eye opens Oak. Turn it off in Options. Right-click still works as before.

## 0.2.1

- New outlined role icons. Switch back to Blizzard's icons in Options.
- The sorter now opens in combat. Inviting and Blizzard's finder wait until combat ends.

## 0.2.0

- New layout with modern and classic looks. Switch in Options; modern also offers accent colors.
- Whisper and Invite buttons on every row.
- Groups show filled and still-open party spots, plus group size.
- "I can play" finds groups with an opening for any role you pick. "I need a" does the same for players.
- Zone, class, armor, and new-player filters share one Filters panel, with removable tags above the list.
- Options moved into the window, including window size and the saved whisper message.
- The list now starts with the newest listings. The window is larger: 800 x 594.
- A short tutorial walks through finding a group or finding players. Turn it off at any step or in Options.
- Armor filters account for characters below level 40.
- Updated the Patreon supporters list.

## 0.1.9

- Select multiple player roles to find players advertising any selected role, such as Healer or DPS.
- Player role selections remain independent of group filters and are retained when switching views.
- Any role and Clear filters reset the selected player roles.

## 0.1.8

- Added Need Tank, Need Healer, and Need DPS filters using Blizzard's reported remaining role slots.
- Combine group conditions such as Has Tank and Need Healer; groups must match every selected condition.
- Players retain independent Any role, Tank, Healer, and DPS filters. Switching views preserves each selection.
- Clear filters resets both player and group role selections.

## 0.1.7

- Fixed a search-state taint path that could trigger Blizzard's secret numMembers warning when browse results refresh.
- Category, activity, and own-listing searches now use Oak-owned selections without changing Blizzard's dropdowns or search flags.
- Preserved search retry behavior and added regression coverage for native-state isolation.

## 0.1.6

- Retry is now available immediately while a search is running.
- Added a two-second cooldown between retry clicks to prevent repeated requests.
- Removed the stalled-search waiting period and updated search status messages.

## 0.1.5

- Added a sortable Zone column showing the player or group leader's reported location.
- Added My zone and specific-zone filters, zone text search, and member locations in tooltips.
- Centered Roles / Size and Zone data while keeping names and notes left aligned.
- Expanded Note / Style by slightly narrowing Name / Leader and Zone without changing the window size or Age width.
- Automatically hide Activity when one activity is selected, giving its space to Note / Style.

## 0.1.4

- Refreshed the finder with warm Classic-style panels, rounded gold-trimmed buttons, and dropdown arrows.
- Added class-colored names and class icons to the Class / Armor panel.
- Added Tank, Healer, and DPS icons to the role selectors.
- Centered Type, Level, Activity, and Age values under their column headers.
- Fixed stale class and armor checkmarks after clearing filters and improved panel spacing.

## 0.1.3

General Bug Fixes

# v0.1.0

Initial Forever release.

- Compact Oak browser for shared player and group listings.
- Sortable columns, activity selection, role filters, and text search.
- Group tooltips show member names, classes, levels, and advertised roles.
- Whisper drafts and native solo-player invites.
- Access to Blizzard's listing editor and browser.
- Draggable Oak minimap button with saved position.
- Open / Close Sorter keybinding in the Oak LFG Sorter - Forever category.
- Saved window position, scale options, and optional auto-open.
## 0.1.1

- Fixed the Blizzard browser button on Forever builds that do not expose the legacy show helper.
- Added a supporters panel and saved custom whisper message setting.
- Double-clicking a group whispers its leader; double-clicking a player listing invites them when permitted.
## 0.1.2

- Added Forever class and armor filters with an Oak-styled flyout.
- Added supporters and social-link access.
- Fixed direct custom whispers and Blizzard browser fallback behavior.
