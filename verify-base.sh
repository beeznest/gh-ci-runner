#!/bin/bash
# Check that the Ubuntu image of the Dockerfile is one that Canonical published: ./verify-base.sh
#
# The images of Docker Hub are not signed. Canonical commits each image to its own Git repository, from which Docker
# publishes it. The digest must be the same on both sides, so a change made only on Docker Hub is found here.
#
# Canonical removes the tag of an image when a newer one replaces it. This then fails until the Dockerfile is updated.
set -euo pipefail

REPO=https://git.launchpad.net/cloud-images/+oci/ubuntu-base
FROM=$(sed -n 's/^FROM docker\.io\/library\/ubuntu:\([a-z]*\)@\(sha256:[0-9a-f]\{64\}\)$/\1 \2/p' "${1:-$(dirname "$0")/Dockerfile}")
read -r release digest <<< "$FROM"
[ -n "$digest" ] || { echo "No Ubuntu image with a codename and a digest in the Dockerfile" >&2; exit 1; }

index=$(podman manifest inspect "docker.io/library/ubuntu@$digest")

# Docker and Canonical do not use the same name for arm64.
for arch in amd64:amd64 arm64:arm64v8; do
    image=$(jq -er --arg arch "${arch%:*}" '.manifests[] | select(.platform.architecture == $arch) | .digest' <<< "$index")
    echo "Docker Hub: ubuntu:$release ${arch%:*} is $image"

    found=
    tags=$(git ls-remote --tags "$REPO" "dist-$release-${arch#*:}-*")
    while read -r commit tag; do
        published=$(curl -sSf --retry 3 "$REPO/plain/oci/index.json?id=$commit" | jq -er '.manifests[].digest')
        echo "Canonical:  ${tag#refs/tags/} is $published"
        [ "$published" != "$image" ] || found=1
    done <<< "$tags"
    [ -n "$found" ] || { echo "Canonical does not publish this image, or no longer" >&2; exit 1; }
done
echo "OK"
