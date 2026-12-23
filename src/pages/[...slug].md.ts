import type { APIRoute, GetStaticPaths } from 'astro';
import { getCollection, type CollectionEntry } from 'astro:content';
import { hasMarkdown, pageUrl } from '../lib/site';

const screenshots = import.meta.glob<{ src: string }>('/src/assets/screenshots/**/*.{png,jpg,jpeg,webp,gif,svg,avif}', {
  eager: true,
  import: 'default',
});

export const getStaticPaths = (async () =>
  (await getCollection('docs')).filter(hasMarkdown).map((entry) => ({
    params: { slug: entry.id },
    props: { entry },
  }))) satisfies GetStaticPaths;

/** Relative links and images resolve from <page-url>/, not from <page-url>.md, so make them absolute. */
function absolutise(markdown: string, from: string) {
  // Odd chunks are code blocks and inline code, which stay untouched.
  return markdown
    .split(/(```[\s\S]*?```|~~~[\s\S]*?~~~|`[^`\n]*`)/)
    .map((chunk, index) =>
      index % 2
        ? chunk
        : chunk.replace(/\]\(([^)\s]+)([^)]*)\)/g, (match, target: string, rest: string) => {
            if (/^([a-z][a-z0-9+.-]*:|#)/i.test(target)) return match;
            const asset = target.match(/assets\/screenshots\/.+$/);
            const image = asset && screenshots[`/src/${asset[0]}`];
            return `](${new URL(image ? image.src : target, from).href}${rest})`;
          }),
    )
    .join('');
}

export const GET: APIRoute<{ entry: CollectionEntry<'docs'> }> = ({ props: { entry } }) => {
  const url = pageUrl(entry.id);
  const { title, description, last_reviewed, sources = [] } = entry.data;
  const text = [
    `# ${title}`,
    description ?? '',
    [`Source page: ${url}`, last_reviewed ? `Last reviewed: ${last_reviewed}` : ''].filter(Boolean).join('\n'),
    absolutise(entry.body ?? '', url).trim(),
    sources.length ? `## Sources\n\n${sources.map((source) => `- ${source}`).join('\n')}` : '',
  ]
    .filter(Boolean)
    .join('\n\n');
  return new Response(`${text}\n`, { headers: { 'Content-Type': 'text/markdown; charset=utf-8' } });
};
