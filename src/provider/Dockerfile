# qtcloud drama provider：多阶段构建，运行镜像只留 dist 与生产依赖。
# 运行时从环境变量读取配置（PORT、OSS_BUCKET、ALIYUN_ACCESS_KEY_ID 等）。

FROM node:22-alpine AS build

WORKDIR /src

COPY package.json package-lock.json ./
RUN npm ci

COPY tsconfig.json ./
COPY src ./src
RUN npm run build && npm prune --omit=dev

FROM node:22-alpine

ENV NODE_ENV=production
WORKDIR /app

COPY --from=build /src/package.json ./
COPY --from=build /src/node_modules ./node_modules
COPY --from=build /src/dist ./dist

USER node
EXPOSE 8080

CMD ["node", "dist/server.js"]
