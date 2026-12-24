import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import sitemap from '@astrojs/sitemap';
import { readdirSync, readFileSync } from 'node:fs';

// The only place that knows where the site lives (see docs/MOVE.md). Canonical URLs,
// sitemap, robots.txt, llms.txt, raw Markdown links and the agent prompt derive from these.
const SITE_ORIGIN = process.env.SITE_ORIGIN || 'https://guides.proxyjam.com';
const BASE_PATH = process.env.BASE_PATH || '/';

// Route -> last_reviewed, so the sitemap carries a real date and only where one exists.
const DOCS = new URL('./src/content/docs/', import.meta.url);
const reviewed = new Map(
  readdirSync(DOCS, { recursive: true })
    .filter((file) => /\.mdx?$/.test(file))
    .flatMap((file) => {
      const date = readFileSync(new URL(file, DOCS), 'utf8').match(/^last_reviewed:\s*["']?(\d{4}-\d{2}-\d{2})/m)?.[1];
      const route = file.replace(/\.mdx?$/, '').replace(/(^|\/)index$/, '');
      return date ? [[new URL(`${BASE_PATH.replace(/\/$/, '')}/${route}/`, SITE_ORIGIN).href, date]] : [];
    }),
);

export default defineConfig({
  site: SITE_ORIGIN,
  base: BASE_PATH,
  integrations: [
    sitemap({ serialize: (item) => ({ ...item, lastmod: reviewed.get(item.url) }) }),
    starlight({
      title: 'ProxyJam',
      favicon: '/favicon.png',
      logo: { src: './src/assets/proxyjam-logo.png', alt: 'ProxyJam', replacesTitle: true },
      // The site is light in both colour schemes (proxyjam.css), so code needs one light theme too.
      expressiveCode: { themes: ['starlight-light'], useStarlightUiThemeColors: true },
      customCss: ['./src/styles/proxyjam.css'],
      editLink: {
        baseUrl: 'https://github.com/getproxyjam/proxy-setup-guides/edit/main/',
      },
      components: {
        Head: './src/components/Head.astro',
        MarkdownContent: './src/components/MarkdownContent.astro',
        Footer: './src/components/Footer.astro',
      },
      description: 'Original proxy setup guides for browsers, desktop and mobile devices, proxy clients, automation, and scraping, with practical steps and technical references.',
      social: [
        { icon: 'github', label: 'GitHub', href: 'https://github.com/getproxyjam/proxy-setup-guides' },
      ],
      sidebar: [
        { label: 'Proxy Routing & Tunneling', items: [{ autogenerate: { directory: 'proxy-setup/proxy-routing-tunneling' } }] },
        { label: 'Scripting & Workflow Automation', items: [{ autogenerate: { directory: 'proxy-setup/scripting-workflow-automation' } }] },
        { label: 'Scraping & Data Extraction', items: [{ autogenerate: { directory: 'proxy-setup/scraping-data-extraction' } }] },
        { label: 'Traffic Inspection & Debugging', items: [{ autogenerate: { directory: 'proxy-setup/traffic-inspection-debugging' } }] },
        { label: 'Desktop & Mobile Setup', items: [{ autogenerate: { directory: 'proxy-setup/desktop-mobile-setup' } }] },
        { label: 'Messaging Apps', items: [{ autogenerate: { directory: 'proxy-setup/messaging-apps' } }] },
        { label: 'Browsers & Extensions', items: [{ autogenerate: { directory: 'proxy-setup/browsers-extensions' } }] },
        { label: 'Multi-Profile Browsers', items: [{ autogenerate: { directory: 'proxy-setup/multi-profile-browsers' } }] },
        { label: 'Campaign Tracking Tools', items: [{ autogenerate: { directory: 'proxy-setup/campaign-tracking-tools' } }] },
        { label: 'Comparisons', items: [{ autogenerate: { directory: 'compare' } }] },
      ],
    }),
  ],
});
