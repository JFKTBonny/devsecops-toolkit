# Node backend. For a React/Angular static build, serve the build
# output with a non-root nginx image instead.
FROM node:22-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm ci
COPY . .
RUN npm run build --if-present
RUN npm prune --omit=dev

FROM node:22-alpine
# Patch OS packages, and drop npm/yarn: unused at runtime, but their CVEs count
RUN apk upgrade --no-cache \
  && rm -rf /usr/local/lib/node_modules /opt/yarn* \
       /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack \
       /usr/local/bin/yarn /usr/local/bin/yarnpkg
# The app must listen on $PORT; k8s/deployment.yaml expects the same port
ENV NODE_ENV=production PORT=8080
WORKDIR /app
COPY --from=build --chown=node:node /app ./
USER node
EXPOSE 8080
HEALTHCHECK CMD node -e "require('net').connect(process.env.PORT, '127.0.0.1').on('connect', () => process.exit(0)).on('error', () => process.exit(1))"
# Change server.js to your entrypoint
CMD ["node", "server.js"]
