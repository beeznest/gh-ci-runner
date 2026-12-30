# gh-ci-runner

A light Ubuntu 26.04 (LTS) container image, meant to be close to the official `ubuntu-26.04` runners of GitHub. Use it
to simulate such a runner, to prepare/validate the steps of a CI job in a container on your own machine, instead of waiting for one.

It is not a GitHub Actions runner: it does not register with GitHub, and it does not read workflow files. It is only the
machine; your own script runs the steps in it.

## Contents

- Ubuntu 26.04 with `systemd`, so that a job can install and restart services
- a `runner` user, who can use `sudo` to become root without a password
- Node.js 24 with `npm` and `corepack` (run `corepack enable` to get `yarn`), and Composer 2, both from their official images
- the PHP command line of Ubuntu
- `git`, `curl`, `zip`, `unzip`, `xz`, `file`, and Python 3 with PyYAML

GitHub preinstalls much more: browsers, database servers, cloud tools and other languages (even PowerShell 🙄). Here, a job has
to install what it needs. The kernel is the one of your machine.

## Usage

With [Podman](https://podman.io/), which can run `systemd` in a container without special rights:

```bash
podman run -d --name ci --systemd=always ghcr.io/beeznest/gh-ci-runner:26.04
# Wait for systemd ("degraded" is fine: some units cannot start in a container)
until podman exec ci systemctl is-system-running --wait 2>/dev/null | grep -E 'running|degraded'; do sleep 1; done
podman exec -it -u runner -w /home/runner ci bash
podman rm -f ci
```

`sudo` works without a password and nothing limits the network: only run code that you trust.

## Tags

- `26.04`: the latest build
- `26.04-YYYYMMDD`: the build of that day

To always use the same build, use its digest: `ghcr.io/beeznest/gh-ci-runner@sha256:...`.

Each tag holds an `amd64` and an `arm64` image, each built and tested on a machine of its own architecture. Podman picks
the one of your machine. The `build-*` tags are intermediate: do not use them.

## Updates

- Dependabot opens a pull request when the official image of Ubuntu, Node.js or Composer changes. Merging it publishes a
  new build.
- The image is also rebuilt every month, for the updates of the packages of Ubuntu that are installed on top.

## Where it comes from

- Ubuntu, Node.js and Composer are Docker's official images, pinned by digest: their content cannot change without a
  commit here.
- `verify-base.sh` checks in each pull request that the Ubuntu image is the one that Canonical published in
  [its own repository](https://git.launchpad.net/cloud-images/+oci/ubuntu-base). It compares digests from two separate
  sources; it is not a signature. Nothing similar is done for Node.js and Composer.
- The packages come from the archive of Ubuntu, whose signatures `apt` checks.

## Build it yourself

```bash
podman build -t localhost/gh-ci-runner:26.04 .
./test.sh
```

## License

[MIT](LICENSE), for the files of this repository. The software in the image keeps its own licenses.
