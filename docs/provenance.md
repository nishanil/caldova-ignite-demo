# Provenance and redistribution review

This is a fresh-tree consolidation, not an import of any source Git history.
No framework/runtime migration is applied to application code.

| Content | Source and frozen revision |
|---|---|
| Twelve portfolio apps, Oracle and Auto DDL, initial runtime helpers | `nishanil/Caldova-Demo-Portfolio`, legacy snapshot `12fd61afb8a344c348731b4f2b1ca82936c7527a` |
| Original Auto | [puicchan/Caldova-Auto](https://github.com/puicchan/Caldova-Auto/tree/c953ada1b38e7b9fc29255df5a4ac60d61dbb44e), `c953ada1b38e7b9fc29255df5a4ac60d61dbb44e` |
| Original Home | [puicchan/Caldova-Home](https://github.com/puicchan/Caldova-Home/tree/c8a171251060649fb1f824ea5ca9b0e61d301e19), `c8a171251060649fb1f824ea5ca9b0e61d301e19` |
| Original orchestration | [puicchan/CaldovaInsurance](https://github.com/puicchan/CaldovaInsurance/tree/ae0ce422f16947c13fcb745c1f5d4d531f7c95a4), `ae0ce422f16947c13fcb745c1f5d4d531f7c95a4` |
| Five supplemental .NET apps | Portfolio sample baseline `8b54551b9e2a978d68ae0b280db4394c32c4d337` |
| Five supplemental Java apps | Portfolio sample baseline `dd2ea98913097ea3c003150ea64496964d4d2821` |
| Renamed legacy Asset Manager | `nishanil/asset-manager-modernize-demo` legacy snapshot `febb41e05afa36dc45fa5f68426ad7c65ffd6fd9`, based on [ankitsurkar06/Caldova-Asset-Manager](https://github.com/ankitsurkar06/Caldova-Asset-Manager/tree/805cfad168fdbda92fca66ba19395945d25bb18d) |
| PostgreSQL scenario only | Converted PostgreSQL 16.15 DDL for the bundled Oracle schema; not modernized Java code |

Adaptations in this distribution: generated local credentials replace static
Auto login and test signing secrets; credential-free application configuration;
portable documentation/manifest generation; isolated loopback runtime; omitted
Asset Manager cloud-deployment project, publish profiles and their project/solution references; Linux-compatible
`psql` include paths. The original framework targets and business logic remain.

**License blocker:** GitHub metadata for all four linked upstream repositories
reports no repository license; pinned Caldova trees contain no top-level LICENSE,
COPYING or NOTICE. No replacement license is asserted. Keep this consolidation
private pending owner review and permission for redistribution. Do not interpret
public visibility of an upstream repository as a license. Obtain any missing
rights, including rights for inherited sample images, before public release.
Preserve embedded third-party notices in vendored JavaScript, CSS, fonts and other
source; their notices do not license the rest of the application.

Excluded: original histories, modernized branches/application copies, local user
photos, existing database volumes, auth/config exports, ARM environments, binaries,
logs, generated reports, publish profiles and deployment evidence. Static upstream sample/product
assets are retained with their source references; runtime photos are local-only.
