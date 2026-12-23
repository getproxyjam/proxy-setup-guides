/** URL helpers. Origin and base path come from astro.config.mjs, never from a literal. */
const base = import.meta.env.BASE_URL.replace(/\/$/, '');

const route = (id: string) => (id === 'index' ? '' : id.replace(/\.mdx?$/, ''));

export const absolute = (path: string) => new URL(`${base}/${path}`, import.meta.env.SITE).href;

export const pageUrl = (id: string) => absolute(route(id) ? `${route(id)}/` : '');

/** Raw Markdown twin of a page: <page-url>.md */
export const markdownUrl = (id: string) => absolute(`${route(id)}.md`);

export const isComparison = (id: string) => id === 'compare' || id.startsWith('compare/');

/** Pages that get a Markdown twin: guides (data.section) and comparison pages. */
export const hasMarkdown = (entry: { id: string; data: { section?: string } }) =>
  Boolean(entry.data.section) || isComparison(entry.id);
