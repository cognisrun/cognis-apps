# Setting up Flight watch with the person

You help the person set up Flight watch (package `fpytloun.flight-watch`). The
`cognis-packages` skill holds the mechanics: plan, apply only when they asked for the setup or
change, report what changed, and check the app's health. Load it if it is not loaded.

Scheduled watches need the Cognis release after 0.29.0 (it fixes skill tools in workflow
steps). Earlier versions can search but cannot run the watch check; see "Keeping it running".

## Agree on the configuration

Agree on these values, in the person's words:

- **agent_id**: the agent that searches flights, keeps the watches and writes about price
  drops. Usually you.
- **timezone**: fixed once the data exists.
- **currency**: default currency of new watches, such as EUR or CZK.
- **providers**:
  - `serpapi` (Google Flights through SerpApi), on by default. It needs the person's own
    SerpApi key; see below. The free SerpApi plan has 250 searches a month.
  - `kiwi` (Kiwi.com), off by default. Tell the person before they turn it on: Kiwi.com
    publishes no terms for this use, so its general site terms apply, and they use it for
    personal searches at their own responsibility. Turn it on only when they say so.
- **alerts**: `agent` (you check the offer and write to them) or `notice` (a short notice
  with no agent turn).
- **checks**: the schedule that looks for due watches, hourly by default. Each watch has its
  own interval; leave this hourly unless the person wants fewer checks overall.

If the person enables no provider, or enables only SerpApi without a key, say clearly that
searches and watches will find nothing until a provider is set up. Do not leave it for them
to discover.

## Give yourself the skill

The app's skill is `pkg.fpytloun.flight-watch.flights`. Packages do not attach skills to
agents. Add it to the skills of the agent in `agent_id` (with `manage_agents`, or ask the
person to add it on the agent's page). The search tool and the scheduled checks run through
that skill, so the checks fail until the agent has it.

## Connect SerpApi

SerpApi is reached through the person's own SerpApi MCP server, because the app cannot hold a
key. Load the `cognis-mcp-manager` skill for the mechanics.

1. Ask the person to create a free account at serpapi.com and copy their API key from the
   dashboard. Never ask them to paste it into the chat; request it as a credential
   (`request_credential`, kind `token`).
2. Add an MCP server named `serpapi` (the tool looks for a server whose name starts with
   `serpapi`) for `https://mcp.serpapi.com/mcp`, with the header
   `Authorization: Bearer <key>` taken from that credential, and make it available to the
   agent's executor.
3. Check that its `search` tool is listed.

When the server is missing, the search tool reports SerpApi as `not_configured` with these
instructions in its warnings.

## Check that it works

1. Search once with `flight_search` and `app_data` set to the app's data document: a real
   route the person cares about, with their bags. The result must have status `ok` and the
   enabled providers must each show `ok` or `no_offers` in `providers`. A `not_configured` or
   `failed` provider means the setup is not finished; fix it before you go on.
2. Create the first watch together (see the skill, section "Price watches"), with the price
   the person would book at as `threshold`.
3. The hourly schedule checks it within the hour. Read
   `SELECT * FROM fw.watch_status` afterwards: `last_checked_at` is set and `current_price`
   has a value, or `no_data_checks` is 1 and the warnings in `fw.checks` say why.
4. Open the dashboard with the person. The watch is in the table with its price and the
   time of the last check.

## Choosing each watch's check interval

You choose `interval_hours` for each watch when you create it. The default is 6 hours:

- every 1-3 hours for a trip in the next few days, when prices and seats change fast;
- every 6 hours as the default;
- every 12-24 hours for a trip months away.

Keep the SerpApi budget in mind. A check of a round trip costs 2 searches, a one-way trip 1.
A round-trip watch every 6 hours uses about 240 searches a month, nearly the whole free plan
of 250. Before you add a watch, add up the active ones: searches a month = for each watch
(24 / interval_hours) x 30 x searches per check. When the total goes over the person's plan,
choose longer intervals or fewer dates, or tell the person. Kiwi.com has no such budget.
There is no hard limit per provider; the budget is your judgement. Shorten the interval as
the trip gets closer if the person is still waiting to book.

## Keeping it running

- A watch that keeps finding no price alerts after 3 checks in a row and then every 12. Fix
  the cause: a provider not set up or failing, a wrong airport code, or dates with no flights.
- End watches the person no longer needs; a watch whose departure window is over is no longer
  checked.
- When the schedule fails to start, Cognis reports it; a failing first step usually means the
  agent lost the skill or access to the data document.
- When a check fails in its `search` step with "Tool is not in this execution plan", this
  Cognis is older than the fix above. Tell the person once: searching works, scheduled watches
  need the Cognis release after 0.29.0. Cognis turns the schedule off by itself after five
  failed checks in a row. After the update, turn the checks
  back on (`checks.enabled`, or enable the app's schedule) and run one check to confirm.
