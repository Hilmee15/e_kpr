# Build stage: compile API dan migrator jadi dua binary statis.
FROM golang:1.27-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -o /out/api ./cmd/api \
 && CGO_ENABLED=0 go build -o /out/migrate ./cmd/migrate

# Run stage: satu image monolith berisi kedua binary plus file migrasi.
FROM alpine:3.20
RUN addgroup -S ekpr && adduser -S -G ekpr ekpr
WORKDIR /app
COPY --from=build /out/api /out/migrate ./
COPY migrations ./migrations
COPY docker-entrypoint.sh /app/docker-entrypoint.sh
# uploads dibuat di sini supaya named volume mewarisi kepemilikan non-root.
RUN chmod +x /app/docker-entrypoint.sh && mkdir -p /app/uploads && chown -R ekpr:ekpr /app
USER ekpr
EXPOSE 8080
ENTRYPOINT ["/app/docker-entrypoint.sh"]
