#!/usr/bin/env bash
# Deploys a good version, then a broken one, and checks that the good one is still live.
set -euo pipefail
cd "$(dirname "$0")/.."

live_version() { curl --silent --fail http://127.0.0.1:8080/health; }
cleanup() { docker rm --force temperature-app >/dev/null 2>&1 || true; }
if docker inspect temperature-app >/dev/null 2>&1; then
    echo "temperature-app is already running. Remove it first: docker rm --force temperature-app"
    exit 1
fi
trap cleanup EXIT

docker build --quiet --build-arg VERSION=test-1 --tag temperature-app:test-1 .
docker build --quiet --build-arg VERSION=test-2 --tag temperature-app:test-2 .
# The broken release: same image, but the program has a typo and crashes at the start.
docker build --quiet --tag temperature-app:test-broken - <<'END'
FROM temperature-app:test-2
USER root
RUN echo "improt os" >> app/main.py
USER nobody
ENV APP_VERSION=test-broken
END

./deploy.sh test-1
live_version | grep test-1
./deploy.sh test-2
live_version | grep test-2

if ./deploy.sh test-broken; then
    echo "FAILED: the broken version was accepted"
    exit 1
fi
live_version | grep test-2
echo "All deploy checks passed."
