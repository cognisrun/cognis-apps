"""The contract every flight provider follows, and the code they share.

A provider is a module with:

    NAME: str                      # the id used in `providers` and in each offer's `source`
    async def search(query, env) -> ProviderResult

`query` is the validated search (see `Query`). `env` gives the provider what the
program runtime offers (`env.tools`, the Cognis tool namespace). A provider returns
its offers in the common format built by `offer()`, or raises `ProviderUnavailable`
when it is not set up for this user, or `ProviderError` when it failed. It never
raises for one bad itinerary: it skips it and adds a warning.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from datetime import date

# Currencies whose prices are shown in whole units.
WHOLE_UNIT_CURRENCIES = frozenset({"CZK", "HUF", "JPY", "KRW", "ISK", "CLP", "IDR", "VND"})


class ProviderUnavailable(Exception):
    """The provider is not set up for this user (no server, no key)."""


class ProviderError(Exception):
    """The provider was reached but the search failed."""


@dataclass
class Query:
    origins: list[str]
    destinations: list[str]
    depart_date: date
    depart_to: date | None = None
    return_date: date | None = None
    return_to: date | None = None
    nights_from: int | None = None
    nights_to: int | None = None
    adults: int = 1
    children: int = 0
    infants: int = 0
    cabin_class: str = "economy"
    cabin_bags: int | None = None
    checked_bags: int | None = None
    currency: str = "EUR"
    max_stops: int | None = None
    exclude_self_transfer: bool = True
    split_days: int = 0
    select_airlines: list[str] = field(default_factory=list)
    exclude_airlines: list[str] = field(default_factory=list)
    depart_hour_from: int | None = None
    depart_hour_to: int | None = None
    return_hour_from: int | None = None
    return_hour_to: int | None = None
    price_to: int | None = None
    max_searches: int = 4
    return_details: bool = True
    rotation: int = 0

    @property
    def is_return(self) -> bool:
        return self.return_date is not None or self.nights_from is not None

    @property
    def bags(self) -> dict | None:
        if self.cabin_bags is None and self.checked_bags is None:
            return None
        return {"cabin": self.cabin_bags or 0, "checked": self.checked_bags or 0}


@dataclass
class ProviderResult:
    offers: list[dict]
    warnings: list[str] = field(default_factory=list)
    searches: int = 0


def round_price(value: float, currency: str) -> float | int:
    """Whole units for currencies priced that way, otherwise two decimals."""
    if currency.upper() in WHOLE_UNIT_CURRENCIES:
        return round(float(value))
    return round(float(value), 2)


_FLIGHT_NUMBER = re.compile(r"^\s*([A-Z0-9]{2})\s*0*(\d{1,4})\s*$")


def flight_number(value: str | None, carrier: str | None = None) -> str | None:
    """'OS 0339', 'OS339' and ('339', 'OS') all become 'OS339'."""
    if not value:
        return None
    text = str(value).strip().upper()
    if carrier and text.isdigit():
        text = f"{carrier.strip().upper()}{text}"
    match = _FLIGHT_NUMBER.match(text)
    return f"{match.group(1)}{match.group(2)}" if match else text.replace(" ", "")


def leg(segments: list[dict], duration_min: int | None = None) -> dict:
    """A leg from segments already in the common segment format."""
    carriers = list(dict.fromkeys(s["carrier"] for s in segments if s.get("carrier")))
    route = [segments[0]["from"]] + [s["to"] for s in segments] if segments else []
    return {
        "departure": segments[0]["departure"] if segments else None,
        "arrival": segments[-1]["arrival"] if segments else None,
        "duration_min": duration_min,
        "route": route,
        "stops": max(len(segments) - 1, 0),
        "carriers": carriers,
        "carrier_names": list(
            dict.fromkeys(s["carrier_name"] for s in segments if s.get("carrier_name"))
        ),
        "flight_numbers": [s["flight_number"] for s in segments],
        "segments": segments,
    }


def segment(
    origin, destination, departure, arrival, carrier, carrier_name, number
) -> dict:
    """One flight in the common format. Times are local ISO 'YYYY-MM-DDTHH:MM'."""
    return {
        "from": origin,
        "to": destination,
        "departure": _iso(departure),
        "arrival": _iso(arrival),
        "carrier": carrier,
        "carrier_name": carrier_name,
        "flight_number": flight_number(number, carrier),
    }


def _iso(value: str | None) -> str | None:
    if not value:
        return None
    return str(value).replace(" ", "T")[:16]


def offer(
    *,
    source: str,
    price: float,
    currency: str,
    outbound: dict,
    inbound: dict | None,
    booking_url: str | None = None,
    baggage_included: dict | None = None,
    bags_requested: dict | None = None,
    price_note: str | None = None,
    inbound_details: bool = True,
) -> dict:
    """An offer in the common format. `price` is the total for all travellers."""
    nights = None
    if inbound and outbound.get("arrival") and inbound.get("departure"):
        nights = (
            date.fromisoformat(inbound["departure"][:10])
            - date.fromisoformat(outbound["arrival"][:10])
        ).days
    rounded = round_price(price, currency)
    result = {
        "id": offer_key(outbound, inbound),
        "price": rounded,
        "currency": currency,
        "source": source,
        "sources": [{"provider": source, "price": rounded, "booking_url": booking_url}],
        "booking_url": booking_url,
        "outbound": outbound,
        "inbound": inbound,
        "inbound_details": inbound_details,
        "nights": nights,
        "carriers_out": outbound["carriers"],
        "carriers_in": inbound["carriers"] if inbound else [],
        "mixed_carriers": bool(inbound) and set(outbound["carriers"]) != set(inbound["carriers"]),
        "self_transfer": any(len(x["carriers"]) > 1 for x in (outbound, inbound) if x),
        "baggage_included": baggage_included,
        "bags_requested": bags_requested,
        "price_includes_requested_bags": None,
        "price_note": price_note,
    }
    if bags_requested and baggage_included is not None:
        result["price_includes_requested_bags"] = (
            baggage_included.get("cabin", 0) >= bags_requested["cabin"]
            and baggage_included.get("checked", 0) >= bags_requested["checked"]
        )
    return result


def offer_key(outbound: dict, inbound: dict | None) -> str:
    """Same flights on the same days give the same key, whichever provider found them."""
    parts = []
    for name, x in (("out", outbound), ("in", inbound)):
        if not x:
            continue
        flights = [
            f"{s['flight_number']}@{(s['departure'] or '')[:10]}" for s in x["segments"]
        ]
        parts.append(f"{name}:" + "+".join(flights))
    return " ".join(parts)


def merge(offers: list[dict]) -> list[dict]:
    """Merge offers for the same flights: keep the lowest price, list every source.

    An offer without return details (key has no `in:` part) is merged only with
    other offers that also lack them.
    """
    merged: dict[str, dict] = {}
    for item in offers:
        current = merged.get(item["id"])
        if current is None:
            merged[item["id"]] = item
            continue
        sources = _merge_sources(current["sources"], item["sources"])
        if item["price"] < current["price"]:
            item = dict(item)
            merged[item["id"]] = item
        else:
            item = current
        item["sources"] = sources
    return sorted(merged.values(), key=lambda o: (o["price"], o["id"]))


def _merge_sources(left: list[dict], right: list[dict]) -> list[dict]:
    best: dict[str, dict] = {}
    for source in left + right:
        known = best.get(source["provider"])
        if known is None or source["price"] < known["price"]:
            best[source["provider"]] = source
    return sorted(best.values(), key=lambda s: (s["price"], s["provider"]))
