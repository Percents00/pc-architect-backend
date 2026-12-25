#!/usr/bin/env bash
set -euo pipefail

# Installed separately on the VPS as a forced command for the deployment key.
if [[ ! ${SSH_ORIGINAL_COMMAND:-} =~ ^(backend|frontend)\ ([0-9a-f]{40})$ ]]; then
    echo "Expected backend or frontend followed by a commit SHA" >&2
    exit 1
fi
service=${BASH_REMATCH[1]}
sha=${BASH_REMATCH[2]}
cd "$HOME/pc-architect"
exec 9>.deploy.lock
flock -w 600 9

repo="pc-architect-$service"
git -C "$repo" fetch origin main
if [[ $(git -C "$repo" rev-parse FETCH_HEAD) != "$sha" ]]; then
    echo "Skipped $service $sha because main has changed"
    exit 0
fi
for dir in pc-architect-backend pc-architect-frontend; do
    changes=$(git -C "$dir" status --porcelain)
    if [[ -n $changes ]]; then
        echo "Uncommitted changes in $dir" >&2
        exit 1
    fi
done
git -C "$repo" merge --ff-only "$sha"
[[ $(git -C "$repo" rev-parse HEAD) == "$sha" ]]

cd pc-architect-backend
docker compose -f compose.yaml -f ../compose.vps.yaml up -d --build --no-deps --wait "$service"
curl -fsS --retry 12 --retry-delay 3 --retry-connrefused --max-time 5 http://127.0.0.1:8080/api/health/ |
    grep -Eq '"status"[[:space:]]*:[[:space:]]*"ok"'
echo "Deployed $service $sha"
