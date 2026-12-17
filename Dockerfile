# --- 1. deps ---
FROM node:22.22.0-alpine AS deps
WORKDIR /app
COPY package*.json ./
RUN npm ci

# --- 2. build ---
FROM deps AS build
COPY . .
RUN DATABASE_URL="postgresql://build:build@localhost:5432/build" npx prisma generate && npm run build

# --- 3. tools (migrations e scripts de seed) ---
FROM build AS tools
CMD ["npx", "prisma", "migrate", "deploy"]

# --- 4. runtime (último: é o alvo padrão de `docker build` sem --target) ---
FROM node:22.22.0-alpine AS runtime
WORKDIR /app
COPY package*.json ./
RUN npm ci --omit=dev
COPY --from=build /app/node_modules/.prisma ./node_modules/.prisma
COPY --from=build /app/dist ./dist
COPY prisma ./prisma
COPY prisma.config.ts ./
USER node
EXPOSE 3000
CMD ["node", "dist/src/main.js"]
