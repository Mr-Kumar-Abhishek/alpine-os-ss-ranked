#!/usr/bin/env bash
# Initialize a new local Git project wired to the local Gitea server (http://127.0.0.1:3000)
# Usage: gitea-new-project <project-name> [gitea-username] [projects-root]

set -euo pipefail

GITEA_URL="${GITEA_URL:-http://127.0.0.1:3000}"
PROJECTS_ROOT="${3:-/home/userland/projects}"

if [ $# -lt 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    cat <<EOF
Usage: $(basename "$0") <project-name> [gitea-username] [projects-root]

Creates (or attaches to) <projects-root>/<project-name>, initializes a Git
repository on branch 'main', and configures remote 'origin' pointing to:
  ${GITEA_URL}/<gitea-username>/<project-name>.git

Defaults:
  gitea-username : \$GITEA_USER or \$USER ($(whoami))
  projects-root  : /home/userland/projects
EOF
    exit 0
fi

PROJECT_NAME="$1"
GITEA_USER="${2:-${GITEA_USER:-$(whoami)}}"
PROJECT_DIR="${PROJECTS_ROOT}/${PROJECT_NAME}"
REMOTE_URL="${GITEA_URL}/${GITEA_USER}/${PROJECT_NAME}.git"

mkdir -p "$PROJECT_DIR"
cd "$PROJECT_DIR"

if [ ! -d ".git" ]; then
    git init -b main
fi

if git remote get-url origin >/dev/null 2>&1; then
    git remote set-url origin "$REMOTE_URL"
else
    git remote add origin "$REMOTE_URL"
fi

echo "Project ready: ${PROJECT_DIR}"
echo "Remote origin: ${REMOTE_URL}"
echo "Next steps:"
echo "  1. Create repository '${PROJECT_NAME}' in Local Gitea (${GITEA_URL}) under user '${GITEA_USER}'"
echo "  2. cd ${PROJECT_DIR} && git add . && git commit -m 'Initial commit' && git push -u origin main"
