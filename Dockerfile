# Dockerfile - Lab 09 model answer: small, cache-friendly, non-root.
FROM node:24-alpine
WORKDIR /app

# Dependencies first: this layer is rebuilt only when the lock file changes.
COPY package.json package-lock.json ./
RUN npm ci --omit=dev

# Then the code, and build the pages inside the image.
COPY tools ./tools
COPY src ./src
RUN mkdir -p out && for f in src/*.md; do \
      node tools/build.js "$f" "out/$(basename "$f" .md).html"; \
    done

ENV PORT=3000
EXPOSE 3000
# Run as the unprivileged node user, not root.
USER node
CMD ["node", "tools/server.js"]
