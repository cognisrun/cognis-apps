# Czech archive portals

Observed late 2026; portals change, so check what you see. All registers are free to view. The
general rules (terms, one session per archive, stop signals, crops) are in the core skill's
`research-method.md`, section 10. Waits of at least 10 seconds between images apply everywhere
(MZA: 15). Do not script or fetch tiles: several of these archives block tools and then whole
IP addresses.

| Region | Archive | Portal |
|---|---|---|
| East Bohemia | SOA Zámrsk | ARON, `aron.vychodoceskearchivy.cz` |
| Central Bohemia | SOA Praha | eBadatelna, `ebadatelna.soapraha.cz` |
| West Bohemia | SOA Plzeň | Porta fontium, `portafontium.eu` |
| South Bohemia | SOA Třeboň | `digi.ceskearchivy.cz` |
| North Bohemia | SOA Litoměřice | `digi.soalitomerice.cz/digitalnibadatelna/` |
| Prague | AHMP | `digi.ahmp.cz/pragapublica/` |
| South Moravia, part of Vysočina | MZA Brno | Acta Publica, `mza.cz/actapublica` |
| North Moravia, Silesia, Olomouc area | ZA Opava | `digi.archives.cz/da/` |
| Jewish registers | Národní archiv | `vademecum.nacr.cz` |

Volunteer copies of many books are also on FamilySearch (account needed, the person's own).

## MZA Brno: Acta Publica

- No login; a short automatic check passes by itself.
- Books of a village: `/actapublica/matrika/hledani_obec?search_by_obec=<name>&page=<n>` (20
  rows per page; read all pages before concluding). Books of a parish:
  `/actapublica/matrika/hledani_puvodce?puvodce_id=<n>`. The list includes former parishes of
  the village.
- A book is `/actapublica/matrika/detail/<internal id>`: the id is **not** the book number. The
  detail page lists parts of the book (births, index of births, by village) with image ranges.
- Jump: fill `#input-page`, press Enter, wait about 20 s. The link ends `-0NNN0.jp2`: image
  number times 10. The viewer returns to the whole spread after every jump.
- Zoom: mouse wheel over the image, about 1.7× per step, **anchored under the cursor**: put the
  cursor on the target and no panning is needed. The first drag after a jump or zoom sometimes
  resets the view; check the screenshot.
- Marriage books often end with an alphabetical index by groom; within a letter rows run by
  year. Check whether the number is an entry number (in the margin of the entry) or a folio.
  Index first: it saves most of the image budget.
- Signals: a tile error 410 means an expired token (open the same image address again). A white
  image with tile errors 403 or 429, "HTTP 403 attempting to load TileSource", or 503 is a
  block: stop for at least a day. Limits are per IP address and can be low, so pick the images
  you need before you start. A screenshot identical to the previous one after a jump usually
  means nothing loaded.
- Do not open a whole page at full resolution (it requests hundreds of tiles).
- Censuses are in a separate portal: `mza.cz/scitacioperaty/digisada/search`, same rules.

## ZA Opava: digital reading room

- The home page states that the application is not intended for automated browsing or data
  extraction. Tell the person, and let them decide whether you read single pages for them, they
  read and send screenshots, or you use a copy elsewhere (FamilySearch).
- A bot check clears by itself in about 30 s; wait for `input[name=patternTxt]`. A CAPTCHA is
  for the person.
- The search box is fuzzy full text over titles and signatures. A bare signature returns
  thousands of hits: combine the parish or village with the series. Register searches also return
  civil books; a date filter narrows them.
- A greyed image icon means no images online. The detail card gives the territory
  (`Územní rozsah`), indexes, technical notes and where the volume is kept. Read it first, as
  text.
- Open the viewer from the image icon or attachment count, then a thumbnail; jump with
  `select[name=imageNumber]`. Wait 10–20 s and check that the number in the viewer header is the
  one selected.
- Zoom: the wheel zooms **toward the centre of the view** (about 2× per step), not under the
  cursor. Position by clicking the navigator thumbnail (`#navigatorImage`); `#zoomIn` and
  `#zoomOut` need press-and-hold. If the first wheel after a jump does nothing, move the pointer
  over the page first. The view resets after every jump.
- Search results live in the session. Do not open `vysledekDetail/<id>` directly (it can show
  another book); the stable link is `permalink?xid=<id>`. Always confirm signature and title on
  the page. Idle sessions expire after about an hour.
- Signals: "Access blocked", a notice about non-standard operations, "Server Exception" after
  many images: stop for the day. A single `502` after a search can be a hiccup: reload once.
- Signatures with `T` are often duplicate registers kept per year.

## SOA Praha: eBadatelna

- Browser only; the archive disallows tools and limits automated traffic.
- Image: `/d/<matrikaId>/<image>` (permalink). Book description:
  `/pages/MatrikaPage/matrikaId/<id>`; `matrikaId` is not the book number. Archival records
  (censuses, land books): `/a/<archivalieId>/<image>`; search them at
  `/pages/SearchArchivaliePage`.
- Search: the place field needs typing that triggers its suggestions; pick the full
  "village, district" item.
- The general description often lists page ranges per village (it can be cut off after about
  250 characters; the localities field lists all villages). Page numbers restart per village
  section.
- Wheel zoom is anchored under the cursor; drag pans; "keep zoom" and "keep position" hold the
  view; the previous and next buttons move without a page reload.
- Scans can take a minute or two; a tiny screenshot is the loading spinner. A Page.goto timeout
  or HTTP 503 can end the day after a few dozen images: read the most important entry first.
- Check whether indexes are separate volumes next to the book (births, marriages and deaths
  indexes over many decades). Within a letter they run chronologically, with later additions
  written in the margins.

## SOA Zámrsk: ARON

- Search by village: the book description names the kind of register, the years and all
  villages of the parish. Combined indexes often reach back to the 17th century.
- Try the village without its attribute, older spellings, and the neighbouring town's parish for
  books before about 1784.
- Use the viewer's own download for the single page you are reading, then crop locally. Store the
  link the viewer gives now; old saved links can open another image.
- Census records are catalogued there but usually have no images.

## SOA Litoměřice: digital reading room

- An automatic check runs on entry (about 15 s).
- The main full-text box is unreliable for places. Use the register tile with the specific
  filter `Místo / Lokalita` (press Enter in that field), then the date from/to fields. Searching
  by the digitisation set number of a book is exact when you know it.
- Books are often split by village, each with its own pages and an index at the end. Read the
  territory in the description. A grey image icon means not digitised; younger volumes of a
  parish often are not and need a written request.
- Jump with `select[name=imageNumber]`. Wheel zoom is anchored under the cursor, about 1.3× per
  step; drag pans; keep the cursor off the navigator.
- Signals: an overload notice, images failing with 429 or 503, or a near-empty "!" page with
  HTTP 200: stop, at least 35 minutes, and do not probe. A failing search can mean the server is
  overloaded.
- Censuses are under `Operáty`.

## SOA Plzeň: Porta fontium

- Search by village; book information lists which folios hold which village. Image numbers often
  follow folio numbers, so an image number is frequently close to the folio.
- No name search: indexes are inside the books. Land books (`Úřední knihy`) and censuses (by
  house number) are on the same portal.
- The portal's `robots.txt` asks for 10 s between requests.

## SOA Třeboň

- Browser only; the archive refuses tools and shows terms of use when a book opens (the person
  accepts them, not you).
- Village page `digi.ceskearchivy.cz/<Village>` (no diacritics or spaces) lists registers,
  censuses and name indexes; check the district, names repeat. Image link:
  `/<book>/<image>`, with zoom `/<book>/<image>/<x>/<y>/<percent>/0`.
- Every view of an image reloads its tiles: read everything you need on a spread before leaving
  it. About one image per 20 s; "Too many requests, warning" means stop for the day.
- Volunteer name indexes are a large shortcut, including across censuses.

## Prague: AHMP and police registration

- Current catalogue `digi.ahmp.cz/pragapublica/` (the old `katalog.ahmp.cz` ended in late 2026
  and old `permalink?xid=…&scan=…` links are outdated). Link to a book
  `/pragapublica/permalink/<book uuid>`, to an image `…/<book uuid>/<image uuid>`; the image
  select of the book page carries the image ids.
- Prague registers of about 1890–1940 mostly lack indexes: find the parish and the exact date
  first (from a marriage, death or family papers).
- Police registration cards of Prague residents, 1850–1914 (`digi.nacr.cz/prihlasky2`), list
  families with birth years and places. Suburbs that were separate towns are not covered.
