# Copilot Instructions

## Project Overview

Docker image to build and sign Tizen web apps (`.wgt`) for Samsung Smart TVs, published as `mobiledevops/tizen-sdk-image` on Docker Hub. It contains the Tizen SDK with the Web CLI and Node.js. `vega-sdk-image` and `capacitor-sdk-image` are sibling projects with the same structure.

The image contains the command `tizen-build` (source: `bin/tizen-build`). It installs the dependencies, runs the build of web framework apps, finds the Tizen `config.xml`, and packages and signs the `.wgt` with `tizen build-web` and `tizen package`.

## Conventions

- The image is `linux/amd64` only, because the Tizen SDK for Linux exists for x86_64 only.
- Pin every version. Verify downloads with a checksum. The SDK comes only from the installer, not from the package manager repository, so that rebuilds are reproducible.
- The installer refuses root and installs only into the home folder of the user. The Dockerfile uses a temporary user with the home folder `/opt/tizen`.
- Don't install files that builds need into `$HOME`: GitHub Actions sets another `HOME` in job containers.
- The Tizen CLI keeps passwords in the desktop keyring on Linux, which doesn't exist in containers. `tizen-build` writes `profiles.xml` itself, with passwords encrypted the way the CLI decrypts them, and removes it afterwards. Passwords never go into command lines.
- `tizen certificate` can't create certificates after 2027-01-01. `tizen-build --test-certificate` creates them with OpenSSL instead.
- The Samsung certificate extension needs a Samsung account, so the image doesn't contain it. Users bring their Samsung certificates as `.p12` files.

## Testing

- `make lint` runs ShellCheck on the shell scripts
- `make test` builds the image, and builds, signs and verifies sample apps with `xmlsec1`

## Important Context

- The Git tag of a release is the image tag and has to be the Tizen SDK version (`make release-check`).
- The version numbers are repeated in `README.md`.
- The Tizen SDK is licensed under the Tizen SDK license agreement, not under the MIT license of this repository.
