# Family tree

Keep your family tree in Cognis and build it together with your agent.

## What it does

- **Home.** Your family's name, the opening of its story, one sentence on how many ancestors
  you know and how many are documented, the anniversaries of the coming days, the eight
  great-grandparent lines as short story cards and a map of where your ancestors lived,
  coloured by family line.
- **Stories.** The family story, the family lines told as chapters with their people, and
  interesting facts as short stories.
- **Register records.** Each record keeps the picture with the entry outlined, the text word
  for word, a translation, the book, page and link, and who read it: once, twice, or two
  people who agree.
- **How sure you are.** Rate an event, a parent link or a couple as documented, probable
  (with the reason), family account, from another tree or unknown. It shows on the tree and
  on profiles, apart from how well a record was read.
- **Tree.** See the ancestors and descendants of anyone in the tree, starting from you
  ("This is me") or from the person the tree centres on. Switch to an ancestor fan, with up
  to eight generations around one person, coloured by family line or by the country people
  were born in, to a descendant fan, or to lifespans on a time line. Empty slots show at a
  glance whose parents are still missing. Tap anyone to open them.
- **People and families.** Every person has a profile that opens with a few sentences about
  their life and says how you are related to them, then names, life events, parents,
  partners, children, notes, sources, records, stories, photos and documents. Add parents,
  children and partners right from a profile, and pick people who are already in the tree
  from a list.
- **Photos and documents.** Add photos and scans or PDFs (register entries, certificates,
  letters) to a profile from your phone or computer, and choose the profile photo and its
  crop.
- **Places.** A map where pins grow and change colour with how much happened there. Tap a pin
  for the place panel: the place and where it lies, the number of events and the years, an
  Open in maps link, notes and sources, and everyone connected to it with their portrait,
  years and what happened there (born, married, died, buried, lived). Tap a person to open
  their page. Filter the map to one kind of event or one period. Rename a place or put it on
  the map from the list of all places below, where the house numbers of a village are listed
  under the village.
- **Anniversaries.** Today's and the coming anniversaries first, then birthdays, wedding days
  and remembrance days in date order, for everyone or for one person and their closest
  family.
- **Research.** What you are still looking for (open questions, hypotheses and a research
  diary), register records, how complete each generation is and every ancestor's Ahnentafel
  number, data quality (people without a birth date, unlikely ages, names that do not match
  the sex, a place used outside its years, readings waiting for a second reader, and what is
  kept off the story pages) and what's new: recent changes by person and day, with how each
  person is related to the one in the middle of the tree.
- **Dates the way people write them.** `3 May 1890`, `about 1890`, `before 1900`,
  `between 1890 and 1895` or `1890-05-03`. Czech forms such as `3. května 1890`,
  `kolem 1890` and `mezi 1890 a 1895` are also accepted.
- **Language.** Choose English or Czech when configuring the app.
- **GEDCOM import.** Your agent imports a GEDCOM 5.5.1 file from another genealogy program
  and tells you what it added and what it skipped. Importing the same file again adds
  nothing.
- **GEDCOM backup (optional).** A schedule that keeps a GEDCOM copy of your tree in your
  files, so other programs can open it.
- **Your agent knows genealogy.** It cites sources, writes down uncertain readings as
  uncertain, keeps birth names first and never merges people only because their names match.
  It comes with a research method and guides for the Czech lands, Ireland and the United
  Kingdom, and the former Austro-Hungarian monarchy, and asks for your approval before it
  saves a story.

Every change goes through one check: if a change would break the tree (a child who is their
own parent, a family without members, a date that doesn't exist), nothing is saved.

## What you need

- Cognis 0.29.0 or newer: the life story and relationship line on profiles, the lifespans
  view and the country colours of the tree need it.
- An agent to keep the tree. It runs the dashboard's actions and imports files.
- Optionally a GEDCOM file exported from the program you use today.

## Privacy

The tree is a document in your Cognis, shared with the agent you choose and nobody else,
until you share the dashboard yourself.

The Home and Stories pages are made for relatives: they show a living person by name
only, list anniversaries only of people who are not living, and leave out internal notes and
private stories and questions. A register record shows there only when it concerns somebody
and nobody living; a family's record counts its children. A record that concerned somebody living stays private when that link is removed,
until you choose to show it. A person counts as living without a recorded death when born less than 100 years
ago, or when a parent, child or partner is; you can set it per person. **The other pages
(Tree, People, Places, Anniversaries, Research) show everything**, so share the dashboard only
with people who may see all of it.

The import and backup run inside your Cognis. The Places map loads its background from the map
service your Cognis uses, OpenStreetMap by default, and *Open in maps* takes you to an external map.

## Credits

The research guidance draws on ideas from
[rodokmen-skill](https://github.com/sarsonj/rodokmen-skill) v0.13.1 by Jindřich Šaršon (MIT).
It was rewritten for this app; no code was copied.

## Not in this version

- Photos in GEDCOM files are not imported or exported; add them in the dashboard.
