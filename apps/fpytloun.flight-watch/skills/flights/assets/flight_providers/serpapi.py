"""Google Flights results through SerpApi, with the person's own SerpApi key.

The key never reaches this code. The person adds SerpApi's hosted MCP server
(https://mcp.serpapi.com/mcp) to Cognis with the key as a stored credential, and
this provider calls that server's `search` tool. Without such a server the provider
is "not configured".

One search covers every origin and destination at once (comma-separated codes) but
only one outbound date and one return date, so date windows become one search per
date pair, capped by `max_searches`. For a round trip the first search lists
outbound flights with the round-trip price; the return flights of the cheapest one
cost one more search (`return_details`). Google's `bags` counts carry-on bags only;
checked bags are not part of the price.
"""

from __future__ import annotations

import json
from datetime import timedelta

from flight_providers.common import (
    ProviderError,
    ProviderResult,
    ProviderUnavailable,
    Query,
    leg,
    offer,
    segment,
)

NAME = "serpapi"
PRICE_NOTE = "Google Flights price through SerpApi; check the airline's own price"
CABIN = {"economy": 1, "premium_economy": 2, "business": 3, "first": 4}
RESULT_FIELDS = "search_parameters,best_flights,other_flights,error"


def date_pairs(query: Query) -> list[tuple]:
    """Every (outbound, return) date pair of the search; return is None one way."""
    days = [query.depart_date]
    while query.depart_to and days[-1] < query.depart_to:
        days.append(days[-1] + timedelta(days=1))
    pairs = []
    for day in days:
        if query.nights_from is not None:
            for nights in range(query.nights_from, query.nights_to + 1):
                pairs.append((day, day + timedelta(days=nights)))
        elif query.return_date:
            back = query.return_date
            while back <= (query.return_to or query.return_date):
                if back >= day:
                    pairs.append((day, back))
                back += timedelta(days=1)
        else:
            pairs.append((day, None))
    return pairs


def sample(items: list, count: int, rotation: int = 0) -> list:
    """`count` items spread evenly over the list; `rotation` shifts the pick.

    Calls with rotation 0, 1, 2, ... cover every item in turn, so a watch whose
    dates do not fit into one check's budget still sees all of them over time.
    """
    if len(items) <= count:
        return items
    step = len(items) / count
    offset = rotation % len(items)
    return sorted({items[(round(i * step) + offset) % len(items)] for i in range(count)})


def parameters(query: Query, outbound, back) -> dict:
    params = {
        "engine": "google_flights",
        "departure_id": ",".join(query.origins),
        "arrival_id": ",".join(query.destinations),
        "outbound_date": outbound.isoformat(),
        "type": 1 if back else 2,
        "currency": query.currency,
        "hl": "en",
        "adults": query.adults,
        "children": query.children,
        "infants_on_lap": query.infants,
        "travel_class": CABIN[query.cabin_class],
        "sort_by": 2,
        "json_restrictor": RESULT_FIELDS,
    }
    if back:
        params["return_date"] = back.isoformat()
    if query.max_stops is not None:
        params["stops"] = min(query.max_stops, 2) + 1
    if query.cabin_bags:
        params["bags"] = query.cabin_bags
    if query.price_to is not None:
        params["max_price"] = query.price_to
    if query.select_airlines:
        params["include_airlines"] = ",".join(query.select_airlines)
    if query.exclude_airlines:
        params["exclude_airlines"] = ",".join(query.exclude_airlines)
    if query.depart_hour_from is not None or query.depart_hour_to is not None:
        params["outbound_times"] = (
            f"{query.depart_hour_from or 0},{query.depart_hour_to if query.depart_hour_to is not None else 23}"
        )
    if back and (query.return_hour_from is not None or query.return_hour_to is not None):
        params["return_times"] = (
            f"{query.return_hour_from or 0},{query.return_hour_to if query.return_hour_to is not None else 23}"
        )
    return params


def read_result(value) -> dict:
    """The SerpApi JSON from the MCP tool's result, or ProviderError."""
    if getattr(value, "truncated", False):
        raise ProviderError("the SerpApi result was cut off by the tool output limit")
    data = getattr(value, "data", None)
    if isinstance(data, dict) and "content" in data and "best_flights" not in data:
        data = data.get("structuredContent") or " ".join(
            part.get("text", "") for part in data.get("content") or []
        )
    if not isinstance(data, dict):
        text = data if isinstance(data, str) else getattr(value, "text", "")
        try:
            data = json.loads(text)
        except (TypeError, ValueError) as exc:
            raise ProviderError(f"unreadable SerpApi result: {str(text)[:200]!r}") from exc
    if not isinstance(data, dict):
        raise ProviderError("unreadable SerpApi result")
    if data.get("error"):
        message = str(data["error"])
        if "hasn't returned any results" in message:
            return {"best_flights": [], "other_flights": []}
        raise ProviderError(f"SerpApi error: {message[:300]}")
    return data


def _leg(flights: list[dict], total_duration) -> dict:
    segments = []
    for f in flights:
        number = f.get("flight_number") or ""
        segments.append(
            segment(
                (f.get("departure_airport") or {}).get("id"),
                (f.get("arrival_airport") or {}).get("id"),
                (f.get("departure_airport") or {}).get("time"),
                (f.get("arrival_airport") or {}).get("time"),
                number.split(" ")[0] if " " in number else number[:2] or None,
                f.get("airline"),
                number,
            )
        )
    return leg(segments, total_duration)


def options(data: dict) -> list[dict]:
    return list(data.get("best_flights") or []) + list(data.get("other_flights") or [])


def normalise(item: dict, currency: str, query: Query, inbound_item: dict | None = None,
              one_way: bool = False) -> dict:
    """An outbound option (and optionally its chosen return option) as a common offer."""
    price_item = inbound_item or item
    result = offer(
        source=NAME,
        price=price_item["price"],
        currency=currency,
        outbound=_leg(item["flights"], item.get("total_duration")),
        inbound=(
            _leg(inbound_item["flights"], inbound_item.get("total_duration"))
            if inbound_item
            else None
        ),
        bags_requested=query.bags,
        price_note=PRICE_NOTE,
        inbound_details=one_way or inbound_item is not None,
    )
    # Google Flights sells connections of different airlines on one ticket; only an
    # option marked as separate tickets is a self-transfer.
    result["self_transfer"] = any(
        _separate_tickets(part) for part in (item, inbound_item) if part
    )
    return result


def _separate_tickets(option: dict) -> bool:
    texts = [str(x).lower() for x in option.get("extensions") or []]
    for flight in option.get("flights") or []:
        texts += [str(x).lower() for x in flight.get("extensions") or []]
    return any("self transfer" in t or "separate tickets" in t for t in texts)


async def find_tool(tools):
    """The `search` tool of the person's SerpApi MCP server in this program's plan."""
    found = [
        d
        for d in await tools.search("mcp:", 20)
        if d.get("tool_id", "").startswith("mcp:") and d["tool_id"].endswith(":search")
    ]
    if not found:
        raise ProviderUnavailable(
            "no SerpApi MCP server is available to this agent. Add https://mcp.serpapi.com/mcp "
            "as an MCP server named 'serpapi' with the SerpApi key as a stored credential, "
            "and assign it to the agent's executor (see the app's setup guide)"
        )
    return tools.load(found[0])


async def search(query: Query, env) -> ProviderResult:
    call = await find_tool(env.tools)
    pairs = date_pairs(query)
    budget = max(query.max_searches, 1)
    result = ProviderResult(offers=[])
    # A return search with details costs 2 per date pair, the details only for the cheapest.
    per_pair = 2 if pairs[0][1] and query.return_details else 1
    chosen = sample(pairs, max(budget // per_pair, 1), query.rotation)
    if len(chosen) < len(pairs):
        result.warnings.append(
            f"serpapi: {len(pairs)} date combinations, searched {len(chosen)} of them "
            f"(max_searches={budget}); narrow the dates or raise max_searches"
        )
    if query.checked_bags:
        result.warnings.append(
            "serpapi: Google Flights prices include carry-on bags only; "
            "the checked bags are not in the price"
        )
    failures = []
    cheapest = None
    excluded = 0
    for outbound, back in chosen:
        params = parameters(query, outbound, back)
        label = f"{outbound}{' ' + str(back) if back else ''}"
        result.searches += 1
        try:
            data = read_result(await call(params=params, mode="complete"))
        except (ProviderError, RuntimeError, KeyError) as exc:
            # RuntimeError: the tool call failed (key, quota, network); KeyError: it left the plan.
            failures.append(f"serpapi {label}: {exc}")
            continue
        currency = (data.get("search_parameters") or {}).get("currency") or query.currency
        items = options(data)
        if not items:
            result.warnings.append(f"serpapi {label}: no results")
        for item in items:
            try:
                found = normalise(item, currency, query, one_way=back is None)
            except (KeyError, TypeError, ValueError) as exc:
                result.warnings.append(
                    f"serpapi {label}: skipped a malformed option ({type(exc).__name__})"
                )
                continue
            if query.exclude_self_transfer and found["self_transfer"]:
                excluded += 1
                continue
            result.offers.append(found)
            if back and item.get("departure_token") and (
                cheapest is None or item["price"] < cheapest[0]["price"]
            ):
                cheapest = (item, params, currency)
    if excluded:
        result.warnings.append(
            f"serpapi: {excluded} self-transfer offer(s) removed (exclude_self_transfer)"
        )
    if failures:
        result.warnings.extend(failures)
        if len(failures) == result.searches:
            raise ProviderError("; ".join(failures))
    if cheapest and query.return_details and result.searches < budget:
        item, params, currency = cheapest
        result.searches += 1
        try:
            data = read_result(
                await call(
                    params={**params, "departure_token": item["departure_token"]},
                    mode="complete",
                )
            )
            returns = sorted(options(data), key=lambda o: o.get("price") or 0)
            if returns:
                detailed = normalise(item, currency, query, inbound_item=returns[0])
                result.offers = [
                    o
                    for o in result.offers
                    if o["id"] != offer_without_inbound_id(detailed)
                ] + [detailed]
        except (ProviderError, RuntimeError, KeyError) as exc:
            result.warnings.append(f"serpapi return flights: {exc}")
    return result


def offer_without_inbound_id(item: dict) -> str:
    return item["id"].split(" in:")[0]
