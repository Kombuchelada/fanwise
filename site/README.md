# The website

The source of the project's GitHub Pages site. It's plain Jekyll, built by GitHub's own
Pages action, so there's nothing to install to work on it.

## Where things are

- **`_config.yml`**: the product name, tagline, repository URL and Homebrew command, each in
  one place. Every page reads them from there, so a rename starts and ends in that file (plus
  `url`/`baseurl` if the repository moves, and the social image below).
- **`index.html`**: the landing page.
- **`help/`**: one page per common complaint (hot, slow, loud, `kernel_task`, what a fan curve
  can fix). Each sets `title`, `description` (the search snippet), `summary` (the blurb in
  lists) and `order`.
- **`engineering/index.html`**: links the write-ups from the repository's `docs/`.
- **`_data/curves.yml`**: the five curves as the landing page lists them.
- **`_data/docs.yml`**: one-line summaries of the pages copied in from `docs/`.
- **`kit/`**: the shared Kombuchelada design kit (stylesheet and font), the same on every
  Kombuchelada site. It's a copy: don't edit it here. Change it in
  [kombuchelada.github.io](https://github.com/Kombuchelada/kombuchelada.github.io/tree/main/kit)
  and copy it in again with that repository's `scripts/sync-kit.sh site/kit`.
- **`_layouts/`**: `default.html` holds the kit's family strip, project bar and footer for every
  page; `page.html` (help, engineering, 404) and `doc.html` (pages copied from `docs/`) set
  long-form pages in the kit's `.k-prose` column.
- **`assets/site.css`**: the little the kit doesn't cover (callouts, breadcrumbs, page lists),
  in the kit's color variables so light and dark both work, and the accent color.
- **`assets/social.png`**: the 1200×630 link preview image, also used as the repository's
  social preview. Regenerate it after changing the name or tagline:
  `swift scripts/make-social-image.swift`.

## What comes from the rest of the repository

`scripts/stage-site.sh` assembles the site before Jekyll builds it. It copies in:

- `assets/*` (the icon, screenshots and demo GIF) as `/assets/app/`,
- `docs/**/*.md` as pages under `/docs/`, with the first heading as the title,
- `CHANGELOG.md` as `/changelog/`.

Pages that use these check whether they exist, so the site builds before they land.

## Building and deploying

`.github/workflows/pages.yml` stages and builds the site on every pull request, and deploys it on
every push to `main`. To look at a pull request's build, download the `github-pages` artifact
from its workflow run and open the pages from the extracted folder.

To build locally you'd need Ruby and the `github-pages` gem, which this project doesn't require:

```sh
scripts/stage-site.sh build/site-src
bundle exec jekyll build --source build/site-src --destination build/site
```

`scripts/check-site.py build/site` then checks the built pages: every internal link and image
resolves, and every page has one `h1`, a title, a meta description and a canonical URL.

## Sparkle's appcast

When the app gains Sparkle updates, publish the feed as `site/appcast.xml`. It has no front
matter, so Jekyll copies it unchanged, and it's served at `<url><baseurl>/appcast.xml` from
`_config.yml`. Point `SUFeedURL` in the app's `Info.plist` at that address. The sitemap leaves
it out, since it lists only pages.
