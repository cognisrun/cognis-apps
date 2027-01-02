# Flight watch

Find flights with your agent and get told when a price drops. Your agent searches with the
bags you really take, shortlists a few offers, checks the price on the airline's own site and
fills in the booking up to the payment step. Price watches keep looking on their own and write
to you only when something changed.

## What you get

- **Flight search** for your agent: one tool that searches every provider you enabled and
  returns the offers in one list, sorted by the total price for all travellers. When two
  providers find the same flights, you see them once with the lower price.
- **Price watches**: your agent sets up a watch for a route and dates, with the price you
  would book at. The app checks it on its own, without an agent turn, and tells you only when
  the price falls to or under your price, a new lowest price appears, or the watch keeps
  finding no price.
- **A dashboard**: watched flights with the cheapest price now, the trend and the last check,
  a price history, and buttons to pause, resume or end a watch.
- **A skill** so your agent searches, compares, verifies and books the same careful way:
  real bags, self-transfer risks, the airline's own price, and never paying for you.
- **Languages**: Czech and English, following the Cognis language setting.

## Providers

- **SerpApi (Google Flights)**, on by default. It uses your own SerpApi key through a SerpApi
  MCP server; the setup guide shows your agent how. The free SerpApi plan has 250 searches a
  month. A one-way search costs 1, a round trip 2.
- **Kiwi.com**, off by default. It needs no key. Kiwi.com publishes no terms for this use, so
  its general site terms apply; use it for personal searches at your own responsibility.

When no provider is set up, the search says so instead of returning nothing.

## How often watches are checked

Each watch has its own interval, 6 hours unless your agent chose another: every 1 to 3
hours for a trip in the next few days, 12 to 24 hours for a trip months away. Your agent keeps
your SerpApi budget in mind: a round-trip watch checked every 6 hours uses about 240 searches a
month.

## Setup

Choose the agent that searches and keeps your watches, your time zone and currency, the
providers you want, and whether a price drop should come as a message from your agent or as a
short notice. Your agent needs the Flight watch skill; the setup guide walks it through the
rest.

## Limits

- Scheduled watches need the Cognis release after 0.29.0, which fixes skill tools in workflow
  steps. On 0.29.0 your agent can search, but the watch check fails.
- The app searches and watches. It never books or pays; your agent stops before payment and
  you pay on the airline's site.
- Prices come from the providers, not the airlines. Always check the total on the airline's
  site before you book.
- Google Flights prices include carry-on bags only; checked bags are never in the price.
- Kiwi.com returns at most 15 offers per search, its bag information is often wrong, and its
  prices can include a markup over the airline's own price.
- A check that finds no price is stored as no data, never as a cheap flight.
