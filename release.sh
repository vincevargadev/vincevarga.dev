#!/bin/bash

# Release script for vincevarga.dev
#
# This script handles the complete deployment of the Hugo blog to a Scaleway server.
# It is designed to be self-contained and can bootstrap a fresh server if needed.
#
# Server requirements:
#   - Caddy installed and running as a systemd service
#   - SSH access with the configured key
#
# Server structure (created automatically if missing):
#   /etc/caddy/Caddyfile              - Main config: imports all snippets from conf.d
#   /etc/caddy/conf.d/*.caddy         - Individual site configurations
#   /var/www/{domain}/                - Web root for each site
#
# Usage:
#   ./release.sh           - Normal release
#   ./release.sh --debug   - Release with additional health checks
#   ./release.sh --help    - Show help
#
# Preconditions checked before deploying:
#   - current branch is main
#   - working tree is clean
#   - local main matches origin/main
#   - go.mod uses the published theme (no active local replace)
#
# After a successful deploy, a timestamped GitHub release records the deployed
# commit. If release creation fails, the script prints a warning and the
# deployment is left untouched.

# Stop execution on any failure
set -eo pipefail

# Parse command line arguments
DEBUG_MODE=false
for arg in "$@"; do
    case $arg in
        --debug)
            DEBUG_MODE=true
            shift
            ;;
        --help|-h)
            echo "Usage: $0 [--debug] [--help]"
            echo ""
            echo "Options:"
            echo "  --debug    Enable debug mode with additional health checks"
            echo "  --help     Show this help message"
            echo ""
            exit 0
            ;;
        *)
            echo "Unknown option: $arg"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

#==============================================================================
# CONFIGURATION
#==============================================================================

# SSH configuration
SSH_KEY="~/.ssh/id_ed25519_scaleway"
SSH_HOST="root@51.15.107.139"
SSH_PATH="ssh -i $SSH_KEY $SSH_HOST"

# Project configuration
# The domain is used for both the Caddy snippet filename and the web root directory
DOMAIN="vincevarga.dev"
CADDY_SNIPPET="${DOMAIN}.caddy"
GITHUB_REPO="vincevargadev/vincevarga.dev"
THEME_MODULE="github.com/vincevargadev/gohugo-theme-vedi"

# Server paths
SERVER_WEB_ROOT="/var/www/$DOMAIN"
CADDY_CONF_DIR="/etc/caddy/conf.d"
CADDY_MAIN_CONFIG="/etc/caddy/Caddyfile"

#==============================================================================
# PREFLIGHT CHECKS
#==============================================================================

echo "🟡 Running deploy preflight checks..."

# Always run from the repository root
cd "$(dirname "${BASH_SOURCE[0]}")"

# The deployed commit must be on main, clean, and pushed so the GitHub release
# can point to a commit that exists on the remote.
CURRENT_BRANCH=$(git symbolic-ref --short HEAD 2>/dev/null || true)
if [ "$CURRENT_BRANCH" != "main" ]; then
    echo "❌ Deployment must run from the main branch (current: ${CURRENT_BRANCH:-detached HEAD})." >&2
    exit 1
fi

if [ -n "$(git status --porcelain)" ]; then
    echo "❌ Working tree is not clean. Commit, stash, or remove these changes before deploying:" >&2
    git status --short >&2
    exit 1
fi

REMOTE_SHA=$(git ls-remote origin refs/heads/main 2>/dev/null | awk 'NR==1 {print $1}') || {
    echo "❌ Could not reach origin to verify main is pushed. Check network and credentials." >&2
    exit 1
}
DEPLOY_SHA=$(git rev-parse HEAD)
if [ -z "$REMOTE_SHA" ] || [ "$DEPLOY_SHA" != "$REMOTE_SHA" ]; then
    echo "❌ Local main ($DEPLOY_SHA) is not in sync with origin/main (${REMOTE_SHA:-unknown})." >&2
    echo "   Push or pull/rebase first so the deployed commit exists on GitHub." >&2
    exit 1
fi

# The published theme must be used so the site can be rebuilt from the repo and
# the deployed commit matches what the release points to.
THEME_VERSION=$(go mod edit -json | python3 -c '
import json
import sys

theme = "github.com/vincevargadev/gohugo-theme-vedi"
data = json.load(sys.stdin)

for replacement in data.get("Replace") or []:
    old = replacement.get("Old") or {}
    if old.get("Path") == theme:
        print("❌ go.mod overrides the theme with a local checkout.", file=sys.stderr)
        print("   Deployments must use the published theme from the", file=sys.stderr)
        print("   vincevargadev/gohugo-theme-vedi repository main branch so the", file=sys.stderr)
        print("   deployed commit can be rebuilt from the repository and recorded", file=sys.stderr)
        print("   in a GitHub release.", file=sys.stderr)
        print("   Comment out the replace directive, run", file=sys.stderr)
        print("   `hugo mod get github.com/vincevargadev/gohugo-theme-vedi@main`,", file=sys.stderr)
        print("   then commit and push.", file=sys.stderr)
        sys.exit(1)

for requirement in data.get("Require") or []:
    if requirement.get("Path") == theme and requirement.get("Version"):
        print(requirement["Version"])
        sys.exit(0)

print("❌ go.mod does not require the published theme.", file=sys.stderr)
print("   Run `hugo mod get github.com/vincevargadev/gohugo-theme-vedi@main`", file=sys.stderr)
print("   and commit the change.", file=sys.stderr)
sys.exit(1)
')

echo "🟢 Preflight checks passed."

#==============================================================================
# RELEASE PROCESS
#==============================================================================

# Generate timestamp for backup
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_PATH="${SERVER_WEB_ROOT}.${TIMESTAMP}.bak"

# Start timing the release process
START_TIME=$(date +%s)

echo "Starting release process for $DOMAIN..."

# Build Hugo site locally (cleanDestinationDir removes stale files from renamed/deleted content)
echo "🟡 Building Hugo site..."
hugo build --cleanDestinationDir
echo "🟢 Hugo site built."

# Refuse to deploy if the build modified tracked files (for example go.sum)
if [ -n "$(git status --porcelain)" ]; then
    echo "❌ Hugo build modified tracked files; refusing to deploy:" >&2
    git status --short >&2
    exit 1
fi

# Debug mode health checks
if [ "$DEBUG_MODE" = true ]; then
    # Verify Caddy is installed on server
    echo "🟡 Verifying Caddy installation on server..."
    $SSH_PATH "caddy --version"
    echo "🟢 Caddy installation verified."

    # Check current Caddy status
    echo "🟡 Checking current Caddy status..."
    $SSH_PATH "sudo systemctl status caddy --no-pager"
    echo "🟢 Current Caddy status checked."
fi

#==============================================================================
# SERVER SETUP (Bootstrap if needed)
#==============================================================================
# This section ensures the server has the correct Caddy configuration structure.
# It's safe to run on every deploy - it only creates what's missing.

echo "🟡 Ensuring server Caddy configuration structure..."
$SSH_PATH "
# Create conf.d directory if it doesn't exist
if [ ! -d '$CADDY_CONF_DIR' ]; then
    echo 'Creating $CADDY_CONF_DIR directory...'
    sudo mkdir -p '$CADDY_CONF_DIR'
fi

# Create or fix main Caddyfile if it doesn't import from conf.d
if [ ! -f '$CADDY_MAIN_CONFIG' ] || ! grep -q 'import.*conf.d' '$CADDY_MAIN_CONFIG'; then
    echo 'Setting up main Caddyfile to import from conf.d...'
    echo 'import $CADDY_CONF_DIR/*.caddy' | sudo tee '$CADDY_MAIN_CONFIG' > /dev/null
    echo 'Main Caddyfile configured.'
else
    echo 'Main Caddyfile already configured correctly.'
fi
"
echo "🟢 Server Caddy configuration structure verified."

#==============================================================================
# DEPLOYMENT
#==============================================================================

# Backup existing deployment
echo "🟡 Backing up existing deployment..."
$SSH_PATH "if [ -d '$SERVER_WEB_ROOT' ]; then sudo mv '$SERVER_WEB_ROOT' '$BACKUP_PATH' && echo 'Backup created at $BACKUP_PATH'; else echo 'No existing deployment to backup'; fi"
echo "🟢 Existing deployment backed up."

# Copy Caddy snippet to server conf.d
echo "🟡 Copying Caddy snippet to server..."
if [ "$DEBUG_MODE" = true ]; then
    scp -i $SSH_KEY $CADDY_SNIPPET $SSH_HOST:$CADDY_CONF_DIR/$CADDY_SNIPPET
else
    scp -q -i $SSH_KEY $CADDY_SNIPPET $SSH_HOST:$CADDY_CONF_DIR/$CADDY_SNIPPET
fi
echo "🟢 Caddy snippet copied to $CADDY_CONF_DIR/$CADDY_SNIPPET"

# Validate Caddyfile on server (debug mode only)
if [ "$DEBUG_MODE" = true ]; then
    echo "🟡 Validating Caddyfile on server..."
    $SSH_PATH "caddy validate --config $CADDY_MAIN_CONFIG"
    echo "🟢 Caddyfile validation passed."
fi

# Copy public folder to server
echo "🟡 Copying public folder to server..."
$SSH_PATH "sudo mkdir -p $SERVER_WEB_ROOT"
if [ "$DEBUG_MODE" = true ]; then
    scp -i $SSH_KEY -r public/* $SSH_HOST:$SERVER_WEB_ROOT/
else
    scp -q -i $SSH_KEY -r public/* $SSH_HOST:$SERVER_WEB_ROOT/
fi
echo "🟢 Public folder copied to server."

# Reload Caddy service
echo "🟡 Reloading Caddy service..."
$SSH_PATH "sudo systemctl reload caddy"
echo "🟢 Caddy service reloaded."

# Check Caddy status after reload (debug mode only)
if [ "$DEBUG_MODE" = true ]; then
    echo "🟡 Checking Caddy status after reload..."
    $SSH_PATH "sudo systemctl status caddy --no-pager"
    echo "🟢 Caddy status checked after reload."
fi

#==============================================================================
# CLEANUP
#==============================================================================

# Clean up old backups (keep only latest 5)
echo "🟡 Cleaning up old backups..."
$SSH_PATH "
cd /var/www && 
BACKUP_COUNT=\$(ls -1d ${DOMAIN}.*.bak 2>/dev/null | wc -l)
if [ \$BACKUP_COUNT -gt 5 ]; then
    echo \"Found \$BACKUP_COUNT backups, cleaning up...\"
    OLD_BACKUPS=\$(ls -1d ${DOMAIN}.*.bak | sort -r | tail -n +6)
    if [ -n \"\$OLD_BACKUPS\" ]; then
        echo 'Removing old backups:'
        echo \"\$OLD_BACKUPS\"
        echo \"\$OLD_BACKUPS\" | xargs -r sudo rm -rf
        echo 'Old backups removed, kept latest 5'
    fi
else
    echo \"No cleanup needed (\$BACKUP_COUNT backups found, keeping up to 5)\"
fi
"
echo "🟢 Old backups cleaned up."

#==============================================================================
# GITHUB RELEASE
#==============================================================================

create_github_release() {
    local sha="$1"
    local theme_version="$2"
    local now_utc tag title previous_tag compare_note notes output

    if ! command -v gh >/dev/null 2>&1; then
        echo "gh CLI is not installed or not on PATH." >&2
        return 1
    fi

    now_utc=$(date -u +"%Y-%m-%d %H:%M UTC")
    tag="deploy-$(date -u +%Y%m%d-%H%M%S)-$(git rev-parse --short=7 "$sha")"
    title="Deploy $now_utc"

    previous_tag=$(gh release list --repo "$GITHUB_REPO" --limit 1 --json tagName --jq '.[0].tagName // empty' 2>/dev/null) || previous_tag=""
    if [ -n "$previous_tag" ]; then
        compare_note="Changes since previous deploy: https://github.com/$GITHUB_REPO/compare/$previous_tag...$sha"
    else
        compare_note="This is the first deployment release."
    fi

    notes=$(cat <<EOF
Deployed https://$DOMAIN at $now_utc.

Commit: https://github.com/$GITHUB_REPO/commit/$sha
Commit message: $(git log -1 --format=%s "$sha")
Theme: $THEME_MODULE $theme_version
Toolchain: $(hugo version 2>/dev/null | head -n 1)
$(go version 2>/dev/null)
Dart Sass $(sass --version 2>/dev/null | head -n 1)

$compare_note
EOF
)

    if ! output=$(gh release create "$tag" \
        --repo "$GITHUB_REPO" \
        --target "$sha" \
        --title "$title" \
        --notes "$notes" 2>&1); then
        echo "$output" >&2
        return 1
    fi

    echo "$output"
    return 0
}

echo "🟡 Creating GitHub release..."
if create_github_release "$DEPLOY_SHA" "$THEME_VERSION"; then
    echo "🟢 GitHub release created."
else
    echo "" >&2
    echo "⚠️  WARNING: The site was deployed successfully, but the GitHub release could not be created." >&2
    echo "   The live site is unaffected. Deployed commit: $DEPLOY_SHA" >&2
    echo "   Check gh installation and login (gh auth status), then create the release manually if needed." >&2
    echo "" >&2
fi

#==============================================================================
# SUMMARY
#==============================================================================

# Calculate and display total execution time
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
MINUTES=$((DURATION / 60))
SECONDS=$((DURATION % 60))

echo ""
echo "🎉 Release completed successfully!"
echo ""
if [ $MINUTES -gt 0 ]; then
    echo "⏱️  Total release time: ${MINUTES}m ${SECONDS}s"
else
    echo "⏱️  Total release time: ${SECONDS}s"
fi
echo ""
echo "Your site is now live at https://$DOMAIN"
echo ""
echo "To open the live website in your browser, run:"
echo "🔗 open https://$DOMAIN"
echo ""

say "Release completed successfully!"
