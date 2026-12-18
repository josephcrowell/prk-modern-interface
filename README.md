# Modern UI for Project Rubi-Ka

A fork of Spiritech's Modern UI add-on (version 1.4.0) for the Project Rubi-Ka client. This
README lists what the fork adds that is in neither the original Modern UI nor the client's
built-in interface, and then what it brings in line with the current client.

## Install

1. Copy the folders under `packages/` into the client's `UI/Addons/` folder.
2. If you build from source, run `./build.sh` first. It exports the SVG icons in `icons/` to
   PNG files in each package's `assets/` folder (Inkscape is required).
3. Restart the client fully. It reads add-on manifests only at launch.
4. In Options, Interface & HUD, UI packages, choose the Modern package for each window.

To make a release zip, run `./package.sh` (needs `zip`, `xmllint` and Inkscape). It writes
`dist/prk-modern-interface-<version>.zip`, with each package as a top-level folder, after
checking that the tree is committed, every manifest has the same version and an apiVersion,
and every required package is included. Raise the version in every `package.xml` first: a
published version cannot be replaced.

## New Modern windows

The original Modern UI left these windows to the built-in interface. Each keeps the built-in
logic and bindings, in the Modern window frame and colours:

- **Agg/Def**: our own flat slider, with a teal fill towards Defensive and orange towards
  Aggressive, from the centre.
- **Faction**: drawn standing bars. Rising is green, falling is red and fills from the right,
  and Guardian is amber.
- **Friends**: a flat input, our own Notify checkbox, and text buttons for adding and removing
  notes.
- **Perks**: flat tabs and rows, drawn status marks, alien perks in green, and a drawn cooldown
  bar.
- **Raid**: flat team panels, and member lines in the Modern Team style.
- **Raid bars**: drawn health bars in the Team colours, a thin nano bar, and a fade while the
  member is out of view (as in Notum Dovvetech).
- **Chat configuration**: flat list panels, flat rows and our own checkboxes.
- **NPC dialogue**: our own icons for Describe, Info, Give, Shop, Accept and Cancel. Answers
  stay listed, faded, while the NPC replies (as in Notum Dovvetech).
- **Tradeskills**: flat item slots and our own quality slider.
- **Knowledge**: flat item cells.
- **Team invitations**: the Join Team prompt on the Modern translucent background.
- **Logout progress**: a flat box with the seconds left and a gold bar.
- **Zone notices**: a large zone name with smaller lines under it (Notum Dovvetech's sizing).
- **Telegraph announcements**: the server's colour and fade, with a plain black shadow. Long
  announcements wrap to fit the screen.
- **Loot Roll**: team loot rolls on flat cards, with the item's rarity outline and glow, a
  drawn timer bar, and flat Need, Greed and Pass (or Take, Release and Forfeit) buttons.
- **Achievements**, **Team search**, **Battle Station sign-up** and **Battle Station map**:
  included, but the client does not yet let add-ons replace these windows, so they are
  untested.

## Look

- Flat buttons in every Modern window: black with square corners and a grey border, white on
  hover, and blue while pressed or switched on.
- Our own images for the title bar's info, pin and close buttons, and for the Control Center
  minibar. A minibar icon turns teal while its window is open.
- Control Center menus open in the square context style, as in Notum Dovvetech.
- The active shortcut bar has a yellow grip.

## Control Center

- **Pets window**, drawn by the Control Center:
  - each pet row has icons for Attack or Heal, Follow, Wait, Guard, Behind, Report and
    Terminate, and each icon commands that row's pet;
  - Guard, Behind, Report and Terminate can each be hidden from the window menu;
  - the width can be dragged, and the window remembers its width, position and whether it
    was open.
- **Lock in place** for the NCU and credits boxes, from their right-click menu.
- **Rollup panel**: it fits the windows docked in it, and docked windows get our minimize,
  maximize and close buttons.

## Status bars

Health, Nano, Experience and Alien Experience bars, adapted from Ra Curved Bars:

- straight (the default) or curved, and horizontal or vertical;
- Flip curve on curved bars, and Flip on straight vertical bars to put the numbers on the other
  side;
- lock in place, and snapping: each pair (Health and Nano, Experience and Alien Experience)
  snaps to mirrored positions across the screen's centre line.

## Chat and combat text

- **Name and tell alerts**: a banner when someone says your name or sends you a tell
  (optional). The banner widens for long lines, then wraps.
- **XP and credits per hour strip**: session XP, alien XP and credits per hour, time to level
  and a session clock (optional, from Notum Dovvetech's Intel).
- **Sneak indicator**: a movable, lockable pill showing CLOAKED, SNEAKING or DETECTED.
- **Floating combat text**: Merge quick hits adds up hits landing on one target within half a
  second. Pop big hits shows criticals and hits near your best of the session large, in gold
  (both from Notum Dovvetech, both optional).

## Targets

- Hostile target bars are filled with the target's consider colour (grey, green, yellow,
  orange or red) instead of always red.
- Target bar text is bold and white. The grey, green and yellow bars are drawn darker so
  the text stays readable.

## NCU

- **Buff Watch layout** (adapted from Notum Dovvetech): your buffs with the time left and
  expiry warnings, then the nanos on your target. Your own nanos on the target are timed rows;
  other people's are one row of icons.

## Inventory

- In grid mode, every slot of the inventory, bags, bank and loot windows is a square, as in
  Wear, so empty slots are easy to see, in any sort order. The trade window's drop strip and
  the NPC Give items panel get the same squares.
- Drop an item anywhere in a container's grid to put it in that container's first free slot,
  not only on another item.

## Nano programs

- A **Favorites** tab, and Add to list and Remove from list buttons in the details panel, saved
  per character. Tabs filter by list, and Table sort becomes Auto arrange.

## Missions and maps

- **Detailed mission tooltips**: Info saves each mission briefing it shows, and a Detailed
  setting of the Mission tooltip detail option shows it when you hover the mission.
- **Route to mission** on the world map: a dotted line from you to the mission marker. It can
  be turned off from the map menu, and the choice is remembered.
- **Compass**: the waypoint marker glows from red to green over the last 250 m, turns into
  edge arrows when the waypoint is behind you, and eases onto the centre line.

## Compatible with the current client

The client and its built-in interface changed after the original Modern UI. These Modern
windows now work with those changes and offer the same built-in features:

- **Shortcut bars**: work with the client's new casting shade on slots (the old slot badge is
  gone), and have the built-in previous and next row buttons, the row number, and the Number of
  shortcut bars and Add newly learned nanos options.
- **Nano programs**: provide the client's new tab callbacks, so the window loads again; dropping
  a nano on a school tab switches to that school.
- **Control Center**: Settings opens the Options window, and the FPS display option shows under
  Interface & HUD.
- **World map**: the built-in Weather toggle and legend (the choice is remembered), and
  double-click zoom on the spot under the pointer.
- **Target NCU**: the built-in options for the nano target's and the fight target's NCU, under
  Combat, Targeting.
- **Target panels**: the target's target, behind the built-in Show target's target option.
- **Wear**: Lock All Slots and Unlock All Slots in the title menu.
- **Item rarity**: the inventory, bags, bank, loot, Wear and Trade windows show the client's
  rarity colours (Options, Interface & HUD, Item rarity). Grid items get an outline and a glow
  from the cell edge under the icon, list and trade items a ring around the icon, and names
  the rarity colour.
- **Market**: clicking a price under Price levels fills in the offer price.
- **Chat frames**: a tab with unread messages shows its name in red.
- **Agg/Def**: the full speed tooltips use the built-in wording for one or two weapons.

## Credits

- **Modern UI** by Spiritech (wannabuh), MIT licence. This fork builds on it.
- **Notum Dovvetech** (WTFPL). Features adapted from it are marked above; see the
  `LICENSE-notum-dovvetech` files.
- **Ra Curved Bars** by zooraw (MIT). The status bar shapes, menu and snapping are adapted from
  it; see `packages/mui.modern-status-bars/LICENSE-ra-curved-bars`.

## Licence

MIT. See [LICENSE](LICENSE). Each package also carries its own `LICENSE` file, and adapted
third-party code keeps its own licence file next to it.
