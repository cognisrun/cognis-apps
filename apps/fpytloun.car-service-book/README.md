# Car service book

A service book for the cars you own. It keeps what was done and when, tracks what is due
next and shows what the cars cost, in a dashboard you can use yourself or let an agent keep.

## What you get

- **Garage**: a gallery of your cars, findings that need attention as cards (with a Resolve
  button for open issues), and costs by year and category. Tap a car to open its tab.
- **A tab per car**: each car in detail, starting with its picture, with its odometer curve,
  distance per year, cost per distance and service history.
- **Actions**: add a car, edit it, add a service record or an odometer reading, set the
  inspection date, resolve an issue, set a picture or illustrate a car that has none.
- **Languages**: Czech and English, following the Cognis language setting.
- **Monthly check** (optional): an agent looks over every car and writes to you only when
  something is due or uncertain.
- **A skill** so your agents read and write the book by the same rules.

## How due dates work

- The last odometer figure is the newest reading. A distance noted on a service record
  with an exact date counts as a reading. Rough estimates never do.
- Yearly distance needs readings at least 90 days apart within two years.
- The engine oil change is due by distance or by months, whichever comes first, counted
  from the last record tagged as an oil change.
- The inspection is due on the date you set. It warns 60 days ahead.
- Without a reading from the last 180 days, distance-based answers are marked as uncertain.

## Setup

Choose the agent that keeps the book, your time zone, currency, distance unit (`km` or `mi`)
and what the periodic inspection is called where you live. Switch on the monthly check if you
want it.

## Limits

- Odometer readings are append-only. The data check refuses a reading lower than an earlier
  one, but it cannot detect that someone edited or deleted an old reading afterwards.
- Up to 12 cars get their own tab. In a form, pick the car in the Car field.
- Cars without a picture show a neutral illustration. Illustrate needs an image model configured
  in Cognis. The picture it makes is a generic
  illustration, not a photo of your car.
- A car picture is copied into the app, so removing the original upload does not remove it
  from the book. Only images are accepted.
- The category list in the service form shows the default categories, translated. Add your own
  through your agent; a category you add shows under the name you gave it.

Every figure is in the currency and unit you configured. Nothing is converted.
