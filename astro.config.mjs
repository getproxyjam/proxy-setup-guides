import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

// The only place that knows where the site lives (see docs/MOVE.md). Canonical URLs,
// sitemap, robots.txt, llms.txt, raw Markdown links and the agent prompt derive from these.
const SITE_ORIGIN = process.env.SITE_ORIGIN || 'https://getproxyjam.github.io';
const BASE_PATH = process.env.BASE_PATH || '/proxy-setup-guides';

export default defineConfig({
  site: SITE_ORIGIN,
  base: BASE_PATH,
  integrations: [
    starlight({
      title: 'ProxyJam',
      favicon: '/favicon.png',
      logo: { src: './src/assets/proxyjam-logo.png', alt: 'ProxyJam', replacesTitle: true },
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
