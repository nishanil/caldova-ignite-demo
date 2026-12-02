# Small prompts, clear outcomes

Optionally show the [legacy app](../docs/how-to-run.md) before modernization.
Use only synthetic data. This demo repository and the shared rulebook are public.

| Demo | Say/show | Prompt |
|---|---|---|
| [Portfolio assessment](assessment/README.md) | Thirteen apps, one prioritized estate | `Assess modernization readiness.` |
| [Database assessment](databases/README.md) | Source-matched catalog readiness, not guessed sizing | `Assess this application's SQL migration readiness using its scoped local config.` |
| [Oracle to PostgreSQL](pgsql/README.md) | Full analysis -> Java app conversion -> real JDBC validation | `Migrate Home from Oracle to PostgreSQL; validate real JDBC paths locally.` |
| [Rulebooks and plan](rulebooks/README.md) | Source standards -> central rulebook -> compliant plan | `Plan Asset Manager for App Service Managed Instance and SQL Hyperscale under the central rulebook.` |

Assessment and plan creation can incur AI/tool costs. Execution changes code and
can require paid cloud resources: perform it only in a disposable copy/branch
after reviewing the plan and separately authorizing any deployment. This repo
deliberately contains no generated plan, execution result or modernized app.
