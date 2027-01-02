# /// script
# requires-python = ">=3.11"
# dependencies = []
# ///

# /// cognis-tool
# description = """Search flights with the providers of the Flight watch app (search only, \
# never books). Returns offers from all providers in one format, sorted by the total price \
# for all travellers, merged when two providers found the same flights. A provider that \
# failed or is not set up adds a warning and its status; the others still run. Pass \
# app_data (the app's data document) to use the providers the person enabled, or name \
# them in providers. Bags are totals for the whole party. cheapest_price null means no \
# data, never a low price. Prices are the provider's, not the airline's: verify them at \
# the airline before booking."""
# side_effects = false
# tools = ["builtin:artifact_read", { mcp_tool = "search", server = "serpapi*" }]
# network = ["mcp.kiwi.com"]
# limits = { wall_seconds = 600, max_calls = 40, output_bytes = 1048576 }
#
# [parameters]
# type = "object"
# additionalProperties = false
# properties.providers = { type = "array", minItems = 1, uniqueItems = true, items = { type = "string", enum = ["serpapi", "kiwi"] }, description = "Providers to search. Omit to use the ones enabled in the app (needs app_data)." }
# properties.app_data = { type = "string", pattern = "^art_[0-9a-f]{32}$", description = "The Flight watch data document; its settings say which providers are enabled." }
# properties.watch = { type = "object", description = "A row of the app's watches table (the scheduled check passes it). Its fields replace the search fields below, and the result also has `record`, the check row to store." }
# properties.rotation = { type = "integer", minimum = 0, default = 0, description = "SerpApi only: when not every date pair fits into max_searches, start at this offset (the scheduled check passes its check count, so the pairs take turns)." }
# properties.origins = { type = "array", minItems = 1, maxItems = 10, items = { type = "string", pattern = "^[A-Za-z]{3}$" }, description = "Required unless watch is given. IATA airport codes, e.g. [\"VIE\", \"BTS\"]." }
# properties.destinations = { type = "array", minItems = 1, maxItems = 10, items = { type = "string", pattern = "^[A-Za-z]{3}$" }, description = "Required unless watch is given." }
# properties.depart_date = { type = "string", format = "date", description = "Required unless watch is given. YYYY-MM-DD; the departure day, or the first day of a departure window." }
# properties.depart_to = { type = "string", format = "date", description = "Last departure day of a window." }
# properties.return_date = { type = "string", format = "date", description = "Return day, or the first day of a return window. Not with nights." }
# properties.return_to = { type = "string", format = "date", description = "Last return day; needs return_date." }
# properties.nights_from = { type = "integer", minimum = 0, maximum = 60, description = "Minimum nights at the destination; makes it a return trip. Alone it means exactly that many." }
# properties.nights_to = { type = "integer", minimum = 0, maximum = 60, description = "Maximum nights." }
# properties.adults = { type = "integer", minimum = 1, maximum = 9, default = 1 }
# properties.children = { type = "integer", minimum = 0, maximum = 8, default = 0, description = "Children aged 2-11." }
# properties.infants = { type = "integer", minimum = 0, maximum = 4, default = 0, description = "Under 2, on a lap." }
# properties.cabin_class = { type = "string", enum = ["economy", "premium_economy", "business", "first"], default = "economy" }
# properties.cabin_bags = { type = "integer", minimum = 0, maximum = 17, description = "Cabin bags for the whole party, at most one per adult or child." }
# properties.checked_bags = { type = "integer", minimum = 0, maximum = 34, description = "Checked bags for the whole party, at most two per adult or child." }
# properties.currency = { type = "string", pattern = "^[A-Za-z]{3}$", default = "EUR" }
# properties.max_stops = { type = "integer", minimum = 0, maximum = 3, description = "Maximum connections per direction." }
# properties.exclude_self_transfer = { type = "boolean", default = true, description = "Drop connections between separate tickets." }
# properties.split_days = { type = "integer", minimum = 0, maximum = 60, default = 0, description = "Kiwi only: also search the departure window in N-day chunks (its 15-result cap); needs depart_to." }
# properties.max_searches = { type = "integer", minimum = 1, maximum = 30, default = 4, description = "SerpApi only: most searches this call may spend; each date pair is one search, return flight details one more." }
# properties.return_details = { type = "boolean", default = true, description = "SerpApi only: fetch the return flights of the cheapest round trip (one more search)." }
# properties.top = { type = "integer", minimum = 1, maximum = 100, default = 15 }
# properties.select_airlines = { type = "array", items = { type = "string", pattern = "^[A-Za-z0-9]{2}$" }, description = "Only these airlines (IATA codes). Not with exclude_airlines." }
# properties.exclude_airlines = { type = "array", items = { type = "string", pattern = "^[A-Za-z0-9]{2}$" } }
# properties.depart_hour_from = { type = "integer", minimum = 0, maximum = 23, description = "Earliest outbound departure hour, local." }
# properties.depart_hour_to = { type = "integer", minimum = 0, maximum = 23 }
# properties.return_hour_from = { type = "integer", minimum = 0, maximum = 23, description = "Earliest return departure hour, local." }
# properties.return_hour_to = { type = "integer", minimum = 0, maximum = 23 }
# properties.price_to = { type = "integer", minimum = 1, description = "Maximum total price in the currency." }
#
# [output_schema]
# type = "object"
# required = ["status", "offers", "offers_total", "cheapest_price", "currency", "providers", "warnings", "queries_run", "searched_at"]
# properties.status = { type = "string", enum = ["ok", "no_offers", "failed", "no_provider"], description = "ok: offers found; no_offers: a provider answered with nothing; failed: every provider failed, is not set up or the search was invalid; no_provider: none selected or enabled." }
# properties.offers = { type = "array", items = { type = "object" } }
# properties.offers_total = { type = "integer" }
# properties.cheapest_price = { type = ["number", "null"], description = "Null means no data, never a low price." }
# properties.cheapest_id = { type = ["string", "null"] }
# properties.currency = { type = "string" }
# properties.providers = { type = "array", items = { type = "object" } }
# properties.warnings = { type = "array", items = { type = "string" } }
# properties.queries_run = { type = "integer" }
# properties.searched_at = { type = "string" }
# properties.record = { type = "object", description = "Only with watch: the fields of the check row to store, JSON parts as text." }
# ///
"""Flight search over several providers. The header is the contract.

Each provider is a module in flight_providers/ with NAME and `search(query, env)`;
see flight_providers/common.py. To add one, write the module, import it below and
add its id to the `providers` enum here, to the app's config and to its guard.
"""

import asyncio
import json
from datetime import UTC, date, datetime
from types import SimpleNamespace

from flight_providers import kiwi, serpapi
from flight_providers.common import ProviderError, ProviderUnavailable, Query, merge

PROVIDERS = {module.NAME: module for module in (serpapi, kiwi)}
# Fields of a watches row that are search inputs, in the tool's own names.
WATCH_FIELDS = (
    "origins", "destinations", "depart_date", "depart_to", "return_date", "return_to",
    "nights_from", "nights_to", "adults", "children", "infants", "cabin_class",
    "cabin_bags", "checked_bags", "currency", "max_stops", "exclude_self_transfer",
    "providers", "max_searches",
)


def search_inputs() -> dict:
    """The tool inputs, with a watch row's fields in place of the search fields."""
    watch = inputs.get("watch")
    if not watch:
        return dict(inputs)
    params = {k: v for k, v in inputs.items() if k not in WATCH_FIELDS}
    params.update({k: watch[k] for k in WATCH_FIELDS if watch.get(k) is not None})
    # A watch tracks one cheapest offer; the return flights of a round trip cost a
    # second SerpApi search, which the watch's max_searches already includes.
    params.setdefault("top", 3)
    return params


def build_query(params: dict) -> Query:
    """Validate the inputs into one Query shared by every provider."""

    def day(name):
        value = params.get(name)
        return None if value is None else date.fromisoformat(str(value)[:10])

    def codes(name):
        return list(dict.fromkeys(str(code).strip().upper() for code in params.get(name) or []))

    for name in ("origins", "destinations", "depart_date"):
        if not params.get(name):
            raise ValueError(f"{name} is required")
    query = Query(
        origins=codes("origins"),
        destinations=codes("destinations"),
        depart_date=day("depart_date"),
        depart_to=day("depart_to"),
        return_date=day("return_date"),
        return_to=day("return_to"),
        nights_from=params.get("nights_from"),
        nights_to=params.get("nights_to"),
        adults=params.get("adults", 1),
        children=params.get("children", 0),
        infants=params.get("infants", 0),
        cabin_class=params.get("cabin_class", "economy"),
        cabin_bags=params.get("cabin_bags"),
        checked_bags=params.get("checked_bags"),
        currency=str(params.get("currency", "EUR")).upper(),
        max_stops=params.get("max_stops"),
        exclude_self_transfer=params.get("exclude_self_transfer", True),
        split_days=params.get("split_days", 0),
        select_airlines=codes("select_airlines"),
        exclude_airlines=codes("exclude_airlines"),
        depart_hour_from=params.get("depart_hour_from"),
        depart_hour_to=params.get("depart_hour_to"),
        return_hour_from=params.get("return_hour_from"),
        return_hour_to=params.get("return_hour_to"),
        price_to=params.get("price_to"),
        max_searches=params.get("max_searches", 4),
        return_details=params.get("return_details", True),
        rotation=params.get("rotation", 0),
    )
    if any(len(c) != 3 or not c.isalpha() for c in query.origins + query.destinations):
        raise ValueError("airport codes are three letters")
    if query.depart_to and query.depart_to < query.depart_date:
        raise ValueError("depart_to is before depart_date")
    if query.return_to and (not query.return_date or query.return_to < query.return_date):
        raise ValueError("return_to needs return_date and must not be before it")
    if query.return_date and query.return_date < query.depart_date:
        raise ValueError("return_date is before depart_date")
    if query.nights_from is None and query.nights_to is not None:
        query.nights_from = query.nights_to
    if query.nights_from is not None:
        if query.return_date:
            raise ValueError("use either nights_from/nights_to or return_date/return_to")
        if query.nights_to is None:
            query.nights_to = query.nights_from
        if query.nights_from > query.nights_to:
            raise ValueError("nights_from is greater than nights_to")
    people = query.adults + query.children
    if (query.cabin_bags or 0) > people:
        raise ValueError(f"cabin_bags must be 0-{people} for this party")
    if (query.checked_bags or 0) > 2 * people:
        raise ValueError(f"checked_bags must be 0-{2 * people} for this party")
    if query.infants > query.adults:
        raise ValueError("every infant needs an adult")
    if query.select_airlines and query.exclude_airlines:
        raise ValueError("use either select_airlines or exclude_airlines")
    if query.split_days and not query.depart_to:
        raise ValueError("split_days needs depart_to")
    if not any(o != d for o in query.origins for d in query.destinations):
        raise ValueError("no origin/destination pair to search")
    return query


async def enabled_providers(app_data) -> list[str]:
    """The providers switched on in the app's settings, in a fixed order."""
    value = await cognis.tools.artifact_read(
        artifact_id=app_data,
        query="SELECT key, value FROM data.settings WHERE starts_with(key, 'provider_')",
    )
    data = value.data if isinstance(value.data, dict) else {"rows": value.data}
    settings = {}
    for row in data.get("rows") or []:
        key, setting = (row["key"], row["value"]) if isinstance(row, dict) else row
        settings[key] = setting
    return [name for name in PROVIDERS if settings.get(f"provider_{name}") == "true"]


async def run_provider(name, query, env):
    try:
        found = await PROVIDERS[name].search(query, env)
    except ProviderUnavailable as exc:
        return name, None, {"id": name, "status": "not_configured", "message": str(exc)}
    except ProviderError as exc:
        return name, None, {"id": name, "status": "failed", "message": str(exc)}
    status = "ok" if found.offers else "no_offers"
    return name, found, {
        "id": name, "status": status, "offers": len(found.offers), "searches": found.searches,
    }


def short(item: dict) -> dict:
    """The part of an offer a check row keeps."""
    return {
        "price": item["price"],
        "id": item["id"],
        "sources": [s["provider"] for s in item["sources"]],
        "carriers": item["carriers_out"] + [c for c in item["carriers_in"] if c not in item["carriers_out"]],
        "depart": item["outbound"]["departure"],
        "return": item["inbound"]["departure"] if item["inbound"] else None,
        "stops": [item["outbound"]["stops"]] + ([item["inbound"]["stops"]] if item["inbound"] else []),
    }


async def search(params: dict, warnings: list[str]) -> dict:
    query = build_query(params)
    names = params.get("providers")
    if names is None and params.get("app_data"):
        names = await enabled_providers(params["app_data"])
        if not names:
            warnings.append(
                "no flight provider is enabled in the Flight watch settings: turn one on in "
                "the app's configuration (SerpApi needs the person's key, see the setup guide)"
            )
    elif names is None:
        warnings.append("no provider selected: pass providers, or app_data to use the app's settings")
    names = [n for n in PROVIDERS if n in (names or [])]
    env = SimpleNamespace(tools=cognis.tools)
    runs = await asyncio.gather(*(run_provider(n, query, env) for n in names))
    offers, statuses, queries = [], [], 0
    for name, found, status in runs:
        statuses.append(status)
        if found is None:
            label = "is not set up" if status["status"] == "not_configured" else "failed"
            warnings.append(f"{name} {label}: {status['message']}")
            continue
        queries += found.searches
        warnings.extend(found.warnings)
        offers += [o for o in found.offers if o["currency"] == query.currency]
        other = len(found.offers) - len([o for o in found.offers if o["currency"] == query.currency])
        if other:
            warnings.append(f"{name}: {other} offer(s) in another currency left out")
    merged = merge(offers)
    ranked = merged[: params.get("top", 15)]
    if not names:
        status = "no_provider"
    elif ranked:
        status = "ok"
    elif any(s["status"] == "no_offers" for s in statuses):
        status = "no_offers"
        warnings.append("no offers found")
    else:
        status = "failed"
    return {
        "status": status,
        "offers": ranked,
        "offers_total": len(merged),
        "cheapest_price": ranked[0]["price"] if ranked else None,
        "cheapest_id": ranked[0]["id"] if ranked else None,
        "currency": query.currency,
        "providers": statuses,
        "queries_run": queries,
    }


async def main():
    params = search_inputs()
    warnings = []
    try:
        result = await search(params, warnings)
    except ValueError as exc:
        if not inputs.get("watch"):
            raise
        # A scheduled check records a broken watch as a failed check instead of failing the task.
        warnings.append(f"the watch is not a valid search: {exc}")
        result = {
            "status": "failed", "offers": [], "offers_total": 0, "cheapest_price": None,
            "cheapest_id": None, "currency": str(params.get("currency") or ""),
            "providers": [], "queries_run": 0,
        }
    result["warnings"] = warnings
    result["searched_at"] = datetime.now(UTC).isoformat(timespec="seconds")
    if inputs.get("watch"):
        result["record"] = {
            "status": result["status"],
            "cheapest_price": result["cheapest_price"],
            "cheapest_id": result["cheapest_id"],
            "currency": result["currency"],
            "offers_total": result["offers_total"],
            "queries_run": result["queries_run"],
            "providers": json.dumps(result["providers"], ensure_ascii=False),
            "warnings": json.dumps(warnings[:20], ensure_ascii=False),
            "top_offers": json.dumps([short(o) for o in result["offers"][:3]], ensure_ascii=False),
        }
    return result


await cognis.emit(await main())
