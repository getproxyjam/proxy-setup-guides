import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';

export default defineConfig({
  site: 'https://getproxyjam.github.io',
  base: '/proxy-setup-guides',
  integrations: [
    starlight({
      title: 'ProxyJam',
      favicon: '/favicon.svg',
      logo: { src: './src/assets/proxyjam-logo.png', alt: 'ProxyJam', replacesTitle: true },
      customCss: ['./src/styles/proxyjam.css'],
      editLink: {
        baseUrl: 'https://github.com/getproxyjam/proxy-setup-guides/edit/main/',
      },
      components: { MarkdownContent: './src/components/MarkdownContent.astro' },
      description: 'Original proxy setup guides for browsers, desktop and mobile devices, proxy clients, automation, and scraping, with practical steps and technical references.',
      social: [
        { icon: 'github', label: 'GitHub', href: 'https://github.com/getproxyjam/proxy-setup-guides' },
      ],
      sidebar: [
        { label: 'Proxy Routing & Tunneling', autogenerate: { directory: 'proxy-setup/proxy-routing-tunneling' } },
        { label: 'Scripting & Workflow Automation', autogenerate: { directory: 'proxy-setup/scripting-workflow-automation' } },
        { label: 'Scraping & Data Extraction', autogenerate: { directory: 'proxy-setup/scraping-data-extraction' } },
        { label: 'Traffic Inspection & Debugging', autogenerate: { directory: 'proxy-setup/traffic-inspection-debugging' } },
        { label: 'Desktop & Mobile Setup', autogenerate: { directory: 'proxy-setup/desktop-mobile-setup' } },
        { label: 'Messaging Apps', autogenerate: { directory: 'proxy-setup/messaging-apps' } },
        { label: 'Browsers & Extensions', autogenerate: { directory: 'proxy-setup/browsers-extensions' } },
        { label: 'Multi-Profile Browsers', autogenerate: { directory: 'proxy-setup/multi-profile-browsers' } },
        { label: 'Campaign Tracking Tools', autogenerate: { directory: 'proxy-setup/campaign-tracking-tools' } },
      ],
    }),
  ],
});
