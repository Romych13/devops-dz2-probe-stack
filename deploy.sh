#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

VERSION=${1:?Укажи версию, например bash deploy.sh 5.0}
PREFIX=rybakin-05
REGISTRY_NAME="$PREFIX-registry"
IMAGE="localhost:6005/$PREFIX/probe:$VERSION"

if [[ $(docker info --format '{{.Swarm.LocalNodeState}}') != active ]]; then
    docker swarm init --advertise-addr eth0
fi

if ! docker container inspect "$REGISTRY_NAME" >/dev/null 2>&1; then
    docker run -d --name "$REGISTRY_NAME" --restart unless-stopped \
        -p 127.0.0.1:6005:5000 \
        -v "$REGISTRY_NAME:/var/lib/registry" registry:2
elif [[ $(docker inspect --format '{{.State.Running}}' "$REGISTRY_NAME") != true ]]; then
    docker start "$REGISTRY_NAME"
fi

SECONDS=0
until curl -fsS --max-time 2 http://127.0.0.1:6005/v2/ >/dev/null 2>&1; do
    if (( SECONDS >= 60 )); then
        echo "Реестр на порту 6005 не отвечает" >&2
        exit 1
    fi
    sleep 1
done

docker build --build-arg "VERSION=$VERSION" -t "$IMAGE" .
docker push "$IMAGE"
VERSION="$VERSION" docker stack deploy --detach=false -c stack.yaml "$PREFIX"

SECONDS=0
until curl -fsS --max-time 2 http://127.0.0.1:8015/notes 2>/dev/null; do
    if (( SECONDS >= 90 )); then
        echo "Приложение на порту 8015 не отвечает" >&2
        exit 1
    fi
    sleep 2
done
echo
