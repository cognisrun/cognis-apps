# Adding a country or region skill

The Family tree package carries one core skill (`family-tree`: the app, the ledger and the
generic method in `research-method.md`) and one skill per country or region with local sources.
Add a new one the same way.

## Name and layout

- Folder: `skills/family-tree-<region>/` with `<region>` in lower case with hyphens
  (`family-tree-czech-lands`, `family-tree-ireland-uk`, `family-tree-austria-hungary`).
- Name a region by how records are organised, not only by today's borders.
- Files:

```
skills/family-tree-<region>/
  skill.yaml          # required
  assets/<topic>.md   # optional: portals, reading help, sources
```

`skill.yaml` uses the same fields as the core skill:

```yaml
schema_version: 1
name: "Family tree: <Region>"
description: <one sentence that says what it covers and when to load it>
tags: [family-tree, genealogy, <region>]
instructions: |
  # ...
```

- List the folder name in `skills` of `cognis-package.json`; a skill folder that is not listed,
  or a listed skill without a folder, fails validation. Add a CHANGELOG section for the new
  version.
- Every file in the skill folder except `skill.yaml` is shipped as an asset. Keep scratch files
  out. `media/` under `assets/` is reserved. Each file is at most 5 MiB; the package has limits
  of 500 files and 20 MiB.
- Do not set `auto_load` and do not declare script or command tools.

## What belongs where

| Core skill and `research-method.md` | Country skill |
|---|---|
| Evidence and reading rules, rivals, dead-end order | Which sources exist there, for which years |
| Logging and coverage, app concepts and write path | Portals, URL patterns, viewer controls, rate signals |
| Stories, privacy, general pacing rules | Access periods and how to request closed records |
| Generic reading pitfalls | Scripts, languages, abbreviations, glossary |
| | Place names, parish and district history and where to check it |

Do not copy core rules into a country skill: refer to them, and add only local differences.

## Required sections

1. **When to load it**: countries, regions, periods, languages.
2. **Method**: a pointer to the core skill and `research-method.md`.
3. **Where to start**: the youngest sources first, as a short ordered list.
4. **Sources and access**: registers (church and civil, start years, closure periods),
   censuses, land or cadastral records, probate, military, newspapers.
5. **Portals**: for each, the address, what it holds, how to search, how to open and cite one
   image, limits and terms.
6. **Reading**: script, language and form pitfalls.
7. **Places**: how administrative and parish membership changed and which gazetteers to use.
8. **Gaps**: what is lost, closed or offline, and the substitutes.

## Content rules

- The Store repository is public. No real family data, research notes, account names, internal
  IDs, consent statements or decisions made for one person. Use invented examples.
- Verify every portal, URL pattern and resource title before citing it. Say when a mechanism was
  observed (month and year): portals change. Mark what you could not verify.
- Never add a way around a block, a CAPTCHA, a paywall or a portal's terms.
- Write concrete steps for an agent, in English.

## Check

From a checkout of Cognis at the version the Store validates with:

```bash
python -m cognis.packages validate <package directory>
```

Then run the Store's own build and tests as described in its `README.md`.
