# Salesforce Project Template

This is a template repository for Salesforce DX projects, optimized for AI-assisted development with Cursor and other LLM-powered tools.

## 🚨 IMPORTANT: First Step When Using This Template

**Before you start development, you MUST create a `REPOSITORY_SUMMARY.md` file at the root of your project.**

This file is critical for:
- AI assistants (like Cursor) to understand your codebase
- New developers onboarding to your project
- Maintaining architectural documentation
- Ensuring consistent development patterns

### How to Create Your Repository Summary

Follow the comprehensive instructions in [`docs/how-to-create-repository-summary.md`](docs/how-to-create-repository-summary.md).

**This is not optional** - the REPOSITORY_SUMMARY.md file serves as the primary reference for understanding your project's:
- Architecture and component structure
- Data models and relationships
- Technology stack and dependencies
- Development workflow and patterns
- Integration points
- LLM-specific guidance for AI-assisted development

### Quick Start for Repository Summary

1. Read the instructions: [`docs/how-to-create-repository-summary.md`](docs/how-to-create-repository-summary.md)
2. Create `REPOSITORY_SUMMARY.md` at your project root
3. Follow all sections outlined in the guide
4. Update it regularly as your project evolves

**Time Investment**: 1-2 hours initially, saves countless hours later.

---

## Prerequisites

- [Salesforce CLI](https://developer.salesforce.com/tools/sfdxcli) installed
- [VS Code](https://code.visualstudio.com/) or [Cursor](https://cursor.sh/) with Salesforce extensions
- Node.js and npm installed

## Project Structure

```
.
├── .cursor/                     # Cursor AI configuration
│   └── rules/                   # AI coding rules and guidelines (10 files)
│       ├── Apex Rules.mdc       # fflib patterns (Selector/Service/UoW)
│       ├── apex-best-practices.mdc
│       ├── lwc-best-practices.mdc
│       ├── lwc-jest-tests.mdc
│       ├── lwc-jest-tests-sfdc.mdc
│       ├── Salesforce Quality.mdc
│       ├── repo-shape.mdc
│       ├── Accelerator README.mdc      # (archived - use /readme-generate skill)
│       └── OSPO-Comppliance.mdc        # (archived - use /prepare-opensource skill)
├── .github/                     # GitHub configuration
│   └── TOOLING.md               # Guide for Cursor & Claude Code
├── docs/                        # Project documentation
│   └── how-to-create-repository-summary.md
├── force-app/                   # Main Salesforce source directory
│   └── main/
│       └── default/             # Default package directory
│           ├── classes/         # Apex classes
│           ├── triggers/        # Apex triggers
│           ├── lwc/             # Lightning Web Components
│           ├── aura/            # Aura components
│           ├── objects/         # Custom objects
│           └── ...              # Other metadata types (tabs, flows, etc.)
├── config/                      # Configuration files
│   └── project-scratch-def.json # Scratch org definition
├── .forceignore                 # Files to ignore in Salesforce operations
├── .gitignore                   # Files to ignore in Git
├── AI_ASSISTANT_SETUP.md        # AI assistant configuration guide
├── CLAUDE.md                    # Claude Code instructions (customize!)
├── README.md                    # This file
├── REPOSITORY_SUMMARY.md        # **YOU MUST CREATE THIS - See docs/**
├── SKILLS.md                    # Interactive skills documentation
└── sfdx-project.json            # SFDX project configuration
```

## Getting Started

### 1. Clone this repository

```bash
git clone <repository-url>
cd <repository-name>
```

### 2. Authenticate with your Dev Hub

```bash
sf org login web --set-default-dev-hub --alias DevHub
```

### 3. Create a scratch org

```bash
sf org create scratch --definition-file config/project-scratch-def.json --alias MyScratchOrg --set-default --duration-days 30
```

### 4. Push source to scratch org

```bash
sf project deploy start
```

### 5. Open the scratch org

```bash
sf org open
```

## Development Workflow

1. Make changes to your source code in the `force-app` directory
2. Push changes to your scratch org: `sf project deploy start`
3. Pull changes from your scratch org: `sf project retrieve start`
4. Test your changes in the scratch org
5. Commit your changes to version control

## Useful Commands

- Create scratch org: `sf org create scratch -f config/project-scratch-def.json -a <alias>`
- Push source: `sf project deploy start`
- Pull source: `sf project retrieve start`
- Open org: `sf org open`
- Run Apex tests: `sf apex run test --test-level RunLocalTests`
- Delete scratch org: `sf org delete scratch --target-org <alias>`

## 🤖 AI Coding Assistant Support

This template is optimized for AI-powered development with both **Cursor IDE** and **Claude Code**.

### Included Rules

Pre-configured rules in the `.cursor/rules/` directory (10 files):

**Active Rules** (7 files):
- **`Apex Rules.mdc`**: Apex Enterprise Patterns (fflib) - Selector/Service/Controller patterns
- **`apex-best-practices.mdc`**: General Apex guidelines and best practices
- **`lwc-best-practices.mdc`**: LWC coding standards and security practices
- **`lwc-jest-tests.mdc`**: Jest testing standards for LWC components
- **`lwc-jest-tests-sfdc.mdc`**: Salesforce core-specific test commands
- **`Salesforce Quality.mdc`**: Quality checklist and standards
- **`repo-shape.mdc`**: Project structure reference and navigation

**Archived Rules** (2 files - converted to skills):
- **`Accelerator README.mdc`**: Now available as `/readme-generate` skill
- **`OSPO-Comppliance.mdc`**: Now available as `/prepare-opensource` skill

**Note**: Three internal platform-only rules have been removed (not applicable to accelerators).

### Available Skills

Interactive workflows for complex tasks:
- **`/readme-generate`**: Generate OSPO-compliant README files
- **`/prepare-opensource`**: Validate compliance and prepare for publication

Skills provide step-by-step guidance. See [SKILLS.md](./SKILLS.md) for complete documentation.

### Key Resources

- **[CLAUDE.md](./CLAUDE.md)**: Main instructions for Claude Code (customize for your project)
- **[SKILLS.md](./SKILLS.md)**: Interactive skills documentation
- **[AI_ASSISTANT_SETUP.md](./AI_ASSISTANT_SETUP.md)**: Setup guide and skills vs rules explanation
- **[.github/TOOLING.md](./.github/TOOLING.md)**: Detailed guide for using both Cursor and Claude Code

These resources will automatically guide AI assistants when working with your code.

## Documentation

### Essential Documentation Files

- **`REPOSITORY_SUMMARY.md`** (YOU MUST CREATE THIS): Comprehensive codebase reference
- **`docs/how-to-create-repository-summary.md`**: Instructions for creating your repository summary
- **`README.md`** (this file): Getting started guide

### Creating Your Documentation

When you start your project from this template:

1. **First**: Create `REPOSITORY_SUMMARY.md` following the guide in `docs/`
2. **Then**: Update this README with project-specific information
3. **Maintain**: Keep both files updated as your project evolves

## Additional Resources

- [Salesforce DX Developer Guide](https://developer.salesforce.com/docs/atlas.en-us.sfdx_dev.meta/sfdx_dev/sfdx_dev_intro.htm)
- [Salesforce CLI Command Reference](https://developer.salesforce.com/docs/atlas.en-us.sfdx_cli_reference.meta/sfdx_cli_reference/cli_reference.htm)
- [Lightning Web Components Guide](https://developer.salesforce.com/docs/component-library/documentation/en/lwc)

