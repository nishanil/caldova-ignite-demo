# Assess thirteen legacy applications

Start at the clone root. Confirm official CLI installation/authentication and
review `modernize assess --help`. Do not run a paid batch just to test setup.

```powershell
.\scripts\New-AssessmentManifest.ps1
modernize assess --source .\.local\repos.json --output-path .\reports\portfolio --delegate local --no-tty --prompt "Assess modernization readiness."
```

`repos.template.json` is generator input, not a CLI-ready manifest. The CLI
requires absolute repository paths and strict JSON; comments belong in
`repos.example.jsonc`. The generator resolves all thirteen `apps` paths to absolute paths under
**your** clone and writes output to an ignored local report directory. Regenerate
after moving the clone. There are no hard-coded presenter paths.

For a quicker single application:

```powershell
modernize assess --source .\apps\asset-manager --output-path .\reports\asset-manager --delegate local --no-tty --prompt "Assess modernization readiness."
```

Show the generated aggregate/report landing page printed by the tool. Inspect
application/framework identity, blockers, source evidence and prioritized next
steps. Expect original net451/net471 and Java baselines, not upgraded targets.
Reports can contain machine paths and operational metadata: keep them ignored.
See [database assessment](../databases/README.md) before claiming database
readiness or sizing. Repository analysis alone is not a live database assessment.

Optional security/dependency checks require separate opt-in and review of
data/cost implications. Advisory or LLM findings are not GitHub Advanced Security
and are not proof of comprehensive coverage.
