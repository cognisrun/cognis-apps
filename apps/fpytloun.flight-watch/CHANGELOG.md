# Changelog

## [1.0.1] - 2027-01-02

### Added

- Store listing: a banner, phone screenshots and a desktop view, captured from synthetic demo data.

## [1.0.0] - 2027-01-02

### Added

- First release: a `flight_search` tool for your agent that searches SerpApi (Google Flights) with your own key and, if you turn it on, Kiwi.com. Offers from both come in one format, sorted by total price and merged when they are the same flights.
- Price watches: your agent adds a watch with its own check interval (6 hours unless it chooses another). A scheduled check runs without an agent turn and tells you only when the price falls to or under your price, a new lowest price appears, or the watch keeps finding no price.
- A dashboard with your watched flights, their current cheapest price, trend and last check, a price history, and buttons to pause, resume or end a watch.
- A skill that teaches your agent to search with your real bags, verify the price at the airline, book directly with the airline and stop before payment.
- Czech and English.
- Scheduled watch checks need the Cognis release after 0.29.0; on 0.29.0 searching works and the agent is told why the check fails.
