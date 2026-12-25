IMAGE := mobiledevops/tizen-sdk-image
CHROME ?= /Applications/Google Chrome.app/Contents/MacOS/Google Chrome

# Tizen SDK version of the Dockerfile
SDK_VERSION := $(shell sed -n 's/^ENV TIZEN_SDK_VERSION="\(.*\)"/\1/p' Dockerfile)

# The Git tag of a release has to be the Tizen SDK version
release-check:
	@test "$(IMAGE_TAG)" = "$(SDK_VERSION)" || \
		{ echo "The Git tag $(IMAGE_TAG) has to be the Tizen SDK version $(SDK_VERSION)"; exit 1; }

# The Tizen SDK exists for x86_64 only
release: release-check
	docker buildx build --platform linux/amd64 \
		-t $(IMAGE):latest -t $(IMAGE):$(SDK_VERSION) --push .

build:
	docker build --platform linux/amd64 --load -t $(IMAGE) .

lint:
	shellcheck bin/tizen-build test/run.sh

test: build
	docker run --rm --platform linux/amd64 -v "$(CURDIR)/test:/src:ro" $(IMAGE) bash /src/run.sh

run:
	docker run -it --rm --platform linux/amd64 $(IMAGE) /bin/bash

social-preview:
	"$(CHROME)" --headless=new --hide-scrollbars --window-size=1280,640 --virtual-time-budget=5000 \
		--screenshot="$(CURDIR)/docs/images/social-preview.png" "file://$(CURDIR)/docs/images/social-preview.html"

.PHONY: release-check release build lint test run social-preview
