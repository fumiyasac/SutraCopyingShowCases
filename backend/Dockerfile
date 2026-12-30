# syntax=docker/dockerfile:1.7
# Multi-stage build: compile all three binaries (api, migrate, seed) once and
# copy them into a tiny runtime image. The runtime image carries the SDL and
# migrations so the binaries can read them without a volume mount.

FROM golang:1.23-alpine AS build
WORKDIR /src
# Copy source (no go.sum is committed; `go mod tidy` regenerates it in-container).
COPY backend ./backend
COPY graphql ./graphql
COPY fixtures ./fixtures
RUN cd backend && go mod tidy && \
    CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags='-s -w' -o /out/api     ./cmd/api && \
    CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags='-s -w' -o /out/migrate ./cmd/migrate && \
    CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags='-s -w' -o /out/seed    ./cmd/seed

FROM alpine:3.20 AS runtime
RUN apk add --no-cache ca-certificates tzdata
WORKDIR /app
COPY --from=build /out/api     /app/api
COPY --from=build /out/migrate /app/migrate
COPY --from=build /out/seed    /app/seed
COPY graphql/schema.graphqls /app/graphql/schema.graphqls
COPY backend/migrations      /app/migrations
COPY fixtures                /app/fixtures
ENV PORT=4001
EXPOSE 4001
# Default command runs the API. compose overrides CMD for the migrate and
# seed one-shots.
CMD ["/app/api"]

# A separate stage that carries the Go toolchain and all sources so
# `make test-api` can run `go test ./...` inside it. Kept small by sharing
# layers with the build stage.
FROM golang:1.23-alpine AS test
RUN apk add --no-cache bash
WORKDIR /src
COPY backend ./backend
COPY graphql ./graphql
COPY fixtures ./fixtures
WORKDIR /src/backend
RUN go mod tidy
CMD ["go", "test", "./..."]
