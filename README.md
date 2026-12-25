# Laravel PHP image

Reusable PHP 8.6.1 FPM on Alpine. The image includes PHP extensions for
PostgreSQL, Redis, multibyte strings (mbstring), images and ZIP archives, plus Supervisor and `su-exec`.
Applications supply their own web server configuration, entrypoint and source.
The space-separated `PHP_EXTENSIONS` build argument lists the bundled modules;
PhpRedis has separate version and checksum arguments.
PhpRedis is built from checksum-pinned source because PHP 8.6 no longer ships
PECL. To update it, change `PHPREDIS_VERSION` and `PHPREDIS_SHA256` together
at the top of the Dockerfile.

## Build locally

```sh
docker build -t laravel-php-image:8.6.1 .
docker run --rm laravel-php-image:8.6.1 php -v
```

Build this image before building Skrynya locally. Skrynya's Docker config
uses this tag by default. Use a builder with access to the Docker Engine
image store (the `docker` driver) for local builds. If CI or a separate
builder cannot see your local image, select a published image through
Skrynya's `PHP_IMAGE` environment variable.

## Update PhpRedis

Confirm the intended release tag on the official PhpRedis repository. Then
download that exact source archive and calculate its checksum:

```sh
version=6.4.0RC3  # Replace with the intended upstream release tag.
curl -fsSLo phpredis.tar.gz "https://codeload.github.com/phpredis/phpredis/tar.gz/refs/tags/${version}" &&
    shasum -a 256 phpredis.tar.gz
```

Set `PHPREDIS_VERSION` to the tag and `PHPREDIS_SHA256` to the first field
of the output. Do not update the checksum just to silence an unexpected
mismatch for the same release.

## GitHub Actions

The workflow builds and smoke-tests `linux/amd64` and `linux/arm64` on pushes,
pull requests and manual runs and uploads one image artifact per architecture.
After both checks pass, pushing the matching release tag (for example,
`v8.6.1`) or selecting **Publish** in a manual run on the default branch
rebuilds the checked revision using the build cache and publishes one
multi-platform tag to `ghcr.io/<owner>/<repository>:8.6.1`.
Ordinary branch pushes and pull requests do not publish. The workflow uses the
repository's `GITHUB_TOKEN` and does not push a `latest` tag.

For Skrynya, set `PHP_IMAGE` to the published image reference if you want to
use GHCR instead of a local build. To use a downloaded build artifact, extract
the GitHub artifact ZIP, then run:

```sh
docker load -i laravel-php-image-8.6.1-amd64.tar.gz
```

Use the `arm64` file instead on Apple Silicon or another ARM64 host.
