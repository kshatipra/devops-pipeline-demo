#!/usr/bin/env bash
# Usage: ./deploy.sh VERSION
# Puts the image temperature-app:VERSION live on port 8080. It is first started next to the
# old version and checked. If anything goes wrong, the old version is (still or again) live.
set -euo pipefail

VERSION=${1:?usage: ./deploy.sh VERSION}
IMAGE=temperature-app:$VERSION
LIVE=temperature-app
TRIAL=temperature-app-trial
LIVE_PORT=${LIVE_PORT:-8080}
TRIAL_PORT=${TRIAL_PORT:-8081}

run() {  # run NAME PORT IMAGE
    docker run --detach --name "$1" --publish "127.0.0.1:$2:8000" --restart unless-stopped "$3" >/dev/null
}

remove() { docker rm --force "$1" >/dev/null 2>&1 || true; }

healthy() {  # healthy PORT VERSION: does this version answer within 15 seconds?
    for _ in $(seq 15); do
        if curl --silent --fail --max-time 2 "http://127.0.0.1:$1/health" | grep --quiet "\"version\":\"$2\""; then
            return 0
        fi
        sleep 1
    done
    return 1
}

docker image inspect "$IMAGE" >/dev/null 2>&1 || { echo "There is no image $IMAGE. Build it first."; exit 1; }
OLD_IMAGE=$(docker inspect --format '{{.Config.Image}}' "$LIVE" 2>/dev/null || true)

echo "1. Trying $IMAGE on port $TRIAL_PORT"
remove "$TRIAL"
trap 'remove "$TRIAL"' EXIT
if ! run "$TRIAL" "$TRIAL_PORT" "$IMAGE" || ! healthy "$TRIAL_PORT" "$VERSION"; then
    echo "The new version is not healthy. Its last output:"
    docker logs --tail 40 "$TRIAL" 2>&1 || true
    echo "Nothing was changed. Live: ${OLD_IMAGE:-nothing}"
    exit 1
fi

echo "2. Switching port $LIVE_PORT to $IMAGE"
remove "$LIVE"
if run "$LIVE" "$LIVE_PORT" "$IMAGE" && healthy "$LIVE_PORT" "$VERSION"; then
    echo "Live: $IMAGE"
    exit 0
fi

echo "The new version failed after the switch."
remove "$LIVE"
if [ -n "$OLD_IMAGE" ]; then
    run "$LIVE" "$LIVE_PORT" "$OLD_IMAGE"
    echo "Rolled back. Live: $OLD_IMAGE"
fi
exit 1
