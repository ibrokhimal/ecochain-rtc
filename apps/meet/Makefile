# Ecochain Meet. `make` lists everything. Code generation (features, services, models): `appgen`.
#   make run ENV=prod DEVICE=linux     make aab BUILD_NUMBER=42

ENV    ?= dev
DEVICE ?=

VERSION := $(shell sed -n 's/^version: *//p' pubspec.yaml)
SYMBOLS := build/symbols/$(VERSION)
RUN     := flutter run $(if $(DEVICE),-d $(DEVICE))
BUILD   := --release --obfuscate --dart-define-from-file=env/prod.json $(if $(BUILD_NUMBER),--build-number=$(BUILD_NUMBER))

.DEFAULT_GOAL := help
.PHONY: help get gen watch clean run run-release format check apk aab ipa web macos windows

help: ## Show this list
	@awk 'BEGIN {FS = ":.*## "} /^[a-z-]+:.*## / {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

get: ## flutter pub get
	flutter pub get

gen: ## Storages + translations + build_runner
	@if command -v appgen >/dev/null 2>&1; then appgen storage --no-build; fi
	dart run slang && dart run build_runner build -d

watch: ## build_runner in watch mode
	dart run build_runner watch -d

clean: ## flutter clean + get + gen
	flutter clean
	$(MAKE) get gen

run: ## Debug run (ENV=dev|prod, DEVICE=id)
	$(RUN) --dart-define-from-file=env/$(ENV).json

run-release: ## Release run on a device (prod env)
	$(RUN) --release --dart-define-from-file=env/prod.json

format: ## dart format
	dart format lib test

check: ## analyze + test
	flutter analyze && flutter test

apk: ## Android APKs per ABI
	flutter build apk $(BUILD) --split-per-abi --split-debug-info=$(SYMBOLS)/android

aab: ## Android App Bundle (Google Play)
	@test -f android/key.properties || echo "⚠ android/key.properties missing: signed with the DEBUG key (create one: appgen keystore)"
	flutter build appbundle $(BUILD) --split-debug-info=$(SYMBOLS)/android

ipa: ## iOS archive (macOS only)
	flutter build ipa $(BUILD) --split-debug-info=$(SYMBOLS)/ios

web: ## Web release
	flutter build web --release --dart-define-from-file=env/prod.json

macos: ## macOS release
	flutter build macos $(BUILD) --split-debug-info=$(SYMBOLS)/macos

windows: ## Windows release
	flutter build windows $(BUILD) --split-debug-info=$(SYMBOLS)/windows
