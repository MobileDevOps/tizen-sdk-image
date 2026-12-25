IMAGE := mobiledevops/tizen-sdk-image
CHROME ?= /Applications/Google Chrome.app/Contents/MacOS/Google Chrome

# Tizen SDK version of the Dockerfile
SDK_VERSION := $(shell sed -n 's/^ENV TIZEN_SDK_VERSION="\(.*\)"/\1/p' Dockerfile)

# The Git tag of a release has to be the Tizen SDK version, or the SDK version and a number
# for a new image with the same SDK, for example 10.0-1
release-check:
	@case "$(IMAGE_TAG)" in $(SDK_VERSION) | $(SDK_VERSION)-[0-9]*) ;; \
		*) echo "The Git tag $(IMAGE_TAG) has to be the Tizen SDK version $(SDK_VERSION) or $(SDK_VERSION)-<number>"; exit 1 ;; esac

# Publishes the image that make test built and tested. The Tizen SDK exists for x86_64 only.
release: release-check test
	docker tag $(IMAGE) $(IMAGE):$(IMAGE_TAG)
	docker tag $(IMAGE) $(IMAGE):$(SDK_VERSION)
	docker push $(IMAGE):$(IMAGE_TAG)
	docker push $(IMAGE):$(SDK_VERSION)
	docker push $(IMAGE):latest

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
