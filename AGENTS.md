# Commit message conventions

Follow these rules for every commit in this repository.

- First line: a short summary of the change focused on the user-perceivable impact. Keep it under 60 characters.
- Do not use conventional commit prefixes such as `feat:`, `fix:`, or `chore:`.
- Add a body after a blank line only when needed. Explain briefly why the change was necessary and why this approach was chosen; point out gotchas to the point without writing an essay.
- Write for developers with a couple of years of experience in plain, human-readable language. Focus on the end result from the end user's perspective. For developer ergonomics fixes, the developer is the end user.
- Do not list the files that were changed.
- Use code or technical terms only when they help clarity (for example a specific CSS property or an argument format), and explain them in plain language.

# Local build and deploy

- Build from this checkout with the sibling theme checkout at `../gohugo-theme-vedi`; `go.mod` currently uses a local `replace` directive.
- Use Hugo 0.147.9 extended (`~/bin/hugo`, first on PATH). Newer Hugo versions reject deprecated config keys and template APIs still used here; do not switch to Homebrew's latest without migrating the site and theme.
- Dart Sass (`sass`) is required for the SCSS pipeline, and Go 1.24+ is required for Hugo modules.
- Deploy with `./release.sh` from this repo. It runs `hugo build --cleanDestinationDir`, backs up the current server deployment, updates the site's Caddy snippet, copies `public/`, and reloads Caddy. Backups are kept to the latest five.
- The server runs one shared Caddy instance with per-site snippets in `/etc/caddy/conf.d`; never overwrite the main Caddyfile or other sites' snippets.
- SSH: the deployment key is passphrase-protected. If `ssh-add -l` shows no identity, ask the user to run `ssh-add --apple-use-keychain` for the deployment key in their terminal; agent shells cannot enter passphrases.
- Everything in the working tree is built and published, including untracked files. Check `git status` before deploying and remove temporary pages when no longer needed.
- `public/` is generated and ignored; never commit it. Keep server addresses, SSH key paths, and other secrets out of tracked files and docs.
- After deploying, verify the live URL and check the response headers/generator meta tag.
