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

The site sends the event `proxyjam_click` with `link_url`, `link_path` and `place`. Filter **Event name** exactly `proxyjam_click`.

`link_path` (the target page) and `place` are already registered as custom dimensions in the property: use **Link path** and **Place**, or `customEvent:link_path` and `customEvent:place` in the Data API. Add **Page path** to see which guide the click came from.

`place` is `guide_cta` for the block under a guide, `guide_sources` for the Sources list, `guide_text` for a link in the text and `guide_nav` for anything outside the content.

Links from the site carry no UTM tags. It shares the property and cookies with proxyjam.com, so a tag would replace the visitor's original source (for example Google) with the guides. Only README.md, which is read on github.com, keeps them.

GA4 enhanced measurement may also record its own outbound `click` event for the same link. Do not add the two together.
