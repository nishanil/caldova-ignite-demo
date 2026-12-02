# Rulebooks -> compliant plan -> execution

The centrally maintained repository is
[nishanil/caldova-modernize-rulebook](https://github.com/nishanil/caldova-modernize-rulebook).
It remains **private** pending owner review. Presenters need read access; creating
or pushing rulebooks additionally needs write permission. Do not change visibility.
The root `.github\modernize\config.json` uses only `portfolio_url` for this repo.

## 1. Show source and generated rules together

The central repo intentionally contains both
`source\caldova-modernization-standards.md` (human-authored source) and `rulebook`
(generated charter, policies and targets). Keep both. To demonstrate regeneration,
use a disposable **private** policy fork you control, not the shared central repo:

```powershell
gh repo clone nishanil/caldova-modernize-rulebook .local\policy
# Review source first; run only when authorized to replace rules in YOUR fork.
modernize rulebook create "Turn these standards into actionable modernization rules." --file-path .\.local\policy\source\caldova-modernization-standards.md --push-git-url https://github.com/YOUR-OWNER/YOUR-PRIVATE-RULEBOOK-FORK
```

Those are official CLI arguments (`modernize rulebook create --help`). Do not
execute this merely to rehearse the read-only walkthrough. To use your fork for
planning, set `portfolio_url` to its real private URL in the disposable demo copy.
No flags or environment variables are needed to enable central rulebooks.

## 2. Plan in a disposable copy

Use a separate clone so execution cannot change your legacy demo checkout:

```powershell
git clone https://github.com/nishanil/caldova-ignite-demo.git ..\caldova-modernization-work
Set-Location ..\caldova-modernization-work
modernize plan create "Plan Asset Manager for App Service Managed Instance and SQL Hyperscale under the central rulebook." --source .\apps\asset-manager\Asset-Manager-main --plan-name asset-manager --language dotnet --delegate local
```

The source is the actual solution directory. Before execution, locate the
generated `.github\modernize\asset-manager` directory and confirm it is under
that source; if the CLI reports a different source directory, use that directory
for execution rather than assuming plan discovery searches nested folders.

Plan creation loads configured central rules automatically. Inspect generated
plan/task artifacts, compliance evaluation and metadata for the resolved policy
source/revision; do not assume loading succeeded simply because a plan exists.
Confirm the goal and application profile agree with the central targets; resolve
any conflict rather than silently overriding policy.

**App Service Managed Instance** is the Windows application hosting target;
**Azure SQL Managed Instance** is a different database service, not a synonym.
This demo goal selects **SQL Hyperscale**. Do not invent an exact SKU/capacity or
claim a service is GA without checking current official availability.
If Redis is proposed, require the rulebook's approval/lifecycle gates before
adding it; it is not an implicit prerequisite for this legacy demo.

## 3. Execute only after review

In the same disposable workspace, after approving the generated plan:

```powershell
modernize plan execute "Execute the approved plan locally; verify acceptance criteria without provisioning, deployment or remote publication." --source .\apps\asset-manager\Asset-Manager-main --plan-name asset-manager --language dotnet --delegate local
```

This intentionally changes application code. Keep that work out of this
legacy-only distribution. Inspect each task's build/tests and compliance
evidence; deployment, paid resources and data migration require separate
authorization. No plan or execution was run to prepare this repository.
