# Contributing

Thank you for your interest in contributing! Please follow the [code of conduct](CODE_OF_CONDUCT.md).

## Development setup

You need Docker, `make` and [ShellCheck](https://www.shellcheck.net). The image is `linux/amd64` only. On an arm64 Mac, Docker Desktop emulates it, which makes `make test` take a few minutes longer.

1. Fork and clone the repository
2. Create a branch from `master`
3. Check the shell scripts: `make lint`
4. Build the image and sign the sample apps: `make test`

## Update the versions

1. Find the newest Tizen SDK in <https://download.tizen.org/sdk/Installer/>. Set `TIZEN_SDK_VERSION` in the [Dockerfile](../Dockerfile), and `TIZEN_SDK_CHECKSUM` to the SHA-256 of `web-cli_Tizen_SDK_<version>_ubuntu-64.bin`: `curl -fsSL <url> | sha256sum`. Samsung publishes no checksums, so download the file over HTTPS.
2. Set `NODE_VERSION` to the newest LTS version, and `NODE_CHECKSUM` to the `linux-x64.tar.gz` value of `https://nodejs.org/dist/v<version>/SHASUMS256.txt`.
3. Run `make test`.
4. Update the versions in `README.md` and `CHANGELOG.md`.

## Pull requests

- Discuss larger changes in an issue first
- Add your change to `CHANGELOG.md` under `[Unreleased]`
- The shell scripts have to pass `make lint`
- The image has to build and pass `make test`

## Release

Maintainers push a Git tag with the Tizen SDK version, for example `10.0`. For a new image with the same SDK, the tag gets a number: `10.0-1`, `10.0-2`. The release workflow checks that the tag matches the Dockerfile, builds and tests the image, publishes it with the tag, the SDK version and `latest` to Docker Hub, and creates the GitHub release.
