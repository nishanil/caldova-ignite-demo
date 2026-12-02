# Caldova-RiskScoring

**BUILD-ONLY EDUCATIONAL SAMPLE. NOT FOR PRODUCTION.** Deliberate legacy and security debt is retained for portfolio assessment. Use synthetic quotes only; do not deploy, supply credentials, or connect this sample to real data. No Modernize commands have been run and no scanner findings are asserted.

## Business operations

Rates a property's construction age, prior losses, flood band and alarm protection; calculates an annual premium; returns accept/manual-review/decline eligibility and retains previous quote ratings. A separate legacy JDBC repository retrieves territory loading factors.

## Stack and assessment discussion

- Java **8** source/API/bytecode (`--release 8`), Spring Boot **2.3.12.RELEASE**, Spring MVC/JDBC and `javax.validation`. Built with Microsoft JDK **25.0.5**; Java 8 is the historical runtime baseline, not a validated deployment environment.
- Explicit embedded **H2 1.4.200** and the old Boot-managed Spring/Jackson/Tomcat stack are potential dependency/lifecycle concerns.
- `TerritoryRepository` concatenates territory input into SQL instead of binding it. This is intentional non-production debt, not an example to copy.
- `UnderwritingService` uses static, unbounded process-local state; synchronization does not share ratings between replicas.
- Configuration couples the application to a local-drive H2 database and assumes a plaintext HTTP territory endpoint at `example.invalid`. No schema, seed database, credentials or network invocation is provided.
- HTTP controllers have no authentication layer. Loopback binding is a precaution, not a production security design.

## Safe independent build

From this app folder in PowerShell:

```powershell
# Set JAVA_HOME to your installed JDK 17+ directory.
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
mvn --batch-mode --no-transfer-progress clean verify
```

Modern compiler/Surefire plugins support the host JDK without modernizing the application's target or libraries. The output is a normal build-only JAR under `target`, not an executable Boot bundle. Tests exercise synthetic business logic only; they do not boot Spring, open JDBC, write files or contact endpoints. Maven may download declared dependencies. Do not run the main class or wire this app into the demo recording runtime.
