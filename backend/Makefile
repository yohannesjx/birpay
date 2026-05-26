.PHONY: run build test lint fmt tidy docker-up docker-down migrate-up migrate-down help

# ── Variables ─────────────────────────────────────────────────────────────────
VERSION   ?= dev
BINARY     = bin/api
BUILD_FLAGS = -ldflags="-s -w -X main.version=$(VERSION)"

# ── Development ───────────────────────────────────────────────────────────────

## run: build and run the API server (requires .env)
run:
	@go run $(BUILD_FLAGS) ./cmd/api

## build: compile the binary
build:
	@mkdir -p bin
	CGO_ENABLED=0 go build $(BUILD_FLAGS) -o $(BINARY) ./cmd/api

## test: run all tests
test:
	go test -race -count=1 ./...

## test-v: run all tests with verbose output
test-v:
	go test -race -count=1 -v ./...

## fmt: format all Go source files
fmt:
	gofmt -w .

## lint: run golangci-lint (install: brew install golangci-lint)
lint:
	golangci-lint run ./...

## tidy: tidy and verify module dependencies
tidy:
	go mod tidy
	go mod verify

# ── Docker ────────────────────────────────────────────────────────────────────

## docker-up: start all infrastructure services and the API
docker-up:
	docker compose up --build

## docker-up-infra: start only postgres, redis, and tigerbeetle (not the API)
docker-up-infra:
	docker compose up postgres redis tigerbeetle

## docker-down: stop and remove all containers
docker-down:
	docker compose down

## docker-down-v: stop containers and remove volumes (destructive)
docker-down-v:
	docker compose down -v

# ── Migrations ────────────────────────────────────────────────────────────────
# Requires goose: go install github.com/pressly/goose/v3/cmd/goose@latest

## migrate-up: apply all pending migrations
migrate-up:
	goose -dir migrations postgres "$(DATABASE_URL)" up

## migrate-down: roll back the last migration
migrate-down:
	goose -dir migrations postgres "$(DATABASE_URL)" down

## migrate-status: show migration status
migrate-status:
	goose -dir migrations postgres "$(DATABASE_URL)" status

# ── Keys ──────────────────────────────────────────────────────────────────────

## gen-keys: generate RSA key pairs for JWT signing (development only)
gen-keys:
	@mkdir -p keys
	openssl genrsa -out keys/jwt_private.pem 2048
	openssl rsa -in keys/jwt_private.pem -pubout -out keys/jwt_public.pem
	openssl genrsa -out keys/admin_jwt_private.pem 2048
	openssl rsa -in keys/admin_jwt_private.pem -pubout -out keys/admin_jwt_public.pem
	@echo "Key pairs written to keys/. Add keys/ to .gitignore."

# ── Help ──────────────────────────────────────────────────────────────────────

## help: print this help
help:
	@echo "Available targets:"
	@sed -n 's/^## //p' $(MAKEFILE_LIST) | column -t -s ':'
