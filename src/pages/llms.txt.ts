import type { APIRoute } from 'astro';
import { getCollection } from 'astro:content';
import { absolute, isComparison, markdownUrl } from '../lib/site';

const sections: Record<string, string> = {
  'proxy-routing-tunneling': 'Proxy Routing & Tunneling',
  'scripting-workflow-automation': 'Scripting & Workflow Automation',
  'scraping-data-extraction': 'Scraping & Data Extraction',
  'traffic-inspection-debugging': 'Traffic Inspection & Debugging',
  'desktop-mobile-setup': 'Desktop & Mobile Setup',
  'messaging-apps': 'Messaging Apps',
  'browsers-extensions': 'Browsers & Extensions',
  'multi-profile-browsers': 'Multi-Profile Browsers',
  'campaign-tracking-tools': 'Campaign Tracking Tools',
};

export const GET: APIRoute = async () => {
  const docs = (await getCollection('docs')).sort((a, b) => a.id.localeCompare(b.id));
  const line = (entry: (typeof docs)[number]) =>
    `- [${entry.data.title}](${markdownUrl(entry.id)}): ${entry.data.description ?? ''}`;
  const groups = [
    ...Object.entries(sections).map(([key, label]) => [label, docs.filter((e) => e.data.section === key)] as const),
    ['Comparisons', docs.filter((e) => isComparison(e.id))] as const,
  ];
  const text = [
    '# ProxyJam Proxy Setup Guides',
    '> Practical proxy setup guides for browsers, devices, proxy clients, automation and scraping. Every link below is the raw Markdown of a page.',
    `HTML version: ${absolute('')}`,
    ...groups.filter(([, list]) => list.length).map(([label, list]) => `## ${label}\n\n${list.map(line).join('\n')}`),
  ].join('\n\n');
  return new Response(`${text}\n`, { headers: { 'Content-Type': 'text/plain; charset=utf-8' } });
};
