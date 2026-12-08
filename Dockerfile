# Node.js runtime. 26 is the current long-term support line (security updates until April 2029).
# Keep the CI workflow's node-version the same.
FROM node:26-alpine

WORKDIR /app

# Install only the packages the app needs to run (no dev tools)
COPY package*.json ./
RUN npm ci --omit=dev

# Application files. Every file the app needs must be listed here: the smoke check
# (scripts/smoke.js) reads this list, so a missing file fails the checks before a deploy.
COPY ws-server.js ./
COPY segmenter.js ./
COPY caption-queue.js ./
COPY corrections.js ./
COPY transcript-review.js ./
COPY follow-scroll.js ./
COPY captions.html ./
COPY client.html ./
COPY audience.html ./
COPY portal.html ./
COPY Logo.png ./

# The real .env is mounted by docker-compose.yml; this empty one keeps a plain `docker run` working
RUN touch .env

# docker-compose.yml publishes this port; Caddy on the server forwards the site to it
ENV PORT=3000
EXPOSE 3000

# Healthy = the phone page answers
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:' + process.env.PORT, (r) => process.exit(r.statusCode === 200 ? 0 : 1)).on('error', () => process.exit(1))"

CMD ["node", "ws-server.js"]
