# Kavuus API

Kavuus is a group savings management application. It helps savings groups
manage membership, contributions, payments, fines, leadership and financial
records. This repository contains the Ruby on Rails API behind Kavuus; the
routes live under `/api` (see `config/routes.rb`).

## Technology

Versions below are taken from `.ruby-version`, `Gemfile` and `Gemfile.lock`:

- Ruby 3.3.14 (`.ruby-version`)
- Rails `~> 8.1.4` (8.1.4.1 in `Gemfile.lock`)
- PostgreSQL, through the `pg` gem (`~> 1.1`)
- Puma (`>= 5.0`) as the web server
- Solid Cache, Solid Queue and Solid Cable for the database-backed cache,
  job and Action Cable adapters
- Rack CORS for Cross-Origin Resource Sharing

## Prerequisites

- Ruby 3.3.14, for example through a Ruby version manager
- Bundler
- A running PostgreSQL server that your operating system user can connect
  to. In development and test, `config/database.yml` names the databases
  `kavuus_api_development` and `kavuus_api_test` and does not set a
  username, password, host or port, so PostgreSQL defaults apply (the
  database role defaults to your operating system user).

## Local setup

```bash
git clone https://github.com/Pmusyimi42/kavuus-api.git
cd kavuus-api
bundle install
bin/rails db:prepare
bin/dev
```

`bin/setup` does the same dependency and database preparation and then
starts the server; pass `--skip-server` to stop after setup, or `--reset`
to reset the database. `db:prepare` creates the database if needed and
loads the schema from `db/structure.sql` or runs pending migrations.

The server listens on port 3000 by default (`PORT` overrides it, see
`config/puma.rb`). `GET /up` is the Rails health check.

## Configuration

No environment variables are required for local development with the
defaults above. The variables the code actually reads are:

| Variable | Used in | Purpose |
| --- | --- | --- |
| `PORT` | `config/puma.rb` | Port the server listens on (default 3000) |
| `RAILS_MAX_THREADS` | `config/puma.rb`, `config/database.yml` | Puma threads and database pool size (defaults 3 and 5) |
| `WEB_CONCURRENCY` | `config/puma.rb` | Number of Puma workers, when set |
| `SOLID_QUEUE_IN_PUMA` | `config/puma.rb` | Run Solid Queue inside Puma when set |
| `PIDFILE` | `config/puma.rb` | Puma pidfile path |
| `RAILS_LOG_LEVEL` | `config/environments/production.rb` | Production log level (default `info`) |
| `DATABASE_URL` | Rails database configuration | Overrides the database connection from `config/database.yml` when provided |

Production also uses separate cache, queue and cable databases
(`config/database.yml`); deployment details are not documented here.

## Tests

```bash
bin/rails test
```

The test database is `kavuus_api_test`; prepare it with
`RAILS_ENV=test bin/rails db:prepare` if it does not exist yet.

## API overview

Routes are defined in `config/routes.rb`, under the `api` namespace:

- Sessions and CSRF: `POST`/`DELETE /api/session`, `GET /api/csrf`
- Membership: applications, application reviews and activations
- Leadership: current leadership, appointments and appointment history
- Money: contributions, fines, payments, received payments and credit

The main domain models in `app/models` are `User`, `Member`,
`MembershipApplication`, `Cycle`, `MonthlyContribution`, `Payment`,
`PaymentAllocation`, `PaymentDistribution`, `Fine`,
`MemberCreditTransaction`, `LeadershipAppointment` and `Session`.
Business logic that spans models lives in `app/services`, for example
cycle generation, fine assessment, payment allocation and distribution,
and membership application review.

## Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md) before contributing. In
short: check existing issues first, comment on an issue you want to work
on, branch from your fork, keep changes focused, run `bin/rails test`,
and open a pull request explaining the problem and the solution. Changes
to financial or business rules need discussion with the maintainer first.

## Licence

Kavuus Group is licensed under the GNU Affero General Public License v3.0 (AGPL-3.0).

Copyright © 2026 Patrick Kisyula.

See the [LICENSE](LICENSE) file for the full licence terms.
