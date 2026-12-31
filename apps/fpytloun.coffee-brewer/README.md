# Coffee brewer

Pick a recipe and a dose, then follow the timer. The targets are cumulative:
they tell you what the scale should show, not how much to add. Recipe timing
doesn't change with the dose. Respect the brewer's capacity, especially for
AeroPress and moka; for espresso the water target means beverage yield.

The dose chips depend on the method (for example 12 to 30 g for a V60, 7 to 22 g
for espresso, the basket sizes for a moka pot) and you can enter your own with
**Custom** in 0.5 g steps. The app offers the dose of your last brew with that
method; without one it offers the recipe's dose, then a typical dose. A small
label on the chip says which (Last time, Recipe or Typical).

The app speaks English and Czech. Cognis offers the language when you set it
up. The page text follows it, and so do the built-in recipe and method names,
steps, grinds and flavour names, even when your brew log was created in another
language. Recipes, steps and notes you wrote yourself stay as you saved them.

- **Brew:** Start with One-cup V60 or tap one of nine illustrated methods, then a
  recipe and a dose. The timer draws your brewer and follows the brew: the water
  rises with the pour, a stream runs while you pour, bubbles show the bloom and
  drips show the drawdown. Tap a step to jump the clock to it. Motion pauses with
  the timer and when the page is off screen, and it is off with reduced motion.
  The timer beeps at each step, and vibrates and keeps the screen awake where your
  device allows it.
  When the brew is ready, rate it and log it right under the timer; the Log brew
  button below adds grind, yield and flavour notes.
- **Recipes:** Browse credited recipes, write your own steps or use the
  pour-over builder to split water evenly after the bloom.
- **Log:** See your brews with their method picture, rate them with a tap and
  compare ratings by method, coffee and recipe as ranked bars.
- **Flavours:** See a wheel of flavour groups, using descriptive terms from the
  SCA / World Coffee Research flavour vocabulary. Each recorded note adds its
  brew's rating to its group; groups you have not logged stay muted. Your
  top-rated notes rank below it.

## What you need

Cognis 0.25.1 or newer, an agent for the dashboard actions, and a scale for the
water targets. The timer runs in the viewer. Dashboard actions do not need a
separate executor, and there are no scheduled tasks, credentials or purchases.

## Privacy

Each setup keeps its own brew history in one DuckDB document. The package
starts with reference recipes and no sample brews. Keep the dashboard private
if you do not want readers to see your notes and future brew entries.
