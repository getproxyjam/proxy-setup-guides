# Proxy Setup Guides

**Practical, original English-language documentation for configuring proxies in the tools people use.** The collection covers desktop and mobile devices, proxy clients, browsers, automation, scraping, traffic inspection, messaging, and browser profile workflows.

- **Read the guides:** [Proxy Setup Guides on GitHub Pages](https://getproxyjam.github.io/proxy-setup-guides/)
- **Browse the source:** [getproxyjam/proxy-setup-guides](https://github.com/getproxyjam/proxy-setup-guides)
- **Explore ProxyJam:** [proxyjam.com](https://proxyjam.com/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=readme)

The documentation site uses Astro and [Starlight](https://starlight.astro.build/). Its visual style follows ProxyJam's light neutral surfaces, indigo accents, system typography, and brand logo.

## Guide collection

There are 113 guides across nine task-based sections. Start with a section index or open its source directory:

| Section | Guides | Browse |
| --- | --- | --- |
| [Proxy Routing & Tunneling](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/proxy-routing-tunneling/) | Configure proxy clients, routing rules, tunnels, and DNS behavior. | [`src/content/docs/proxy-setup/proxy-routing-tunneling/`](src/content/docs/proxy-setup/proxy-routing-tunneling/) |
| [Scripting & Workflow Automation](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/scripting-workflow-automation/) | Add proxy support to scripts, APIs, browser automation, and workflow tools. | [`src/content/docs/proxy-setup/scripting-workflow-automation/`](src/content/docs/proxy-setup/scripting-workflow-automation/) |
| [Scraping & Data Extraction](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/scraping-data-extraction/) | Configure proxies for cURL, Python, scraping frameworks, and extraction tools. | [`src/content/docs/proxy-setup/scraping-data-extraction/`](src/content/docs/proxy-setup/scraping-data-extraction/) |
| [Traffic Inspection & Debugging](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/traffic-inspection-debugging/) | Route traffic through debugging tools and understand their proxy settings. | [`src/content/docs/proxy-setup/traffic-inspection-debugging/`](src/content/docs/proxy-setup/traffic-inspection-debugging/) |
| [Desktop & Mobile Setup](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/desktop-mobile-setup/) | Set system, Wi-Fi, and device-level proxy settings. | [`src/content/docs/proxy-setup/desktop-mobile-setup/`](src/content/docs/proxy-setup/desktop-mobile-setup/) |
| [Messaging Apps](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/messaging-apps/) | Understand proxy options and limitations in messaging applications. | [`src/content/docs/proxy-setup/messaging-apps/`](src/content/docs/proxy-setup/messaging-apps/) |
| [Browsers & Extensions](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/browsers-extensions/) | Configure browser proxy settings, extensions, and browser automation actions. | [`src/content/docs/proxy-setup/browsers-extensions/`](src/content/docs/proxy-setup/browsers-extensions/) |
| [Multi-Profile Browsers](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/multi-profile-browsers/) | Organize proxy assignments, sessions, rules, and troubleshooting by profile. | [`src/content/docs/proxy-setup/multi-profile-browsers/`](src/content/docs/proxy-setup/multi-profile-browsers/) |
| [Campaign Tracking Tools](https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/campaign-tracking-tools/) | Configure proxy use in campaign and tracking software. | [`src/content/docs/proxy-setup/campaign-tracking-tools/`](src/content/docs/proxy-setup/campaign-tracking-tools/) |

## Run locally

### Requirements

- [Node.js 22.23.4 or newer](https://nodejs.org/)
- npm (included with Node.js)
- Python 3 for the guide metadata and link validator

### Install and start the development server

```sh
npm ci
npm run dev
```

Astro prints a local address, usually `http://localhost:4321`. Changes to files under `src/content/docs/` appear in the development server as you edit them.

### Validate and build

```sh
npm run validate
npm run build
npm run preview
```

`npm run validate` checks the guide count, frontmatter, nested route slugs, section names, related-guide references, source presence, and relative links. `npm run build` generates the static site in `dist/`. `npm run preview` serves that build locally.

## Repository map

```text
src/
  assets/                 ProxyJam logo used in the site header
  components/             Starlight content components, including guide references
  content/docs/           Home page, section indexes, and the 113 guides
  styles/                 ProxyJam visual styling for Starlight
public/                   Favicon, social image and the IndexNow key file
schemas/                  Guide frontmatter schema
scripts/                  Validation, IndexNow and quarterly review scripts, GA4 notes
docs/MOVE.md              Steps for moving the site to another domain
.github/workflows/        GitHub Pages build and deployment workflow
data/guides-catalog.csv   Public guide catalog metadata, without source URLs
```

Each guide is a Markdown file grouped under `src/content/docs/proxy-setup/<section>/`. Its frontmatter defines the title, description, route, section, target keyword, search intent, review date, technical sources, and related guides. The shared Starlight content component renders the sources, related guides, and review date at the end of each page.

Every documentation page also has an **Edit page** link to its Markdown source on GitHub. Edits are made on the `main` branch and go through the repository's normal review and deployment process.

The `work/` directory is reserved for private editorial briefs and QA records. It is ignored by Git and is not part of the published site. Workspace MCP configuration such as `opencode.json` also does not belong in this repository.

## Publishing

GitHub Actions builds and deploys the site to GitHub Pages when `main` is updated. The workflow runs `npm ci`, `npm run validate`, and `npm run build`, then publishes `dist/`. You can also start the same workflow from the [Actions page](https://github.com/getproxyjam/proxy-setup-guides/actions) with **Deploy to GitHub Pages → Run workflow**.

- [Latest Pages workflow runs](https://github.com/getproxyjam/proxy-setup-guides/actions/workflows/pages.yml)
- [Published site](https://getproxyjam.github.io/proxy-setup-guides/)

## Site services

- **Comparison pages** live in `src/content/docs/compare/` and have no `section`.
- **Screenshots** go in `src/assets/screenshots/` and are referenced with a relative path, for example `![Alt text](../../../../assets/screenshots/name.png)` from a guide or `![Alt text](../../../assets/screenshots/name.png)` from a comparison page.
- **Raw Markdown** of each guide and comparison page is served at `<page-url>.md`, listed in `llms.txt`.
- **Analytics** loads only after cookie consent. See [`scripts/ga_report.md`](scripts/ga_report.md). The GA4 ID and the Search Console token are in `src/consts.ts`.
- **IndexNow** runs after each deploy (`scripts/indexnow.py`).
- **Quarterly review**: `.github/workflows/review.yml` keeps one issue listing guides not reviewed in 90 days.

## Editorial principles

- Write independent, task-focused explanations in English. Do not copy or closely paraphrase another publisher's guide.
- Prefer official product and protocol documentation for technical references. Explain relevant version differences and limitations.
- Use working examples, safe handling of credentials, and concrete ways to verify that a configuration works.
- Keep claims about products factual and supported by public documentation. Do not promise guaranteed results, bypass, permanent anonymity, or undetectability.
- Keep the tone useful and non-salesy. Link to relevant ProxyJam resources when they help readers with the task.

## Links

- [ProxyJam website](https://proxyjam.com/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=readme)
- [ProxyJam browser extension](https://proxyjam.com/browser-extension/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=readme)
- [ProxyJam SOCKS5 proxies](https://proxyjam.com/socks5-proxies/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=readme)
- [ProxyJam MCP](https://proxyjam.com/mcp/?utm_source=proxy-setup-guides&utm_medium=referral&utm_campaign=guide-product-links&utm_content=readme)
- [Astro documentation](https://docs.astro.build/)
- [Starlight documentation](https://starlight.astro.build/)
