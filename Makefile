.PHONY: build test test-slow bundle dmg appcast run lint lint-baseline clean

DEVELOPER_DIR_ACTIVE := $(or $(DEVELOPER_DIR),$(shell xcode-select -p 2>/dev/null))
ifneq (,$(findstring CommandLineTools,$(DEVELOPER_DIR_ACTIVE)))
TESTING_FW := $(DEVELOPER_DIR_ACTIVE)/Library/Developer/Frameworks
TESTING_LIB := $(DEVELOPER_DIR_ACTIVE)/Library/Developer/usr/lib
TEST_FLAGS := -Xswiftc -F -Xswiftc $(TESTING_FW) -Xlinker -F -Xlinker $(TESTING_FW) \
	-Xlinker -rpath -Xlinker $(TESTING_FW) -Xlinker -rpath -Xlinker $(TESTING_LIB)
LINT_ENV := TOOLCHAIN_DIR=$(DEVELOPER_DIR_ACTIVE)
endif

build:
	swift build

SLOW_TESTS := SlowTests

test test-slow: export SCREENCAP_SOFTWARE_RENDERER = 1

test:
	swift test --no-parallel --skip $(SLOW_TESTS) $(TEST_FLAGS)

test-slow:
	swift test --no-parallel --filter $(SLOW_TESTS) $(TEST_FLAGS)

bundle:
	scripts/bundle.sh

dmg:
	scripts/dmg.sh

appcast:
	scripts/appcast.sh

run: bundle
	-pkill -x ScreenCap
	open build/ScreenCap.app

lint:
	$(LINT_ENV) swiftlint --strict --baseline .swiftlint-baseline.json
	scripts/check-comments.sh

lint-baseline:
	-$(LINT_ENV) swiftlint --strict --quiet --write-baseline .swiftlint-baseline.json > /dev/null
	scripts/check-comments.sh

clean:
	swift package clean
	rm -rf .build build dist
