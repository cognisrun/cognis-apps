"""Kiwi.com, through its public MCP server at https://mcp.kiwi.com (no key).

The server has no terms of its own; Kiwi.com's general terms apply. It is off by
default in the app, and the person turns it on in the app settings.

One `search-flight` call covers one origin, one destination and a departure window,
outbound and return together. It returns at most 15 itineraries, so long windows are
also searched in `split_days` chunks. Narrow windows are not a superset of the wide
one, so the whole window is always searched too. Bags are per passenger on the
server (adults_hand_bags, ...): the party total is spread over adults, then children.
"""

from __future__ import annotations

import asyncio
import json
import time
import urllib.error
import urllib.request
from datetime import timedelta

from flight_providers.common import (
    ProviderError,
    ProviderResult,
    Query,
    leg,
    offer,
    segment,
)

NAME = "kiwi"
ENDPOINT = "https://mcp.kiwi.com"
HEADERS = {
    "Content-Type": "application/json",
    "Accept": "application/json, text/event-stream",
    "MCP-Protocol-Version": "2025-06-18",
    "User-Agent": "cognis-flight-watch/1.0",
}
PRICE_NOTE = "Kiwi.com price, includes Kiwi's markup; check the airline's own price"
RESULT_CAP = 15
TIMEOUT_S = 60
PAUSE_S = 1.5
MAX_CALLS = 100
DEADLINE_S = 400
CABIN = {"economy": "M", "premium_economy": "W", "business": "C", "first": "F"}


def parse_rpc(body: str) -> dict:
    """The JSON-RPC response from an SSE or a plain JSON body."""
    lines = [line[5:].strip() for line in body.splitlines() if line.startswith("data:")]
    for raw in lines or [body]:
        try:
            message = json.loads(raw)
        except ValueError:
            continue
        if isinstance(message, dict) and ("result" in message or "error" in message):
            return message
    raise ProviderError(f"no JSON-RPC response in the reply: {body[:200]!r}")


def _post(payload: bytes) -> str:
    request = urllib.request.Request(ENDPOINT, data=payload, headers=HEADERS)
    with urllib.request.urlopen(request, timeout=TIMEOUT_S) as response:
        return response.read().decode("utf-8")


async def call_search(arguments: dict) -> dict:
    """Call search-flight once, retrying one time on a transient failure."""
    payload = json.dumps(
        {
            "jsonrpc": "2.0",
            "id": 1,
            "method": "tools/call",
            "params": {"name": "search-flight", "arguments": arguments},
        }
    ).encode()
    for attempt in (1, 2):
        try:
            message = parse_rpc(await asyncio.to_thread(_post, payload))
            break
        except urllib.error.HTTPError as exc:
            transient = exc.code == 429 or exc.code >= 500
            failure = f"HTTP {exc.code} {exc.reason}"
        except (urllib.error.URLError, TimeoutError, OSError) as exc:
            transient = True
            failure = f"network error: {exc}"
        if attempt == 2 or not transient:
            raise ProviderError(failure)
        await asyncio.sleep(5)
    if "error" in message:
        raise ProviderError(f"MCP error: {message['error']}")
    result = message["result"]
    text = " ".join(c.get("text", "") for c in result.get("content", []))
    if result.get("isError"):
        raise ProviderError(f"tool error: {text[:400]}")
    data = result.get("structuredContent")
    if data is None:
        try:
            data = json.loads(text)
        except ValueError as exc:
            raise ProviderError(f"unreadable tool result: {text[:200]!r}") from exc
    if data.get("error"):
        raise ProviderError(f"Kiwi error: {data['error']}")
    return data


def _date(value) -> str:
    return f"{value:%d/%m/%Y}"


def _spread(total: int, people: int, per_person: int) -> list[int]:
    return [min(per_person, total // people + (i < total % people)) for i in range(people)]


def base_arguments(query: Query) -> dict:
    """Server arguments shared by every call of this search."""
    arguments = {
        "adults": query.adults,
        "children": query.children,
        "infants": query.infants,
        "currency": query.currency,
        "sort": "price",
        "cabinClass": CABIN[query.cabin_class],
    }
    if query.return_date:
        arguments["returnDate"] = _date(query.return_date)
    if query.return_to:
        arguments["returnDateTo"] = _date(query.return_to)
    if query.nights_from is not None:
        arguments["nights_in_dst_from"] = query.nights_from
        arguments["nights_in_dst_to"] = query.nights_to
    people = query.adults + query.children
    for total, kind, per_person in (
        (query.cabin_bags, "hand", 1),
        (query.checked_bags, "hold", 2),
    ):
        if total is None:
            continue
        spread = _spread(total, people, per_person)
        arguments[f"adults_{kind}_bags"] = spread[: query.adults]
        if query.children:
            arguments[f"children_{kind}_bags"] = spread[query.adults :]
    if query.max_stops is not None:
        arguments["max_sector_stopovers"] = query.max_stops
    if query.exclude_self_transfer:
        arguments["allow_self_transfer"] = False
    if query.select_airlines:
        arguments["select_airlines"] = ",".join(query.select_airlines)
    if query.exclude_airlines:
        arguments["exclude_airlines"] = ",".join(query.exclude_airlines)
    for ours, theirs in (
        ("depart_hour_from", "dtime_from"),
        ("depart_hour_to", "dtime_to"),
        ("return_hour_from", "ret_dtime_from"),
        ("return_hour_to", "ret_dtime_to"),
        ("price_to", "price_to"),
    ):
        value = getattr(query, ours)
        if value is not None:
            arguments[theirs] = value
    return arguments


def windows(query: Query) -> list[dict]:
    full = {"departureDate": _date(query.depart_date)}
    if query.depart_to:
        full["departureDateTo"] = _date(query.depart_to)
    result = [full]
    if query.split_days and query.depart_to:
        chunks, start = [], query.depart_date
        while start <= query.depart_to:
            stop = min(start + timedelta(days=query.split_days - 1), query.depart_to)
            chunks.append({"departureDate": _date(start), "departureDateTo": _date(stop)})
            start = stop + timedelta(days=1)
        if len(chunks) > 1:
            result += chunks
    return result


def _leg(raw: dict) -> dict:
    segments = [
        segment(
            s.get("from"),
            s.get("to"),
            s.get("departureTime"),
            s.get("arrivalTime"),
            s.get("carrier"),
            s.get("carrierName"),
            s.get("flightNumber"),
        )
        for s in raw.get("segments") or []
    ]
    return leg(segments, (raw.get("durationSeconds") or 0) // 60)


def normalise(item: dict, currency: str, query: Query) -> dict:
    """One itinerary of search-flight as a common offer."""
    baggage = item.get("baggage")
    return offer(
        source=NAME,
        price=item["price"],
        currency=currency,
        outbound=_leg(item["outbound"]),
        inbound=_leg(item["inbound"]) if item.get("inbound") else None,
        booking_url=item.get("bookingUrl"),
        baggage_included=(
            None
            if baggage is None
            else {"cabin": baggage.get("cabinBag", 0), "checked": baggage.get("checkedBag", 0)}
        ),
        bags_requested=query.bags,
        price_note=PRICE_NOTE,
    )


async def search(query: Query, env) -> ProviderResult:
    base = base_arguments(query)
    calls = [
        (o, d, w)
        for o in query.origins
        for d in query.destinations
        if o != d
        for w in windows(query)
    ]
    if len(calls) > MAX_CALLS:
        raise ProviderError(
            f"{len(calls)} calls needed, the limit is {MAX_CALLS}: "
            "use fewer airports or a larger split_days"
        )
    result = ProviderResult(offers=[])
    capped, self_transfer = [], 0
    started = time.monotonic()
    failures = 0
    for index, (origin, destination, window) in enumerate(calls):
        if time.monotonic() - started > DEADLINE_S:
            result.warnings.append(
                f"kiwi: time limit, {len(calls) - index} of {len(calls)} calls not run"
            )
            break
        if index:
            await asyncio.sleep(PAUSE_S)
        route = f"{origin}->{destination}"
        if len(windows(query)) > 1:
            route += f" {window['departureDate'][:5]}-{window.get('departureDateTo', '')[:5]}"
        result.searches += 1
        try:
            data = await call_search({**base, **window, "flyFrom": origin, "flyTo": destination})
        except ProviderError as exc:
            failures += 1
            result.warnings.append(f"kiwi {route}: {exc}")
            continue
        items = data.get("itineraries") or []
        if not items:
            result.warnings.append(f"kiwi {route}: no results (no flights, or an unknown code)")
            continue
        if len(items) >= RESULT_CAP:
            capped.append(route)
        currency = data.get("currency") or query.currency
        if currency != query.currency:
            result.warnings.append(f"kiwi {route}: prices are in {currency}, not {query.currency}")
        for item in items:
            try:
                found = normalise(item, currency, query)
            except (KeyError, TypeError, ValueError) as exc:
                result.warnings.append(
                    f"kiwi {route}: skipped a malformed itinerary ({type(exc).__name__})"
                )
                continue
            if query.exclude_self_transfer and found["self_transfer"]:
                self_transfer += 1
                continue
            result.offers.append(found)
    if failures and failures == result.searches:
        raise ProviderError("; ".join(result.warnings) or "every call failed")
    if capped:
        result.warnings.append(
            f"kiwi: {len(capped)} of {result.searches} calls hit the {RESULT_CAP}-result limit, "
            f"more offers may exist ({', '.join(capped[:6])}{' ...' if len(capped) > 6 else ''})"
        )
    if self_transfer:
        result.warnings.append(
            f"kiwi: {self_transfer} offer(s) with a change of airline removed (exclude_self_transfer)"
        )
    return result
