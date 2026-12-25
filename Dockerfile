# syntax=docker/dockerfile:1

# Bundled PHP modules installed by install-php-extensions (space-separated).
ARG PHP_EXTENSIONS="pdo_pgsql intl mbstring bcmath gd zip pcntl opcache"

# When updating PhpRedis, update these together. The checksum is for:
# https://codeload.github.com/phpredis/phpredis/tar.gz/refs/tags/<version>
ARG PHPREDIS_VERSION=6.4.0RC3
ARG PHPREDIS_SHA256=8c55fc639a96da4459b72ae4eca2dc00fd8fb95fde327f82ade2350dc1173ca4

FROM mlocati/php-extension-installer:2 AS extension-installer

FROM php:8.6.1-fpm-alpine
COPY --from=extension-installer /usr/bin/install-php-extensions /usr/local/bin/
ARG PHP_EXTENSIONS
RUN set -efu; \
    apk add --no-cache curl supervisor su-exec tzdata; \
    set -- $PHP_EXTENSIONS; \
    if [ "$#" -gt 0 ]; then install-php-extensions "$@"; fi; \
    rm /usr/local/bin/install-php-extensions

# PHP 8.6 has no PECL. Keep this layer separate so a Redis update can
# reuse the compiled bundled PHP extensions above.
ARG PHPREDIS_VERSION
ARG PHPREDIS_SHA256
RUN set -eu; \
    if ! php -m | grep -Fxq redis; then \
        apk add --no-cache --virtual .skrynya-redis-build $PHPIZE_DEPS; \
        mkdir /tmp/skrynya-redis; \
        curl -fsSL --retry 3 "https://codeload.github.com/phpredis/phpredis/tar.gz/refs/tags/${PHPREDIS_VERSION}" -o /tmp/skrynya-redis.tar.gz; \
        printf '%s  %s\n' "$PHPREDIS_SHA256" /tmp/skrynya-redis.tar.gz | sha256sum -c -; \
        tar -xzf /tmp/skrynya-redis.tar.gz -C /tmp/skrynya-redis --strip-components=1; \
        (cd /tmp/skrynya-redis && phpize && ./configure --enable-redis && make -j"$(nproc)" && make install); \
        docker-php-ext-enable redis; \
        apk del .skrynya-redis-build; \
        rm -rf /tmp/skrynya-redis /tmp/skrynya-redis.tar.gz; \
    fi; \
    test "$(php -r 'echo phpversion("redis");')" = "$PHPREDIS_VERSION"

WORKDIR /app
