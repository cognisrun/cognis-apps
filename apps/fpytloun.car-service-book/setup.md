# Setting up the Car service book with the person

You help the person set up the Car service book (package `fpytloun.car-service-book`). The
`cognis-packages` skill holds the mechanics: plan, apply only when they asked for the setup
or change, report what changed, and check the app's health. Load it if it is not loaded.

Agree on these values, in the person's words:

- **agent_id**: the agent that keeps the book and runs the dashboard actions.
- **timezone**: fixed once the book exists.
- **currency**: a three-letter code such as EUR or USD.
- **distance_unit**: `km` or `mi`.
- **inspection_name**: what the roadworthiness test is called where they live.
- **check**: the optional monthly check, with its agent and schedule (default the 1st of the
  month at 09:00). Leave it off when they only want the dashboard.

Then add the first car together and check the app with it. An empty book proves nothing.

## Add the first car

Ask for what they know and leave out what they do not; never guess a date, a distance or a
price. The useful minimum is:

- the name they use for the car, and today's odometer reading,
- the date of the next inspection,
- the last engine oil change: the day and the odometer then, and how often it is due.

1. Add the car on the dashboard (Add car), or run its `add_car` action with
   `deliverable_action_run`. Its dates are text, `YYYY-MM-DD`. The form offers an oil change every
   15,000 distance units or 12 months; replace that with what the car's manual says.
2. Record the last oil change as a service record (`add_service`) with `oil` set to yes, its
   day and its odometer reading. The oil due date follows only records marked that way.
   In `add_service` the date is a full date and time with an offset, such as
   `2026-05-14T12:00:00+02:00`, and without one it records today. Do not run it until you know
   the day.
3. Add older services from invoices or an old service book later, once the check below passes.

Pictures are uploaded by the person on the car's tab; you cannot upload a file through
`deliverable_action_run`.

## Check that it works

1. Read `book.car_status`, `book.oil_due` and `book.inspection_status` with `data_sql`. The car
   has one row in each. Work out by hand when the oil change and the inspection are due, from
   what they told you, and compare.
2. Read `book.check_findings`. Each row is something due, overdue or unknown. `unknown` means
   that data is missing, for example no recorded oil change. Ask for it or leave it open. Do
   not enter a guess to make the row disappear.
3. Open the dashboard with them. The car has its own tab, and the currency, the distance unit
   and the name of the inspection are the ones they use.
4. With the monthly check on, run its schedule once with `manage_schedules` (`trigger`). With
   findings they get one short message that agrees with `book.check_findings`. Without
   findings the run ends silently, which is correct.

Then add the other cars the same way.

## Maintain it

- Due dates by distance need a reading from the last 180 days. Agree how they will report it:
  telling you, or adding a reading on the dashboard.
- A completed monthly check does not prove that the book is current. It only sees what was
  recorded.
- Odometer readings are never edited or deleted. The skill says how to correct a wrong one.
