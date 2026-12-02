# Caldova-FraudScreening

**BUILD-ONLY EDUCATIONAL SAMPLE. NOT FOR PRODUCTION.** Deliberate legacy/security debt supports architectural assessment; never deploy, process actual claims, supply secrets or run untrusted templates. All identifiers in tests are synthetic. No Modernize assessment or report has been generated.

## Business operations

Creates duplicate-loss fingerprints from synthetic policy/vendor/date/amount tuples, combines inception timing and near-limit anomalies into investigation scores, and interpolates configurable investigation rule summaries. Repeat submission of the same claim is not counted as a new duplicate.

## Stack and potential assessment categories

- Java **8** source/API/bytecode, Spring Boot **2.3.12.RELEASE**, MVC and the legacy `javax.servlet` era. Built on Microsoft JDK **25.0.5**; historical Java 8 runtime compatibility is not a deployment certification.
- Explicit **Commons Text 1.9** retains the old interpolation behavior associated with unsafe default lookups. `renderLegacyRule` actually uses that legacy interpolator; no exploit templates or external lookup tests are included. Treat rule templates as untrusted until modernized.
- **Commons Codec 1.10** provides intentionally weak MD5 duplicate keys for NONSECRET synthetic business references only, never passwords or authentication. Collision sensitivity merits assessment.
- The unbounded in-memory fingerprint index is neither durable nor shared across application replicas.
- An obsolete Boot-managed Spring/Jackson/Tomcat graph and an unused plaintext `example.invalid` rule-feed setting illustrate dependency and integration-readiness concerns.
- MVC endpoints deliberately have no authentication. Rule-summary requests also update the local screening index, illustrating legacy coupling between evaluation and presentation.

These are source/dependency discussion points, not guaranteed scanner findings.

## Safe independent build

From this app folder in PowerShell:

```powershell
# Set JAVA_HOME to your installed JDK 17+ directory.
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
mvn --batch-mode --no-transfer-progress clean verify
```

Compiler/Surefire tooling is current solely to accommodate JDK 25; the application's Java target/framework remain old. `target` contains a normal build-only JAR. Tests use in-memory synthetic claims and literal rule summaries, with no Spring startup, filesystem, database, network or lookup payloads. Only Maven dependency restoration needs network access. Do not run the main class or integrate this project into the recording runtime.
