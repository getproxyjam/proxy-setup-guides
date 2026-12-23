# Traffic of the guides site in GA4

Measurement ID: `G-2J9L67J155` (`src/consts.ts`). Data exists only for visitors who accepted the cookie banner, so it undercounts all traffic.

The property may receive other hosts too, so always filter by host name: `guides.proxyjam.com`. Visits before the move on 2026-12-23 are under `getproxyjam.github.io`. Local builds send nothing.

## Standard reports

1. Open the GA4 property that owns the stream `G-2J9L67J155`.
2. Reports > Engagement > Pages and screens (or Traffic acquisition).
3. **Add filter** (top of the report) > Dimension **Hostname** > `exactly matches` > `guides.proxyjam.com`.

## Exploration

1. Explore > Free form.
2. Dimensions: Hostname, Page path and query string, Session source / medium, Event name. Metrics: Views, Sessions, Active users, Event count.
3. Filters: Hostname `exactly matches` `guides.proxyjam.com`.

Through the Data API the same filter is the dimension `hostName`, value `guides.proxyjam.com`.

## Clicks to proxyjam.com

The site sends the event `proxyjam_click` with `link_url`, `link_path` and `link_campaign`. Filter **Event name** exactly `proxyjam_click`.

To break it down by parameter, first register event-scoped custom dimensions (Admin > Data display > Custom definitions) for `link_path` and `link_campaign`. They collect from the moment of registration, not backwards.

`link_campaign` tells the placements apart: `guide-context-cta` is the block under a guide, `guide-product-links` is a link in the text or Sources.

On proxyjam.com itself the visits arrive with `utm_source=proxy-setup-guides`, so Session source there shows the same traffic from the receiving side.

GA4 enhanced measurement may also record its own outbound `click` event for the same link. Do not add the two together.
