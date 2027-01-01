# Changelog

## [1.0.13] - 2027-01-01

### Fixed

- The monthly car service check runs again. Cognis stopped its first step before it read the book, so the check failed every month.

## [1.0.12] - 2027-01-03

### Added

- The Store page links the app's source code, where anybody can read it and propose changes. Needs Cognis 0.28.0 or later.

## [1.0.11] - 2026-12-28

- The app is now licensed under the Apache License 2.0. The app itself is unchanged.

## [1.0.10] - 2026-12-27

- Distances and costs look the same on every page and follow the app's language: 52,140 km in English, 52 140 km in Czech. Before, one page could show both. After you update, apply your setup again.
- New Store listing images.

## [1.0.9] - 2026-12-27

- The setup guide for your agent now covers adding the first car and checking the book, the dashboard and the monthly check with it. The app itself is unchanged.

## [1.0.8] - 2026-12-16

Each car has its own tab next to the Garage, and tapping a car opens its tab. Back and Forward step between them.

## [1.0.7] - 2026-12-15

- Refresh the Store listing images so every panel shows the current app. The app itself is unchanged.

## [1.0.6] - 2026-12-15

The selected car photo now fills the column beside its service status.

## [1.0.5] - 2026-12-15

- Lead with the vehicles, distinguish warnings from hints and add searchable service and reading histories.

## [1.0.4] - 2026-12-14

- Show every car in the gallery, including cars without a picture.
- Use a car illustration for the app and store icon and keep clear statuses neutral.
- Refresh the car detail and illustration action.

## [1.0.3] - 2026-12-14

- Open the Garage on a drawn scene of your cars, in their colour, and tap a car to select it.
- Show what needs attention as cards, with Resolve for an open issue, instead of a table.
- Remove the cars table and the selected-car box; the picture gallery lists the cars that have a picture and says how to make one.
- Start the Car page with the drawn car.

## [1.0.2] - 2026-12-14

### Added

- Czech and English. The app follows the Cognis language setting.
- The Garage opens with a gallery of your cars: a large picture, the name and a due badge. Tap a car
  to select it, then open its page, which starts with that car's picture.
- Illustrate: creates a picture for a car without one from its name, details and colour, in one
  consistent illustration style. A car without a picture shows a neutral placeholder.

### Changed

- A new look: list rows for what needs attention and for your cars, empty states, and costs by year
  with the latest year highlighted.
- Car pictures are kept under the app's own file label, `fpytloun__car_service_book__photo`. Needs
  Cognis 0.25.0.

## [1.0.1] - 2026-12-13

- Refresh the Store banner and screenshots. No app changes.

## [1.0.0] - 2026-12-12

### Added

- First release: garage overview, car page, service records, odometer readings, due logic
  for engine oil and the periodic inspection, cost charts, optional monthly check and a skill.
