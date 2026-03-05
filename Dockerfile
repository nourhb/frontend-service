# DevSecOps PaaS test app - minimal Node image for pipeline validation
FROM node:20-alpine

WORKDIR /app

COPY package.json package-lock.json* ./
RUN npm ci --omit=dev 2>/dev/null || npm install --omit=dev

COPY app.js ./

EXPOSE 3000
ENV NODE_ENV=production
USER node
CMD ["node", "app.js"]
