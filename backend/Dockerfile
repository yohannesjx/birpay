# ── Build stage ──────────────────────────────────────────────────────────────
FROM golang:1.22-alpine AS builder

# Install ca-certificates for outbound TLS in production
RUN apk add --no-cache ca-certificates tzdata

WORKDIR /src

# Cache dependency download separately from source compilation
COPY go.mod go.sum ./
RUN go mod download

COPY . .

# Inject version from build arg (set by CI / make release)
ARG VERSION=dev
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build \
    -ldflags="-s -w -X main.version=${VERSION}" \
    -o /bin/api \
    ./cmd/api

# ── Runtime stage ─────────────────────────────────────────────────────────────
FROM scratch

COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=builder /usr/share/zoneinfo /usr/share/zoneinfo
COPY --from=builder /bin/api /bin/api

# The API port is read from the API_PORT environment variable at runtime.
# Document the default here for reference; it is NOT hardcoded in the binary.
EXPOSE 18080

ENTRYPOINT ["/bin/api"]
