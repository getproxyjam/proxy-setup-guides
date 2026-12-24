# Moving the site to https://guides.proxyjam.com

The site moved here from `https://getproxyjam.github.io/proxy-setup-guides/` (see Status at the end).

## What GitHub documents, and what was only observed

Documented:

- A subdomain needs the domain saved in the repository settings, plus a `CNAME` record pointing to `<organization>.github.io` without the repository name. With a custom Actions workflow (our case) no `CNAME` file is created or needed. Source: https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/managing-a-custom-domain-for-your-github-pages-site
- GitHub recommends verifying the domain before adding it, against takeover. Source: https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/verifying-your-custom-domain-for-github-pages

Not found in those pages or in "About custom domains and GitHub Pages" (https://docs.github.com/en/pages/configuring-a-custom-domain-for-your-github-pages-site/about-custom-domains-and-github-pages): a statement that the old `github.io/<repo>/` URLs redirect. The documented automatic redirects are between apex and `www` style domains.

Observed on 2026-12-23 with `curl -I` on three public project sites with a custom domain (not a guarantee):

- `https://twbs.github.io/bootstrap/docs/5.3/?x=1` returned 301 to `getbootstrap.com/docs/5.3/?x=1`
- `https://mkdocs.github.io/mkdocs/getting-started/` returned 301 to `www.mkdocs.org/getting-started/`
- `https://jekyll.github.io/jekyll/docs/installation/` returned 301 to `jekyllrb.com/docs/installation/`

So expect path and query to be kept, and check it after the switch (step 7). Two of the three targets were `http://`; enable Enforce HTTPS.

## Steps

1. Verify `proxyjam.com` for the `getproxyjam` organization: Organization settings > Pages > Add a domain, then create the TXT record GitHub shows.
2. In DNS for `proxyjam.com` add `CNAME guides -> getproxyjam.github.io`. On Cloudflare set it to **DNS only** at least until the certificate is issued.
3. In `astro.config.mjs` change the two defaults:
   ```js
   const SITE_ORIGIN = process.env.SITE_ORIGIN || 'https://guides.proxyjam.com';
   const BASE_PATH = process.env.BASE_PATH || '/';
   ```
   Check locally with `npm run build`: `dist/robots.txt`, `dist/llms.txt` and a canonical link must show the new host without `/proxy-setup-guides`.
4. Repository settings > Pages > Custom domain: `guides.proxyjam.com`, Save.
5. Merge the change from step 3 right after (between steps 4 and 5 the old build has wrong asset paths).
6. When offered, tick **Enforce HTTPS** (GitHub says it can take up to 24 hours).
7. Check the redirect: `curl -I https://getproxyjam.github.io/proxy-setup-guides/proxy-setup/scraping-data-extraction/curl-proxy-configuration/` should be a 301 to the same path on the new host. Open a page, an image, search, `/robots.txt`, `/sitemap-index.xml`.
8. Re-run **Deploy to GitHub Pages** once HTTPS works, so IndexNow submits the new URLs.
9. Search Console: add the new property (put a token in `GOOGLE_SITE_VERIFICATION` in `src/consts.ts`, or rely on the domain property of `proxyjam.com`), submit `https://guides.proxyjam.com/sitemap-index.xml`. A Change of Address is not available for a path move, so keep the redirect alive.
10. Update the remaining literal links: `README.md`, `scripts/ga_report.md` (host name filter), the repository "Website" field, and any links on proxyjam.com.

## What follows automatically

Canonical URLs, Open Graph image, JSON-LD, sitemap, `robots.txt`, `llms.txt`, raw Markdown links, the agent prompt and the IndexNow host.

## Behaviour that changes on the new host

- The consent cookie is then set on `.proxyjam.com` under the name `cookie-consent`, the same as proxyjam.com uses, so one decision covers both.
- `robots.txt` starts to count: crawlers read it only at the host root, so today's copy under `/proxy-setup-guides/` is not used. Submit the sitemap in Search Console by hand until the move.
- Visitors who already answered on github.io are asked again.

## Status

Moved on 2026-12-23. The steps above are kept as a record. Do not remove the custom domain in the Pages settings: the redirects from the old `github.io` URLs depend on it.

`proxyjam.com` has been verified for the `getproxyjam` organization since 2026-12-24. Keep the TXT record `_github-pages-challenge-getproxyjam.proxyjam.com`: GitHub checks it to keep other accounts from claiming a subdomain.
