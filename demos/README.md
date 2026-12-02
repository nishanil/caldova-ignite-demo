# Small prompts, clear outcomes

Run the [legacy app](../docs/how-to-run.md) before discussing modernization.
Use only synthetic data. Keep both demo and rulebook repositories private until
reviewed; read access to both is needed.

| Demo | Say/show | Prompt |
|---|---|---|
| [Portfolio assessment](assessment/README.md) | Thirteen apps, one prioritized estate | `Assess modernization readiness and rank the next actions.` |
| [Database assessment](databases/README.md) | Source-matched catalog readiness, not guessed sizing | `Assess this application's SQL migration readiness using its scoped local config.` |
| [Oracle to PostgreSQL](pgsql/README.md) | DDL, fixture, procedure contracts | `Convert this Oracle schema and package to PostgreSQL 16 with executable parity tests.` |
| [Rulebooks and plan](rulebooks/README.md) | Source standards -> central rulebook -> compliant plan | `Plan Asset Manager for App Service Managed Instance and SQL Hyperscale under the central rulebook.` |

Assessment and plan creation can incur AI/tool costs. Execution changes code and
can require paid cloud resources: perform it only in a disposable copy/branch
after reviewing the plan and separately authorizing any deployment. This repo
deliberately contains no generated plan, execution result or modernized app.
