# Irish sources

Observed late 2026. Pacing and stop rules: core `research-method.md`, section 10.

## irishgenealogy.ie (free index and images)

- **Civil records**: registration of all births, marriages and deaths from 1864 (non-Catholic
  marriages from 1845). Images are released on a rolling basis: births older than about 100
  years, marriages about 75, deaths about 50. Northern Ireland after partition is not included.
- **Church records**: only some areas. Elsewhere use the National Library's Catholic parish
  registers (`registers.nli.ie`, images without a name index, mostly to about 1880) or the
  local church.
- A bot check can answer the first request with 403 and then pass by itself: read the page
  before treating it as a block. A real refusal or 429 is a stop.
- Search URL parameters: `per_page=100`, `exact-matches-only=1` (cuts fuzzy variants),
  `location=<district>`, `yearStart=`, `yearEnd=`, `event-birth=1`, `event-marriage=1`,
  `event-death=1`, and for births `mothers-surname=<name>`.
- The index shows no parents for marriages and deaths, and usually no middle names. The mother's
  birth surname is searchable only for later births (from about 1900); no hit there proves
  nothing. With `mothers-surname` a couple's later children appear together.
- A bride is indexed under the name she had at marriage; a widow's remarriage record still names
  her father. Search both spouses: it also reveals a parent's second marriage.
- Decide identity on the image: the marriage register names both fathers with their rank or
  occupation; a different father excludes a candidate.
- A record has its own page (`/view/?record_id=…`) with a PDF of the register page. Keep that
  link for the citation and download only the pages you read. If the PDF link opens a new tab,
  open it in the same tab or ask the person to download it.
- One register page holds several entries: find yours by name and entry number. Occasionally the
  image does not match the index row: log it as unreadable, do not guess.
- When a given name fails, search the surname alone with the district and exact matching over
  the whole period and read the list: names are often indexed in odd spellings.

## Censuses

- **1901 and 1911** are complete and free; **1926** (Irish Free State) was released in April
  2026. Most 19th-century census returns are lost.
- Search and images: `nationalarchives.ie/collections/search-the-census/` (1901, 1911) and
  `nationalarchives.ie/collections/search-the-1926-census/`.
- The JSON service behind the 1901/1911 search (undocumented, may change):
  `api-census.nationalarchives.ie/census/query?surname=&firstname=&county=&townland=&limit=&offset=`
  returns `results[]` with census year, county, townland, house number, names, age, relation,
  occupation, birthplace and image ids; an image is `/census/image/<id>.pdf` (follows a
  redirect). Query narrowly, keep several seconds between calls, open only the images you need.
- Ages can be 3 years or more off. In institutions, patients and prisoners may be listed by
  initials only; the individual form image carries what else is known.

## Wills and administrations

- **Calendars of grants** list the deceased, address, date of death and who administered the
  estate. 1923 onwards as yearly PDFs from the National Archives page "calendars of wills"
  (large files: fetch only the years you need). Earlier calendars are at the National Archives;
  check which are online.
- OCR is imperfect, especially for the 1930s: search loosely and verify on the page image.
- Read every grant of the surname: the same administrator for several estates can tie relatives
  whom no register links. Dates of death may differ by a few days from the civil register.

## Land and place

- **Griffith's Valuation** (mid-19th century occupiers by townland):
  `griffiths.librariesireland.ie`. **Tithe Applotment Books** (1820s–1830s): National Archives.
  Valuation revision books follow a holding over later decades.
- Places nest as townland, civil parish, barony, county; the civil registration district and
  the church parish are different units. Record which one a source means, and note renamed
  streets and towns in `place_period`.

## Northern Ireland

- Civil records from the General Register Office Northern Ireland; archives at PRONI
  (`proni.gov.uk`): wills calendar, church register copies, valuation records.

## Military

- **Military Archives** (`militaryarchives.ie`): Military Service Pensions Collection
  (1916–1923) and records of the Defence Forces.
- Irish soldiers and officers in the British Army before 1922 are in British records
  (`united-kingdom.md`).
