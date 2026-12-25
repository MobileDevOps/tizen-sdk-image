![Tizen Docker Image: build and sign web apps for Samsung Smart TVs with one command](docs/images/social-preview.png)

# Docker image for Tizen

[![Build](https://github.com/MobileDevOps/tizen-sdk-image/actions/workflows/staging.yaml/badge.svg)](https://github.com/MobileDevOps/tizen-sdk-image/actions/workflows/staging.yaml)
[![Docker image version](https://img.shields.io/docker/v/mobiledevops/tizen-sdk-image?sort=semver&label=version)](https://hub.docker.com/r/mobiledevops/tizen-sdk-image/tags)
[![Docker pulls](https://img.shields.io/docker/pulls/mobiledevops/tizen-sdk-image)](https://hub.docker.com/r/mobiledevops/tizen-sdk-image)
[![License: MIT](https://img.shields.io/github/license/MobileDevOps/tizen-sdk-image)](LICENSE)

Build your [Tizen](https://developer.samsung.com/smarttv/develop/getting-started/quick-start-guide.html) web app for Samsung Smart TVs in your CI pipeline, without installing Tizen Studio. The image contains the Tizen SDK with the Tizen CLI and Node.js. One command builds your app, packages it into a signed `.wgt` file and verifies the signatures.

It works with plain HTML and JavaScript apps, and with apps of web frameworks like React, Vue, Angular or Svelte, built with npm, Yarn or pnpm.

## Quick start

Run this in the root folder of your Tizen web app:

```sh
docker run --rm --platform linux/amd64 \
  -v "$PWD:/home/mobiledevops/app" \
  -v /home/mobiledevops/app/node_modules \
  mobiledevops/tizen-sdk-image:10.0 \
  tizen-build --test-certificate
```

You get the package in the root folder of your app:

```text
MyApp.wgt
```

`--test-certificate` signs with a throwaway certificate, to try the image. The Tizen emulator accepts it, Samsung TVs don't. [Sign with your certificates](#sign-with-your-certificates) to install the package on a TV or to publish it.

The second `-v` keeps the `node_modules` folder of the container in a temporary volume. Your own `node_modules` folder doesn't change, because it can contain programs that only run on your operating system.

## Build your app with `tizen-build`

`tizen-build` runs all steps from the source code to the signed package:

1. Installs the dependencies from your lock file with npm, Yarn or pnpm, if your app has a `package.json`
2. Runs the `build` script of your `package.json`, or the command of `--build-cmd`
3. Finds the app with the Tizen `config.xml`: the first of `dist`, `build`, `out`, `www` and the current folder. Web framework apps keep their `config.xml` in `public`, so that the build copies it into its output folder. Without a build, `tizen-build` also looks into subfolders.
4. Packages the app with `tizen build-web` and `tizen package`, and signs it with your certificates
5. Verifies both signatures of the `.wgt` file

| Option | Description |
|---|---|
| `--build-cmd <command>` | Builds the app with another command, for example `"npm run build:tv"` |
| `--skip-install` | Doesn't install the dependencies |
| `--skip-build` | Packages the app as it is |
| `--src <folder>` | Folder with the `config.xml` of the app, if `tizen-build` doesn't find it |
| `--output <folder>` | Folder for the `.wgt` file, by default the current folder |
| `--test-certificate` | Signs with a throwaway author certificate |

When the app is in the root folder of your project, the package doesn't contain `node_modules`, dotfiles like `.git` or `.env`, `package.json` and the lock files.

You can also run every step yourself. `node`, `npm`, `yarn`, `pnpm` and `tizen` work as usual in the image.

## Sign with your certificates

Every Tizen package has two signatures: one of the author, and one of the distributor. `tizen-build` reads the certificates from environment variables:

| Variable | Description |
|---|---|
| `TIZEN_AUTHOR_CERT` | Path to your author certificate, a `.p12` file |
| `TIZEN_AUTHOR_CERT_BASE64` | Your author certificate as base64, instead of a path. Handy for CI secrets. |
| `TIZEN_AUTHOR_PASSWORD` | Password of the author certificate |
| `TIZEN_DISTRIBUTOR_CERT` | Path to your distributor certificate. Without it, `tizen-build` uses the public Tizen distributor certificate of the SDK. |
| `TIZEN_DISTRIBUTOR_CERT_BASE64` | Your distributor certificate as base64, instead of a path |
| `TIZEN_DISTRIBUTOR_PASSWORD` | Password of the distributor certificate |

Samsung TVs only install packages that are signed with **Samsung certificates**. Create them once on your computer:

1. Install [Tizen Studio](https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/installing-tv-sdk.html) with the Samsung Certificate Extension
2. Create a Samsung certificate profile in the Certificate Manager. It needs your Samsung account. For a TV in developer mode, add the DUID of the TV to the distributor certificate.
3. Find the files `author.p12` and `distributor.p12` in `~/SamsungCertificate/<profile name>`, and the passwords that you chose
4. Store them as secrets of your CI: `base64 -w0 author.p12` (on macOS: `base64 -i author.p12`) gives the value of `TIZEN_AUTHOR_CERT_BASE64`

The image can't create Samsung certificates, because Samsung requires a login in the browser for it.

Don't put the passwords on the command line: pass them as environment variables of your CI. `tizen-build` keeps them out of process lists and logs, and removes its signing profile after the build. The install scripts of your dependencies and your build command don't get them in their environment. They run as the same user, though. To keep the certificates away from your dependencies completely, build in one CI step without the variables, and sign in a second step with `tizen-build --skip-build`.

## What's inside

| Component | Version |
|---|---|
| Tizen SDK | 10.0 |
| Tizen CLI | 2.5.25 |
| Tizen Web CLI | 2.5.106 |
| Java (of the SDK) | OpenJDK 1.8.0_242 |
| Node.js | 26.15.1 LTS |
| npm | 11.21.3 |
| Yarn, pnpm | version of your app, via [Corepack](https://github.com/nodejs/corepack) 0.37.0 |
| Base image | Ubuntu 24.04 LTS |

The SDK is in `/opt/tizen/tizen-studio`. `TIZEN_SDK_HOME` points to it, and `TIZEN_SDK_DATA` to its data folder. The image also contains `g++`, `make` and `python3` for npm packages with native code, and `openssl` and `xmlsec1` for certificates and signatures.

The image comes from the Web CLI installer of Samsung, with checksum, and doesn't download SDK packages from the Tizen package manager. It doesn't contain the Tizen emulator, the TV simulator, the TV extensions and the Samsung Certificate Extension: builds don't need them, and they need a desktop or a Samsung account.

### Tags

[Image tags](https://hub.docker.com/r/mobiledevops/tizen-sdk-image/tags) follow the Tizen SDK version, for example `10.0`. A new image with the same SDK, for example with a newer Node.js, gets a number: `10.0-1`, and moves the `10.0` tag. `latest` points to the most recent release. Use a version tag in your CI, so that a new release doesn't change your build.

## Use it in your CI

### GitHub Actions

```yaml
# .github/workflows/build.yaml
name: Build

on: push

jobs:
  build:
    runs-on: ubuntu-latest
    container: mobiledevops/tizen-sdk-image:10.0
    steps:
      - uses: actions/checkout@v7
      - run: tizen-build
        env:
          TIZEN_AUTHOR_CERT_BASE64: ${{ secrets.TIZEN_AUTHOR_CERT_BASE64 }}
          TIZEN_AUTHOR_PASSWORD: ${{ secrets.TIZEN_AUTHOR_PASSWORD }}
          TIZEN_DISTRIBUTOR_CERT_BASE64: ${{ secrets.TIZEN_DISTRIBUTOR_CERT_BASE64 }}
          TIZEN_DISTRIBUTOR_PASSWORD: ${{ secrets.TIZEN_DISTRIBUTOR_PASSWORD }}
      - uses: actions/upload-artifact@v7
        with:
          name: wgt
          path: "*.wgt"
```

[Running jobs in a container](https://docs.github.com/en/actions/how-tos/write-workflows/choose-where-workflows-run/run-jobs-in-a-container)

### GitLab CI/CD

```yaml
# .gitlab-ci.yml
image: mobiledevops/tizen-sdk-image:10.0

stages:
  - build

tv_build:
  stage: build
  script:
    - tizen-build
  artifacts:
    paths:
      - "*.wgt"
```

Add `TIZEN_AUTHOR_CERT_BASE64`, `TIZEN_AUTHOR_PASSWORD`, `TIZEN_DISTRIBUTOR_CERT_BASE64` and `TIZEN_DISTRIBUTOR_PASSWORD` as masked [CI/CD variables](https://docs.gitlab.com/ci/variables/) of your project. [Docker executor](https://docs.gitlab.com/runner/executors/docker/)

### CircleCI

```yaml
# .circleci/config.yml
version: 2.1

jobs:
  build:
    docker:
      - image: mobiledevops/tizen-sdk-image:10.0
    steps:
      - checkout
      - run:
          name: Tizen build
          command: tizen-build --output build
      - store_artifacts:
          path: build

workflows:
  build:
    jobs:
      - build
```

Add the certificate variables to a [context](https://circleci.com/docs/guides/security/contexts/) or to the project settings. [Docker execution environment](https://circleci.com/docs/guides/execution-managed/using-docker/)

## Run it on arm64

Samsung publishes the Tizen SDK for Linux on x86_64 only, so the image is `linux/amd64` only. CI runners like `ubuntu-latest` run it natively.

On an arm64 machine, Docker has to emulate x86_64, which makes the build slower:

- **Docker Desktop on a Mac:** works by default. Add `--platform linux/amd64` to `docker run`.
- **Linux on arm64:** install the emulation once with

  ```sh
  docker run --privileged --rm tonistiigi/binfmt --install amd64
  ```

## Solve common problems

| Message | Solution |
|---|---|
| `The build output has no Tizen config.xml` | Let your build copy `config.xml` into its output folder, for example from `public`, or choose the folder with `--src` |
| `No Tizen config.xml in …` | Run `tizen-build` in the root folder of your app. Web framework apps need a `config.xml` in the build output, for example in `public`. Or choose the folder with `--src`. |
| `More than one Tizen config.xml` | Choose the app with `--src` |
| `No author certificate` | Set `TIZEN_AUTHOR_CERT` or `TIZEN_AUTHOR_CERT_BASE64`, or use `--test-certificate` |
| `TIZEN_AUTHOR_PASSWORD doesn't open …` | The password doesn't match the certificate, or the file has no private key |
| The TV refuses the package | Sign with Samsung certificates. For a TV in developer mode, the distributor certificate has to contain the DUID of the TV. |
| `npm ci` can only install packages when your `package.json` and `package-lock.json` are in sync | Run `npm install` and commit the changed `package-lock.json` |
| The image doesn't match the platform of your host | Add `--platform linux/amd64` to `docker run` |

## Development

| Command | Description |
|---|---|
| `make build` | Builds the image |
| `make lint` | Checks the shell scripts with [ShellCheck](https://www.shellcheck.net) |
| `make test` | Builds the image and uses it to build, sign and verify [sample apps](test/run.sh) |
| `make run` | Opens a shell in the image |
| `make social-preview` | Renders the [image](docs/images/social-preview.html) at the top of this page with Google Chrome |

Every pull request builds and tests the image. Pushing a Git tag with the Tizen SDK version tests the image again and publishes it to Docker Hub.

Contributions are welcome. Please read the [contributing guide](.github/CONTRIBUTING.md) and the [code of conduct](.github/CODE_OF_CONDUCT.md) first. The [changelog](CHANGELOG.md) lists all changes.

## License

The files in this repository are under the [MIT](LICENSE) license.

The image contains the Tizen SDK. It contains open source software and proprietary components of Samsung Electronics, under the licenses of the [Tizen SDK license agreement](https://developer.tizen.org/tizen-sdk-software-licenses). By using the image, you agree to these terms. This project is not affiliated with Samsung or the Tizen project. Samsung is a trademark of Samsung Electronics Co., Ltd. Tizen is a trademark of The Linux Foundation.
