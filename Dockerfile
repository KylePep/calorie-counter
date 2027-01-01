# --- Stage 1: PHP dependencies (needed by the Vite build for Ziggy) ---
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install --no-dev --no-interaction --no-scripts --no-autoloader --prefer-dist --ignore-platform-reqs
COPY . .
RUN composer dump-autoload --no-dev --optimize --classmap-authoritative

# --- Stage 2: build Vite assets ---
FROM node:20-slim AS assets
WORKDIR /app
COPY package.json package-lock.json ./
# package-lock.json was generated on Windows and only pins Rollup's Windows binary,
# so add the Linux one (same version as the locked rollup) explicitly.
RUN npm ci && npm install --no-save @rollup/rollup-linux-x64-gnu@4.22.0
COPY . .
COPY --from=vendor /app/vendor ./vendor
RUN npm run build

# --- Stage 3: runtime (PHP-FPM + nginx) ---
FROM serversideup/php:8.3-fpm-nginx

# serversideup's entrypoint runs these on start:
# migrate --force, storage:link, config:cache, route:cache, view:cache, event:cache
ENV AUTORUN_ENABLED=true \
    AUTORUN_LARAVEL_MIGRATION=true \
    PHP_OPCACHE_ENABLE=1 \
    LOG_CHANNEL=stderr

WORKDIR /var/www/html
COPY --chown=www-data:www-data . .
COPY --chown=www-data:www-data --from=vendor /app/vendor ./vendor
COPY --chown=www-data:www-data --from=assets /app/public/build ./public/build

# nginx in this image listens on 8080. Set PORT=8080 on Render.
EXPOSE 8080
