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

image=$(podman manifest inspect "docker.io/library/ubuntu@$digest" \
    | jq -er '.manifests[] | select(.platform.architecture == "amd64") | .digest')
echo "Docker Hub: ubuntu:$release amd64 is $image"

tags=$(git ls-remote --tags "$REPO" "dist-$release-amd64-*")
while read -r commit tag; do
    published=$(curl -sSf --retry 3 "$REPO/plain/oci/index.json?id=$commit" | jq -er '.manifests[].digest')
    echo "Canonical:  ${tag#refs/tags/} is $published"
    [ "$published" != "$image" ] || { echo "OK"; exit 0; }
done <<< "$tags"
echo "Canonical does not publish this image, or no longer" >&2
exit 1
