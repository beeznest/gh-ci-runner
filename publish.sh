#!/bin/bash
# Join the images of each architecture under the same tags: ./publish.sh <image> <prefix of their tags>
set -euo pipefail

image=$1 prefix=$2
podman manifest create gh-ci-runner >/dev/null
for arch in amd64 arm64; do
    podman manifest add gh-ci-runner "docker://$image:$prefix-$arch" >/dev/null
done
for tag in "26.04-$(date -u +%Y%m%d)" 26.04; do
    podman manifest push --all --digestfile digest gh-ci-runner "docker://$image:$tag" >/dev/null
    echo "Published \`$image:$tag\` (\`$(cat digest)\`)"
done
