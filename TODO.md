# TODO

- [x] **Remove the Sass dependency.** The theme’s styles are plain CSS, bundled with the separate Chroma syntax stylesheet. No Sass compiler is needed anymore.
- [x] **Upgrade the theme and blog to the latest versions of Hugo and Go.** (Hugo 0.173.2, Go 1.27.5)
- [ ] **Make the theme independently deployable at `vedi.vincevarga.dev` as a Hugo theme showcase.**
  - Move over posts that are placeholders for testing the theme, such as graphs, docs, `about-theme` (with the previous developers' short bio), Rust and Flutter test posts, etc. This removes noise from the real blog and makes it clear what is actual content.
  - The original Ed theme had a credits page (https://gohugo-theme-ed.netlify.app/credits/); make sure we don't destroy that and only add our name to that list.
  - Ed also had Atom and JSON feeds on top of RSS. I have no idea if anyone in the software developer world uses those; leave a reminder to reconsider adding them.
  - For the vedi profile image, maybe generate an alternative version of me or use the existing Farcaster profile picture.
- [ ] **Add "Built with vedi" back to the main `vincevarga.dev` blog** once the theme website is live.
- [ ] **List the new features of the forked theme** (light mode, etc.) and mention the new theme's focus: software developers.

## Cleanup ideas

- [ ] **Clean up the remaining theme identity leftovers from Ed.**
  - Update `theme.toml`, `package.json`, `README.md`, and `exampleSite` references still pointing to `gohugo-theme-ed`, `sergeyklay`, and the old Netlify demo.
  - Update `theme.toml`'s `min_version` from `0.121.0` to the actual Hugo requirement (`0.173.2`).
  - Remove stale leftovers such as the root Google site-verification file and outdated exampleSite author/module references.
  - Reconsider whether `schema.org/article.html` still needs the `semanticType = "contact"` special case now that the contact page is gone.
- [ ] **Clean up site placeholder content and theme docs.**
  - Move `content/documentation/` to the theme showcase; it is theme documentation living on the main blog.
  - When removing or moving `content/flutter/index.md`, also remove its `/sample.pdf` static asset if it is no longer referenced.
  - Review placeholder/test content and tags as part of the theme showcase work.
- [ ] **Tidy leftover configuration in `hugo.toml`.**
  - Remove stale comments such as “Think about adding search back in…” (search is active) and review leftover commented menu/feed entries.
  - Decide whether the `categories` taxonomy is wanted; it is still configured despite the comment saying it was removed.
  - Consider removing `[build.buildStats]` if `hugo_stats.json` is not used.
  - Update the hardcoded `© 2025` copyright year or generate it dynamically.
- [ ] **Move deployment host and SSH settings out of the tracked `release.sh`** into untracked local configuration or environment variables.
