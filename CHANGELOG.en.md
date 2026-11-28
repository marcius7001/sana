# Sana — Version History

Healer unit frames for World of Warcraft. One source tree, two clients:
Midnight (`Sana.toc`, Interface 120005) and Forever (`Sana_Camelot.toc`,
Interface 16001).

This is the short English history: one line per version. The full changelog —
with the reasoning, the verified API references and the test notes for every
version — is kept in German in [CHANGELOG.md](CHANGELOG.md).

Newest version at the bottom.

| Version | Change |
|---|---|
| 0.1.0 | First end-to-end version |
| 0.1.1 | An XML comment broke the parser |
| 0.2.0 | Moving, saved position, pixel rounding |
| 0.3.0 | Seven bugs from an independent review |
| 0.3.1 | The name was hidden behind the health bar |
| 0.4.0 | Appearance, resources, auras, single unit frames, settings window |
| 0.4.1 | Rounded corners done right, and two bugs of our own |
| 0.5.0 | Templates, indicators, frame designer |
| 0.6.0 | New interface, indicator sources, threat border |
| 0.7.0 | Umlauts, character, font selection, module pages |
| 0.7.1 | Umlauts, really everywhere |
| 0.8.0 | Every unit frame has its own settings |
| 0.9.0 | The window looks like the game |
| 0.9.1 | The window could no longer be moved |
| 0.9.2 | The resource bar follows the rounding |
| 0.9.3 | The corner radius slider had stopped working |
| 0.10.0 | Six templates, font size, textures, minimap button |
| 0.11.0 | Drop shadow and gloss edge |
| 0.12.0 | Click casting per unit frame |
| 0.13.0 | A spell list to pick from |
| 0.14.0 | Icons instead of selection dots |
| 0.15.0 | The group frame did not notice its own member loss |
| 0.16.0 | Inheritance, and the member's target |
| 0.17.0 | The gloss slider had no effect |
| 0.18.0 | Indicator catalog and nine new sources |
| 0.19.0 | Sort the group by role |
| 0.20.0 | Auras are indicators |
| 0.20.1 | Two bugs found in game |
| 0.21.0 | The designer preview floats |
| 0.22.0 | Global scale and the portrait |
| 0.23.0 | The magnifier |
| 0.24.0 | The designer gets tidied up |
| 0.25.0 | Range |
| 0.26.0 | Range, done right this time |
| 0.27.0 | The fade transition |
| 0.28.0 | The header bar |
| 0.29.0 | The veil, and a unit frame that never faded |
| 0.30.0 | The veil is gone again |
| 0.30.1 | The target frame now fades like the members' targets |
| 0.31.0 | Every single unit frame can be switched off |
| 0.32.0 | Profiles, with import and export |
| 0.32.1 | Stronger compression, and select-all on click |
| 0.33.0 | Group preview from 5 to 40 |
| 0.34.0 | A shorter sidebar: tabs in "Appearance" |
| 0.35.0 | One look for all controls |
| 0.36.0 | Alignment, width, and a table instead of paging |
| 0.37.0 | The sidebar starts where the content starts |
| 0.38.0 | Click profiles: the bindings belong to the character |
| 0.39.0 | See dispels without waiting for a raid |
| 0.40.0 | The unit frame tints itself |
| 0.41.0 | First and last name on Forever |
| 0.41.1 | The header bar follows the button again |
| 0.41.2 | Toning down the green fill |
| 0.41.3 | The header bar, third time and right |
| 0.42.0 | The preview shows your own character |
| 0.43.0 | The ability bar |
| 0.44.0 | Heal prediction |
| 0.45.0 | Class color and an opacity slider for heal prediction |
| 0.46.0 | Reaction color |
| 0.47.0 | The portrait gets a shape |
| 0.47.1 | The window was cut off on the right |
| 0.48.0 | A slider for size |
| 0.48.1 | Class colors looked up |
| 0.49.0 | Spell ranks |
| 0.49.1 | What had no business on the portrait |
| 0.50.0 | The window can be resized |
| 0.51.0 | Permanent buffs get their own slot |
| 0.52.0 | The minimap button can be collected by button-bag addons |
| 0.52.1 | The button wears the golden ring |
| 0.53.0 | The resource bar becomes an indicator |
| 0.54.0 | The health bar becomes an indicator |
| 0.54.1 | The role stripe gets its border, and a diagnostic |
| 0.55.0 | Disposition color for the bars |
| 0.55.1 | `type(x) == "number"` does not protect against secret values |
| 0.55.2 | A drag that cannot calculate does not start |
| 0.55.3 | Dragging works again without gutting the preview |
| 0.55.4 | For four versions the question had been the wrong one |
| 0.55.5 | An empty template now looks empty |
| 0.56.0 | The list decides what is in front |
| 0.57.0 | The window gets wide, and everything in it grows along |
| 0.58.0 | The slider gets a number field and two buttons |
| 0.59.0 | Three rows on the left, and the buttons say what they do |
| 0.59.1 | The left column lines up |
| 0.60.0 | The catalog list is alphabetical |
| 0.61.0 | The list shows what the indicator is called |
| 0.62.0 | The slider shows what applies in the template |
| 0.63.0 | The background becomes an indicator |
| 0.64.0 | The preview shows the bar as it looks in game |
| 0.65.0 | Dispels: new icons, a flat tint, the test on the template |
| 0.65.1 | The tint was not visible on the template |
| 0.65.2 | The tint was underneath everything, and the ramp gets a slider |
| 0.65.3 | The colors: preset, verified, and one deliberate deviation |
| 0.66.0 | The threat indicator gets animations |
| 0.67.0 | The threat levels move to the indicator |
| 0.68.0 | The mouse wheel as click casting |
| 0.69.0 | Any key at all |
| 0.69.1 | The capture button jumped back |
| 0.69.2 | Keyboard keys now arrive |
| 0.70.0 | Hide indicators in the designer |
| 0.70.1 | A growing group killed click casting |
| 0.71.0 | Mouseover highlight |
| 0.71.1 | The highlight follows the rounding |
| 0.71.2 | The highlight was invisible in the designer |
| 0.72.0 | Truncation: long names no longer overflow |
| 0.72.1 | The dispel textures did not appear |
| 0.72.2 | The dispel texture belongs in a carrier |
| 0.72.3 | A real error from BugSack, and what BugSack says about the dispels |
| 0.72.4 | The map path must not carry a file extension |
| 0.72.5 | The report now says which version wrote it |
| 0.73.0 | A second dispel path: own fill, Blizzard colors it |
| 0.73.1 | The dispel slot now looks for debuffs |
| 0.74.0 | The status text knows four more states |
| 0.74.1 | The status text shows "Drinking" |
| 0.75.0 | A tenth source: "Rested" |
| 0.75.1 | The Zzz while standing, too |
| 0.76.0 | Twelve own bar textures, and a texture picker for all bar types |
| 0.76.1 | The type icon sits on the "Dispellable" slot, not on the debuff |
| 0.76.2 | Nothing behind the type icon any more |
| 0.77.0 | Indicator settings pages unified, swatches in the texture picker |
| 0.78.0 | The "Appearance" page is gone, the corner radius is in the designer |
| 0.79.0 | Free space around the button in the designer preview |
| 0.79.1 | A hidden "Dispellable" entry takes its tint with it |
| 0.80.0 | The "Threat" page is gone, the threat color belongs to the indicator |
| 0.81.0 | Bundled preset, "Profiles" at the bottom of the sidebar |
| 0.82.0 | Naming follows Blizzard's wording |
| 0.83.0 | English language variant |
| 0.83.1 | English: compound terms closed or hyphenated |
| 0.84.0 | `/sana preset write` |
| 0.85.0 | English commands |
| 0.86.0 | Opacity of all unit frames |
| 0.87.0 | Portrait (3D): the animated head of the character |
| 0.88.0 | Nine new catalog entries: My Target, defensives, phase, resurrection, summon, PvP, group number |
| 0.89.0 | English the way native speakers write it |
| 0.89.1 | "Range" page: the report block is gone |
| 0.90.0 | Click casting: "Max Rank" per binding |
| 0.90.1 | Resizing the window: everything moves along, on every page |
| 0.90.2 | Every character has its own click profile |
| 0.90.3 | "Choose Character" works on every key |
| 0.91.0 | Every character has its own settings profile |
| 0.91.1 | The name of the model addon no longer appears anywhere |
| 0.91.2 | Documentation in English: README, version history, addon notes |
| 0.91.3 | Range check candidates re-derived from LibRangeCheck-3.0; resurrection range for every class |
| 0.91.4 | Sana gets its own logo, shown in the addon list and on the minimap button |
| 0.91.5 | The logo sits at the top left corner of the options window |
| 0.92.0 | Class resources: optional round points and a custom color |
| 0.93.0 | Class resources: round points pack by spacing, and the bar can be stacked vertically |
| 0.93.1 | Class resources: width and height of a single point, shared by all points |
| 0.94.0 | Vertical option for auras, health bar, resource bar and cast bar |
| 0.94.1 | Hovering a unit frame no longer restarts the 3D portrait animation |
| 0.94.2 | Designer: the gap below the template row is gone |
| 0.94.3 | Combo points only show for rogues and for druids in cat form |
| 0.94.4 | The bundled starter preset is rebuilt from the current settings |
| 0.94.5 | A buff listed by a dedicated indicator no longer also shows in the general buff indicator |
| 0.95.0 | Long buffs are learned automatically and shown only in their own indicator |
| 0.95.1 | Changing the icon size of an aura indicator takes effect immediately |
| 0.95.2 | Long buffs stay visible in combat |
| 0.96.0 | Buff tracker: a list of group members missing the long buffs you chose |
| 0.97.0 | Buff tracker: an icon button per buff casts it on the next member missing it |
| 0.97.1 | Buff tracker: a slider sets the size of text and icons |
| 0.97.2 | Aura indicators on single unit frames wrap at the frame's real size after login; vertical stays vertical |
| 0.98.0 | Living group preview: invented members with moving health, buffs, curse, poison and death |
| 0.99.0 | Buff tracker: per buff, limit who needs it by role and class |
| 0.99.1 | Buff tracker: druid by form as a condition (cat, bear, moonkin, healer) |
| 0.99.2 | Buff tracker: the role/class list reads Everyone instead of Select and shows the condition set |
| 0.100.0 | Designer: adjustable grid over the preview with optional snapping while dragging |
| 0.101.0 | Designer: Align Flush closes small gaps and overlaps between bars, boxes and portrait with one click; one step of undo |
| 0.102.0 | Buff and long-buff indicators: block list picked from automatically learned buffs |
| 0.103.0 | Buff indicators: with Own Only on, chosen buffs can still be shown when cast by others |
| 0.103.1 | Buff tracker: druid form conditions follow the form worn right now; nothing is remembered |
| 0.104.0 | Designer: three clearly separated areas - Unit Frame heading, quiet box for layout tools, own panel naming the selected indicator |
| 0.104.1 | Designer: indicator panel sits lower; Unit Frame heading tinted like the panel's title bar |
| 0.104.2 | Designer: small header above the indicator list (Name / Hide) and a tooltip on the hide box |
| 0.105.0 | Designer: while it is open, the real unit frames of the selected template carry a red border; new starter preset |
| 0.105.1 | The red border on the real unit frame now also shows on pages with a unit frame selector, such as Click Casting |
| 0.106.0 | Click casting: mouse wheel bindings can require 2 to 4 notches before they fire |
| 0.107.0 | Buff tracker: tracked buffs and their conditions are now stored per character instead of per profile |
| 0.107.1 | Click casting: with "Max Rank" ticked, the spell selector now shows "Name (highest rank)" instead of the stored rank; the highest rank was already being cast |
| 0.108.0 | Resource bar: optional custom color ("Custom Bar Color" + "Bar Color" in the designer); without it the resource type still sets the color |
| 0.108.1 | Designer: checkboxes no longer sit alone in the right column; Class Color and Reaction Color share a row; the custom bar color sits with the other colors |
| 0.109.0 | Six new rendered bar textures (Tube, Grooves, Segments, Scales, Diamond, Sand) and ornamental frames for the "Frame" indicator (Steel, Gold, Bronze, Iron, Silver, Stone) |
| 0.109.1 | The indicator catalog now has an "Ornamental Frame" entry; before, the option was only reachable by changing an indicator by hand |
| 0.110.0 | Accent border for health, resource, cast and point bars (line with thickness and color) and four fine rendered accent frames (Steel, Gold, Iron, Silver) for bars and areas |
| 0.111.0 | New unit frame "Group Pets": the pets of group members in a movable window of their own, switchable for 5-player groups and raids, with its own template and settings page |
| 0.111.1 | The group pets window now has a preview, shown together with the group preview (two pets per five members) |
| 0.111.2 | Live group preview: health bars now move smoothly (staggered small hits and heal ticks instead of large simultaneous jumps); diseases and magic debuffs are simulated alongside curses and poisons |
| 0.111.3 | Live group preview: dispellable debuffs now also show their colored area or gradient, not just the icon |
| 0.112.0 | Raid: optional title bars "Group 1", "Group 2" ...; with them, members are arranged by their real raid group (new settings page "Raid") |
| 0.113.0 | Separate unit frame profiles per group size (up to 10, 25, 40): own look and grid per size, edited via the group preview (settings page "Raid") |
| 0.113.1 | Group size profiles now appear as entries in the unit frame list ("Group (up to 25)"); picking one edits that profile regardless of the current group size |
| 0.113.2 | Group size profiles now also appear in the designer's "Template" list, where they were meant to be |
| 0.113.3 | The base entry reads "Group (up to 5)" as soon as profiles for other group sizes are active |
| 0.114.0 | Designer: the preview window is docked to the right of the settings window at every start and follows it; drag its title bar to detach, right-click to dock again |
| 0.114.1 | Designer: the docked preview no longer drifts away from the settings window when the zoom is changed |
| 0.115.0 | Buffs indicator: new "Display" option (spell icon, color area, color gradient, or one of five shapes in a color of your choice) and an optional remaining-time bar; new catalog entry "Buff (Color Shape)" for tracking a single spell |
| 0.116.0 | Buffs indicator: custom spells – pick learned buffs and give each its own shape and color; they line up first and close ranks when one is missing; optional "Show Other Buffs" |
| 0.116.1 | Buffs indicator: the buff pick lists can be limited to your own class's spells (on by default) and filtered with a search box |
| 0.117.0 | Designer: a small info icon behind every setting – hover it for a short explanation of what the setting does (105 texts, German and English) |
| 0.117.1 | New "Settings" page (bottom of the sidebar): switch the info icons off, and choose one of six color themes for the window; info icons now reliably react to the mouse, eight help texts corrected, designer tools explained |
| 0.117.2 | Color themes now switch instantly, without reloading the interface; the designer's panels follow the theme |
| 0.118.0 | New optional "Tanks" window: everyone with the tank role (or assigned as main tank in a raid) is listed once more in a movable window of their own; it inherits look and click bindings from the group |
| 0.119.0 | Six sidebar pages become one: "General" with the tabs Group, Raid, Tanks, Pets, Buff Tracker and Range; contents and saved settings are unchanged |
| 0.119.1 | Info icons on every page: 54 more help texts for General (all six tabs), Unit Frames, Click Casting, Inheritance, Edit Mode and Profiles, plus the font picker |
| 0.120.0 | Status text can show how long someone has been dead, offline or AFK ("Show duration"); new "Getting Started" page with 21 short how-tos; one chat line when a guild or group member runs a newer version (can be turned off under Settings, `/sana update`); new tiled ornamental border "Gold Chain"; five hint lines in the Designer moved behind their info icons |
| 0.120.1 | "Gold Chain" border reworked: much finer, near-sharp corners, metallic shading, rendered at double resolution |
| 0.121.0 | New ornamental border "Leaf Chain": overlapping almond-shaped gold links, each with a raised rim and a round stud, rendered at four times the resolution |
| 0.122.0 | Three new high-resolution ornamental borders: "Wooden Bars" (crossed corners with brass studs, overhanging the frame), "Brass Profile" (slim brushed profile, mitred) and "Bronze Frieze" (carved zigzag with corner rivets) |
| 0.123.0 | New indicator "Low Health Warning (Border)": appears while health is below a threshold (default 35 %), pulsing red; works in combat through a health curve; `/sana warnung` shows diagnostics |
| 0.123.1 | New slider "Border Thickness" (1 to 8) for every border-type indicator, including the low health warning |
| 0.123.2 | Low health warning no longer relies on the health range setting (its curve covers both ranges) and fades through vertex alpha, aimed at the warning blinking permanently; `/sana warnung` reports more detail |
| 0.123.3 | Diagnostics only: `/sana warnung probe` steps the low health warning through six test states so the cause of the permanent blinking can be seen in game |
| 0.123.4 | Diagnostics only: second version of `/sana warnung probe` (hide the indicator, then each way of fading it), more detail in `/sana warnung` |
| 0.123.5 | Low health warning no longer blinks permanently: the fade now goes through the alpha of the colour, the only path that works while the pulse animation is running on this client |
| 0.124.0 | New bar texture "Wood": wavy grain with knots, greyscale so class colour, gradient and custom colour tint it |
| 0.124.1 | Designer: border settings of a surface are grouped (Border, Border Style, thickness and color for the plain line only, then shadow, then corner radius) |
| 0.125.0 | New slider "Own Scale" for each unit frame (player, target, target of target, focus, pet, group/raid, tanks, group pets); it multiplies the common scale and keeps the frame in place |
| 0.125.1 | German wording only: "Skalierung" instead of "Skala" |
| 0.126.0 | "Getting Started": every task has a "Go There" button that opens the page in question; clearer German labels (English: "Accent Border Style", "Duration Bar"); new "Colorblind Palette" checkbox under Settings › Appearance that colors the six debuff types in the Okabe-Ito palette |
| 0.127.0 | Designer: every setting that differs from its default shows a small accent-colored dot; clicking the dot restores the default of that one setting (the default is the catalog entry the indicator was created from) |
| 0.127.1 | The marker behind a changed setting is now a U-turn arrow instead of a dot (new graphic, needs a full client restart) |
| 0.128.0 | A page that does not fit (window dragged narrow, so texts wrap into more lines) now scrolls with the mouse wheel, with a thin position indicator on the right; pages that fit are unchanged |
| 0.128.1 | Checkboxes no longer show the restore-default arrow (they only have two states) |
| 0.129.0 | Designer polish: slider labels sit on the same line as list and checkbox labels; spacing above section headings; "Appearance" heading for auras; the "Content" list no longer shows internal source names, and reads "Always Visible" instead of "Fixed Text" for non-text indicators |
| 0.129.1 | Designer: the Unit Frame area is now a closed panel built like the Indicator panel (same fill, border, corner radius and title bar) |
| 0.129.2 | Designer: both panels have the same width and equal margins left and right (the page now uses the full content width) |
| 0.130.0 | Custom windows: create any number of extra windows showing group/raid members (all, tanks, healers or damage dealers), each with its own template in the Designer, same click bindings as the group; new tab General › Custom Windows, `/sana windows` (new file, needs a full client restart) |
| 0.130.1 | Custom windows can be shown when solo (new checkbox "Window When Solo", on by default): the window then holds your own character |
| 0.131.0 | Every group window (group, tanks, group pets, custom windows) can be switched on or off separately for solo, 5-player groups and raids |
| 0.131.1 | The animated group simulation now also animates the preview members in custom windows (invented names, moving health, deaths, buffs, curse or poison) |
| 0.131.2 | Spacing sliders of all four group windows now go up to 60 instead of 20 |
| 0.132.0 | Window titles can be shown as a small tab above the top left corner: for each custom window, the tanks window and the group pets window |
| 0.132.1 | Fix: the highlighted tab lagged one step behind the tab actually shown (on every tabbed page); General › Group tidied into a consistent three-column grid with a new "Visibility and Size" section |
| 0.133.0 | "First Steps" is now a table: title, explanation and a narrow "Go There" button in three columns, alternating row shading, more line spacing |
| 0.134.0 | Fonts and bar textures registered by other addons through LibSharedMedia-3.0 are offered in the texture and font pickers (prefixed "SM:"); the library is not embedded – it is used only if another addon loads it |
| 0.135.0 | All scale sliders in one place: the Unit Frames page now has two tabs, "Show" and "Scale"; the Scale tab holds the common scale and the own scale of every unit frame and group window – and, new, of each custom window. The sliders are gone from their former places |
| 0.136.0 | Custom windows can be fetched from another profile: the Custom Windows tab lists the custom windows of all other profiles on the account ("Name (Profile)"), and "Fetch window" copies one into the current profile – filter, layout, visibility, position, template and scale. The copy is independent of the original |
| 0.137.0 | New: boss frames. Up to five unit frames for boss1–boss5 in fixed slots, with their own template (initially inheriting look, layout and click bindings from Target), own scale, a new "Bosses" tab on the Unit Frames page (show, hide Blizzard boss frames, vertical/horizontal, spacing) and `/sana bosses`. Off by default |
| 0.137.1 | "First Steps" gains three entries (custom windows, boss frames, fetching a window from another profile) and the "Changing the Size" entry now points to the Scale tab; README updated for boss frames, group and custom windows, per-frame scale and LibSharedMedia |
| 0.137.2 | Fixed: after switching targets in combat, the target frame kept showing the previous target's buffs and debuffs until an aura changed on the new one. Aura displays of target, target of target, focus, member targets and bosses now refresh on the switch |
| 0.138.0 | New: a welcome window on the very first start, and a "What's New" window after an update that lists the most important changes since the version you last saw. Shown once, never in combat; the update window can be turned off on the Settings page. `/sana whatsnew` and `/sana welcome` show them at any time |
| 0.138.1 | Fixed: on the Bosses tab, "Hide Blizzard Boss Frames", "Stack Bosses Vertically" and "Boss Spacing" stayed greyed out after checking "Show Bosses" until you switched to another page and back |
| 0.139.0 | Comfort: the + and − buttons of every slider keep stepping while the mouse button is held; input fields now apply their text when you leave the field (click elsewhere or switch fields), not only on Enter – Escape still discards |
| 0.139.1 | The Click Casting page is compact: a binding takes one row (32 instead of 84 units). The line below a binding now appears only where it adds something – a warning, an invalid entry, a macro text, a typed spell ID, a replacement spell |
| 0.140.0 | The language now switches immediately, without /reload (Profiles page, "Language"). Also fixed: the edit-mode handles ("Player", "Target", "Group" …) were shown in German on an English client |
| 0.141.0 | New languages: French, Spanish and Russian (926 texts each). Sana follows the client (frFR, esES/esMX, ruRU) or the choice on the Profiles page; game terms use each client's own wording. Texts missing in a language fall back to English. Fixed: a few labels (Target, Focus, Pet, roles …) were taken from client strings and stayed in the client language after switching |
| 0.142.0 | Inheritance page: a new "Keep as Own" button next to each inherited area ends the inheritance and keeps the inherited values as the frame's own – set up a base configuration, then adjust individual unit frames. Choosing "own" in the list still only ends the inheritance |
| 0.143.0 | New indicator "Mana Light (Healers)" in the designer catalog: a dot that is green from 80 % mana, yellow from 30 % and red below, shown only on healers. Works in combat (the client evaluates a color curve; the value is never read). `/sana mana` reports which path is in use |
| 0.143.1 | The limits of the mana light are adjustable per indicator: "Green From (% Mana)" and "Yellow From (% Mana)" in the designer (defaults 80 and 30) |
| 0.144.0 | Custom windows can be sorted by role: a new "Sort by Role" checkbox per window, using the role order set on the Group tab |
| 0.145.0 | New "Boss Debuffs" indicator in the designer catalog (shows what the client flags as a boss debuff, no spell lists needed); custom windows can be limited to raid groups |
| 0.146.0 | Back button at the top right of the settings window: returns to the page and tab shown before (history of ten steps), e.g. after jumping from "First Steps" |
| 0.146.1 | Fix: the Back button did not react to clicks (it sat beneath the window drag handle) |
| 0.147.0 | Profiles switch without /reload (immediately; in combat after combat ends); `/sana profile <name>` switches too; fixes three login glitches when a character logs in with a different profile than the previous character (indicator events, minimap button angle, fonts) |
| 0.147.1 | Profile page: the Delete button now explains that it deletes the profile typed into the "Name" field and lists which profiles can be deleted; it also accepts a name copied from the list with its character count |
| 0.148.0 | Profiles page: new selection list for delete and export – the chosen profile is deleted or exported (before: the name typed into the field was deleted, and export always took the active profile) |
| 0.148.1 | Profiles page: the export/import string now sits in a larger, six-line box with mouse-wheel scrolling |
| 0.149.0 | Profile by place: "Profiles" page, new "By Place" tab – one profile per place (open world, dungeon, raid, battleground, arena, scenario), loaded on entering; your previous profile returns when you leave. Experimental: hide windows of other addons at the same places. New command `/sana place` |
| 0.150.0 | Two new text indicators in the designer catalog show whose pet it is: "Name with Owner" ("Wolf (Nolaf)") and "Pet Owner" |
| 0.151.0 | Windows with a title tab (tanks, pets, custom windows) can be dragged by that tab – outside combat, without Edit Mode |
| 0.152.0 | Click casts with "Max Rank" now pick, per group member, the highest spell rank that member's level can receive (fixes "target level too low" on low-level players); toggle on the Click Casting page, report via `/sana rank` |
| 0.153.0 | The group window can have a title tab too ("Group with Title Tab" on the Group tab) and be dragged by it outside combat |
| 0.154.0 | New, opt-in action log: a small movable window logs each of your own spells with time, icon, spell and rank, target and outcome (casting, success, failed, interrupted) – "Action Log" tab on General or `/sana actions on`; no healing amounts, the combat log is closed to addons. The language choice moved from Profiles to Settings |
| 0.155.0 | Action log window redesigned: title bar with class-colored accent line, header row with column names (Time, Spell, Target, Outcome), alternating row shading, 1px border, theme colors; resizable by a grip at the bottom right – width goes to the Spell and Target columns, height snaps to whole rows (3–15) |
| 0.155.1 | Bundled preset refreshed (as of 2026-11-18): now includes templates for raid sizes 10 and 25, tanks, pets, boss and one custom window |
| 0.155.2 | Diagnostics only, no fix yet: `/sana locks` reports access constraints, forbidden and secret aspects on the unit buttons, and Sana now records the state whenever the client reports a forbidden or blocked action for it (investigating "RunMacroText() forbidden" in combat) |
| 0.156.0 | The 3D portrait indicator can turn black and white when the character is dead or offline ("Gray when dead" / "Gray when offline" on the indicator in the Designer; on by default for newly added 3D portraits, tick once on existing ones) |
| 0.157.0 | The buff tracker now downranks for low-level targets like click casting does: its button casts "Name(Rank N)" when the highest rank is too high for the character it points at; the existing switch "Adjust Rank to Target Level" on the Click Casting page governs both |
| 0.157.1 | When a character is dead or a ghost, health bar, health text, resource bar and resource text now show 0 |
| 0.157.2 | Designer: more space above the first heading ("What Is Shown") in the right column |
| 0.158.0 | Designer grid now covers the whole template window instead of only the unit frame, and the new "Dark Grid" checkbox draws it in black for light class colors |
| 0.158.1 | Designer: removed the faint "Layout Tools" label that showed through behind the new "Dark Grid" checkbox |
| 0.159.0 | Boss frames no longer appear in the group preview; they have their own "Boss Preview" checkbox on the Bosses tab (or `/sana boss preview`), which shows all five slots under a "Bosses" title tab and ends when combat starts |
| 0.159.1 | The 3D portrait now fades together with its unit frame when the target is out of range (and follows the base opacity) |
| 0.160.0 | "Also Show a Buff from Others" (the exception list to "Own Only") now only takes effect on characters who can cast that buff themselves, so a druid's exception no longer shows on a priest sharing the profile; the bundled preset no longer ships buff lists |
| 0.161.0 | New indicator source "Charmed" (catalog: Charmed (Border) / Charmed (Fill)) marks mind-controlled group members in purple with a freely selectable color; the status text now shows "Feigning" instead of "Dead" for hunters feigning death, and they keep their health and resource values |
| 0.162.0 | New text indicator "Threat (Percent)" in the catalog: shows threat as a number – on friendly frames that character's threat on your target, on target/focus/boss frames your own threat on that enemy |
| 0.163.0 | Buff Tracker: new per-buff option "Only Myself" for buffs that can only be cast on yourself (e.g. Inner Fire) – the tracker then checks only your own character instead of listing the whole group as missing |
| 0.164.0 | Click Casting: new "Stop" checkbox per binding – puts `/stopcasting` in front of the spell, so whatever you are currently casting (e.g. shooting with a wand) is cancelled first |
| 0.165.0 | Right-clicking the minimap button now opens a quick-toggle menu: Move Unit Frames, Member's Target and Action Log (moving frames used to be the right-click itself) |
| 0.165.1 | Quick-toggle menu on the minimap button: added "Tank Window" |
| 0.166.0 | Aura indicators (buffs, debuffs, long-term buffs, boss debuffs, cooldowns): new "Fill Direction" (right/left, down/up) and "Wrap After" (icons per row or column) – e.g. extra columns can now open to the left, and the row length no longer depends on the unit frame size |
| 0.167.0 | Designer: "Appearance per Spell" for buff and long-buff indicators is now a guided two-step flow – one list to choose or add a spell, then display and color for exactly that spell, plus a line showing what is already configured |
| 0.167.1 | Fixed: dragging a window by its blue handle in combat triggered a blocked-action message – moving is now cleanly refused in combat. Diagnostics: Sana now records when the client denies a unit frame its secure access on mouseover |
| 0.167.2 | Click Casting page: the "Match Rank to Target Level" checkbox moved from the bottom right up into the heading line, above the per-binding checkboxes it belongs to |
| 0.168.0 | Name text and other plain text indicators: new "Text Color per Class" – give individual classes their own text color (e.g. dark text for priests on the light class-colored health bar); takes priority over color and class color, players only |
| 0.168.1 | Click Casting: the spell list for group frames now also shows spells that work on friend and foe (e.g. Dispel Magic) – only spells the client marks as harmful are left out |
| 0.168.2 | Threat display: the border no longer gets stuck in combat when your target changes or is lost; a new profile gets the threat border from the start; far less work per threat event in raids (only the affected frame is refreshed) |
| 0.168.3 | Designer tidied up: "Text", "Texture Path" and "Stack Vertically" only appear where they have an effect; the ineffective "Border Color" for debuffs is removed; role icon color now also applies in game; mana light "Yellow From" is kept below "Green From" visibly; accent border thickness works up to 8 on bars; "Pets/Tanks per Row" up to 40, group target offset up to 200; help now lists every command (new: warning), and "zurück" is accepted; status text: "Drinking" now takes precedence over "AFK"; a status text timer no longer leaks into another text after indicators are rebuilt |
| 0.168.4 | "/sana reset" and "/sana characters reset" used in combat are now carried out after combat instead of leaving the frames in place; internal: the test harness now fails when a protected frame method is called in combat |
| 0.168.5 | Hardening for combat: several places compared values from the client before checking whether they are readable (cast bar, action log, pet name with owner, heal prediction, raid group number, translations) – they now check first; internal: the tests run on an interpreter that fails on such comparisons |
| 0.168.6 | Combat: a member joining during combat gets a correctly sized frame afterwards; dragging a frame into combat now ends cleanly when combat starts (also the buff tracker window); several scale slider steps during combat add up correctly; one failing part no longer stops the others when deferred work is carried out after combat; toggling "hide Blizzard frames" twice in combat no longer leaves the first choice pending |
| 0.168.7 | Profiles: a new, empty profile now gets the default buff, debuff and dispellable aura indicators when you switch to it; on login the action log and default auras are set up from your own profile instead of the previous character's; a custom window created as "empty" now stays empty after a reload |
| 0.168.8 | Display: the health bar color gradient now follows health on every change; when someone moves up to the same group slot during combat, name and class color update at once; the gray 2D portrait follows death, resurrection and connection; status text timers restart when nobody was looking at the unit; cast bar no longer shows the previous target's spell for up to a second; small fixes for reused indicators (text height, icon crop, target count) |
| 0.168.9 | Raid load: a group event that changes nothing no longer rebuilds every unit frame (each button remembers who is on it by GUID); the group target ticker refreshes only the sources its template uses instead of all 29; the buff tracker ignores aura events from nameplates and other non-group units and while it is off; health events for units without a unit frame return at once |
| 0.168.10 | Test harness: nine aura test runs no longer pass when aura containers are missing; an event handler that throws now fails the run; syntax check requires luac 5.1; per-run time limit; new tests for version messages, max power, long buff learning, base opacity floor and the first container probe in combat. Addon: removed five functions nobody called, corrected one comment |
| 0.168.11 | Click Casting: new "Target" checkbox per binding -- also targets the clicked unit (/target [@mouseover]) before the spell is cast |
| 0.168.12 | Moving: opening the game's Edit Mode now also shows Sana's blue drag handles, closing it hides them again; if you had moving switched on before, it stays on |
| 0.168.13 | Edit Mode: Sana's unit frames now use the game's own selection frame there (blue on hover, yellow with the frame's name once clicked) and are dragged by it; outside Edit Mode the blue handles stay as before |
| 0.168.14 | Edit Mode: new panel next to the game's Edit Mode window with one checkbox per Sana unit frame; an unchecked frame shows no selection frame in Edit Mode (requires a client restart, new file) |
| 0.168.15 | Edit Mode: clicking a Sana unit frame opens a small dialog with its own scale slider (50-200%), a button to move that frame to the screen center and a button to Sana's settings |
| 0.168.16 | Edit Mode: the scale slider is smooth now -- 1% steps instead of 5%, and the expensive refresh of all unit frames runs once after you stop dragging instead of on every step |
| 0.168.17 | Version check: a version message only counts as sent when the client actually accepted it; a refusal (no guild, no group) no longer blocks the channel for a minute; /sana update shows refusals and the last result |
| 0.168.18 | Group: a unit frame no longer ends up empty after combat when someone left and a replacement arrived in the same fight; unit frames are fully refreshed again after a loading screen and on group changes (the 0.168.9 shortcut is reverted); with role sorting a frame now shows who really sits on its unit during combat; a group profile switch (5 to 10 players) no longer keeps the old bar geometry |
| 0.168.19 | Edit Mode: these unit frames, their checkbox panel and dialog now hide while the game locks Edit Mode (keybindings, settings) and return with it; no selection during combat (avoids tainting Blizzard elements); the selected frame stays yellow and turning movers off clears the selection; the checkbox panel switches to one column when two do not fit beside the Edit Mode window; frames added or a profile switched while Edit Mode is open are picked up at once |
| 0.168.20 | Movers: when combat starts the movers (and Edit Mode selection frames of these unit frames) now disappear so they no longer swallow clicks on the unit frames; they return after combat exactly as you left them |
| 0.168.21 | Tanks, group pets and custom windows: when the person behind a unit changes during combat (a warlock summons another demon, a tank is replaced), the unit frame now shows the new one at once instead of the previous one until combat ends |
| 0.168.22 | Status text timer ("Dead 3:20") no longer restarts after a loading screen; tanks, group pets and custom windows skip the expensive size refresh on group events that change nothing; a module error while creating or clearing a unit frame no longer stops the others; version check waits ten seconds after a refusal instead of asking again on every group event; internal: test harness hardened (typed secret values, argument checks, forbidden combat actions fail every run) |
| 0.168.23 | Dispellable Debuffs: new option "Blinking Icon" in the designer -- the icon pulses while a dispellable debuff is present (played by the game itself through the aura button's own animation interface, so it also works in combat) |
| 0.168.24 | A group member invited while out of range now gets the right class color as soon as the client receives their data (no reload needed); a long buff cast over someone else's buff is now picked up even when its spell was not known yet (the second aura update within a second is no longer dropped) |
| 0.168.25 | Dispellable Debuffs: the blinking icon is adjustable -- two new sliders in the designer, "Blink Duration" (one blink there and back, 0.2 to 3 seconds) and "Blink Depth" (how far the icon fades, 10 to 100%) |
| 0.168.26 | New indicator "Loss of Control": shows when a unit is stunned, feared, polymorphed, silenced and the like -- as the spell's icon, as the game's own text or as a border (designer presets "Loss of Control Icon" and "Loss of Control (Border)") |
| 0.168.27 | New indicators "Private Aura 1" and "Private Aura 2": a spot on the unit frame where the game itself draws private auras (boss mechanics addons may not read), with cooldown swipe; size and position come from the indicator (designer presets "Private Aura 1" and "Private Aura 2") |
| 0.168.28 | Three new indicator sources with designer presets: Assistant, Main Tank and Main Assist (the game's own icons, as symbol, box or border); the status text now also shows "DND" (Do Not Disturb), ranked after AFK |
| 0.168.29 | Designer: the catalog ("Create: from Catalog") is split into seven groups shown as submenus (Texts, Bars, Auras, Group and Roles, State, Highlights, Appearance), alphabetical within each group, with a scroll limit as a safeguard; it no longer exceeds a Full HD screen |
| 0.168.30 | Tapped enemies turn gray wherever "Reaction Color (NPC)" is enabled (same rule as the default target frame); the resource bar shows a group member's alternate power in encounters that flag it for raid frames (same rule and color as the default raid frames) |
| 0.168.31 | Fixed: presets dropped the Click Casting inheritance while keeping the "already set up" markers, so after loading the preset group pets, tanks and custom windows used two default lines instead of the group's bindings; presets now keep the inheritance, the shipped preset is corrected, and affected profiles are repaired once at login (only where the window's own bindings are still the untouched defaults) |
| 0.168.32 | Completing the indicators: Totem 1 to 4 (own character), Voice Chat Icon (who is speaking), Honor Level and Combat Numbers as new sources with designer presets; the role updates on vehicle enter/exit and shows the vehicle icon; unit frames are ping targets and show the ping icon when the unit is pinged (the game's own templates) |
| 0.168.33 | Cast bar: empowered spells (Evoker) are handled - the three empower events, the dedicated duration object including hold time, the bar fills instead of draining, and stage marks sit where each stage begins (positions from the stage percentages, no width arithmetic; without readable percentages the bar runs without marks) |
