# Caldova-LossAnalytics

**BUILD-ONLY EDUCATIONAL SAMPLE. NOT FOR PRODUCTION.** Contains deliberate legacy/XML/reporting debt for portfolio assessment. Do not deploy, parse untrusted XML, import real financial records or send reports. All test ledger values/products are synthetic. No Modernize assessment or HTML report is generated.

## Business operations

Imports XML monthly loss-ledger slices, aggregates paid loss/reserves/earned premium by product and month, calculates incurred-loss ratios, and exports a real XLSX workbook. A separate operation publishes the workbook to a fixed local filename. Ledger rows are additive accounting slices, not repeated per-claim copies of an entire policy premium.

## Stack and potential assessment categories

- Java **11** source/API/bytecode, Spring Boot **2.5.15**, legacy `javax.xml.parsers`/Servlet APIs; built with Microsoft JDK **25.0.5**. Java 11 is the historical runtime baseline, not a certified deployment environment.
- Explicit **Apache POI OOXML 4.1.2** and **Xerces 2.12.0**, their transitive XML/archive libraries and the older Boot-managed web graph provide meaningful dependency-review targets.
- `LegacyXmlLedgerImporter` uses unhardened JAXP defaults: it does not prohibit DTDs/external entities or cap document size. Its API is wired to the XML report endpoints. Tests contain no DTDs, external references or unsafe payloads.
- DOM parsing, grouping and workbook construction all operate fully in memory without streaming or batch limits.
- `publishLocalReport` writes to a configured local-drive directory and overwrites a fixed filename. It lacks object storage, retention/versioning and multi-replica coordination. Tests do not invoke this filesystem operation.
- Workbook currency values are converted to floating-point cells after decimal aggregation, a legacy reporting precision concern.
- XML endpoints intentionally lack authentication; the unused reporting endpoint assumes plaintext HTTP at `example.invalid`. No external reporting integration is executed.

These are possible architectural/dependency/security issues, not claims about guaranteed assessment detections.

## Safe independent build

From this app folder in PowerShell:

```powershell
# Set JAVA_HOME to your installed JDK 17+ directory.
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
mvn --batch-mode --no-transfer-progress clean verify
```

Current compiler/Surefire tooling supports JDK 25 without upgrading the legacy application. The ordinary JAR under `target` is build-only. Tests parse safe XML strings, assert ratios and write/reopen XLSX bytes in memory; no Spring startup, filesystem report publication, database or network. Maven may download dependencies. Do not run the main class or integrate this app with the demo recording runtime.
