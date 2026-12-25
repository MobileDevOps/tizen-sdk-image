# Changelog

All notable changes to this project will be documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/). The versions follow the Tizen SDK version of the image.

## [Unreleased]

## [10.0] - 2026-12-25

### Added

- Image for `linux/amd64`, based on Ubuntu 24.04
- Tizen SDK 10.0 with the Tizen CLI 2.5.25 and the Web CLI, from the checksummed installer
- Node.js 26.15.1 with npm, and Yarn and pnpm via Corepack 0.37.0
- `tizen-build` command that installs the dependencies, builds web framework apps, packages the app into a `.wgt` file, signs it with certificates from environment variables and verifies the signatures
- `tizen-build --test-certificate` to sign with a throwaway certificate
- The install scripts of dependencies and the build command don't get the certificates and passwords in their environment

[Unreleased]: https://github.com/MobileDevOps/tizen-sdk-image/compare/10.0...HEAD
[10.0]: https://github.com/MobileDevOps/tizen-sdk-image/releases/tag/10.0
