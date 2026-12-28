# Commit message conventions

Follow these rules for every commit in this repository.

- First line: a short summary of the change focused on the user-perceivable impact. Keep it under 60 characters.
- Do not use conventional commit prefixes such as `feat:`, `fix:`, or `chore:`.
- Add a body after a blank line only when needed. Explain briefly why the change was necessary and why this approach was chosen; point out gotchas to the point without writing an essay.
- Write for developers with a couple of years of experience in plain, human-readable language. Focus on the end result from the end user's perspective. For developer ergonomics fixes, the developer is the end user.
- Do not list the files that were changed.
- Use code or technical terms only when they help clarity (for example a specific CSS property or an argument format), and explain them in plain language.

# Local build and deploy

- The site uses the published theme from `github.com/vincevargadev/gohugo-theme-vedi`'s `main` branch, pinned in `go.mod`. Update it with `hugo mod get github.com/vincevargadev/gohugo-theme-vedi@main` and commit `go.mod` and `go.sum`.
- For local theme development, uncomment the `replace ... => ../gohugo-theme-vedi` directive in `go.mod`; this is the best way to see theme edits immediately. Comment it out again before committing or deploying. `release.sh` refuses to deploy an active local theme override.
- Use the latest Hugo (`hugo`, currently 0.173.2 via Homebrew). The site requires Hugo 0.173.2+ and Go 1.27.5+ for Hugo modules.
- Styles come from the theme's plain CSS stylesheet; no Sass compiler is needed.
- Deploy with `./release.sh` from this repo. Before building it requires a clean working tree on `main`, synced with `origin/main`, with no active local theme override. It runs `hugo build --cleanDestinationDir`, backs up the current server deployment, updates the site's Caddy snippet, copies `public/`, reloads Caddy, and cleans up old backups (keeping the latest five).
- After every successful deploy, `release.sh` creates a timestamped GitHub release for the deployed commit with the theme and toolchain versions. A release creation failure only prints a warning; it does not roll back or fail the deploy.
- The server runs one shared Caddy instance with per-site snippets in `/etc/caddy/conf.d`; never overwrite the main Caddyfile or other sites' snippets.
- SSH: the deployment key is passphrase-protected. If `ssh-add -l` shows no identity, ask the user to run `ssh-add --apple-use-keychain` for the deployment key in their terminal; agent shells cannot enter passphrases.
- Do not leave temporary or untracked pages in the repo; the release preflight rejects dirty trees. Commit or remove drafts before deploying.
- `public/` is generated and ignored; never commit it. Keep server addresses, SSH key paths, and other secrets out of tracked files and docs.
- After deploying, verify the live URL and check the response headers/generator meta tag.
