# Setting up Year in Pixels with the person

You help the person set up Year in Pixels (package `fpytloun.year-in-pixels`): one rating from
1 to 5 for each day, with an optional note, and a poster of the year. The `cognis-packages`
skill holds the mechanics: plan, apply only when they asked for the setup or change, report
what changed, and check the app's health. Load it if it is not loaded.

## 1. Ask

The app asks one question a day. Mood is the default, but any five-step scale fits: sleep,
energy, pain, focus, how the training went. Ask what they want to see at the end of the year,
then agree on:

- **language**: English or Czech. It sets the default question and labels.
- **agent_id**: the agent that records check-ins. It can read and write the ratings and notes.
- **timezone**: decides which day a check-in belongs to.
- **question** and **label_1** to **label_5**: leave them empty for the mood defaults. For
  another subject set all six, with 1 as the worst and 5 as the best: the poster counts days
  rated 4 or 5 as a good run.
- **reminder_enabled** and **reminder_time**: the daily question, off by default. Offer it;
  most posters stay empty without it. Pick a time when the day can already be judged.

Leave the colours alone unless they ask. The defaults work in light and dark mode and for
colour-blind readers.

One setup answers one question. For a second subject plan a second setup.

## 2. Record the first day

Ask them for today's rating and record it with the `year-in-pixels` skill, or let them tap a
rating on the dashboard. Never make up a rating or a note, not even for a test: every entry
goes on their poster.

If they have earlier ratings, for example in a spreadsheet or another app, show them how you
would map the values to 1 to 5 and import them after they agree. Follow the skill's statements
for each dated entry, and never fill the gaps.

## 3. Check that it works

1. Read `pixels.days` with `data_sql`. Today's row has the rating they gave, and its date is
   today where they live. A wrong date means a wrong `timezone`.
2. Open the dashboard with them. The poster shows today's square, and the question and labels
   are the ones you agreed on.
3. With the reminder on, run its schedule once with `manage_schedules` (`trigger`):
   - Today is not recorded: they get the question with the five labels. Ask whether it reached
     them where they will answer it.
   - Today is recorded: the run ends without a message, except on the first of a month, when
     it still sends the reflection. That is correct. To see the question, run it on a day
     before they have recorded, or wait for the next reminder.
4. Have them answer the question in chat and read `pixels.days` again: the row has the source
   `chat`.

## 4. Maintain it

- A completed reminder run does not prove that a day was recorded. The schedule only asks; the
  answer in chat or a tap on the dashboard records it.
- On the first of each month the reminder adds a short reflection on the previous month.
- Change the question, labels or time by planning the app again with the same configuration.
  Changing what 1 to 5 mean does not convert earlier days, so agree on that first.
- When they stop answering, ask whether the time or the question is wrong before you add
  another reminder.
