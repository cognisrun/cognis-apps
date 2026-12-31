# Research method

How to search records, judge them and write the results into the Family tree app. It applies to
any country. Portals, scripts and local rules are in the country skills; load the one that
matches the place and period. The core skill **Family tree** describes the ledger and how to
change it.

## 1. Before you search

1. Read the tree: who the person is, what is already cited, what is only family testimony.
2. Read the open research questions (`research_question`) and the research log
   (`research_log`) for this person, place and book. Never read the same range twice without a
   reason.
3. Ask the person for what only they know: names (including birth surnames of women), places,
   house numbers, occupations, religion, documents, photos, gravestones, who emigrated. Record
   each statement with who said it and when. Take relationships literally ("grandmother's
   great-grandfather" is not "her father").
4. Write the goal as a research question with a plan before a longer search.

## 2. Order of work

1. **Youngest event first.** Death, then marriage, then birth or baptism. Later records name
   the age, birthplace, parents and residence that make the earlier search short. Never page
   blindly for a baptism when a death or marriage of the same person is known.
2. **Index before pages.** Use a name index (in the book, a separate index volume, or an online
   index) before reading entry by entry. An index is incomplete: a miss proves little, and a
   hit is only a pointer until you read the entry.
3. **Widen the window.** Ages in marriage, death and census records are often rounded or wrong.
   Search the stated year ±2 years first, then ±5. Search siblings too: they fix the family,
   the house and the parish.
4. **Check where to search before you search** (section 3).
5. **Check access.** Recent registers are usually closed online; see the country skill. What is
   closed becomes a written request for the person to send.

## 3. Geography over time

Which parish, registry office or district held a village changed over time, and so did the
archive that keeps the books and the names of places. Keep a table per village and check it
before each search:

| Village | From–to | Name then | Parish or registry | Archive / portal |
|---|---|---|---|---|
| Upper Sample | 1750–1785 | Ober Muster | parish of Sampleton | regional archive A |
| Upper Sample | 1786– | Upper Sample | new parish of Sample Cross | regional archive A |

(Invented example.) Save what you establish as `place_period` rows (place, from_year, to_year,
name, parish, archive). A village can be split between two parishes by house number, can have
its own book inside another parish's series, and can belong to another parish for another
confession.

## 4. Finding the right page

- Read the book's description first: villages covered, sections, indexes, years.
- **Calibrate the book before reading it.** Open two or three images, note image number, page or
  folio and year, and interpolate. Do not assume the offset between image and folio is constant.
  Write the pairs into the research log so the next search starts there.
- Many books are arranged **by village**, each section with its own page numbers and years. An
  index page number then counts inside that section. Map the sections (read only the headers of
  spaced images) before declaring an entry missing.
- Find out what an index number means: entry number, page, folio or house number.
- Loose or wrongly bound leaves and later additions break the order. Match by entry number and
  date, not by position, and check the end of the book and the margins of index pages.
- A missing or closed book may have a substitute: a separate index, a duplicate register, or a
  book of the parent parish.

## 5. Reading a record

Read the whole entry, the column headers and every margin note (later marriage, death,
legitimation, emigration). Look at neighbouring entries for twins, siblings and the same house.

Read from crops at full or enlarged resolution, one column group at a time; a whole spread is
good for headers only. To decide a letter or digit, compare it with the same glyph in other
words by the same writer.

Generic pitfalls (script and language lists are in the country skills):

- **Abbreviations**: a trailing stroke or raised letters stand for omitted ones. Expand them in
  the translation, keep them as written in the transcription.
- **Latin month numerals**: 7bris = September, 8bris = October, 9bris = November, 10bris or
  Xbris = December. They are not months 7–10.
- **Feast-day and weekday dating**: resolve "the Monday after …" or a saint's day with a
  liturgical calendar for that year; movable feasts follow Easter.
- **Illegible vs. absent**: write `[?]` or `[…]` for what you cannot read and say "column empty"
  for what is not there. Never fill a gap from another record or from what you expect.
- **Ditto marks and dashes** repeat the value above: follow the column up to the first written
  value, also across a page break.
- **Column shifts**: skewed or cramped pages move values into the neighbouring row or column.
  Crop the printed header together with the entry and follow the lines.
- **Two places for one fact** (running text and an age column, for example) may disagree. Read
  both and record both.
- A first reading that "fits" needs the same check as one that does not. House numbers, father's
  name, marital status and village are the fields most often completed from expectation.
- A low-resolution image gives names but unreliable digits: say so.
- A record written on a form of a later period, or in one hand over many years, is probably a
  copy. Look for the original.

## 6. Two separate confidences

Keep them apart: a perfectly read record can be about the wrong person, and the right record can
be misread.

### 6.1 Reading confidence: what does the record say?

1. The first reader transcribes from the image (`status = first`).
2. A **second, independent reader** reads the same image **without seeing the first
   transcription**: a new worker with a fresh context, or a person. Give the crop, the language
   and the form type only. Use neutral file names (book, image, position): a name in a file name
   breaks the blindness.
3. Compare field by field. While differences are open the status is `second`; look again at the
   disputed glyphs, enlarged.
4. `agreed` needs two different readers. **Only agreed readings go into structured fields**
   (names, dates, places, relationships). A single or disputed reading stays in the
   transcription and in a note, with both variants.

### 6.2 Identity confidence: is the record about this person?

| Evidence | Meaning |
|---|---|
| `documented` | A record identifies this person by at least two independent features |
| `probable` | A strong match without direct proof; the reason is required |
| `family` | Family testimony or a family document; say who and when |
| `other_tree` | Someone else's tree or a user-contributed index; a lead only |
| `unknown` | Assessed, and there is nothing to support or refute it |

No value means "not assessed". Evidence belongs to each claim: the person's event, the parent
link, the partnership.

Rules:

- **Two independent identifying features from different records** are needed before two
  mentions are one person: house number, both parents, spouse, godparents or witnesses, an exact
  birth date. A name and a rough date are one weak feature. In one village the house alone is
  not enough for cousins of the same name: ask for parents or spouse too.
- **Enumerate rivals.** List the other people of the same name in the parish and period, say why
  each does not fit, and say what new evidence would overturn your conclusion. Write this into
  the research question or a note.
- **Child-death check.** Before accepting a baptism candidate, look through the deaths for the
  following years. Many children died and a later sibling got the same name; a repeated name is
  a hint that the older one died. Read the age on the death entry itself.
- **A duplicate register** (Zweitschrift, bishop's transcript, copy for the district) is not a
  second source. The original takes precedence; the copy helps when the original is damaged or
  missing.
- When sources conflict, weigh who reported the fact and how long after it happened. Keep both
  values and record the conflict.
- Godparents and witnesses show a circle of neighbours, not proven kinship. A retired householder
  living with a family is not automatically the father.
- Never merge two people because name, place and decade match.

## 7. When a line stalls

Go through these in order; skip what does not exist for the country and period, and log each
step.

1. Re-check the basics: parish for that year, neighbouring and parent parish, other
   confessions, civil registration, village split, spelling and language variants, wider years.
2. Other entries that name the same people: siblings' baptisms, both marriages, deaths, margin
   notes, godparents.
3. Duplicate registers and separate indexes.
4. Censuses and other house-by-house lists.
5. Land, cadastral, probate, court and guardianship records.
6. Military, school, guild, police or residence registration, emigration and naturalization.
7. Newspapers and obituaries, address books, gravestones, memorials.
8. A written request to the registry office or archive, prepared for the person to send.

**Stop** when the steps that are available have been tried, or the next one needs payment, an
account, a visit or a letter the person has not approved. Then set the research question to
`dead_end`, say in `answer` what was tried and which source would reopen it, and move to another
line. Within one search, stop after the expected book has been read carefully and re-ask where
else the event could have been recorded; do not keep paging.

## 8. Log every search, negative ones too

A negative result is only as strong as its coverage. Add a `research_log` entry per book or
index searched, as you go (a session can end at any time):

- `repository` (archive or portal), `resource` (book, signature, collection), `query` (who, what,
  which years);
- `result`: `found`, `not_found`, `partial` or `unreadable`; `finding` in one or two sentences;
  `reliability` (two readings, one reading, index only, OCR only);
- coverage: `image_from`, `image_to`, `first_entry`, `last_entry` (the first and last entry you
  actually saw), `date_from`, `date_to`, `index_letters` (the letters of the index you read);
- the person and the research question when there are any.

`not_found` means the stated coverage was read and the target is not in it. Faded pages, skipped
sections or an unread margin make it `partial`. A search stopped by the server is `partial` with
only the coverage really read, and the signal named in `finding`. Also log stray sightings of a
rare family surname or house: they are leads for later.

## 9. Source classes

- **Civil and church registers** (births/baptisms, marriages/banns, deaths/burials) and their
  indexes and duplicates.
- **Censuses and lists of inhabitants**: whole households on one day; ages and places come from
  memory, so a register beats a census.
- **Cadastral and land records**: maps with house numbers and owners, tax lists, transfers of
  property that name heirs and siblings.
- **Probate, wills, guardianship and court files**: often name unregistered relationships.
- **Gravestone sites** (Find a Grave, BillionGraves) and cemetery offices: photos of stones;
  user-entered text is `other_tree` until confirmed.
- **Newspapers and obituaries**: appointments, notices, casualty lists. OCR finds, the page
  image proves.
- **Military records**: conscription, service sheets, casualty and prisoner lists, medals,
  memorials.
- **Address books, directories, police or residence registration.**
- **School, guild, employment and association records.**
- **Emigration, passenger and naturalization lists**: often keep the original village name.
- **Family papers**: certificates, bibles, letters, death cards, photo backs.

## 10. Working with archive viewers

- Read the portal's terms and notices first. If an archive says its application is not meant for
  automated browsing, tell the person and let them decide; offer another route (a copy elsewhere,
  they read and send screenshots, a written request). Never accept terms, solve a CAPTCHA,
  register an account or pay on the person's behalf without their explicit approval.
- **Single pages at human pace.** Open only what you read; wait at least 10 seconds between page
  or image loads unless the portal or your tools require more. Never bulk-download, never script
  through a book, never fetch or stitch image tiles.
- **One browser session per archive.** Separate workers may use different archives in parallel,
  never the same one.
- **Stop that archive** for the day on HTTP 403, 429 or 503, a timeout, an overload or blocking
  page (check the text: some return 200), or a rate warning. Do not retry in a loop, and never
  get round it with another IP address, browser, profile or tool. Log it.
- Save the exact link to each image you use (permalink if there is one) with book and image
  number. Check that the image shown is the one you asked for: viewers can keep the previous
  page on screen.
- **Publish crops of the record** as files (the entry, with the column header if it helps), not
  whole books. Cropping and enlarging a saved screenshot costs the archive nothing.
- Screenshots use context: navigate by text where possible, save screenshots to files and read
  cropped or grayscale copies. Hand long reading over to a fresh worker with the exact stopping
  point.
- If a repeated identical browser action is skipped as a duplicate, change a harmless detail (the
  wait by some milliseconds, the coordinate by one pixel) and confirm that it ran.
- A worker's brief names the book, image range, target people, the result format, these stop
  rules, and asks for coverage. Accept a negative report only with that coverage, and check
  reported finds on the image yourself before using them.

## 11. Put the results into the app

The dashboard actions are the preferred write path; the core skill explains how to run them,
when to use `data_sql` instead and how the guard works.

- **Citation** first: source = the book or collection with its archive; page = volume, folio,
  image and link; a confidence.
- **Register record** (`transcription`, attached to the citation): the verbatim text in the
  original language, a translation, the crop image with highlight rectangles (fractions 0..1 of
  the crop: x, y, width, height), volume, image number, folio, portal URL, reading status
  `first`, `second` or `agreed`, and who read it.
- **Evidence** on each claim (event link, parent link, partnership):
  `documented`, `probable` (with the reason), `family`, `other_tree` or `unknown`.
- **Research questions and hypotheses** (`research_question`): kind, line, priority, person,
  question, what is known, plan, status `open`, `in_progress`, `answered` or `dead_end`, answer.
- **Research log** (`research_log`): section 8.
- **Place periods** (`place_period`): section 3.
- **Stories and facts** (`story`): section 12.

Report to the person in plain words: what was found, how sure you are and why, what was searched
without result, and what you propose next.

## 12. Interesting facts and the family story

Collect them while you read; this is what relatives enjoy. Check each against the records.

Kinds: a marriage shortly before a birth; unusual longevity; epidemics and war years (causes of
death); several children lost in one family; one family in one house for a century; migrations;
occupations passed down the generations; widowhood and remarriage; large age gaps; marriages
between relatives (dispensations); notable godparents or witnesses; family tales confirmed or
corrected by a record; where and why a line is lost.

A `story` is a `story` (narrative, in chapters by generation) or a `fact` (two to five
sentences), linked to the persons it is about. State what is uncertain as uncertain; invent
nothing to make it flow. **Show the text to the person and save it only after they approve it.**
Ask before writing about suicide, illness, crime, divorce, adoption or births outside marriage
within roughly the last hundred years, and keep living people to names and relationships unless
they agree.
