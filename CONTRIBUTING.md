# Contributing

Thanks for helping improve Ledger Forge. The project is early-stage; focused contributions that match the roadmap and include verification are especially helpful.

## Before You Start

- Read the current project status and setup instructions in [`README.md`](README.md).
- For planned features, check [`docs/PLAN.md`](docs/PLAN.md) and open an issue before making a large or architectural change.
- Use synthetic data only. Do not copy client, employer, society, or other private data into this public repository.
- Never commit `.env` files, credentials, generated databases, or other secrets.

## Branches and Commits

Create a focused branch from the repository's default branch. The roadmap uses names such as `day-01-compose-postgres-pgvector`; choose a short descriptive name that fits the work.

Use clear Conventional Commit messages where practical, for example:

- `feat(erp): add society model`
- `test(erp): cover tenant isolation`
- `docs: clarify local setup`
- `ci: add Laravel checks`

## Local Checks

From `apps/erp`, run the checks relevant to your change:

```bash
composer test
vendor/bin/pint --test
npm run build
```

The frontend build requires `npm install --ignore-scripts` first. For `make test`, start the Compose app with `make up` before running it from the repository root.

## Pull Requests

- Explain the problem, the approach, and any trade-offs.
- Link related issues and state which checks you ran, including results.
- Add or update tests for behavior changes.
- Update the README or roadmap when setup, project status, or architecture changes.
- Keep each pull request focused and do not include local configuration or generated files.

Complete the repository pull-request template before requesting review.
