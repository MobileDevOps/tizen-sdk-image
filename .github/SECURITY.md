# Security Policy

## Supported Versions

| Version | Supported |
| --- | --- |
| Latest image tag | ✅ |
| Older image tags | ❌ |

## Reporting a Vulnerability

**Do not open a public GitHub issue for security vulnerabilities.**

Report via [GitHub Private Vulnerability Reporting](https://github.com/MobileDevOps/tizen-sdk-image/security/advisories/new) or email security [at] mobiledevops [dot] net.

Include:

- Description of the vulnerability
- Affected image tag
- Steps to reproduce
- Potential impact

`tizen-build` handles signing certificates and their passwords. Reports about leaks of certificates or passwords, for example into logs, image layers or the built packages, are especially welcome.

The Tizen SDK comes with its own Java 8 and Java libraries, some of them old versions with known vulnerabilities. The image can't update them. They only run during the build, on your own source code.

Vulnerabilities in the Tizen SDK belong to Samsung and the Tizen project. Report them through the [Samsung Developers forum](https://forum.developer.samsung.com).
