GO ?= go
FLUTTER ?= flutter
DART ?= dart

.PHONY: fmt-check test test-backend test-frontend race vet lint build build-backend build-web cross run-backend run-frontend dev docs-check

fmt-check:
	@test -z "$$(gofmt -l $$(find cmd internal tools -type f -name '*.go'))"
	cd frontend && $(DART) format --output=none --set-exit-if-changed .

test: test-backend test-frontend docs-check

test-backend:
	$(GO) test ./...

test-frontend:
	cd frontend && $(FLUTTER) test

race:
	$(GO) test -race ./...

vet:
	$(GO) vet ./...

lint: fmt-check vet
	cd frontend && $(FLUTTER) analyze

build: build-backend build-web

build-backend:
	$(GO) build ./cmd/certstore-sentry

build-web:
	cd frontend && $(FLUTTER) build web

cross:
	mkdir -p dist
	GOOS=windows GOARCH=amd64 $(GO) build -o dist/certstore-sentry-windows-amd64.exe ./cmd/certstore-sentry
	GOOS=windows GOARCH=arm64 $(GO) build -o dist/certstore-sentry-windows-arm64.exe ./cmd/certstore-sentry
	GOOS=darwin GOARCH=amd64 $(GO) build -o dist/certstore-sentry-darwin-amd64 ./cmd/certstore-sentry
	GOOS=darwin GOARCH=arm64 $(GO) build -o dist/certstore-sentry-darwin-arm64 ./cmd/certstore-sentry

run-backend:
	$(GO) run ./cmd/certstore-sentry serve --config configs/local.yaml

run-frontend:
	cd frontend && $(FLUTTER) run -d web-server --web-hostname=127.0.0.1 --web-port=8080

dev:
	@echo "Run these commands in separate terminals:"
	@echo "  make run-backend"
	@echo "  make run-frontend"
	@echo "Then connect the client to http://127.0.0.1:8787."

docs-check:
	$(GO) run ./tools/docscheck
