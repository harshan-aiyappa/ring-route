# Multi-stage: build Go backend + Next.js frontend in a single image
FROM golang:1.25-alpine AS go-builder
WORKDIR /app/backend
COPY backend/go.mod backend/go.sum ./
RUN go mod download
COPY backend/ .
RUN CGO_ENABLED=0 GOOS=linux go build -o /app/ringserver main.go

FROM node:20-alpine AS frontend-builder
WORKDIR /app/frontend
COPY frontend/package*.json ./
RUN npm ci
COPY frontend/ .
RUN npm run build

FROM golang:1.25-alpine AS runtime
RUN apk add --no-cache ca-certificates
COPY --from=go-builder /app/ringserver /usr/local/bin/
COPY --from=frontend-builder /app/frontend/.next /app/frontend/.next
COPY --from=frontend-builder /app/frontend/public /app/frontend/public
COPY --from=frontend-builder /app/frontend/node_modules /app/frontend/node_modules
COPY --from=frontend-builder /app/frontend/package.json /app/frontend/

WORKDIR /app
EXPOSE 3002
ENV PORT=3002 NODE_ENV=production
CMD ["sh", "-c", "ringserver & cd frontend && PORT=3000 npx next start & wait"]
