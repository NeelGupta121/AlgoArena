# syntax=docker/dockerfile:1
# Multi-stage production image for the AlgoArena NestJS API.

# ---- build ----
FROM node:20-bookworm-slim AS build
WORKDIR /app
# Prisma's query engine needs OpenSSL.
RUN apt-get update && apt-get install -y --no-install-recommends openssl \
  && rm -rf /var/lib/apt/lists/*
# No committed lockfile yet -> `npm install`. Switch to `npm ci` once
# package-lock.json is committed (reproducible builds).
COPY package*.json ./
RUN npm install
# Generate the Prisma client, then compile TypeScript -> dist/.
COPY prisma ./prisma
RUN npx prisma generate
COPY nest-cli.json tsconfig.json ./
COPY src ./src
RUN npm run build

# ---- runtime ----
FROM node:20-bookworm-slim AS runtime
WORKDIR /app
ENV NODE_ENV=production
RUN apt-get update && apt-get install -y --no-install-recommends openssl \
  && rm -rf /var/lib/apt/lists/*
# node_modules carries @prisma/client + the generated engine AND the Prisma CLI
# (a devDep) used by the entrypoint's `migrate deploy`. Fat but correct; slim
# later by pruning + reinstalling only `prisma` if image size matters.
COPY --from=build --chown=node:node /app/node_modules ./node_modules
COPY --from=build --chown=node:node /app/dist ./dist
COPY --from=build --chown=node:node /app/package.json ./package.json
COPY --from=build --chown=node:node /app/prisma ./prisma
COPY --chown=node:node docker-entrypoint.sh ./docker-entrypoint.sh
RUN chmod +x docker-entrypoint.sh
USER node
EXPOSE 3000
# Applies pending migrations, then starts the API.
ENTRYPOINT ["./docker-entrypoint.sh"]
