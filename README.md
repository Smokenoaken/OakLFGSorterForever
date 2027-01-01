# Oak LFG Sorter Forever

A compact Oak browser for WoW Forever's shared player and group listings.
Targets interface 16001; reviewed against Blizzard UI source for 1.60.1.70235.

Browse players and groups together in a familiar Oak window, then whisper a
leader or invite a solo player using Forever's native group finder flow.

## Features

- One sortable list with All, Groups, and Players filters.
- A modern look that matches OAK LFG Sorter on Retail and the OakUI window, with six styles,
  twelve accent colors, and a see-through background. The classic look is still there.
- Open party spots drawn on every group, and Whisper or Invite on every row.
- Role, activity, level, zone, class, armor, playstyle, text, and new-player-friendly filtering.
- A filter for groups with room for your whole group.
- Hidden players, and listings in other languages.
- A mark on listings that have a friend (blue) or guildmate (green) in them.
- Listing notes on a full-width line of their own in each row.
- Known scores in tooltips when the GearScore (Forever) addon is installed, with an optional sortable column.
- Class-colored member names, levels, classes, and roles in tooltips.
- Help: a menu of short topics that point at the real controls. Open it from the side of the window.
- A pinned row for your own listing.
- Private thumbs up or down and notes for players, with a recent players list and a question after dungeons.
- Native whisper and invitation actions.
- Post, update, and remove your own or your group's listing, and save listings for later.
- Remembered searches, marks on people you've contacted, and whisper messages that fill in details.
- Draggable minimap button, keybinding, saved window position, and scale options.

[Download releases](https://github.com/Smokenoaken/OakLFGSorterForever/releases)
| [Report an issue](https://github.com/Smokenoaken/OakLFGSorterForever/issues)

Tagged GitHub releases publish through the marketplace workflow to CurseForge
project 1729476 and Wago project rNkg0BNa. The repository needs `CF_API_TOKEN`
and `WAGO_API_TOKEN` Actions secrets; the workflow warns separately if either
one is missing.

## Use

- `/sorter` or `/oaklfgforever`: open or close the window.
- `/sorter reset`: reset position and scale.
- `/sorter help`: open the window with Help.
- `/sorter rate`: rate your party. `/sorter rate First Last` rates one player.
- Keybindings: under Oak LFG Sorter - Forever, bind Open / Close Sorter.
- Blizzard's LFG eye: left-click opens Oak, in the game menu or by the minimap while listed.
  Turn it off in Options. Right-click and the group finder key still go to Blizzard.
- Minimap button: left-click to toggle, right-click for options, drag to reposition.
- Choose a category and one or more activities, then browse the results.
- All / Groups / Players filters share one list. Your listing stays pinned first.
- Click column headings to sort; click again to reverse. Scroll for more rows.
- With GearScore (Forever) installed, point at a row to see any score that addon has saved.
  It only knows players you've been near or who shared their score, so the GS column is off
  until you turn on Show GearScore column in Options. Click GS to put the highest first;
  players it has no score for show a dash and stay last. Groups use their leader's score,
  and tooltips show each known member. Oak only reads that addon's
  saved table (`GearscoreForeverDB.players`, checked against version 1.6.5).
- In All or Groups, **I can play** shows groups with an opening for any role you
  pick, using Blizzard's reported remaining slots. Missing vacancy data does not
  count as an opening. In Players, the same buttons become **I need a** and match
  advertised roles. The two selections are kept separately.
- **Filters** holds level, zone, class, armor, playstyle, new-player-friendly, and Group
  already has, which requires every role you pick. Active filters appear as tags; click one to
  remove it. While anything narrows the list, the Filters button is filled in and its x
  resets everything except the tab. Your own listing stays pinned.
- Level filters use a group leader's level. Listings with an unknown level are left out.
- **Has room for my whole group** works while you're in a group. For parties it also checks
  that every role your members have picked is open. Listings of unknown size are left out.
- Right-click a row to hide that player or that leader's groups on all your characters.
  Undo it with the Hidden button in Filters.
- The language button in Filters adds languages to your own and searches again.
- Options switches the role icons between outlined ones and Blizzard's.
- Faded role icons are spots a group still needs. Listings larger than a party
  show role totals instead.
- **Ratings** at the side of the window lists recent players and everyone you've rated. Click a thumb
  to rate, click it again to take it back, or click a name to add a note. You can also
  right-click a row in the list. Groups show their leader's rating.
- Best rated first puts your thumbs up on top and thumbs down last.
- After a dungeon, Oak asks about your group once you leave it or have been outside for 20
  seconds. It needs a boss kill or five minutes inside, never opens in combat, and skips raids.
- Ratings are saved in OakLFGSorterForeverDB on your computer and never sent to anyone.
- Whisper opens an unsent chat draft, or sends your saved whisper message right
  away if you set one in Options. Double-clicking a row whispers or invites.
- Invite is available for eligible solo listings, subject to native permissions,
  group capacity, and combat. It does not use Retail applications.
- The window opens in combat. Inviting, posting, and Blizzard's finder wait until
  combat ends. During boss fights WoW hides listing details from addons, so the
  list stays as it was until the fight is over.
- List yourself / Edit my listing opens Oak's listing panel. Posting needs a click, and
  only a group's leader can post for it. The note is Blizzard's own text box, shown
  inside the panel, because WoW blocks addons from writing it. Blizzard's finder opens
  the normal window as a backup. Use `/sorter` to return.
- From a quest, or right-clicking a quest in the log, fills in the listing for it. The
  activity is matched by the zone or dungeon name the quest log files the quest under.
  Works in Blizzard's tracker too. EllesmereUI's custom tracker shows a small Oak button
  beside each unfinished quest, through its public row API. Show Oak in, under Options,
  turns the quest log and the quest tracker on or off separately.
- Quest names have to be typed in the note. `CreateListing` has a `questID` field, but
  Forever accepts it and then lists nothing, so Oak doesn't send it.
- Whisper messages can use `{role}`, `{activity}`, `{level}`, `{class}`, and `{name}`.
  Groups and players each have their own message.
- Filters, category, activities, and sorting are saved per character. The last search
  runs again the first time you open the window. Search text is not kept.
- Filters, Options, and the listing panel share a place to the right of the window, or to
  the left near the screen's right edge. They cover the list only when the screen is too
  narrow, or when Open panels beside the window is off in the Filters panel.
- Theme includes the look, style, accent color, background opacity, and window size. Options
  has a button for it in the classic look, which has no side navigation.
- Options includes role icons, the whisper message, Blizzard's
  level filter, and an optional auto-open setting. Auto-open defaults off.

The default window is 864 x 610 (800 x 594 in the classic look) with nine pooled rows. Drag the header or side to
move it. Escape closes it when the search box does not have keyboard focus.
Both looks share one layout: Skin.lua holds the colors and widgets, Shell.lua the header and side navigation, UI.lua the window, Theme.lua the theme panel, Listing.lua the listing panel, Ratings.lua the ratings.

## Installation

Place the `OakLFGSorterForever` folder in:
`World of Warcraft/_forever_/Interface/AddOns/`.

Enable **OAK LFG Sorter - Forever** in the AddOns list. Reload the UI; if the new
addon is not listed, restart the client. This has its own SavedVariables and
does not depend on the Retail OakLFGSorter addon or EllesmereUI.

## Release delivery

Push a version tag and let the Validate and package workflow publish the GitHub
release and ZIP. Marketplace delivery uses the repository's configured webhooks:

- CurseForge receives push events and packages new tags from this repository.
- Wago receives release events; release automation targets Classic Forever.
- Keep webhook URLs and signing secrets in GitHub's webhook settings, never in source.
- Check webhook delivery separately from marketplace publication. CurseForge files
  can remain Under Review after a successful build and notification.

The Manual marketplace upload workflow is an optional recovery path. It requires
both API tokens and an existing release tag; it does not run automatically.

## Validation

- Lua 5.1 syntax checked for the addon files.
- Data, action, and lifecycle checks run with mocked WoW APIs (tests/model.lua).
- UI startup, drawer, scroll, and state checks run with mocked frames (tests/ui.lua).
- The browser has been shown in-game on Forever. Automated checks use mocked
  game APIs and do not establish server invitation behavior or taint safety.

Live checks: open the window; search an activity with both players and groups;
change filters and sort order; refresh after selecting a row; whisper a group
leader; invite an eligible solo player; edit your listing; close/reopen; reload
and verify saved position. Check alongside EllesmereUI's finder skin.

## Implementation references

Blizzard's extracted UI source, pinned to build 70235:
https://github.com/Gethe/wow-ui-source/tree/a84e2b1b41d3d4137127c07e4da448aa3251d6f1/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle

Uses the native search controls and invite helper. No application queue,
automatic whispers, automatic invites, polling, or replacement scripts on
Blizzard frames. The listing panel borrows Blizzard's note box and returns it on close. The UI is built on first open, and search events are registered
only while the Oak window is shown. Ratings.lua listens for group, zone, and boss events so it can
ask after a dungeon. Existing Oak font and logo assets are used.

Engineering approach informed by Ellesmere's contribution guidance:
https://github.com/EllesmereGaming/EllesmereUI/blob/main/.github/CONTRIBUTING.md
