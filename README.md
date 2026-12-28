# `vincevarga.dev`

This is my main website containing my blog and portfolio.

The website is built with [Hugo](https://gohugo.io/). The used theme is a [forked, customized version](https://github.com/vincevargadev/gohugo-theme-vedi) of the [Hugo Ed theme](https://github.com/sergeyklay/gohugo-theme-ed/).

## Development

1. Make sure Go is installed locally.
    * Install with `brew install go` on Mac.
    * Verify installation with `go version` 
2. Make sure Hugo is installed locally.
    * Install with `brew install hugo` on Mac.
    * Verify installation with `hugo version`
3. `hugo mod download` (or just run `hugo serve`; modules are downloaded automatically)
4. `hugo serve`

The site builds against the theme published from the [`gohugo-theme-vedi`](https://github.com/vincevargadev/gohugo-theme-vedi) repository's `main` branch, pinned in `go.mod`.

### Local theme development

For theme changes, uncomment the local `replace` directive in `go.mod`:

```go
replace github.com/vincevargadev/gohugo-theme-vedi => ../gohugo-theme-vedi
```

Building against the local checkout is the best way to see theme edits immediately. Comment it out again before committing or deploying; `release.sh` refuses to deploy while the local override is active.

To update the published theme, run `hugo mod get github.com/vincevargadev/gohugo-theme-vedi@main` and commit `go.mod` and `go.sum`.


Honorable mentions:
```sh
hugo --minify --environment production
miniserve public
# http://127.0.0.1:8080

hugo serve
# http://localhost:1313/
```

## Release

### Release with a script

The [`release.sh`](./release.sh) goes through all the steps needed for releasing the blog to [`vincevarga.dev`](https://vincevarga.dev).

```
# Make the release script executable (optional)
chmod +x release.sh
# Run the release script, it will build the blog and copy over content to the server.
./release.sh
# Verify changes (optional)
open https://vincevarga.dev"
```

Before touching the server, the script checks that the current branch is `main`, the working tree is clean, local `main` is synced with `origin/main`, and `go.mod` uses the published theme rather than a local checkout.

Key steps:
* Preflight checks (branch, clean tree, remote sync, published theme)
* Build `public` with `hugo build`
* Backup previous content, so that restoring previous version is possible (manually)
* Copy the Caddy snippet and the `public` folder to the server
* Reload Caddy
* Clean up old backups on the server
* Create a timestamped GitHub release for the deployed commit, including the theme and toolchain versions. If release creation fails, the script warns but the deploy is kept and the script succeeds.

I went with a very simple approach so that it runs on a server I control (I can add other apps later), easy to understand, and easy to debug.

## Next
