# 42-Day Execution Guide: Senior Laravel, Applied AI and Go

*Prepared for GitHub `aadhar41` · Day 1 = Mon 7 Dec 2026 · Day 42 = Sun 17 Jan 2027 · 3 sprints × 14 days*

## 0. Plan at a glance

You will build **LedgerForge**, a public, sanitized, multi-tenant society-accounting SaaS. Rebuild the domain from scratch (societies, members, chart of accounts, double-entry vouchers, maintenance billing, bylaw Q&A) and do **not** copy any client or employer ERP code. A clean public repo is the proof artifact recruiters can actually open.

| Sprint | Days | Calendar | Outcome |
| --- | --- | --- | --- |
| 1 | 1–14 | 7–20 Dec | Laravel 13 + Filament 5 + Pest 4 + PostgreSQL/pgvector + Docker Compose |
| 2 | 15–28 | 21 Dec–3 Jan | Python FastAPI RAG service (ingest, hybrid retrieval, structured answers, SSE) wired into Laravel |
| 3 | 29–42 | 4–17 Jan | Go + Laravel Go gateway/worker, Redis queues, Reverb realtime, throughput/memory benchmarks vs PHP |

**Rhythm.** Weekdays (1.5–2 h) carry 3 tasks. Weekend days (3–4 h: Days 6, 7, 13, 14, 20, 21, 27, 28, 34, 35, 41, 42) carry 4 tasks. Days 14, 28 and 42 are proof-and-buffer days: finish slipped work first, then ship docs. **Day 0** (Sun 6 Dec, about 45 min) is the GitHub setup in section 1.

**Stack decisions (checked against current docs, Dec 2026)**

- Laravel 13 needs PHP 8.3+, ships a first-party AI SDK and native pgvector query helpers. I pin **PHP 8.4** images because Filament 5 / Livewire 4 projects in the wild require it.
- **Filament 5**, **Pest 4** (browser + mutation testing), PostgreSQL 17 via the `pgvector/pgvector:pg17` image (stock `postgres:17` has no `vector` extension).
- **Laravel Go** is real and new: install the Laravel CLI with `curl -fsSL https://laravel.com/install.sh | sh`, then `laravel new gateway --go`. It sits on Go's `net/http`, with models, validation, queues, broadcasting via Reverb and a `db.Vector` type. Docs: https://laravel.com/go/docs. It is days old, so every Go-framework day has a **Docs check** line and a fallback; where the docs disagree with this guide, the docs win.
- Snippet names such as `whereVectorSimilarTo` and `Schema::ensureVectorExtensionExists()` come from the Laravel 13 docs as I last saw them; confirm on first use.

## 1. GitHub tracking architecture (Day 0)

### 1.1 Monorepo or multi-repo? One monorepo: `aadhar41/ledger-forge`

Issue numbers, milestones and the project board are per-repo, so a monorepo gives you one board, and Issue #N = Day N. One `compose.yml` can run Laravel + Python + Go together, and cross-service changes (Laravel client + FastAPI endpoint) land in one atomic PR. Multi-repo pays off with separate teams and release cadences; for a solo 42-day run it is pure overhead. Use path-filtered CI so each service only runs its own pipeline. On Day 42 you may export showcase repos with `git subtree split --prefix=services/rag-api -b export/rag-api` and push each to its own repo, keeping the monorepo as source of truth.

```text
ledger-forge/
├─ apps/erp/               # Laravel 13 + Filament 5 + Pest 4        (Sprint 1)
├─ services/rag-api/       # Python 3.12 FastAPI RAG service         (Sprint 2)
├─ services/gateway/       # Laravel Go gateway + queue worker       (Sprint 3)
├─ services/gateway-std/   # plain net/http baseline for benchmarks  (Sprint 3)
├─ tools/voucher-lint/     # Go CLI learning project                 (Sprint 3)
├─ infra/                  # nginx, k6 scripts, compose overrides
├─ bench/                  # benchmark harness + raw results
├─ docs/                   # PLAN.md, adr/, diagrams/
├─ scripts/                # day.sh, create-issues.sh
├─ .github/                # workflows/, pull_request_template.md
├─ compose.yml  compose.prod.yml  Makefile
```

### 1.2 Conventions

- **Branches:** `day-NN-short-slug`, cut from `main`. One day = one branch = one issue = one PR.
- **Commits:** Conventional Commits (`feat(erp):`, `test(erp):`, `ci:`, `docs:`). In TDD days the first commit is the failing test.
- **PRs:** title `Day 03: Pest 4 foundations`, body starts `Closes #3`. **Squash-merge** so `main` has exactly one commit per day; delete the branch after merge.
- **Create all 42 issues before opening any PR** (issues and PRs share one number sequence). Then Day N is always Issue #N.
- **Protected `main`** from Day 2: PRs only, CI required, linear history.
- **Slippage rule:** never stretch a day. Move unfinished checkboxes to the next issue with the `carry-over` label and recover on buffer days 14/28/42.
- **Tags/releases:** `sprint-1`, `sprint-2`, `sprint-3`; releases `v0.1.0`, `v0.2.0`, `v1.0.0`.

### 1.3 Bootstrap commands (copy-paste)

**A. Auth and repo**

```bash
gh auth login
gh auth refresh -s project,workflow
gh repo create aadhar41/ledger-forge --public --clone --add-readme --license mit --description 'Multi-tenant society accounting SaaS: Laravel 13 + Filament 5, Python RAG, Go gateway'
cd ledger-forge
mkdir -p apps services tools infra bench scripts docs/adr docs/diagrams .github/workflows
```

**B. Labels**

```bash
while IFS='|' read -r name color desc; do
  gh label create "$name" --color "$color" --description "$desc" --force
done <<'EOF'
type:feature|1D76DB|New capability
type:test|0E8A16|Tests and quality gates
type:infra|5319E7|Docker, CI, deployment
type:docs|C5DEF5|README, ADR, diagrams
type:spike|FBCA04|Time-boxed learning
type:perf|D93F0B|Benchmarks and tuning
area:laravel|F05138|Laravel / PHP
area:filament|F59E0B|Filament admin
area:postgres|336791|PostgreSQL / pgvector
area:docker|0DB7ED|Docker / Compose
area:ci|6E7781|GitHub Actions
area:python|3776AB|Python / FastAPI
area:rag|8250DF|Retrieval and LLM
area:go|00ADD8|Go / Laravel Go
area:redis|DC382D|Redis / queues
area:realtime|EC4899|Reverb / WebSockets / SSE
proof:cv|0052CC|Feeds a CV bullet
weekend|BFD4F2|3-4 hour day
buffer|EEEEEE|Recovery / proof day
carry-over|E99695|Slipped from a previous day
EOF
```

**C. Milestones**

```bash
R=aadhar41/ledger-forge
gh api repos/$R/milestones -f title='Sprint 1' -f due_on='2026-12-20T23:59:59Z' -f description='Days 1-14: Pest, Filament, pgvector, Compose'
gh api repos/$R/milestones -f title='Sprint 2' -f due_on='2027-01-03T23:59:59Z' -f description='Days 15-28: Python FastAPI RAG + Laravel integration'
gh api repos/$R/milestones -f title='Sprint 3' -f due_on='2027-01-17T23:59:59Z' -f description='Days 29-42: Go and Laravel Go gateway, Redis, Reverb, benchmarks'
```

**D. Project board (Projects v2)**

```bash
gh project create --owner aadhar41 --title 'ledger-forge 42-day plan'
gh project list --owner aadhar41            # note the number, e.g. 7
gh project link 7 --owner aadhar41 --repo aadhar41/ledger-forge
gh project field-create 7 --owner aadhar41 --name Day --data-type NUMBER
gh project field-create 7 --owner aadhar41 --name Hours --data-type NUMBER
```

Then two minutes in the web UI (the built-in Status field cannot be edited from the CLI): **Settings → Status** and set the columns to `Backlog → Today → In Progress → In Review → Done`. Create views: *Board* (grouped by Status), *Sprint table* (grouped by Milestone, show Day and Hours), *Roadmap* by milestone. Enable the built-in workflows *Auto-add to project*, *Item closed → Done* and *Pull request merged → Done*. Habit: drag the day's card to **Today** every morning, **In Review** when the PR opens.

**E. PR template**

```bash
cat > .github/pull_request_template.md <<'EOF'
Closes #

## What shipped
-

## How to verify
-

## Definition of Done
- [ ] CI green
- [ ] Tests cover the new behaviour
- [ ] README or ADR updated if the design changed
- [ ] Hours logged on the project card; leftovers labelled carry-over
EOF
git add -A && git commit -m 'chore: tracking scaffolding' && git push
```

**F. Helper functions** (`scripts/day.sh`, load with `. scripts/day.sh`)

```bash
day_start() { git switch main && git pull --ff-only && git switch -c "$(printf 'day-%02d-%s' "$1" "$2")"; }   # day_start 3 pest4-foundations
day_ship()  { git push -u origin HEAD && gh pr create --title "Day $(printf '%02d' "$1"): $3" --body "Closes #$1" --milestone "$2"; }   # day_ship 3 'Sprint 1' 'Pest 4 foundations'
day_merge() { gh pr merge --squash --delete-branch && git switch main && git pull --ff-only; }
```

**G. Batch-create all 42 issues.** Export this document as Markdown to `docs/PLAN.md`. Every day below uses the heading `#### Day NN | Branch: ...` and an `**Issue:**` line holding the title and labels, so a script can split the file. Check the split before creating anything: `ls .issues | wc -l` must print 42.

```bash
#!/usr/bin/env bash
# scripts/create-issues.sh  (run once, from the repo root)
set -euo pipefail
R=aadhar41/ledger-forge; P='ledger-forge 42-day plan'
mkdir -p .issues && rm -f .issues/*
awk '/^#### Day [0-9]+/ {out=sprintf(".issues/day-%02d.md",$3); print > out; next} /^(#|##|###) / {out=""} out {print >> out}' docs/PLAN.md
for f in .issues/day-*.md; do
  n=$((10#$(basename "$f" .md | cut -d- -f2)))
  title=$(awk -F'`' '/^[*][*]Issue:/ {print $2; exit}' "$f")
  labels=$(awk -F'`' '/^[*][*]Issue:/ {print $4; exit}' "$f")
  if (( n <= 14 )); then ms='Sprint 1'; elif (( n <= 28 )); then ms='Sprint 2'; else ms='Sprint 3'; fi
  case $n in 6|7|13|14|20|21|27|28|34|35|41|42) labels+=',weekend';; esac
  tail -n +2 "$f" > "$f.body"
  gh issue create --repo $R --title "$title" --body-file "$f.body" --milestone "$ms" --label "$labels" --project "$P"
  sleep 1
done
```

If the export changes heading levels, adjust the awk pattern; the rest stays the same.

**H. Protect `main` (run at the end of Day 2, once the `erp` check exists)**

```bash
gh api -X PUT repos/$R/branches/main/protection -F 'required_status_checks[strict]=true' -f 'required_status_checks[contexts][]=erp' -F enforce_admins=false -F required_pull_request_reviews=null -F restrictions=null -F required_linear_history=true
```

The context name must equal the workflow job name. If the API rejects it, set the same rule under *Settings → Rules → Rulesets*.

**I. Closing a sprint**

```bash
gh api -X PATCH repos/$R/milestones/1 -f state=closed      # 2 for Sprint 2, 3 for Sprint 3
git switch main && git pull && git tag -a sprint-1 -m 'Sprint 1: job-readiness upgrade' && git push --tags
gh release create v0.1.0 --generate-notes --title 'Sprint 1: Laravel 13, Filament 5, Pest 4, pgvector'
```

## 2. Sprint 1 (Days 1–14): Immediate job-readiness upgrade

**Goal:** a multi-tenant double-entry ERP core with a test pyramid you can defend in an interview (unit, feature, architecture, mutation, browser), a Filament 5 admin panel with per-society tenancy, pgvector wired in behind an interface, and a one-command Compose stack.

**Key decision (ADR-001):** shared database + `society_id` on every tenant table, enforced by a global scope, Filament tenancy and composite indexes. Database-per-tenant (e.g. stancl/tenancy) buys isolation but costs migrations, pooling and ops; you will add Postgres Row-Level Security in Sprint 2 as the second line of defence.

#### Day 01 | Branch: day-01-compose-postgres-pgvector

**Issue:** `[D01] Compose baseline: Laravel 13 + Nginx + PostgreSQL 17 (pgvector) + Redis` · **Labels:** `area:docker,type:infra`

- [ ] Scaffold `apps/erp` with `composer create-project laravel/laravel apps/erp '^13.0'`; commit the untouched skeleton on its own
- [ ] Multi-stage `apps/erp/Dockerfile` (php:8.4-fpm-alpine with `pdo_pgsql`, `redis`, `intl`, `bcmath`, `pcntl`, `opcache`) and `infra/nginx/default.conf`
- [ ] `compose.yml` with `app`, `nginx`, `pgvector/pgvector:pg17`, `redis:7-alpine`; healthchecks, named volumes, `depends_on: condition: service_healthy`
- [ ] `Makefile` targets: `up`, `down`, `sh`, `test`, `fresh`

**Concepts and commands:** `docker compose up -d --build`, `docker compose exec app php artisan migrate`; bind-mount in dev, `COPY` in prod; keep secrets out of images.

**DoD:** from a fresh clone `make up` works; `curl -f localhost:8080/up` returns 200; `docker compose ps` shows every service healthy; skeleton and Docker changes are separate commits.

#### Day 02 | Branch: day-02-pgvector-extension-ci

**Issue:** `[D02] Move to PostgreSQL, enable pgvector, add GitHub Actions CI` · **Labels:** `area:postgres,area:ci`

- [ ] Set `DB_CONNECTION=pgsql`; migration calling `Schema::ensureVectorExtensionExists()` (fallback: `DB::statement('CREATE EXTENSION IF NOT EXISTS vector')`)
- [ ] Prove it in `tinker`: temp table with `$table->vector('embedding', dimensions: 3)->index()`, insert 3 rows, order by `embedding <=> ?`, confirm the order by hand
- [ ] `.github/workflows/erp.yml` (job name `erp`): service container `pgvector/pgvector:pg17`, `shivammathur/setup-php` 8.4, composer cache, `php artisan test`; trigger on `apps/erp/**`
- [ ] Run section 1.3 step H to protect `main`

**Concepts and commands:** operators `<->` (L2), `<=>` (cosine), `<#>` (inner product); HNSW (no training step, better recall/latency, slower build) vs IVFFlat; `psql -c '\dx'`.

**DoD:** CI green on the PR; `\dx` lists `vector`; branch protection visible; Day 1 and Day 2 squash-merged.

#### Day 03 | Branch: day-03-pest4-foundations

**Issue:** `[D03] Pest 4 foundation: arch tests, parallel runs, coverage gate, Pint, Larastan` · **Labels:** `area:laravel,type:test`

- [ ] `composer require pestphp/pest pestphp/pest-plugin-laravel --dev -W && ./vendor/bin/pest --init`; in `tests/Pest.php` use `pest()->extend(TestCase::class)->use(RefreshDatabase::class)->in('Feature')`
- [ ] `tests/Arch/ArchTest.php`: `arch()->preset()->laravel()`, `arch('no debug')->expect(['dd','dump','ray'])->not->toBeUsed()`, `arch('strict')->expect('App')->toUseStrictTypes()`
- [ ] Pint (`pint --test`) and Larastan level 6 (`composer require larastan/larastan --dev`)
- [ ] `composer qa` script = pint + phpstan + `pest --parallel --coverage --min=80`; CI runs it with `pcov`

**Concepts and commands:** datasets, higher-order expectations, `pest --compact`, `pest --type-coverage --min=90`, `--parallel` needs a DB per process (Laravel handles this with suffixed test DBs).

**DoD:** `composer qa` green locally and in CI; you pushed one deliberately broken arch rule, saw CI fail, then reverted it.

#### Day 04 | Branch: day-04-tenancy-core-tdd

**Issue:** `[D04] Multi-tenant core (single DB, society_id) built test-first` · **Labels:** `area:laravel,type:feature`

- [ ] Failing Pest tests first: a user in Society A can never read Society B rows, including via `find()`, relations and raw ids
- [ ] Migrations and models: `societies`, `society_user` pivot with a `SocietyRole` enum (admin, treasurer, member)
- [ ] `BelongsToSociety` trait: `#[ScopedBy]` global scope + `creating` hook that sets `society_id`; a `SocietyContext` bound in the container
- [ ] Every tenant table gets a NOT NULL FK `society_id` and composite indexes beginning with `society_id`

**Concepts and commands:** global scopes, `Context` facade, `withoutGlobalScopes()` as the negative test; ADR-001 (why shared schema).

**DoD:** isolation tests green, including the unscoped escape hatch; an arch test asserts all tenant models use the trait (ignoring `Society`, `User`); ADR-001 committed.

#### Day 05 | Branch: day-05-double-entry-ledger-tdd

**Issue:** `[D05] Double-entry ledger: accounts, vouchers, posting action` · **Labels:** `area:laravel,type:feature,type:test`

- [ ] Migrations: `accounts` (type enum, code unique per society), `vouchers`, `voucher_lines` with `debit`/`credit` as `bigInteger` paise (money is integer minor units, never floats)
- [ ] `PostVoucher` action: `DB::transaction`, asserts sum(debit) = sum(credit), sets `posted_at`; posted vouchers are immutable and corrected by a reversal voucher
- [ ] Pest datasets: balanced, unbalanced, empty, single-sided, large amounts, many lines
- [ ] DB guard: `CHECK (debit >= 0 AND credit >= 0 AND NOT (debit > 0 AND credit > 0))`

**Concepts and commands:** Action classes, `lockForUpdate`, optional stretch: deferred `CONSTRAINT TRIGGER` that checks balance at commit.

**DoD:** rules enforced both in PHP and in the database (a raw-SQL insert violating the CHECK fails in a test); 100% line coverage on `PostVoucher`.

#### Day 06 | Branch: day-06-billing-jobs-mutation-testing

**Issue:** `[D06] Monthly maintenance billing on Redis queues + mutation testing` · **Labels:** `area:redis,type:test,type:feature`

- [ ] `invoices` table and `GenerateMaintenanceInvoices` job, chunked per society, idempotent on `society_id + period`
- [ ] Redis queue config; add `queue` and `scheduler` containers to Compose; `monthlyOn(1)` schedule entry
- [ ] Pest: `Queue::fake()`, `Bus::assertBatched`, duplicate-dispatch test, `$this->travelTo()` for period boundaries
- [ ] Mutation testing: `mutates(PostVoucher::class)` then `pest --mutate --min=80`; kill surviving mutants by adding tests

**Concepts and commands:** `ShouldBeUnique`, `Bus::batch`, `$tries`/`$backoff`, `failed_jobs`, `WithoutOverlapping`.

**DoD:** running billing twice for one period creates zero duplicate invoices; mutation score of 80% or more pasted into the PR.

#### Day 07 | Branch: day-07-pgvector-in-laravel

**Issue:** `[D07] Semantic search with pgvector inside Laravel (embedder contract + HNSW)` · **Labels:** `area:postgres,area:laravel,type:feature`

- [ ] `EmbedderContract` with `FakeEmbedder` (deterministic hash to vector) and an API-backed implementation (Laravel AI SDK or HTTP), bound by env
- [ ] `accounts.embedding vector(1536)` (nullable) with an HNSW index (`vector_cosine_ops`); observer dispatches `EmbedAccount` on create/update
- [ ] `AccountSearch` query using `whereVectorSimilarTo('embedding', $text, minSimilarity: 0.4)` scoped to the current society; raw `ORDER BY embedding <=> ?` fallback
- [ ] Pest tests with `FakeEmbedder` (similar names rank first, other tenants never leak); seed 20k rows with a factory and capture `EXPLAIN ANALYZE`

**Concepts and commands:** `CREATE INDEX ... USING hnsw (embedding vector_cosine_ops) WITH (m = 16, ef_construction = 64)`, `SET hnsw.ef_search = 40`, changing embedding model means re-embedding everything, `halfvec` to halve storage.

**DoD:** no test touches the network; ADR-003 includes the `EXPLAIN ANALYZE` showing the HNSW index scan and a note on the recall/latency trade-off of `ef_search`.

#### Day 08 | Branch: day-08-filament-panel-tenancy

**Issue:** `[D08] Filament 5 panel with Society tenancy + Account resource` · **Labels:** `area:filament,type:feature`

- [ ] `composer require filament/filament:'^5.0' -W && php artisan filament:install --panels`; in the panel provider add `->tenant(Society::class)` and `->tenantMenu()`
- [ ] Implement `FilamentUser` + `HasTenants` on `User` (`getTenants()`, `canAccessTenant()`)
- [ ] `AccountResource` (searchable table, type filter, form with enum `Select`) automatically scoped to the tenant through the ownership relationship
- [ ] Pest + Livewire tests: `actingAs($user)`, `Filament::setTenant($society)`, `livewire(ListAccounts::class)->assertCanSeeTableRecords($own)->assertCanNotSeeTableRecords($foreign)`

**Concepts and commands:** `php artisan make:filament-resource Account --generate`, Filament tenant ownership relationship naming, Livewire 4 component lifecycle, `php artisan filament:assets` in the Docker build.

**DoD:** a user in two societies can switch tenants; hitting another society's record URL directly returns 404/403 (tested); nothing in the resource bypasses the global scope.

#### Day 09 | Branch: day-09-filament-voucher-resource

**Issue:** `[D09] Voucher resource: Repeater lines, live totals, balance validation` · **Labels:** `area:filament,type:feature`

- [ ] Form: header fields + `Repeater` of lines (account `Select` limited to the tenant, rupee input converted to paise with `formatStateUsing` / `dehydrateStateUsing`)
- [ ] Live debit/credit totals (`->live(onBlur: true)`) with an imbalance badge; creation goes through `PostVoucher` in `handleRecordCreation()`
- [ ] Table: status badge, posted filter, a `reverse` row action (confirmation modal) that creates a reversal voucher
- [ ] Livewire tests: `fillForm`, `assertHasFormErrors(['lines'])` for an unbalanced voucher, success path asserts DB rows

**Concepts and commands:** `Get`/`Set` closures, `Notification::make()`, cross-field validation rules, never trusting client totals.

**DoD:** unbalanced vouchers are rejected in the UI and by the action; posted vouchers expose no edit action; a short screen recording is attached to the PR.

#### Day 10 | Branch: day-10-authorization-policies

**Issue:** `[D10] Role-based authorization with policies and a permission-matrix test` · **Labels:** `area:laravel,area:filament,type:test`

- [ ] `VoucherPolicy`, `AccountPolicy`, `InvoicePolicy`: admin everything, treasurer posts and reverses, member read-only own-society data
- [ ] Filament resources and navigation respect the policies (hide, do not just disable)
- [ ] Pest dataset matrix `[role, ability, expected]` with at least 24 rows driven from one table
- [ ] Audit trail: an observer (or `spatie/laravel-activitylog`) records who posted or reversed what

**Concepts and commands:** `Gate::policy`, `->can()`, datasets with `with()`, why a blanket `Gate::before` super-admin is a tenant-leak risk.

**DoD:** matrix test green; an arch test asserts every tenant model has a matching `*Policy`; audit rows appear for post and reverse.

#### Day 11 | Branch: day-11-dashboard-caching-perf

**Issue:** `[D11] Dashboard widgets, Redis caching, N+1 guard and query budgets` · **Labels:** `area:filament,area:redis,type:perf`

- [ ] Widgets: `StatsOverview` (outstanding dues, collection %, cash balance) and a trial-balance table from one grouped SQL query
- [ ] Cache keyed `society:{id}:tb:{period}` with `Cache::flexible()`; invalidate from a `VoucherPosted` event listener
- [ ] `Model::preventLazyLoading(! app()->isProduction())`; a Pest test using `DB::listen` asserts the dashboard stays within a query budget (8)
- [ ] Seeder for 50k voucher lines; `EXPLAIN (ANALYZE, BUFFERS)` before and after adding the right composite or covering index

**Concepts and commands:** `pg_stat_statements`, covering indexes (`INCLUDE`), cache stampede protection, dev-only Telescope or Debugbar.

**DoD:** dashboard under 200 ms locally on the seeded data; query-budget test green; before/after plans pasted in the PR.

#### Day 12 | Branch: day-12-pest-browser-e2e

**Issue:** `[D12] Pest 4 browser tests (Playwright) for critical Filament flows + CI job` · **Labels:** `area:ci,type:test`

- [ ] `composer require pestphp/pest-plugin-browser --dev && npm install playwright@latest && npx playwright install --with-deps chromium`
- [ ] Browser test: log in, switch society, create a balanced voucher, see it in the table (`visit('/admin')->assertSee(...)`, `->screenshot()`)
- [ ] Smoke test over the main pages with `assertNoJavaScriptErrors()` and `assertNoConsoleLogs()`
- [ ] CI job `e2e` after `erp`; upload screenshots as an artifact when it fails

**Concepts and commands:** database state in browser tests, parallel browser runs, caching Playwright browsers in Actions.

**DoD:** e2e finishes under 3 minutes in CI; five consecutive green runs (no flakes); you forced one failure to confirm artifacts upload.

#### Day 13 | Branch: day-13-compose-production-grade

**Issue:** `[D13] Production-grade multi-container Compose: Horizon, scheduler, healthchecks` · **Labels:** `area:docker,type:infra`

- [ ] Dockerfile targets `dev` and `prod` (opcache + preload, `composer install --no-dev -o`, non-root user, build args for versions)
- [ ] `compose.yml` + `compose.prod.yml`: `app`, `nginx`, `horizon`, `scheduler` (`schedule:work`), `postgres`, `redis`, `mailpit`; resource limits and `profiles` for optional services
- [ ] Healthchecks for each service (`/up`, `pg_isready`, `redis-cli ping`, `horizon:status`) and `docker compose up --wait`
- [ ] `make demo`: migrate and seed 2 societies, 3 users, 3 months of vouchers; scan the image with Trivy

**Concepts and commands:** `docker compose config`, `docker compose watch`, `.dockerignore`, `dive` to inspect layers, secrets via `*_FILE` env vars.

**DoD:** `docker compose -f compose.yml -f compose.prod.yml up --wait` is healthy in under 90 s; prod image under 250 MB; no CRITICAL findings from Trivy.

#### Day 14 | Branch: day-14-sprint1-proof-release

**Issue:** `[D14] Sprint 1 proof: README, ADRs, diagram, release v0.1.0` · **Labels:** `type:docs,proof:cv,buffer`

- [ ] Finish anything carried over from Days 1–13 (buffer first)
- [ ] README: 3-command quickstart, architecture, testing strategy, screenshots/GIF, CI and coverage badges
- [ ] Polish ADR-001 to ADR-003; generate and commit the diagram (prompt below) to `docs/diagrams/sprint1.mmd`
- [ ] Close milestone, tag `sprint-1`, publish release `v0.1.0` (section 1.3 step I); add the CV bullets and pin the repo on your profile

**DoD:** a clean clone in `/tmp` runs the demo from the README in under 10 minutes; milestone closed; release published.

### Sprint 1 proof artifacts

**README task.** Sections: What it is, Quickstart (`make up && make demo`), Architecture (diagram), Multi-tenancy model, Testing pyramid (unit, feature, arch, mutation, browser, with numbers), Decisions (links to ADRs), Roadmap (Sprints 2–3).

**Architecture diagram prompt** (paste into Claude, commit the Mermaid it returns):

> Draw a Mermaid container diagram named LedgerForge Sprint 1. Containers: Browser (Filament 5 / Livewire 4), Nginx, PHP-FPM app (Laravel 13: Actions, Policies, BelongsToSociety global scope), Horizon worker, Scheduler, PostgreSQL 17 + pgvector (societies, accounts, vouchers, voucher\_lines, invoices; HNSW index on accounts.embedding), Redis (cache, queues). Label each arrow with its protocol, mark the tenant boundary (society\_id) and add a second small flowchart for CI: PR → Pint → Larastan → Pest parallel → mutation → browser e2e → squash merge. Return valid Mermaid only.

**Resume bullets** (replace the brackets with your measured numbers):

- Re-architected a multi-tenant double-entry accounting SaaS (Laravel 13, PostgreSQL 17) with society-scoped global scopes, composite tenant indexes and database CHECK constraints that make unbalanced ledgers impossible.
- Built a Pest 4 quality gate of \[N\] tests (architecture rules, mutation testing at \[X\]% MSI, Playwright e2e) running in parallel on GitHub Actions in \[M\] minutes.
- Delivered a Filament 5 admin with per-tenant isolation, policy-based RBAC verified by a permission-matrix suite, and Redis-cached dashboards that load in \[B\] ms on 50k ledger lines (down from \[A\] ms).
- Added pgvector semantic search (HNSW, cosine) behind an embedder interface with deterministic test doubles, so CI needs no external API.
- Containerised the stack (multi-stage images under 250 MB, Horizon, scheduler, healthchecks) so a new developer is running in one command.

## 3. Sprint 2 (Days 15–28): Applied AI backend (Python + FastAPI + RAG)

**Goal:** a production-shaped bylaw/minutes Q&A service. Laravel owns users, tenants and uploads; FastAPI owns ingestion, retrieval and generation. Documents are uploaded in Filament, ingested asynchronously, and questions stream back with citations.

**Flow:** Filament upload → Laravel job → `POST /v1/documents` → arq worker (parse → chunk → embed → pgvector) → signed webhook → Laravel marks the document ready. Ask: Filament page → Laravel SSE proxy → FastAPI (hybrid retrieval → LLM → JSON + stream) → browser.

**ADR-004 (ownership):** one PostgreSQL instance, two schemas. Laravel migrations own `public`; Alembic owns `rag`; the Python service connects with a role that can only touch `rag`. Embedding and LLM providers are env-configured; all tests run on fakes so CI costs nothing. Use only synthetic documents (no real society data).

#### Day 15 | Branch: day-15-fastapi-scaffold

**Issue:** `[D15] FastAPI scaffold: uv, settings, lint, typing, tests, Docker, CI` · **Labels:** `area:python,type:infra`

- [ ] `uv init services/rag-api --package`; `uv add fastapi 'uvicorn[standard]' pydantic-settings structlog httpx`; `uv add --dev pytest pytest-asyncio ruff mypy`
- [ ] App factory `create_app()`, `/healthz` and `/readyz` (DB ping), lifespan-managed resources, `Settings` with a `RAG_` env prefix
- [ ] Tooling: ruff (lint + format), mypy strict on `app/`, pytest with `httpx.AsyncClient(transport=ASGITransport(app=app))`
- [ ] Dockerfile (python:3.12-slim, `uv sync --frozen --no-dev`, non-root user), compose service `rag-api`, workflow job `rag-api`

**Concepts and commands:** `Depends` for dependency injection, why `uv.lock` is committed, `uvicorn --workers` vs container replicas.

**DoD:** `docker compose up rag-api` serves `/readyz` 200; CI runs ruff, mypy and pytest; `rag-api` added to required checks.

#### Day 16 | Branch: day-16-pgvector-schema-alembic

**Issue:** `[D16] Async SQLAlchemy + Alembic: rag schema with vector and full-text indexes` · **Labels:** `area:python,area:postgres,type:feature`

- [ ] `uv add 'sqlalchemy[asyncio]' asyncpg alembic pgvector`; async engine/session factory; DB role `rag_app` limited to schema `rag`
- [ ] Migration: `rag.documents` (uuid, society\_id, source\_ref, status, content\_hash) and `rag.chunks` (document\_id, society\_id, ordinal, page, heading\_path, text, `embedding vector(1536)`, `tsv tsvector GENERATED ALWAYS AS (to_tsvector('english', text)) STORED`)
- [ ] Indexes: HNSW (`vector_cosine_ops`), GIN on `tsv`, btree on `(society_id, document_id)`
- [ ] Tests on `testcontainers[postgres]` using the `pgvector/pgvector:pg17` image, including migration up/down

**Concepts and commands:** `pgvector.sqlalchemy.Vector`, registering the vector type for asyncpg, reviewing autogenerated migrations by hand.

**DoD:** `alembic upgrade head && alembic downgrade base` is clean; `EXPLAIN` on a similarity query uses HNSW; ADR-004 committed.

#### Day 17 | Branch: day-17-parsing-chunking

**Issue:** `[D17] Document parsing and token-aware chunking with property tests` · **Labels:** `area:python,area:rag,type:feature`

- [ ] `Parser` protocol with PDF (`pymupdf`), DOCX (`python-docx`) and Markdown/text implementations returning `ParsedBlock(text, page, heading_path)`
- [ ] Recursive splitter: headings → paragraphs → sentences, `tiktoken` counts, default 400 tokens with about 15% overlap, never splitting a numbered clause mid-sentence
- [ ] Deterministic chunk id `sha256(document_hash + ordinal + text)` so re-ingestion is idempotent
- [ ] `hypothesis` property tests: each chunk within the token limit, no words lost, overlap invariant, empty input yields no chunks

**Concepts and commands:** chunk size vs recall, prefixing chunks with their heading path, rejecting scanned PDFs (OCR is out of scope; log and fail clearly).

**DoD:** three synthetic fixtures (bylaws PDF, minutes DOCX, circular Markdown) chunk cleanly; hypothesis runs at least 200 examples green.

#### Day 18 | Branch: day-18-embedding-pipeline

**Issue:** `[D18] Embedding pipeline: provider protocol, batching, retries, cost logging` · **Labels:** `area:python,area:rag,type:feature`

- [ ] `Embedder` protocol with `OpenAIEmbedder` (1536-dim model), `FakeEmbedder` (hash-seeded, unit-normalised) and an optional local embedder (needs a migration if its dimensions differ)
- [ ] Batching (at most 96 texts per call), `tenacity` retries with jitter on 429/5xx, an `asyncio.Semaphore` concurrency cap
- [ ] Bulk insert with `ON CONFLICT (id) DO NOTHING`; store `embedding_model` and `embedding_dim` on each chunk
- [ ] One structured log line per batch: tokens, latency, retries, estimated cost

**Concepts and commands:** column dimension must match the model, switching models means new column plus backfill, normalised vectors make cosine equal to inner product, `respx` to mock HTTP.

**DoD:** file → chunks → fake embeddings → rows works end to end; re-running inserts zero new rows; injected 429s retry and then succeed in a test.

#### Day 19 | Branch: day-19-ingestion-api-worker

**Issue:** `[D19] Async ingestion: upload API, arq worker, status machine, signed callback` · **Labels:** `area:python,area:redis,type:feature`

- [ ] `POST /v1/documents` (multipart, `Idempotency-Key` header) returns `202 {document_id, status}`; `GET /v1/documents/{id}`
- [ ] `arq` worker on Redis running parse → chunk → embed → store; states `queued → parsing → embedding → ready | failed(reason)`; compose service `rag-worker`
- [ ] On a terminal state, POST a webhook to Laravel with `X-Signature: sha256=<HMAC of body>` and a timestamp (5-minute replay window)
- [ ] Tests: happy path, duplicate upload (same content hash returns the same document), poison file ends `failed`, signature unit test

**Concepts and commands:** `arq` vs Celery (asyncio-native, small), at-least-once delivery plus idempotency, `hmac.compare_digest`.

**DoD:** curl-uploading the bylaws PDF reaches `ready`; killing the worker mid-job and restarting completes it with no duplicate chunks.

#### Day 20 | Branch: day-20-hybrid-retrieval

**Issue:** `[D20] Hybrid retrieval: pgvector + full-text with RRF, tenant-filtered` · **Labels:** `area:rag,area:postgres,type:feature`

- [ ] `Retriever` service: vector query (`ORDER BY embedding <=> :q LIMIT 40`) and full-text query (`websearch_to_tsquery`, `ts_rank_cd`), both filtered by `society_id` and optional `document_ids`
- [ ] Reciprocal Rank Fusion in one SQL statement with CTEs: `1/(60+rank_vec) + 1/(60+rank_fts)`; return the top 8 with page and heading path
- [ ] Per-request `SET LOCAL hnsw.ef_search = 80`; turn on `hnsw.iterative_scan` (pgvector 0.8+) so a tenant filter does not leave you with under-filled results
- [ ] Retrieval tests over a seeded corpus with 20 labelled questions asserting recall@8; save `EXPLAIN (ANALYZE, BUFFERS)` for the vector and hybrid paths

**Concepts and commands:** the filtered-ANN problem (post-filtering drops candidates; iterative scans, partial indexes or partitioning for very large tenants), RRF constant 60, optional MMR for diversity.

**DoD:** recall@8 of at least 0.85 on the labelled set (record the real number in the README); p95 retrieval under 80 ms on 100k chunks locally; a cross-tenant query returns zero rows.

#### Day 21 | Branch: day-21-grounded-generation

**Issue:** `[D21] Grounded generation: citations, structured JSON, refusal path, provider abstraction` · **Labels:** `area:rag,area:python,type:feature`

- [ ] `LLM` protocol with Anthropic and OpenAI adapters plus `FakeLLM`; provider and model chosen by env; timeouts and retries
- [ ] Prompt builder: system rules (answer only from context, cite chunk ids), context blocks tagged `[chunk:<id> p.<page>]`, document text treated as data not instructions
- [ ] Pydantic `AnswerResponse{answer, citations[{chunk_id, page, quote}], confidence, refusal_reason}` using the provider's structured-output or tool-call mode; validate and retry once on schema failure
- [ ] Guardrails: refuse when the top retrieval score is under the threshold or there are no citations; reject any cited `chunk_id` not in the retrieved set or any `quote` that is not a substring of that chunk; expose `POST /v1/ask`

**Concepts and commands:** prompt injection through documents, temperature 0 for factual answers, context token budget, citation verification as a cheap faithfulness check.

**DoD:** all tests pass offline on `FakeLLM`; one live smoke test (marked `live`, skipped in CI) answers a bylaw question with valid citations; a hallucinated citation is rejected in a test.

#### Day 22 | Branch: day-22-sse-streaming

**Issue:** `[D22] Streaming answers over SSE with a typed event contract` · **Labels:** `area:python,area:realtime,type:feature`

- [ ] `POST /v1/ask/stream` returning `text/event-stream` through `sse-starlette`'s `EventSourceResponse`
- [ ] Event contract: `retrieval` (chunk ids, scores), `token` (delta), `citations` (final validated block), `done` (usage, latency), `error`; a heartbeat comment every 15 s
- [ ] Handle client disconnects (task cancellation) so the LLM call stops and the connection is released
- [ ] Tests with `httpx` streaming: event order, `error` event on provider failure, cancellation

**Concepts and commands:** stream the answer text with inline markers like `[1]`, then emit one structured `citations` event mapping markers to chunk ids and pages; `Cache-Control: no-cache`, `X-Accel-Buffering: no` and Nginx `proxy_buffering off`; `Last-Event-ID` resume as a stretch.

**DoD:** `curl -N` shows incremental tokens, also through Nginx; aborting curl stops the provider call within 1 s (log line proves it); the contract is written up in `docs/sse-contract.md`.

#### Day 23 | Branch: day-23-auth-tenancy-rls

**Issue:** `[D23] Service-to-service JWT auth and tenant isolation with Postgres RLS` · **Labels:** `area:python,area:postgres,type:feature`

- [ ] Laravel mints 60-second JWTs (`iss`, `aud=rag-api`, `sub`, `society_id`, `jti`) with `firebase/php-jwt`; HS256 shared secret in dev, RS256 as a stretch
- [ ] FastAPI dependency `current_tenant()` verifies signature, expiry and audience with `PyJWT` and rejects tokens without `society_id`
- [ ] RLS: `ALTER TABLE rag.chunks ENABLE ROW LEVEL SECURITY` plus a policy `USING (society_id = current_setting('app.society_id')::bigint)`; each request runs `SET LOCAL app.society_id = ...` inside its transaction
- [ ] Negative tests: expired token, wrong audience, society A token requesting society B's document (404), SQL run without the setting returns 0 rows

**Concepts and commands:** `FORCE ROW LEVEL SECURITY`, the app role must not be a superuser or have `BYPASSRLS`, `SET LOCAL` only works inside a transaction, defence in depth (app filter and RLS).

**DoD:** all negative tests green; a manual `psql` session as `rag_app` without the setting sees zero rows; ADR-005 (auth and RLS) committed.

#### Day 24 | Branch: day-24-laravel-rag-client

**Issue:** `[D24] Laravel integration I: RagClient, document upload, signed webhook receiver` · **Labels:** `area:laravel,area:filament,type:feature`

- [ ] `RagClient` on the `Http` client (base URL, timeout, `retry(3, 200)`, per-request JWT, `X-Request-Id`) behind an interface; tests with `Http::fake()`
- [ ] Filament `DocumentResource`: `FileUpload` on a private disk → queued `IngestDocument` job → status column driven by the webhook
- [ ] `POST /webhooks/rag` controller: verify HMAC and timestamp window, idempotency through a unique `webhook_events` key, update `documents.status`
- [ ] Pest tests: client contract (headers, JWT claims), forged signature gives 401, replay is a no-op, happy path updates the status

**Concepts and commands:** `Http::fake` response sequences, `hash_equals`, `Storage::fake`, unique jobs.

**DoD:** a document uploaded in Filament reaches `ready` end to end in Compose; forged and replayed webhooks are rejected (tests).

#### Day 25 | Branch: day-25-ask-page-sse-proxy

**Issue:** `[D25] Laravel integration II: Ask page, SSE proxy, citations panel, query audit` · **Labels:** `area:laravel,area:filament,area:realtime`

- [ ] `POST /ask/stream` Laravel route proxying FastAPI's stream (`Http::withOptions(['stream' => true])` + `response()->stream()` with `X-Accel-Buffering: no`), authorised by policy
- [ ] Filament custom `Page`: `fetch` + `ReadableStream` (EventSource cannot POST) rendering tokens live and a citations panel (document, page, quote)
- [ ] `ai_queries` table (question, society, user, latency, token counts, cited chunk ids, refusal flag) and an admin table
- [ ] Pest feature test with a faked streaming body and a Pest browser test asserting incremental text and a citation link

**Concepts and commands:** each open stream pins a PHP-FPM worker (set `max_execution_time`, flush with `ob_flush`/`flush`, consider a dedicated pool), CSRF with `fetch`.

**DoD:** tokens visibly stream in the browser; a society B user cannot cite society A documents (test); the one-worker-per-stream limit is recorded as ADR-006, the motivation for Sprint 3's gateway.

#### Day 26 | Branch: day-26-evaluation-harness

**Issue:** `[D26] RAG evaluation harness: golden set, recall/MRR, citation validity, chunking experiment` · **Labels:** `area:rag,type:test,type:perf`

- [ ] `eval/golden.jsonl` with 30+ questions (expected chunk or page, expected answer facts) over the synthetic corpus, including 5 unanswerable ones
- [ ] Metrics script: recall@k, MRR, citation validity (quote inside chunk), refusal accuracy; optional LLM-as-judge for answer correctness behind a flag
- [ ] Experiment matrix: chunk size 256/512/1024, overlap 0 or 15%, vector-only vs hybrid; emit a Markdown table
- [ ] Nightly workflow `eval.yml` (uses `FakeLLM` unless a secret is present); fail if recall@8 falls more than 5% below the committed baseline

**Concepts and commands:** eval-driven development, committed baseline file, why chunking and retrieval usually beat swapping models, cross-encoder reranking as a stretch.

**DoD:** results table in `docs/eval.md` with your chosen defaults and the reason; the CI guard was shown to fail once by tightening a threshold.

#### Day 27 | Branch: day-27-observability-hardening

**Issue:** `[D27] Observability, rate limiting and load baseline for the RAG service` · **Labels:** `area:python,type:perf,type:infra`

- [ ] `structlog` JSON logs carrying `request_id` (from Laravel's `X-Request-Id`), `society_id` and stage timings (retrieve, generate)
- [ ] `prometheus-fastapi-instrumentator` plus custom metrics (`rag_tokens_total`, `rag_retrieval_seconds`, `rag_refusals_total`); Prometheus and Grafana under a Compose profile `obs`
- [ ] Per-tenant rate limit (Redis sliding window), a global cap on concurrent LLM calls, timeouts everywhere, graceful shutdown that drains SSE streams
- [ ] k6 script `infra/k6/ask.js` (retrieval-only and full ask on `FakeLLM`) recording p50/p95/p99 and error rate at 10, 50 and 100 virtual users

**Concepts and commands:** event-loop blocking (CPU-bound parsing belongs in `run_in_executor` or a process pool), uvicorn workers, Little's law for sizing.

**DoD:** a dashboard screenshot with latency, throughput and error panels; load results in `docs/perf-rag.md`; one bottleneck found and fixed with before/after numbers.

#### Day 28 | Branch: day-28-sprint2-proof-release

**Issue:** `[D28] Sprint 2 proof: contract tests, README, diagram, release v0.2.0` · **Labels:** `type:docs,proof:cv,buffer`

- [ ] Buffer: close carry-overs from Days 15–27 first
- [ ] Contract testing: export FastAPI's OpenAPI and run `schemathesis` against the service in CI; Laravel client tests use the same fixtures
- [ ] README section "AI backend": architecture, SSE contract, eval table, security model (JWT + RLS), cost notes; commit the diagrams (prompt below)
- [ ] Close milestone 2, tag `sprint-2`, release `v0.2.0`, add the CV bullets

**DoD:** `docs/eval.md` and `docs/perf-rag.md` linked from the README; schemathesis green; release published.

### Sprint 2 proof artifacts

**README task.** Add "AI backend" with: ingestion and ask sequence diagrams, SSE event table, evaluation results (recall@8, MRR, citation validity), threat model (prompt injection, tenant leakage, replay), local-dev instructions that work offline with the fakes, and a cost-per-1k-questions estimate.

**Architecture diagram prompt:**

> Draw two Mermaid sequence diagrams. (1) Document ingestion: Filament user → Laravel → IngestDocument job → FastAPI POST /v1/documents → Redis (arq) → worker (parse, chunk, embed) → PostgreSQL rag schema → HMAC-signed webhook → Laravel webhook controller → status update. (2) Streamed question: Browser → Laravel SSE proxy (mints a JWT) → FastAPI → hybrid retrieval (vector + full-text + RRF, RLS enforced) → LLM provider stream → SSE events retrieval, token, citations, done back to the browser. Mark tenant boundaries and where the request id propagates. Return valid Mermaid only.

**Resume bullets:**

- Designed and shipped a production-shaped RAG service (Python, FastAPI, PostgreSQL pgvector) ingesting PDF/DOCX with token-aware chunking and hybrid retrieval (HNSW + full-text with reciprocal rank fusion), reaching recall@8 of \[X\] on a 30-question golden set.
- Implemented streaming answers over SSE with a typed event contract, Pydantic-validated structured output, verified citations and an explicit refusal path.
- Secured service-to-service calls with 60-second JWTs and PostgreSQL Row-Level Security, backed by cross-tenant negative tests.
- Integrated the AI service into a Laravel/Filament ERP through a resilient client, HMAC-signed idempotent webhooks and an SSE proxy; added an evaluation harness with a nightly regression gate.
- Instrumented with structured logs and Prometheus/Grafana and load-tested to \[N\] concurrent streams at p95 \[Y\] ms.

## 4. Sprint 3 (Days 29–42): High-concurrency microservices (Go and Laravel Go)

**Goal:** a standalone gateway that does three jobs well: (1) accept payment webhooks (verify, validate, de-duplicate, enqueue, answer 202 fast), (2) front the AI service with SSE passthrough and per-tenant rate limits, (3) run a Redis-backed worker that reconciles invoices and publishes realtime events. Then measure it against PHP honestly.

**Architecture:** payment provider and browsers → `services/gateway` (Laravel Go) → Redis queue → Go worker → Laravel internal API (reconcile) and Reverb (Pusher protocol) → Echo in Filament. A second, framework-free implementation, `services/gateway-std`, is the benchmark control.

**Docs check (do this on Day 33 and again on Days 35 and 37):** read https://laravel.com/go/docs for the queue drivers actually available in Laravel Go, and for how Reverb is run. Laravel Go documents Reverb as a local dev server and managed Reverb on Laravel Cloud for production, and Reverb speaks the Pusher protocol. So for self-hosting, run the PHP app's `reverb:start` container from Sprint 1 and publish from Go either through Laravel Go's broadcasting (if it can target your Reverb through env) or through a roughly 40-line signed Pusher HTTP publisher using only the standard library. If the Redis queue driver is missing, use `go-redis` directly behind the same `Queue` interface you build on Day 32. Either way the architecture does not change.

**Benchmark rules (fixed now, used on Day 39):** identical CPU and memory limits per container, identical payloads, 30 s warm-up, 3 runs and take the median, record p50/p95/p99, RPS, error rate, RSS and image size.

#### Day 29 | Branch: day-29-go-for-php-devs-voucher-lint

**Issue:** `[D29] Idiomatic Go for PHP developers: voucher-lint CLI` · **Labels:** `area:go,type:spike`

- [ ] Install current stable Go; `go mod init github.com/aadhar41/ledger-forge/tools/voucher-lint`; layout `cmd/voucherlint/` and `internal/ledger/`
- [ ] Port the double-entry rule: `Voucher` and `Line` structs, money as `int64` paise, `Validate() error` with a wrapped sentinel `ErrUnbalanced` checked via `errors.Is`
- [ ] CLI that reads CSV or JSON with `flag` and `encoding/csv`, sets exit codes, logs with `slog`
- [ ] Table-driven tests, `go test -cover`, a `FuzzValidate` fuzz test; CI job `go` running `go vet` and `staticcheck`

**Concepts and commands:** composition over inheritance, implicit interfaces (accept interfaces, return structs), zero values, errors as values with `%w`, `defer`, `internal/` packages.

**DoD:** `go test ./... -race -cover` green; fuzzing ran 30 s clean; `docs/go-notes.md` has a one-paragraph Go-vs-PHP mental model written in your own words.

#### Day 30 | Branch: day-30-go-concurrency

**Issue:** `[D30] Go concurrency: goroutines, context and bounded worker pools` · **Labels:** `area:go,type:spike,type:perf`

- [ ] Make voucher-lint process a directory with a bounded pool (`errgroup.WithContext` + `SetLimit(n)`), results over a channel, deterministic output order
- [ ] Context handling: SIGINT cancels the run and exits cleanly; per-file timeout
- [ ] Write a deliberate data race, catch it with `go test -race`, fix it with channel ownership or `sync.Mutex`
- [ ] Benchmarks with `go test -bench . -benchmem` for 1, 4 and 16 workers over 10k generated files

**Concepts and commands:** goroutine leaks (`goleak`), buffered vs unbuffered channels, `select`, `sync.WaitGroup/Once/Pool`, `GOMAXPROCS`, first look at `pprof`.

**DoD:** race detector clean; a `goleak` test passes; the benchmark table with allocations per op is committed.

#### Day 31 | Branch: day-31-go-stdlib-webhook-baseline

**Issue:** `[D31] net/http baseline webhook service (services/gateway-std)` · **Labels:** `area:go,type:feature,type:perf`

- [ ] Go 1.22+ `ServeMux` method patterns (`mux.HandleFunc('POST /webhooks/payments', h)`) and a middleware chain: request id, `slog` logging, panic recovery, timeout
- [ ] Handler: `http.MaxBytesReader`, `hmac.Equal` signature check, strict decode with `DisallowUnknownFields`, validation, respond 202
- [ ] Graceful shutdown (`server.Shutdown(ctx)` on SIGTERM), `/healthz`, `httptest` table-driven tests
- [ ] Multi-stage Dockerfile (`CGO_ENABLED=0`, distroless/static, non-root) and a Compose service with CPU and memory limits

**Concepts and commands:** `http.Server` timeouts (`ReadHeaderTimeout`, `IdleTimeout`), request-scoped `context`, why a framework is optional in Go.

**DoD:** forged signature gives 401, oversize body 413, valid event 202 (tests); image under 20 MB; the endpoint contract is saved as `docs/webhook-contract.md` and reused by every benchmark target.

#### Day 32 | Branch: day-32-redis-queues-go

**Issue:** `[D32] Reliable Redis queue in Go: at-least-once delivery, idempotency, dead letters` · **Labels:** `area:go,area:redis,type:feature`

- [ ] `Queue` interface (`Enqueue`, `Reserve`, `Ack`, `Nack`) in `internal/queue`; Redis implementation with `go-redis/v9` using a reliable pattern (a `BLMOVE` processing list, or Streams with `XREADGROUP`/`XACK`)
- [ ] Idempotency: `SET key NX EX 86400` on the provider's event id; duplicates are acknowledged without re-enqueueing
- [ ] Worker loop: bounded concurrency, exponential backoff with jitter, dead-letter after N attempts, a reaper for stuck jobs
- [ ] Tests with `testcontainers-go` Redis (or `miniredis` for units): crash mid-job redelivers; duplicate event is processed once

**Concepts and commands:** at-least-once plus idempotent handlers (an exactly-once effect), Streams vs Lists trade-offs, draining on SIGTERM, Lua for atomic multi-step operations.

**DoD:** `kill -9` on the worker mid-job leads to redelivery and completion; 1000 duplicate events produce one side effect; the Streams-vs-Lists choice is recorded as ADR-007.

#### Day 33 | Branch: day-33-laravel-go-tour

**Issue:** `[D33] Laravel Go: install, scaffold the gateway, read-only API on the shared database` · **Labels:** `area:go,type:feature,type:spike`

- [ ] Install the Laravel CLI (`curl -fsSL https://laravel.com/install.sh | sh`), open a new shell, check `laravel --version`; run `laravel new services/gateway --go`; read the `AGENTS.md`, skills and Markdown docs that ship with the app
- [ ] Point `DATABASE_URL` at the Compose Postgres using a read-only role `gateway_ro`; confirm the Postgres driver is registered in `bootstrap/app.go`
- [ ] Implement `GET /v1/societies/{society}/documents` in a `handlers/` package using `*web.Request`, `model.Query[...]` or `db.SelectOne`, and `web.JSON`
- [ ] Compose service `gateway` with a multi-stage Dockerfile; write ADR-008: Laravel Go vs plain `net/http` for this service (ergonomics, speed, maturity risk)

**Docs check:** confirm the current CLI flags, project layout (`bootstrap/app.go`, `handlers/`, `models/`, `routes/`), test helpers and the Go version in the scaffold's `go.mod`.

**DoD:** `curl localhost:8081/v1/societies/1/documents` returns JSON from the shared Postgres; `go test ./...` passes in the scaffold; ADR-008 lists at least three risks (young framework, API churn, small community) with mitigations (pin the version, thin adapter layer, the std-lib baseline).

#### Day 34 | Branch: day-34-webhook-ingress-three-targets

**Issue:** `[D34] Webhook ingress in Laravel Go, plus the same endpoint in Laravel 13 for comparison` · **Labels:** `area:go,area:redis,type:feature`

- [ ] `POST /webhooks/payments` per `docs/webhook-contract.md`: typed request struct, validation rules from `go.laravel.com/validation`, 422 on bad payloads
- [ ] HMAC verification as middleware (constant-time compare, timestamp tolerance, raw body preserved) plus Redis `SET NX` idempotency
- [ ] Enqueue through your `Queue` interface (or Laravel Go's own queue if the docs check shows a Redis driver) and answer 202; if Redis is down return 503 with `Retry-After` rather than dropping the event
- [ ] Implement the identical endpoint in `apps/erp` (Laravel 13, Redis queue) as the PHP benchmark target; one shared JSON fixture suite runs against the PHP, Laravel Go and `gateway-std` implementations

**Concepts and commands:** registering middleware in `bootstrap/app.go`, re-reading request bodies, back-pressure, contract tests across stacks.

**DoD:** the same fixtures pass on all three targets; Redis down gives 503 with `Retry-After` and no silent loss.

#### Day 35 | Branch: day-35-go-worker-reconciliation

**Issue:** `[D35] Go worker: payment reconciliation with retries, DLQ and metrics` · **Labels:** `area:go,area:redis,type:feature`

- [ ] `cmd/worker` binary consuming the queue; job `ReconcilePayment{EventID, SocietyID, InvoiceID, AmountPaise}`
- [ ] Signed internal endpoint `POST /internal/payments/reconcile` in Laravel (idempotent on `event_id`) that marks the invoice paid and posts the receipt voucher through `PostVoucher`; Pest tests prove double delivery yields one voucher
- [ ] Retries with backoff for 5xx and timeouts, straight to the DLQ for 4xx validation errors, `slog` JSON logs with a correlation id
- [ ] Prometheus metrics on `:9090/metrics`: jobs processed and failed, queue depth, job latency histogram

**Concepts and commands:** one reused `http.Client` with tuned `Transport` (`MaxIdleConnsPerHost`), deadlines on every outbound call, outbox pattern as a note for the PHP side.

**DoD:** webhook → invoice paid → receipt voucher visible in Filament, end to end in under 2 s locally; a double-delivered event creates exactly one voucher.

#### Day 36 | Branch: day-36-ai-gateway-sse

**Issue:** `[D36] AI gateway: SSE passthrough, tenant rate limiting, circuit breaker` · **Labels:** `area:go,area:realtime,area:rag`

- [ ] `POST /v1/ask` verifies the user's JWT and streams FastAPI's SSE to the client: forward each event, flush after every write, cancel the upstream request when the client disconnects
- [ ] Per-tenant rate limit as an atomic Redis Lua script (sliding window or token bucket); `429` with `Retry-After`
- [ ] Upstream resilience: timeouts, retry only on connection errors (never replay a started stream), circuit breaker with open and half-open probe states
- [ ] Switch the Filament Ask page (Day 25) to the gateway behind a config flag; tests for event ordering, disconnect propagation, 429 and breaker transitions

**Concepts and commands:** `http.Flusher`, `httputil.ReverseProxy` vs a hand-rolled stream copy, goroutine per stream is cheap (contrast with Day 25's FPM worker per stream).

**DoD:** 500 concurrent SSE streams through the gateway with flat memory (record RSS); a client abort cancels the upstream request within 1 s; the Ask page works through either path.

#### Day 37 | Branch: day-37-reverb-realtime

**Issue:** `[D37] Realtime: publish worker events to Reverb, subscribe with Echo in Filament` · **Labels:** `area:realtime,area:go,area:laravel`

- [ ] Add a `reverb` Compose service (the PHP app image running `php artisan reverb:start`) and run `php artisan install:broadcasting` in `apps/erp`
- [ ] Private channel `private-society.{id}.finance` with membership-based authorisation in `routes/channels.php` (Pest test: non-member denied)
- [ ] Go publisher for `PaymentReconciled` and `DocumentReady`: Laravel Go broadcasting if the docs check shows it can target a self-hosted Reverb, otherwise a small signed Pusher-protocol HTTP publisher in `internal/pusher`
- [ ] Filament: an Echo listener shows a toast and refreshes the dashboard widget on `PaymentReconciled`; a Pest browser test waits for the toast

**Concepts and commands:** Pusher HTTP API (`/apps/{id}/events`, `auth_signature` HMAC-SHA256, `body_md5`), `/broadcasting/auth`, Echo config via `VITE_REVERB_*`, fan-out cost (connections × messages).

**DoD:** a curl-sent signed webhook produces a live toast in an open tab within 1 s; a non-member subscription is denied; ADR-009 records who owns realtime fan-out and why.

#### Day 38 | Branch: day-38-compose-e2e

**Issue:** `[D38] Full-stack Compose: profiles, health model and one-command end-to-end test` · **Labels:** `area:docker,type:infra,type:test`

- [ ] Compose runs `app`, `nginx`, `horizon`, `scheduler`, `reverb`, `postgres`, `redis`, `rag-api`, `rag-worker`, `gateway`, `gateway-worker`, `gateway-std`; split into profiles `core`, `ai`, `gateway`, `obs`, `bench`
- [ ] Every service has a healthcheck and `depends_on: condition: service_healthy`; the gateway's `/readyz` checks Redis and Postgres
- [ ] `scripts/e2e.sh`: upload a document → ready → streamed answer through the gateway; signed payment webhook → invoice paid → realtime event (asserted via API and logs)
- [ ] Footprint audit: image sizes and idle `docker stats` memory for every service in `docs/footprint.md`

**Concepts and commands:** `docker compose --profile ai up --wait`, `cpus` and `mem_limit`, startup ordering vs retry logic.

**DoD:** `make e2e` passes from a clean checkout (nightly CI job); the footprint table shows Go vs PHP vs Python idle memory and image size.

#### Day 39 | Branch: day-39-benchmark-harness

**Issue:** `[D39] Benchmark harness: Laravel 13 (FPM, Octane) vs Laravel Go vs net/http` · **Labels:** `area:go,type:perf`

- [ ] `bench/` k6 scripts (or `oha`/`wrk`): (A) webhook accept (validate, enqueue, 202), (B) 200 concurrent SSE passthrough streams, (C) read endpoint listing documents
- [ ] Targets under identical limits (for example 1 CPU and 512 MB): Laravel 13 on PHP-FPM, Laravel 13 on Octane (FrankenPHP or Swoole), the Laravel Go gateway, `gateway-std`
- [ ] Runner: 30 s warm-up, 3 runs of 60 s per scenario and target at 50, 200 and 500 concurrency; collect k6 JSON and `docker stats` RSS samples into `bench/results/*.csv`
- [ ] A small matplotlib script that plots RPS, p95/p99 and RSS per target

**Concepts and commands:** coordinated omission (use constant-arrival-rate executors for latency numbers), keep the load generator off the target's CPUs, same Postgres and Redis for every target, no debug logging.

**DoD:** `make bench` reproduces the numbers; raw CSVs committed; the methodology paragraph states limits, versions and hardware.

#### Day 40 | Branch: day-40-profiling-tuning

**Issue:** `[D40] Profile and tune: pprof on Go, OPcache and Octane on PHP` · **Labels:** `area:go,type:perf`

- [ ] Go: expose `net/http/pprof` on an admin port, capture CPU and heap profiles under load, fix the top hotspot (JSON decode allocations, per-request logger allocations, unbounded buffers) and set `GOMEMLIMIT`
- [ ] PHP: OPcache preload, JIT experiment, tuned Octane workers; remove the top application hotspot found with Excimer or Telescope timings
- [ ] Connection pools (pgx pool size, Octane persistent connections) and a Redis pipeline so idempotency check plus enqueue is one round trip
- [ ] Re-run the Day 39 scenarios and append a before/after table

**Concepts and commands:** `go tool pprof -http=:0`, flame graphs, escape analysis with `-gcflags=-m`, GC pacing, tail latency vs throughput.

**DoD:** at least one measured improvement above 10% per stack with the profile linked as evidence; the correctness suites still pass.

#### Day 41 | Branch: day-41-resilience-chaos

**Issue:** `[D41] Resilience: chaos scenarios, graceful shutdown audit, runbook` · **Labels:** `area:go,area:redis,type:test`

- [ ] `scripts/chaos.sh` scenarios: kill Redis mid-burst, `SIGKILL` the worker, `SIGTERM` during an SSE stream, slow FastAPI via `toxiproxy`, duplicate and out-of-order webhooks
- [ ] Assert invariants: no accepted webhook lost, no double voucher, streams end cleanly, every 503 carries `Retry-After`
- [ ] Graceful shutdown audit: the gateway drains in-flight requests and SSE within a deadline, the worker finishes or requeues its job; set Compose `stop_grace_period`
- [ ] `docs/runbook.md`: alerts, dashboards, DLQ replay procedure, HMAC secret rotation with a dual-secret verification window

**Concepts and commands:** `toxiproxy`, `tc netem`, outbox pattern, replay tooling.

**DoD:** each scenario has an expected vs actual outcome recorded; at least two bugs found and fixed (listed in the PR).

#### Day 42 | Branch: day-42-final-proof-release

**Issue:** `[D42] Final proof: benchmark write-up, diagrams, README, release v1.0.0` · **Labels:** `type:docs,proof:cv,buffer`

- [ ] Buffer: close carry-overs from Days 29–41 first
- [ ] `docs/benchmarks.md`: methodology, charts, and honest conclusions (where PHP is good enough, where Go wins, memory and cold start)
- [ ] Rewrite the top-level README: 60-second pitch, architecture diagram (prompt below), demo GIF, what you would do next
- [ ] Close milestone 3, tag `sprint-3`, release `v1.0.0`; optionally export showcase repos with `git subtree split`; update CV, LinkedIn and your profile README

**DoD:** a stranger can run `make demo` and `make bench`; the release notes list all 42 merged PRs; the milestone is closed.

### Sprint 3 proof artifacts

**README task.** Add "High-throughput edge": the gateway's responsibilities, the queue semantics you chose (ADR-007) and why, the benchmark table with methodology and caveats, the chaos results, and a candid "when I would still choose Laravel/PHP" paragraph. Hiring managers trust that more than a victory lap.

**Architecture diagram prompt:**

> Draw a Mermaid flowchart of the complete LedgerForge system. Left to right: Payment provider and Browser → Nginx → Laravel 13 app (Filament 5, Horizon, internal reconcile API) and Laravel Go gateway (webhook ingress, SSE passthrough, rate limiter) → Redis (queues, idempotency keys, rate limits) → Go worker → Laravel internal API and Reverb → Echo in the browser. Add FastAPI RAG service with its arq worker and PostgreSQL (public schema owned by Laravel, rag schema with RLS owned by Python). Label protocols (HTTPS, SSE, WebSocket/Pusher, SQL, RESP), mark trust boundaries (JWT, HMAC) and show the plain net/http baseline as a dotted benchmark-only box. Return valid Mermaid only.

**Resume bullets** (fill in measured values):

- Built a Go gateway (Laravel Go) for payment webhooks and AI streaming sustaining \[N\] req/s at p99 \[X\] ms on 1 vCPU, with HMAC verification, Redis idempotency and an at-least-once worker that reconciles payments into a double-entry ledger with an exactly-once effect.
- Benchmarked Laravel 13 (PHP-FPM and Octane), Laravel Go and plain `net/http` under identical resource limits, finding \[A\]x throughput and \[B\]% lower memory for \[scenario\]; published the methodology, raw data and tuning results.
- Implemented SSE passthrough with per-tenant Redis rate limiting and a circuit breaker, holding \[N\] concurrent streams at \[M\] MB RSS.
- Delivered realtime updates with Reverb (Pusher protocol) and private-channel authorisation, publishing from Go workers into Filament via Echo.
- Chaos-tested \[K\] failure scenarios (Redis loss, worker kill, duplicate and out-of-order webhooks) with zero lost events; wrote the operations runbook.

## 5. After Day 42 and how to keep this honest

- **Sunday 15-minute review:** move unfinished checkboxes to the next issue with `carry-over`, update Hours on the board, and fix the one thing that slowed you down most.
- **Interview narrative:** one sentence per sprint. Sprint 1: I made a multi-tenant ledger trustworthy with tests and database constraints. Sprint 2: I added a RAG backend that cites and refuses, with a measured eval. Sprint 3: I moved the hot path to Go and proved the gain with a benchmark I can defend.
- **Keep it current:** Laravel Go is new and will change. Re-run `make bench` and the Docs check items after each framework release, and say so in the README.
- **Ownership:** keep all content original and synthetic; link to the public repo, not to any employer or client code.
