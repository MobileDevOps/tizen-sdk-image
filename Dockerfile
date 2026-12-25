# The Tizen SDK exists for Linux on x86_64 only, so the image is amd64 only. Ubuntu 24.04,
# because the tar of newer releases fails when arm64 hosts emulate x86_64.
FROM ubuntu:24.04

LABEL maintainer="messeb"
LABEL org.opencontainers.image.source="https://github.com/MobileDevOps/tizen-sdk-image"

# https://download.tizen.org/sdk/Installer/ (the Web CLI installer of the Tizen SDK)
ENV TIZEN_SDK_VERSION="10.0"
ENV TIZEN_SDK_CHECKSUM="65d2a569cbf0351dca4b94254f2c642d49195ac4964e08a76b4eaabc9ce4bed0"

# https://nodejs.org/dist/
ENV NODE_VERSION="26.15.1"
ENV NODE_CHECKSUM="1866b4e5a0116e006cdffd40c32980429760613406df18fa5e8900efd0a662cd"

# Corepack provides Yarn and pnpm in the version of the "packageManager" field of the app.
# It must not ask before a download and not add the field to the package.json of the app.
ENV COREPACK_VERSION="0.37.0"
ENV COREPACK_ENABLE_DOWNLOAD_PROMPT="0"
ENV COREPACK_ENABLE_AUTO_PIN="0"

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG="C.UTF-8"

# The SDK is outside of $HOME: GitHub Actions sets another HOME in job containers
ENV TIZEN_SDK_HOME="/opt/tizen/tizen-studio"
ENV TIZEN_SDK_DATA="/opt/tizen/tizen-studio-data"
ENV PATH="$TIZEN_SDK_HOME/tools/ide/bin:$TIZEN_SDK_HOME/tools:$PATH"

# zip for the SDK installer, openssl and xmlsec1 for the certificates and signatures, and
# g++, make and python3 for npm packages with native code. The upgrade brings the security
# fixes that came after the base image.
RUN apt-get -qq update \
    && apt-get -qqy upgrade \
    && apt-get -qqy --no-install-recommends install \
    ca-certificates \
    curl \
    g++ \
    git \
    jq \
    make \
    openssl \
    python3 \
    unzip \
    xmlsec1 \
    xz-utils \
    zip \
    && rm -rf /var/lib/apt/lists/*

# Install Node.js with npm
RUN curl -fsSL "https://nodejs.org/dist/v$NODE_VERSION/node-v$NODE_VERSION-linux-x64.tar.gz" > /tmp/node.tar.gz \
    && echo "$NODE_CHECKSUM /tmp/node.tar.gz" | sha256sum -c \
    && tar -xzf /tmp/node.tar.gz -C /usr/local --strip-components=1 --no-same-owner \
       --exclude="*/CHANGELOG.md" --exclude="*/LICENSE" --exclude="*/README.md" \
    && rm /tmp/node.tar.gz \
    && npm install --global "corepack@$COREPACK_VERSION" \
    && corepack enable \
    && npm cache clean --force \
    && node --version

# Install the Tizen SDK with the Web CLI, only from the installer, without the package
# manager repository, so that a rebuild gives the same SDK. The installer refuses root and
# installs only into the home folder of the user, so a temporary user with the home folder
# /opt/tizen runs it. The installer cache in ~/.package-manager is removed. Every user can
# run the SDK and write its data folder, for containers that don't run as root.
RUN useradd --home-dir /opt/tizen --create-home tizen \
    && curl -fsSL "https://download.tizen.org/sdk/Installer/tizen-sdk_$TIZEN_SDK_VERSION/web-cli_Tizen_SDK_${TIZEN_SDK_VERSION}_ubuntu-64.bin" > /tmp/tizen.bin \
    && echo "$TIZEN_SDK_CHECKSUM /tmp/tizen.bin" | sha256sum -c \
    && cd /opt/tizen \
    && runuser -u tizen -- env HOME=/opt/tizen bash /tmp/tizen.bin --accept-license "$TIZEN_SDK_HOME" \
    && rm -rf /tmp/tizen.bin /opt/tizen/.package-manager /opt/tizen/.bashrc /opt/tizen/.profile /opt/tizen/.bash_logout \
    && test "$(cat "$TIZEN_SDK_HOME/sdk.info")" = "$(printf 'TIZEN_SDK_INSTALLED_PATH=%s\nTIZEN_SDK_DATA_PATH=%s' "$TIZEN_SDK_HOME" "$TIZEN_SDK_DATA")" \
    && userdel tizen \
    && chown -R root:root /opt/tizen \
    && tizen version \
    && chmod -R a+rX /opt/tizen \
    && chmod -R a+rwX "$TIZEN_SDK_DATA"

# Builds and signs the web app in the current folder, see tizen-build --help
COPY bin/tizen-build /usr/local/bin/tizen-build

# Every user can write $HOME, for the caches of npm and Corepack in containers that don't
# run as root
ENV HOME="/home/mobiledevops"
RUN mkdir -p "$HOME/app" && chmod 1777 "$HOME" "$HOME/app"
WORKDIR $HOME/app
