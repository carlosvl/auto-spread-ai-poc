# REPOSITORY_SUMMARY.md — Auto-SpreadAI POC

LLM-oriented overview of this Salesforce DX project. Update when metadata or integrations change.

## Overview

Proof-of-concept Salesforce integration with **SPREAD** [Engineering Intelligence (EI) Graph](https://www.spread.ai/) via GraphQL over **`POST …/ein`** (default host `https://salesforce.app.spread.ai/ein`). Apex performs server-side callouts with **`X-Api-Token`**; a temporary LWC provides a minimal UI (whoami, error reports, vehicle by VIN, logical connections).

## Technology stack

- Salesforce DX (source format), API **60.0** (`sfdx-project.json`)
- **Apex** (`@AuraEnabled` for LWC): `SpreadEinController`, tests in `SpreadEinControllerTest`
- **LWC**: `spreadEinWhoAmiTemp` (temporary demo; add to App/Home page in App Builder)
- **Hierarchy custom setting**: `Spread_EIN_Settings__c` (org default) — `Api_Token__c`, optional `Base_URL__c`, `Dataset_Id__c`
- **Remote Site**: `Spread_EIN` → `https://salesforce.app.spread.ai`
- **Permission set**: `Spread_EIN_Integration` (assign to integration users)

## Architecture (high level)

```mermaid
graph LR
  LWC[spreadEinWhoAmiTemp LWC] --> Apex[SpreadEinController]
  Apex --> RS[Remote Site Spread_EIN]
  RS --> SPREAD[SPREAD /ein GraphQL]
  Apex --> CS[Spread_EIN_Settings__c]
```

- **LWC** calls Apex imperatively (`getWhoAmI`, `getErrorReports`, `getVehicleByVin`, `getLogicalConnectionsForVin`).
- **Apex** reads org-default custom setting, builds JSON GraphQL body (`query`, `variables`, `operationName`), `Http.post` to EIN URL, parses `data` / throws on GraphQL `errors`.
- **Vehicle by VIN**: `vehicles(datasetId, where: { vin: $vin })` for list lookup; **`vehicle(datasetId, id)`** for logical connections after resolving graph id. Field selections match tenant SDL (e.g. `countryOfDelivery` scalar, `modelSeries` / `variant.name` strings, localized plant `name { en }`).

## Key files

| Area | Path |
|------|------|
| Apex controller | `force-app/main/default/classes/SpreadEinController.cls` |
| Apex tests | `force-app/main/default/classes/SpreadEinControllerTest.cls` |
| LWC bundle | `force-app/main/default/lwc/spreadEinWhoAmiTemp/` |
| Custom setting object | `force-app/main/default/objects/Spread_EIN_Settings__c/` |
| Remote site | `force-app/main/default/remoteSiteSettings/Spread_EIN.remoteSite-meta.xml` |
| Permission set | `force-app/main/default/permissionsets/Spread_EIN_Integration.permissionset-meta.xml` |

## Data model (metadata)

- **`Spread_EIN_Settings__c`** (hierarchy custom setting): secrets and config must not be committed; set in target org after deploy.
- **`Api_Token__c`**: Text(255) — long tokens may require Named Credential / External Credential in a hardened design.

## Development workflow

1. Authorize org: `sf org login web --alias MyOrg`
2. Deploy: `sf project deploy start --source-dir force-app --target-org MyOrg`
3. Configure custom setting + assign permission set + add LWC to a Lightning page.
4. Run tests (when org allows): `sf apex run test --tests SpreadEinControllerTest --target-org MyOrg`

## Integration constraints

- **CSP**: LWC cannot call arbitrary localhost URLs; debug via toasts / Apex logs, not browser ingest to dev servers.
- **GraphQL SDL** is tenant/version-specific; errors in `AuraHandledException` text should be reconciled with current SPREAD EIN schema.
- **Remote site** must cover the host used in `Base_URL__c` or the default `salesforce.app.spread.ai`.

## Related docs

- Human-facing setup and install: root **`README.md`**
- Template docs retained from parent project: `docs/`, `CLAUDE.md`, `SKILLS.md`
