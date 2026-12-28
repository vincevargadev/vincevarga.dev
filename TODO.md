# TODO

- [ ] **Remove the Sass dependency.** The blog's guiding principle is to stay as close to vanilla HTML, CSS, and JavaScript as possible, so let's remove Sass. Wherever a Sass feature is used, rewrite it in plain CSS. Be careful: removing Sass can break things in unexpected ways, and there may be various issues. This has not been researched yet, so consider the different approaches before choosing one.
- [x] **Upgrade the theme and blog to the latest versions of Hugo and Go.** (Hugo 0.173.2, Go 1.27.5)
- [ ] **Make the theme independently deployable at `vedi.vincevarga.dev` as a Hugo theme showcase.**
  - Move over posts that are placeholders for testing the theme, such as graphs, docs, `about-theme` (with the previous developers' short bio), Rust and Flutter test posts, etc. This removes noise from the real blog and makes it clear what is actual content.
  - The original Ed theme had a credits page (https://gohugo-theme-ed.netlify.app/credits/); make sure we don't destroy that and only add our name to that list.
  - Ed also had Atom and JSON feeds on top of RSS. I have no idea if anyone in the software developer world uses those; leave a reminder to reconsider adding them.
  - For the vedi profile image, maybe generate an alternative version of me or use the existing Farcaster profile picture.
- [ ] **Add "Built with vedi" back to the main `vincevarga.dev` blog** once the theme website is live.
- [ ] **List the new features of the forked theme** (light mode, etc.) and mention the new theme's focus: software developers.
