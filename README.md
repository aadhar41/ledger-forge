# Ledger Forge

[![CI](https://github.com/aadhar41/ledger-forge/actions/workflows/ci.yml/badge.svg)](https://github.com/aadhar41/ledger-forge/actions/workflows/ci.yml)
[![PHP](https://img.shields.io/badge/PHP-8.3%2B-777BB4?logo=php)](https://www.php.net/)
[![Laravel](https://img.shields.io/badge/Laravel-13-FF2D20?logo=laravel)](https://laravel.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

An early-stage monorepo for building a multi-tenant society accounting platform, with planned document Q&A and service integrations.

## Overview

Ledger Forge is a learning and portfolio project to build a society-management and accounting system from scratch, using synthetic data only. The roadmap describes a future multi-tenant ledger, maintenance billing, bylaw Q&A, and supporting services.

**Current state:** `apps/erp` is a Laravel 13 starter application with its initial migrations and example tests. The repository also contains a development Docker Compose scaffold for PHP-FPM, Nginx, PostgreSQL with pgvector, and Redis. The accounting domain, multi-tenancy, and admin product are not implemented yet. Filament, the Python RAG service, and the Go gateway are planned roadmap work, not current features.

## Tech Stack

### Present in the repository

- PHP 8.3+ and Laravel 13 for the ERP application.
- Vite 8 and Tailwind CSS 4 for frontend asset builds.
- Docker Compose, Nginx, PostgreSQL 17 with pgvector, and Redis in the development scaffold.
- PHPUnit for the current Laravel test suite.

### Planned

- Filament administration and society-level accounting workflows.
- Python FastAPI service for retrieval-augmented generation (RAG).
- Go gateway/worker and related performance experiments.

## Prerequisites

For local Laravel development, install PHP 8.3+, Composer 2, and Node.js 22 with npm. Docker with the Compose plugin is required to run the repository's PostgreSQL/pgvector and Redis development services.

## Installation and Local Usage

The Laravel app can run locally with SQLite:

```bash
cd apps/erp
composer install
cp .env.example .env
touch database/database.sqlite
php artisan key:generate
php artisan migrate --seed
npm install --ignore-scripts
npm run build
php artisan serve
```

In Windows PowerShell, replace the environment copy and SQLite file commands with:

```powershell
Copy-Item .env.example .env
New-Item -ItemType File -Path database/database.sqlite -Force
```

Open `http://127.0.0.1:8000`. To use the Vite development server instead of the production asset build, run `npm run dev` in a second terminal from `apps/erp`.

### Docker development services

The root `compose.yml` configures the app, Nginx, PostgreSQL/pgvector, and Redis for local development. It contains development-only database credentials; do not use them outside a local environment. Run these commands from the repository root.

1. Create `apps/erp/.env` from `apps/erp/.env.example`.
2. Build the app image, install PHP dependencies, and generate an application key:

   ```bash
   docker compose build app
   docker compose run --rm --no-deps app composer install --no-interaction
   docker compose run --rm --no-deps app php artisan key:generate
   ```

3. Install and build frontend assets on the host:

   ```bash
   npm --prefix apps/erp install --ignore-scripts
   npm --prefix apps/erp run build
   ```

4. Start the services, then migrate the database:

   ```bash
   docker compose up -d --build --wait
   docker compose exec app php artisan migrate --seed
   ```

The site is served at `http://localhost:8080`. `make up`, `make down`, `make sh`, and `make test` are convenience targets defined in the root [Makefile](Makefile); `make test` requires the Compose app service to be running.

## Configuration

Use [`apps/erp/.env.example`](apps/erp/.env.example) as the reference for Laravel configuration. Copy it to `apps/erp/.env` for local work; never commit real environment files, credentials, or production secrets.

| Variables | Required | Purpose |
| --- | --- | --- |
| `APP_NAME`, `APP_ENV`, `APP_KEY`, `APP_DEBUG`, `APP_URL` | `APP_KEY` must be generated; set `APP_URL` for the environment | Application identity, encryption, environment, debug mode, and base URL. |
| `DB_CONNECTION`, `DB_URL`, `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD` | Required by the chosen database connection | Database driver and connection settings. The sample defaults to SQLite; Compose supplies PostgreSQL connection settings to its containers. |
| `SESSION_DRIVER`, `SESSION_LIFETIME`, `SESSION_ENCRYPT`, `SESSION_PATH`, `SESSION_DOMAIN` | No | Session storage and cookie behavior. |
| `CACHE_STORE`, `QUEUE_CONNECTION`, `BROADCAST_CONNECTION`, `FILESYSTEM_DISK` | No | Cache, queue, broadcasting, and filesystem drivers. |
| `REDIS_CLIENT`, `REDIS_HOST`, `REDIS_PASSWORD`, `REDIS_PORT`, `MEMCACHED_HOST` | No | Optional cache/queue service connection settings. |
| `MAIL_MAILER`, `MAIL_SCHEME`, `MAIL_HOST`, `MAIL_PORT`, `MAIL_USERNAME`, `MAIL_PASSWORD`, `MAIL_FROM_ADDRESS`, `MAIL_FROM_NAME` | No | Mail transport and sender configuration. |
| `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_DEFAULT_REGION`, `AWS_BUCKET`, `AWS_USE_PATH_STYLE_ENDPOINT` | No | Optional AWS storage configuration. |
| `VITE_APP_NAME` | No | Application name exposed to the Vite frontend. |
| `APP_LOCALE`, `APP_FALLBACK_LOCALE`, `APP_FAKER_LOCALE`, `BCRYPT_ROUNDS`, `LOG_CHANNEL`, `LOG_STACK`, `LOG_DEPRECATIONS_CHANNEL`, `LOG_LEVEL`, `APP_MAINTENANCE_DRIVER` | No | Locale, hashing, logging, and maintenance-mode settings. |

## Project Structure

```text
apps/erp/             Laravel 13 application
  app/                Application classes
  database/           Migrations, factories, seeders, and local SQLite file
  resources/           Blade views, CSS, and JavaScript
  routes/              Web and console routes
  tests/               PHPUnit tests
docs/PLAN.md           42-day roadmap; includes future service plans
infra/nginx/           Nginx development configuration
scripts/               Project workflow helpers
.github/               Pull-request template and CI workflow
compose.yml            Local development service definitions
Makefile               Docker Compose convenience commands
```

Python, Go, and other future service directories will be added when those roadmap milestones are implemented.

## Tests and Checks

From `apps/erp`, run:

```bash
composer test
vendor/bin/pint --test
npm run build
```

`composer test` runs the Laravel PHPUnit suite. The current suite is starter-level; the project plan calls for adding domain-specific tests as features are implemented. Frontend dependencies must be installed before running the build.

## Roadmap

The detailed milestones and implementation plan are in [`docs/PLAN.md`](docs/PLAN.md). The high-level progression is:

1. Establish the Laravel/PostgreSQL development foundation and implement accounting features.
2. Build the Python/FastAPI RAG service and integrate it with the Laravel app.
3. Explore a Go gateway/worker, Redis queues, and performance benchmarks.

Treat roadmap items as proposed work until the corresponding code and tests exist.

## Contributing and License

Read [`CONTRIBUTING.md`](CONTRIBUTING.md) before submitting changes and follow the expectations in [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md). See [`SECURITY.md`](SECURITY.md) for private vulnerability reporting.

Ledger Forge is licensed under the [MIT License](LICENSE).
