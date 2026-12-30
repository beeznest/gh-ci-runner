# A light Ubuntu 26.04, close to the ubuntu-26.04 runners of GitHub. See README.md.
# Dependabot updates these versions and digests: .github/dependabot.yml.
FROM docker.io/library/node:24.24.0@sha256:94e2ee3f505eff24c7ce2b866a6df9285f9652c42c9beefd1070ec3effc13e1f AS node
FROM docker.io/library/composer:2.11.4@sha256:e9b7acaf51666397cca0df2e570b7e1bf01a3bb8154737244025b6e215baaa0e AS composer

# resolute is 26.04. Dependabot may skip a new digest of a numbered tag, but not of a codename.
FROM docker.io/library/ubuntu:resolute@sha256:a8417def3fc37c2d8cf513fe69ef871d415a45a27847779fae461c5047710edd
LABEL org.opencontainers.image.source=https://github.com/beeznest/gh-ci-runner \
    org.opencontainers.image.description="A light Ubuntu 26.04, close to the ubuntu-26.04 runners of GitHub" \
    org.opencontainers.image.licenses=MIT
ENV DEBIAN_FRONTEND=noninteractive CI=true COREPACK_ENABLE_DOWNLOAD_PROMPT=0
RUN apt-get update -qq \
    && apt-get install -y -qq systemd systemd-sysv dbus sudo curl ca-certificates git unzip zip xz-utils file \
        python3-yaml php-cli >/dev/null \
    && rm -rf /var/lib/apt/lists/* \
    && useradd -m -s /bin/bash runner \
    && echo 'runner ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/runner
COPY --from=node /usr/local/bin/ /usr/local/bin/
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
COPY --from=composer /usr/bin/composer /usr/local/bin/composer
# yarn comes from corepack: these links of the Node.js image have no target here.
RUN rm -f /usr/local/bin/yarn /usr/local/bin/yarnpkg /usr/local/bin/docker-entrypoint.sh
CMD ["/sbin/init"]
