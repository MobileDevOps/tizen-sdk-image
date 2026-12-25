#!/bin/bash
# Runs inside the image: checks the tools, creates sample Tizen web apps, builds and signs
# them with tizen-build, and verifies the signatures of the .wgt packages.
set -euo pipefail

uname -m
node --version
npm --version
yarn --version
pnpm --version
tizen version
grep -x "Package : TIZEN-$TIZEN_SDK_VERSION" "$TIZEN_SDK_HOME/.info/installedpackage.list"

# Creates a minimal Samsung TV web app in the folder $1
create_app() {
  mkdir -p "$1"
  cat > "$1/config.xml" <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<widget xmlns="http://www.w3.org/ns/widgets" xmlns:tizen="http://tizen.org/ns/widgets" id="http://mobiledevops.net/sample" version="1.0.0" viewmodes="maximized">
  <tizen:application id="MbDvOpsSmp.Sample" package="MbDvOpsSmp" required_version="6.0"/>
  <content src="index.html"/>
  <name>Sample</name>
  <tizen:profile name="tv-samsung"/>
  <tizen:privilege name="http://tizen.org/privilege/tv.inputdevice"/>
</widget>
XML
  echo '<!doctype html><title>Sample</title><script src="app.js"></script>' > "$1/index.html"
  echo 'console.log("Hello TV")' > "$1/app.js"
}

# Fails unless the package $1 contains the files $2... and has valid signatures
verify_package() {
  local wgt="$1"; shift
  test -s "$wgt"
  rm -rf /tmp/verify && mkdir /tmp/verify && unzip -q "$wgt" -d /tmp/verify
  for file in author-signature.xml signature1.xml "$@"; do
    test -f "/tmp/verify/$file"
  done
  if [ -n "$(find /tmp/verify -path '*node_modules*' -o -name package.json -o -name '.env' -o -name '.git')" ]; then
    echo "$wgt contains source files of the project" >&2
    exit 1
  fi
  for signature in author-signature.xml signature1.xml; do
    (cd /tmp/verify && xmlsec1 --verify --insecure --enabled-reference-uris empty,same-doc,local,remote "$signature")
  done
  # A changed file has to break the signature
  echo changed >> /tmp/verify/index.html
  if (cd /tmp/verify && xmlsec1 --verify --insecure --enabled-reference-uris empty,same-doc,local,remote author-signature.xml 2> /dev/null); then
    echo "The signature of $wgt doesn't cover index.html" >&2
    exit 1
  fi
}

# Prints the first certificate of a signature file as PEM
signature_certificate() {
  python3 -c 'import re, sys, textwrap
der = re.search(r"<X509Certificate>(.*?)</X509Certificate>", open(sys.argv[1]).read(), re.S).group(1)
print("-----BEGIN CERTIFICATE-----", *textwrap.wrap("".join(der.split()), 64), "-----END CERTIFICATE-----", sep="\n")' "$1"
}
fingerprint() { openssl x509 -noout -fingerprint -sha256 "$@"; }

# --- A plain web app with a throwaway certificate, in a folder of another user ----------

create_app "$HOME/app/plain"
# Project files that must not end up in the package
echo '{ "name": "plain-sample", "private": true }' > "$HOME/app/plain/package.json"
echo 'API_KEY=secret' > "$HOME/app/plain/.env"
mkdir -p "$HOME/app/plain/.git" && echo 'ref: refs/heads/main' > "$HOME/app/plain/.git/HEAD"
chown -R 1234:1234 "$HOME/app/plain"
cd "$HOME/app/plain"
# GitHub Actions sets another HOME in job containers
HOME=/tmp/other-home tizen-build --test-certificate
verify_package Sample.wgt config.xml index.html app.js
test "$(stat -c %u:%g Sample.wgt)" = "1234:1234"
if [ -n "$(find . -user 0)" ]; then
  echo "tizen-build left files of root in the project" >&2
  exit 1
fi

# Containers can also run as another user than root
setpriv --reuid=1234 --regid=1234 --clear-groups tizen-build --test-certificate --skip-install --output user
verify_package user/Sample.wgt config.xml index.html

# --- A web framework app with npm, a build script and its own certificates --------------

mkdir -p "$HOME/app/framework/public" "$HOME/app/framework/src"
cd "$HOME/app/framework"
create_app public
mv public/app.js src/app.js
cat > package.json <<'JSON'
{
  "name": "framework-sample",
  "private": true,
  "scripts": {
    "build": "node build.js"
  }
}
JSON
# The way frameworks like React and Vue build: public files and the bundle go into dist
cat > build.js <<'JS'
const fs = require("fs");
// Install scripts and builds must not see the certificates and passwords
if (Object.keys(process.env).some((name) => /^TIZEN_.*(PASSWORD|BASE64)$/.test(name))) {
  throw new Error("The build can read the signing secrets");
}
fs.rmSync("dist", { recursive: true, force: true });
fs.cpSync("public", "dist", { recursive: true });
fs.copyFileSync("src/app.js", "dist/app.js");
JS
# Author and distributor certificates of an own CA, like the ones of Samsung
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=Test CA" -keyout /tmp/ca.key -out /tmp/ca.crt 2> /dev/null
for role in author distributor; do
  openssl req -new -newkey rsa:2048 -nodes -subj "/CN=Test $role" -keyout "/tmp/$role.key" -out "/tmp/$role.csr" 2> /dev/null
  openssl x509 -req -in "/tmp/$role.csr" -CA /tmp/ca.crt -CAkey /tmp/ca.key -days 30 -set_serial "0x$(openssl rand -hex 8)" -out "/tmp/$role.crt" 2> /dev/null
done
# Passwords with characters that need escaping in XML and in the shell
# shellcheck disable=SC2016 # the $ is part of the password
export TIZEN_AUTHOR_PASSWORD='p&ss "w<o>rd" $1'
export TIZEN_DISTRIBUTOR_PASSWORD='pw123456'
openssl pkcs12 -export -in /tmp/author.crt -inkey /tmp/author.key -certfile /tmp/ca.crt -out /tmp/author.p12 \
  -passout env:TIZEN_AUTHOR_PASSWORD -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES -macalg sha1
openssl pkcs12 -export -in /tmp/distributor.crt -inkey /tmp/distributor.key -certfile /tmp/ca.crt -out /tmp/distributor.p12 \
  -passout env:TIZEN_DISTRIBUTOR_PASSWORD -certpbe PBE-SHA1-3DES -keypbe PBE-SHA1-3DES -macalg sha1
TIZEN_AUTHOR_CERT_BASE64="$(base64 -w0 /tmp/author.p12)"
export TIZEN_AUTHOR_CERT_BASE64
export TIZEN_DISTRIBUTOR_CERT=/tmp/distributor.p12
tizen-build --output out
verify_package out/Sample.wgt config.xml index.html app.js
test -f package-lock.json
# The signatures have to use the given certificates
test "$(signature_certificate /tmp/verify/author-signature.xml | fingerprint)" = "$(fingerprint -in /tmp/author.crt)"
test "$(signature_certificate /tmp/verify/signature1.xml | fingerprint)" = "$(fingerprint -in /tmp/distributor.crt)"
# The profile with the passwords is removed, the profiles of the SDK are back
if grep -q tizen-build "$TIZEN_SDK_DATA/profile/profiles.xml"; then
  echo "tizen-build left its signing profile in the SDK" >&2
  exit 1
fi

# Another build command, without installing the dependencies again
# shellcheck disable=SC2016 # the build command expands the variable
tizen-build --skip-install --build-cmd 'test -z "${TIZEN_AUTHOR_PASSWORD:-}" && node build.js && echo extra > dist/extra.txt' --output out
verify_package out/Sample.wgt extra.txt

# --- Wrong input has to fail with a clear message ---------------------------------------

# Runs tizen-build with the arguments $2..., expects it to fail with the message $1
expect_failure() {
  local message="$1"; shift
  if tizen-build "$@" > /tmp/wrong.log 2>&1; then
    echo "tizen-build $* didn't fail" >&2
    exit 1
  fi
  grep -F -- "$message" /tmp/wrong.log
}

TIZEN_AUTHOR_PASSWORD=wrong expect_failure "TIZEN_AUTHOR_PASSWORD doesn't open" --skip-build
TIZEN_DISTRIBUTOR_CERT=/tmp/missing.p12 expect_failure "TIZEN_DISTRIBUTOR_CERT points to a missing file" --skip-build
expect_failure "No Tizen config.xml in dist" --skip-build --src dist/missing
# Without config.xml in the build output, tizen-build must not package the sources in public
expect_failure "The build output has no Tizen config.xml" --skip-install --build-cmd "rm -rf dist"
TIZEN_AUTHOR_CERT=/tmp/author.p12 expect_failure "TIZEN_AUTHOR_CERT and TIZEN_AUTHOR_CERT_BASE64 can't be used together" --skip-build
expect_failure "--build-cmd and --skip-build can't be used together" --skip-build --build-cmd "true"
unset TIZEN_AUTHOR_CERT_BASE64
expect_failure "No author certificate" --skip-build
expect_failure "Unknown option: --wrong" --wrong

# A failing build command stops the build
if tizen-build --test-certificate --skip-install --build-cmd "exit 3" > /tmp/wrong.log 2>&1; then
  echo "tizen-build ignored a failing build command" >&2
  exit 1
fi

mkdir -p "$HOME/app/empty"
cd "$HOME/app/empty"
expect_failure "No Tizen config.xml in" --test-certificate
create_app first
create_app second
expect_failure "More than one Tizen config.xml" --test-certificate

# Failed builds keep the signing profiles of the SDK
test -f "$TIZEN_SDK_DATA/profile/profiles.xml"
echo "Sample apps built and signed successfully"
