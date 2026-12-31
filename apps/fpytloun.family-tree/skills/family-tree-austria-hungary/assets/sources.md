# Austro-Hungarian sources

Observed late 2026. Pacing and stop rules: core `research-method.md`, section 10.

## ANNO (`anno.onb.ac.at`, Austrian National Library)

Scanned newspapers and official prints with full text: notices, appointments, obituaries, court
announcements. Search German name forms. Some endpoints sit behind a bot check: do not get round
it.

### Casualty lists (Verlustlisten) 1914–1919

- Title code `vll`: several hundred numbered issues, alphabetical by part of the army. Related:
  the alphabetical register (`vlv`) and news about the wounded (`nvv`).
- An entry gives surname and first name, rank, unit and company, land, political district,
  municipality, birth year and status (wounded, prisoner and where, dead, missing).
- Names are German forms, places usually without diacritics, and OCR errors are common (a letter
  with a caron read as another letter). **Search the home municipality in every spelling** and
  then look for the surname on the hit pages; it has far fewer hits than a common name.
- The search combines terms per **issue**, not per line: two terms can hit different entries.
- Deaths in captivity and corrections often appear much later in the section *Berichtigungen*
  (corrections) of another issue, citing the number of the original list. After finding a man as
  a prisoner, search later issues for the same spelling. A death reported through the Red Cross
  may be marked as not legally proven: record it that way.
- Search UI: `/anno-suche/simple?query=<words>`. Do not add `from` or `to` as years: `from` is
  the result offset.
- JSON search: `/anno-suche/rest/search/simple?query=<words>&from=1&facets=false` (10 per page;
  `totalHits`, `documents[]` with the issue id and title). Add `Verlustliste` to restrict.
- OCR text of one page: `/cgi-content/annoshow?text=vll|<YYYYMMDD>|<page>`.
- Scan of a page: `/cgi-content/anno?aid=vll&datum=<YYYYMMDD>&seite=<page>&zoom=66&query=<words>`.
  Hits are highlighted (`#hl_1` is the first). Crop the entry with its neighbours, and for a
  correction the heading with the list number. Stay in the viewer: direct image calls are
  refused.

## Matricula (`data.matricula-online.eu`)

- Free church books of Austrian dioceses and parishes in neighbouring countries (also parts of
  Germany, Poland, Slovenia and others). **No name search**: choose country, diocese, parish,
  book.
- Book list `/<lang>/<country>/<diocese>/<parish>/`; an image is the book address with
  `?pg=<image>` (permalink). Image labels often show where the index pages are.
- Read in the viewer; one page at a time.
- Parishes changed: check the founding year and the parent parish.

## Kramerius digital libraries

- Czech libraries run Kramerius: National Digital Library (`ndk.cz`) and
  `digitalniknihovna.cz` cover newspapers, yearbooks, directories, school reports and local
  literature, mostly in Czech and German. Full-text search.
- Works still in copyright show only a hit or snippet; the page is refused. Keep the snippet as
  a lead; the person can read it with a library account or in the library.
- Other successor states have their own digital libraries (for example Slovenia's dLib).

## Imperial and Royal army

- Determine the **regiment** from the home municipality's recruiting district and year of
  conscription.
- Service sheets (Grundbuchblätter, from about 1820): personal data, civilian occupation,
  marriage, units. For men domiciled in Bohemia, Moravia or Silesia and born from about the
  mid-1860s, many are in the Czech Military Central Archive – Military History Archive (VÚA–VHA,
  Prague); older classes are in the Vienna War Archive (Kriegsarchiv), some on FamilySearch
  microfilm. Sheets of the youngest classes (born from the late 1880s) are largely destroyed:
  use casualty lists and registers. Ask the archive before promising the person a result.
- Before 1820: muster lists by regiment and year.
- Military registers (births, marriages, deaths of soldiers' families) by regiment are in
  Vienna; children of soldiers may be missing from parish books for this reason.
- Loss card index of 1914–1918 (Vienna; in Prague for fallen and missing from the Czech lands):
  includes men who do not appear in printed lists. Check how to query it now.
- Officers: military yearbooks (*Militär-Schematismus*), gazettes, newspapers.
- War memorials and war grave registers list the dead by village (in the Czech lands, for
  example `vets.cz`). A name on a memorial is a probable match, not proof.

## Records outside the Czech lands

Access periods for births / marriages / deaths, approximately; verify before quoting:

| Country | Periods (years) | Notes |
|---|---|---|
| Austria | 100 / 75 / 30 | state registry offices from 1939; diocesan archives hold church books |
| Slovakia | 100 for state registers; church books in archives 90 | state registers from 1895 at registry offices |
| Hungary | 110 / 86 / 30 | state registers from October 1895 |
| Poland | 100 / 80 / 80 | civil registry offices, then state archives |

- Hungarian lands (including today's Slovakia) had civil registration from 1895; church books
  and the 1869 census images are largely on FamilySearch.
- Gazetteers: Hungarian *Helységnévtár* for the Hungarian half; the GenTeam place index for the
  Austrian half; Polish *Słownik geograficzny* for Galicia and Silesia.
