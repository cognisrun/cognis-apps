# Cognis apps

The source of the apps on [Cognis Store](https://store.cognis.run) that are developed in the
open. Each folder under `apps/` is one Cognis package, named by its package ID, and holds the
newest version of that app:

| App | Package ID |
|---|---|
| Car service book | [`fpytloun.car-service-book`](apps/fpytloun.car-service-book) |
| Coffee brewer | [`fpytloun.coffee-brewer`](apps/fpytloun.coffee-brewer) |
| Family tree | [`fpytloun.family-tree`](apps/fpytloun.family-tree) |
| Flight watch | [`fpytloun.flight-watch`](apps/fpytloun.flight-watch) |
| Year in Pixels | [`fpytloun.year-in-pixels`](apps/fpytloun.year-in-pixels) |

A package is a folder with a `cognis-package.json` manifest, skills, workflows, Rich documents,
data schemas and media. [How apps work](https://docs.cognis.run/guide/how-apps-work/) explains
what an app is made of, and [Packages](https://docs.cognis.run/guide/packages/) how people get,
set up and update one.

## How an app reaches store.cognis.run

1. A change is made in a pull request and checked by CI (`.github/workflows/check.yml`): every
   changed app is packed and validated with the public Cognis pinned in `requirements.txt`.
2. A maintainer merges it and tags the release as `<package id>/v<version>`, for example
   `fpytloun.coffee-brewer/v1.0.13`.
3. Cognis Store imports new tags within about three hours, or at once when a maintainer starts
   the import. It keeps its own copy of every
   released version, validates and signs it, and publishes it. A released version never
   changes; a fix is a new, higher version.

Bundled apps that ship with Cognis (Journal, My Day, Work board) live in the
[Cognis repository](https://github.com/cognisrun/cognis), not here.

To contribute, read [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Apache License 2.0, see [LICENSE](LICENSE). Every app here is released under it.
