# 🔌 Auto-SpreadAI POC

> **Salesforce proof-of-concept that calls SPREAD Engineering Intelligence (EI) Graph over GraphQL (`/ein`) — whoami, error reports, vehicle-by-VIN, and logical connections.**

[![Salesforce](https://img.shields.io/badge/Salesforce-00A1E0?style=for-the-badge&logo=salesforce&logoColor=white)](https://salesforce.com)
[![SPREAD](https://img.shields.io/badge/SPREAD_EI_Graph-1a1a2e?style=for-the-badge&logo=data&logoColor=white)](https://www.spread.ai/)
[![Lightning](https://img.shields.io/badge/Lightning-1798C1?style=for-the-badge&logo=salesforce&logoColor=white)](https://developer.salesforce.com/docs/platform/lwc/guide)

Repository: [github.com/carlosvl/auto-spread-ai-poc](https://github.com/carlosvl/auto-spread-ai-poc)

---

## 🚀 Quick Deploy

<div align="center">

[![Deploy to Salesforce](https://img.shields.io/badge/Deploy%20to%20Salesforce-00A1E0?style=for-the-badge&logo=salesforce&logoColor=white)](https://githubsfdeploy.herokuapp.com?owner=carlosvl&repo=auto-spread-ai-poc&ref=main)

**One-click deploy of this repo’s `force-app` metadata to a Salesforce org**

> **Note:** GitHubsfdeploy requires GitHub authorization. If that is not available, use [Workbench](#-option-2-workbench-deployment) or the [CLI](#-option-3-salesforce-cli-deployment) below.

</div>

---

## ✨ Features

### 🧠 **SPREAD EI Graph (server-side)**

- **Whoami**: Calls SPREAD `whoami` via Apex and surfaces name/email in the LWC.
- **Error reports**: Lists dataset `errorReports` with DTCs and related vehicle hints.
- **Vehicle by VIN**: Resolves vehicles with `vehicles(datasetId, where: { vin })` and hydrates a vehicle card (aligned to current tenant SDL).
- **Logical connections**: After resolving a vehicle graph id, queries `vehicle(…, id)` for CAN-style `logicalConnections` when start/end ref codes are supplied.

### 🏗️ **Salesforce packaging**

- **Hierarchy custom setting** `Spread_EIN_Settings__c` for `Api_Token__c`, optional `Base_URL__c`, `Dataset_Id__c` (set in org — do not commit secrets).
- **Remote Site** `Spread_EIN` for `https://salesforce.app.spread.ai`.
- **Permission set** `Spread_EIN_Integration` for integration users.
- **Temporary LWC** `spreadEinWhoAmiTemp` for demos (add to a Lightning App or Home page).

---

## 🚀 Getting Started

### 📋 Prerequisites

- ✅ **Salesforce org** (sandbox, Developer Edition, or scratch) with permission to deploy metadata and use callouts.
- ✅ **SPREAD account** with API access to the EI Graph endpoint and a valid **`X-Api-Token`**.
- ✅ **Git** and [**Salesforce CLI**](https://developer.salesforce.com/tools/sfdxcli) (`sf`) on your machine (for CLI path).
- ✅ **Node.js** (optional, for future LWC Jest or tooling if you extend the bundle).

### 🔧 Installation

Choose one deployment method.

#### 🎯 Option 1: One-Click GitHub Deploy _(Recommended)_

Use the **Deploy to Salesforce** button in [Quick Deploy](#-quick-deploy).

#### 📦 Option 2: Workbench Deployment

1. Download this repository as a ZIP from GitHub: [Download ZIP](https://github.com/carlosvl/auto-spread-ai-poc/archive/refs/heads/main.zip) (or clone and zip the `force-app` tree yourself).
2. Open [Salesforce Workbench](https://workbench.developerforce.com/login.php) and sign in to the target org.
3. Go to **Migration → Deploy**, upload the package, and deploy the **`force-app`** metadata (unpackaged zip layout must match Workbench expectations, or use CLI to generate a zip).

#### 🛠️ Option 3: Salesforce CLI Deployment

##### 3.1 Clone the repository

```bash
git clone https://github.com/carlosvl/auto-spread-ai-poc.git
cd auto-spread-ai-poc
```

##### 3.2 Authorize your org

```bash
sf org login web --alias MyOrg --set-default
```

##### 3.3 Deploy metadata

```bash
sf project deploy start --source-dir force-app --target-org MyOrg
```

---

#### ⚡ Post-Deployment Configuration

1. **Assign permission set**  
   - Setup → Permission Sets → **Spread EIN Integration** → Manage Assignments → add users who will run the integration.

2. **Configure hierarchy custom setting (org default)**  
   - Setup → Custom Settings → **Spread EIN Settings** → Manage (organization level).  
   - Set **API Token** (`Api_Token__c`) to your SPREAD **`X-Api-Token`**.  
   - Set **Dataset Id** (`Dataset_Id__c`) to the dataset URN/id used by `errorReports` / `vehicles`.  
   - Optionally set **Base URL** (`Base_URL__c`) if your tenant uses a non-default EIN host (must still be allowed by Remote Site / Named Credential patterns you adopt).

3. **Confirm Remote Site**  
   - Setup → Remote Site Settings → **Spread_EIN** should be active for `https://salesforce.app.spread.ai` (adjust if you override Base URL).

4. **Add the LWC to a page**  
   - Lightning App Builder → open an App or Home page → drag **SPREAD EIN (temporary)** (`spreadEinWhoAmiTemp`) → Save → Activate.

5. **Validate callouts**  
   - Open the page, expand **Whoami**, then try **Error reports** / **Vehicle** as appropriate.

---

## 🎯 Usage

### 📱 **Using the temporary LWC**

1. Navigate to the Lightning page where you placed **SPREAD EIN (temporary)**.
2. Use **Whoami** / **Error reports** actions as needed.
3. Enter a **17-character VIN** and **Load vehicle** to fetch vehicle details from SPREAD.
4. For **Logical connections**, supply **startCompRefCode** (and optional **endCompRefCode**) per your SPREAD pairing rules, then load.

### 🔄 **GraphQL and SDL**

- Apex builds GraphQL requests documented in `SpreadEinController.cls` and `REPOSITORY_SUMMARY.md`.  
- If SPREAD returns GraphQL errors, read the Apex exception message and align queries with your tenant SDL (schema can evolve).

---

## 🏗️ Technical Architecture

This project includes:

- **1 Lightning Web Component** — `spreadEinWhoAmiTemp`
- **2 Apex classes** — `SpreadEinController`, `SpreadEinControllerTest`
- **1 hierarchy custom setting** — `Spread_EIN_Settings__c` (+ fields)
- **1 Remote Site Setting** — `Spread_EIN`
- **1 Permission set** — `Spread_EIN_Integration`

### Architecture diagram

```mermaid
graph TB
  U[User / Admin] --> P[Lightning page]
  P --> L[spreadEinWhoAmiTemp]
  L --> A[SpreadEinController]
  A --> C[Spread_EIN_Settings__c]
  A --> R[Remote Site]
  R --> S[SPREAD /ein GraphQL]
```

### 🧩 Key components

| Component | Description |
|-----------|-------------|
| `spreadEinWhoAmiTemp` | Temporary UI: whoami, error reports, VIN vehicle lookup, logical connections. |
| `SpreadEinController` | Apex integration: GraphQL POST, parsing, DTOs for LWC. |
| `SpreadEinControllerTest` | `HttpCalloutMock`-based tests for controller branches. |
| `Spread_EIN_Settings__c` | Org-level API token, optional base URL, dataset id. |
| `Spread_EIN` remote site | Allows callouts to the SPREAD host. |

**LLM / structural reference:** see [`REPOSITORY_SUMMARY.md`](./REPOSITORY_SUMMARY.md).

---

## 🤝 Contributing

1. **Fork** [carlosvl/auto-spread-ai-poc](https://github.com/carlosvl/auto-spread-ai-poc).
2. **Create** a feature branch (`git checkout -b feature/your-change`).
3. **Commit** with clear messages (`git commit -m 'Describe the change'`).
4. **Push** and open a **Pull Request**.

### 📝 Development guidelines

- Follow [Salesforce Apex](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_classes_best_practices.htm) and [LWC](https://developer.salesforce.com/docs/component-library/documentation/en/lwc/lwc.intro_security) best practices.
- Keep **secrets out of source**; use custom settings, Named Credentials, or protected custom metadata patterns for production.
- Extend or add tests when changing Apex callout behavior.

---

## 📄 License

This project is licensed under the **MIT License** — see [LICENSE.md](./LICENSE.md).

---

## 🐛 How to report bugs

Use [GitHub Issues](https://github.com/carlosvl/auto-spread-ai-poc/issues).

Please include:

- Steps to reproduce  
- Expected vs actual behavior  
- Salesforce edition/API version (if relevant)  
- Redacted error text (no API tokens)

---

## 🆘 Support

- 📚 **Architecture & file map**: [REPOSITORY_SUMMARY.md](./REPOSITORY_SUMMARY.md)  
- 🐛 **Issues**: [github.com/carlosvl/auto-spread-ai-poc/issues](https://github.com/carlosvl/auto-spread-ai-poc/issues)  
- 🌐 **SPREAD**: [spread.ai](https://www.spread.ai/) and your tenant documentation  

---

## ⚠️ Disclaimer

**This repository is a community proof-of-concept, not an official Salesforce or SPREAD product.** It is provided as-is without warranty. Test in a **sandbox** before production. You are responsible for securing API tokens, org access, and compliance with Salesforce and SPREAD terms of use.

---

<div align="center">

**Built for Salesforce ↔ SPREAD integrations**

⭐ Star the repo if it saves you time.

</div>
