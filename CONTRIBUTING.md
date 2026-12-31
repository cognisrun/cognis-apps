# Contributing

Fixes and improvements to the apps here are welcome, from forks too.

## Change an existing app

1. Fork the repository and change the files in `apps/<package id>/`.
2. Raise `version` in `cognis-package.json` (a fix is a patch version) and add a dated entry
   to the app's `CHANGELOG.md` ([Keep a Changelog](https://keepachangelog.com), for example
   `## [1.0.13] - 2027-01-05`). The store needs the date of the version it publishes.
3. If the change needs a newer Cognis, set `requires_cognis` to that version. CI checks with
   the public Cognis from PyPI, so a change that needs an unreleased Cognis waits for that
   release.
4. Check the app locally (below) and open a pull request against `main`. CI runs the same
   check. A maintainer reviews it.

An app stays a framework that anybody's agent can set up: no names, accounts, hosts or other
details of one person's setup, and every app carries its setup guide for the agent. Example
data in `media/demo.sql` and screenshots must be invented; never use real people's data.

## Check an app locally

You need Python 3.12. Install the public Cognis version that CI uses and run the check:

```bash
python3.12 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python scripts/check_app.py apps/<package id>
```

It packs the app into `dist/<package id>-<version>.cognispkg` the same way the store does and
validates the archive. The archive can also be tried in your own Cognis.

## Releases

Releases are made by maintainers only. After a merge they tag the version:

```bash
git tag fpytloun.coffee-brewer/v1.0.13 <commit>
git push origin fpytloun.coffee-brewer/v1.0.13
```

Cognis Store imports new tags within about three hours (a maintainer can start the import at
once), keeps its own copy and never changes a version it has published. Every change to these
apps starts here; the store never gets a version that has no tag here. A tag is never moved or deleted; a fix is a new version.

## Store listing

Listing text and media live in each app: `README.md` (the description), the `store` block of
the manifest (tagline, category, keywords, icon, banner, screenshots, and `homepage`,
`support` and `source` links; `source` needs `requires_cognis` 0.28.0 or later) and `media/`. Screenshots are captured from a disposable Cognis
with the invented data of `media/demo.sql` and the recipe in `media/shots.yml`; keep both
in step with the app. Ask in the pull request if you need new screenshots and cannot make
them.

## A new app

A new app needs a publisher that Cognis Store has accepted, because its package ID starts with
the publisher (`<publisher>.<name>`). To ask for one, open an issue here with the publisher
name you want, a link that shows who you are (for example your GitHub profile or website) and
a short description of the app. Once the publisher is accepted, add the app in
`apps/<publisher>.<name>/` in a pull request.
