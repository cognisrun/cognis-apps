# Changelog

## [1.0.23] - 2027-01-03

### Changed

- The app reads like a family book. Seven pages replace eight: Home, Stories, Tree, People, Places, Anniversaries and Research. Home opens with the beginning of the family story, one sentence on how many ancestors you know and how many are documented, the coming anniversaries, the family lines as short story cards and the map. Stories has the family story, the lines told as chapters with their people, and interesting facts as short stories. People has tabs for people, families and photos. Research collects what you are still looking for, register records, generations, data quality and what's new.
- A profile opens with a few sentences about the person's life and a line that says how you are related to them, worked out from "This is me" or from the person the tree centres on.
- The tree offers four views: the card tree, the ancestor fan, the descendant fan and lifespans on a time line. The fan can colour people by the country they were born in.
- The list of places shows the house numbers of a village under the village. Tap a number to show that house on the map.
- The Anniversaries page starts with today's and the coming anniversaries. Home lists the anniversaries of people who are no longer living.
- Your agent can note how a place is named in a sentence ("ve Slaném") and which country it lies in today. Profiles and the tree use it.

### Fixed

- The Anniversaries page works for large trees. It ran out of memory at about a thousand people, and twins born at the same registered event showed up twice.
- A profile no longer shows the Gramps ID as a fact, nor Gramps' own notes about records it could not import.
- Texts no longer address the reader informally where that reads oddly in print.
- Text in brackets, such as "District archive (demo)" in the research diary, shows as written. Cognis typeset it as a formula.

### Upgrade

- Needs Cognis 0.30.0 or later. Configure the app after the update: your tree keeps all its data, and the app adds one empty table for place names. Data quality and What's new are now tabs of Research.

## [1.0.22] - 2027-01-03

### Fixed

- The GEDCOM backup works again for trees whose file is larger than 1 MB. It stopped at that size, and a failed run left an unfinished private draft behind. The backup now saves the whole file in one step, so it works for a tree of any size. Nothing changes in your setup: the same backup document gets the next revision, and an unchanged tree still writes none.

## [1.0.21] - 2027-01-03

### Added

- The Store page links the app's source code, where anybody can read it and propose changes. Needs Cognis 0.28.0 or later.

## [1.0.20] - 2026-12-31

### Changed

- Your agent can put the picture of a register record on its transcription from a file it has already saved for you, with the entry outlined. No upload from you is needed. This needs a Cognis newer than 0.27.0; older versions look and work as before.

## [1.0.19] - 2026-12-31

### Added

- A new Home page opens the app: your family's name and story, the number of ancestors, documented ancestors, generations and register records, interesting facts, a map of where your ancestors lived coloured by family line, the eight great-grandparent lines and a fan chart of your ancestors.
- A Family story page with tabs for the story, interesting facts (with suggestions computed from your tree), family lines (how complete each generation is, ancestors who appear twice, every ancestor with its Ahnentafel number), register records (the picture with the entry outlined, the text word for word, the translation and who read it), open questions with a research diary, and a large fan chart.
- Register records: keep a transcription with each citation, mark where the entry is on its picture, and record whether it was read once, twice or by two people who agree.
- How sure you are: rate events, parent links and couples as documented, probable (with the reason), family account, from another tree or unknown. Tree cards and profiles show it.
- Profiles show who is living, the person's register records and stories, and let you choose which notes relatives see.
- Family lines, stories and facts, research questions and a research diary, and the names and parishes of a place over time, each with its own buttons.
- New data quality checks: unlikely ages, names that do not match the sex, years outside a place's periods and readings not confirmed for a month. Data quality also lists what is kept off the story pages.
- Research skills for your agent: a research method and guides for the Czech lands, Ireland and the United Kingdom, and the former Austro-Hungarian monarchy.
- GEDCOM export and import carry records, evidence, privacy, stories, research and place periods, in tags other programs skip.

### Changed

- People, Families and Photos are now tabs of one People page (a document holds at most eight pages).
- Story pages show living people by name only, and register records only when they concern somebody and nobody living (the children of a cited family count). Removing a living person's link never publishes a record: it stays private until you choose to show it. A person is taken as living without a recorded death when born less than 100 years ago, or when a parent, child or partner is.
- Notes are private unless you show them on the story pages. In a GEDCOM export your existing notes are therefore marked private (`RESN privacy`).
- What's new also lists stories and research.
- Deleting or unlinking people, events, notes and citations also removes the research that belongs to them; a deleted living person's stories and questions stay private.
- The evidence chips, the outlines on record pictures and the fan chart need a Cognis newer than 0.27.0. Update Cognis first, then update this app and reapply your setup.

### Credits

- The research guidance draws on ideas from [rodokmen-skill](https://github.com/sarsonj/rodokmen-skill) v0.13.1 by Jindřich Šaršon (MIT), rewritten; no code was copied.

## [1.0.18] - 2026-12-30

### Added

- The Tree page switches between the card tree and two fan charts: Ancestors, with up to
  eight generations and a colour for each great-grandparent's line, and Descendants. Empty
  slots show whose parents are still missing. The fan charts need a Cognis newer than 0.27.0;
  on 0.27.0 the Tree page stays as it was.

## [1.0.17] - 2026-12-28

### Changed

- The app is now licensed under the Apache License 2.0. The app itself is unchanged.

## [1.0.16] - 2026-12-27

### Changed

- New Store pictures that show the app as it looks now, and the description mentions the What's new page and says where the map background comes from.

## [1.0.15] - 2026-12-27

### Added

- The setup guide for your agent now covers checking the tree with the first people and setting up the optional GEDCOM backup.

### Fixed

- The Family tree skill names the right tool for running the dashboard's actions, `deliverable_action_run`, and says that photos and documents are uploaded on the dashboard.

## [1.0.14] - 2026-12-19

### Fixed

- The strip below the tree on the Tree page shows only the summary and "Add a person" again. The "What's new" card did not fit there and was cut off; recent changes stay on the What's new page.

## [1.0.13] - 2026-12-19

### Added

- A "What's new" card on the Tree page and a What's new page list recent changes by person and day: new documents, photos, notes, events, sources and edited details. Each entry says how the person is related to the person in the middle of the tree (for example "great-grandfather · father's side, through grandmother") and draws the line between them. A day that changed many people at once, such as an import, is one entry.

### Changed

- The tree opens with five generations of ancestors. With a Cognis that expands branches in place, the chevron on a card continues that line two generations further without moving the tree, and a toolbar button shows every generation at once.
## [1.0.12] - 2026-12-17

### Changed

- The people in a place popup say what happened to them in the right form: "narozen" for a man, "narozena" for a woman and the noun ("narození", "úmrtí", "sňatek", "pobyt") when the sex is not recorded.
- The popup shows the notes and sources of the place in full (up to three notes and five sources) below their labels instead of a short preview.
- Needs a Cognis that wraps long popup values below their label and accepts the popup's maps address column in a published app (the Cognis release after 0.25.1). Update Cognis first, then update this app and reapply your setup.

## [1.0.11] - 2026-12-17

### Changed

- The Places map shows the place panel right in the pin's popup. It has the place name with its district and country, the number of events and the years, an "Open in maps" link, notes and sources, and the people connected to the place with portrait, years and what happened there (born, married, died, buried, lived). Tapping a person opens their page. On a phone the popup closes when you open a person.
- Pins are larger where more happened, and a cluster counts the events of all its pins. Selecting a place in the All places list highlights and centres it on the map, and Back returns to the previous place.
- The place card under the map and the lists of people by event are gone; the popup replaces them.
- The People page lists people with doubtful names (question marks) last through the grid's own setting instead of a hidden character in the surname.
- Needs a Cognis with the map popup, selection and page links (the 0.25.1 release plus later changes; the next Cognis release). Update Cognis first, then update this app and reapply your setup.

## [1.0.10] - 2026-12-16

### Fixed

- The GEDCOM backup works again for a large tree with many accented names and notes. It wrote the file in pieces that were too large once the accents were counted, so the backup stopped before the file was saved. Update and reapply your setup so the backup workflow gets the new program.

## [1.0.9] - 2026-12-16

### Changed

- The Places map now tells you who was connected to a place. Tap a pin for the place name, the places it lies in (village → district → country), its coordinates, the number of events and the years, and for each kind of event who was born, married, died, was buried or lived there.
- "Show people" in that popup opens a place card under the map: coordinates with an Open in maps link, the events by kind, notes and sources, and a list of the people for each kind with their portrait, years and a tap through to the person. The All places list below highlights the same place.
- Pins are coloured by the number of events (none, 1, 2–4, 5–9, 10 or more) and cluster when zoomed out. Two filters narrow the map to one kind of event (for example only births) and to one period of fifty years.
- A place counts only the events of people and families on record.
- Reapply your setup after updating so the ledger gets the new place view.
- People whose name contains a question mark still come last in the People list; the ledger now flags them (`name_uncertain`) instead of testing the name where the list is built.
- Initials on the Families cards are taken from names with decomposed accents too ("Čeněk Žák" gives ČŽ, not CA).

## [1.0.8] - 2026-12-16

### Changed

- The Data quality page loads much faster and needs far less memory on a large tree: the findings are computed from one list of people.
- Families show a loading placeholder, are sorted by surname with unknown ones last, take initials from letters only and count children with the right Czech form (1 dítě, 2 děti, 5 dětí).
- A person without a name is called "Unknown" ("Neznámý") instead of "(no name)". Reapply your setup after updating so the ledger views pick up the new text.
- Possible duplicates name each person with years and place instead of the record ID.
- People whose name contains a question mark come last in the People list.
- The Photos and Families pages have an icon.

## [1.0.7] - 2026-12-15

- Refresh the Store listing images so every panel shows the current app. The app itself is unchanged.

## [1.0.6] - 2026-12-15

- Put the family tree first and size it to the viewport.

## [1.0.5] - 2026-12-15

### Changed

- Event types marked technical stay in the ledger and GEDCOM export but no longer appear on profiles, timelines, anniversaries or the tree. Reapply your setup after updating. Existing types default to visible.

## [1.0.4] - 2026-12-14

- Give an empty tree a designed first screen: an illustration, what the app does and one Add a person action. The duplicate prompt on a filled tree is gone.
- Show families, places and data quality findings as cards instead of tables. A place card can be renamed or put on the map in place.

## [1.0.2] - 2026-12-14

- Add Czech and English catalogs, Czech date input and a refreshed home screen.
- Use dedicated labels for family photographs, documents and GEDCOM exports.

## [1.0.1] - 2026-12-13

- Refresh the Store banner and screenshots. No app changes.

## [1.0.0] - 2026-12-12

### Added

- Family tree dashboard: tree, people, families, places, anniversaries and data quality,
  with a profile for every person.
- Actions to add, edit and remove people, names, events, notes, citations and places, and
  to link parents, children and partners, choosing people from a list. Every change is
  checked before it is saved.
- Photo and document uploads on a person's profile, and the profile photo with its crop.
- Anniversaries for everyone or for one person and their closest family.
- GEDCOM 5.5.1 import that reports what it skipped and adds nothing on a repeated import.
- Optional scheduled GEDCOM backup to your files.
- A skill with genealogy rules for your agent.
