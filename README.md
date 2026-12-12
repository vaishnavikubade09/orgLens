![CI](https://github.com/vaishnavikubade09/orgLens/actions/workflows/ci.yml/badge.svg)

# OrgLens

**Ask your Salesforce org anything.** OrgLens is an Agentforce employee agent that helps admins and developers understand and clean up any Salesforce org. It finds the automation on an object, test-coverage gaps and unused fields, explains Flows and code in plain English, and saves problems as findings the team can track on the Home page.

![OrgLens on the Home page](docs/images/homepage.png)

## Contents
- [Why OrgLens?](#why-orglens)
- [What it can do](#what-it-can-do)
- [Architecture](#architecture)
- [Built with](#built-with)
- [The five agent actions](#the-five-agent-actions)
- [Project structure](#project-structure)
- [Security](#security)
- [Testing](#testing)
- [Example conversations](#example-conversations)
- [Findings](#findings)
- [Install in another org](#install-in-another-org)
- [Design decisions](#design-decisions)
- [Author](#author)

## Why OrgLens?
Salesforce orgs get messy over the years: triggers and Flows on the same object, classes without tests, fields nobody uses. Finding this normally means clicking through many Setup pages. With OrgLens you ask one question in the Agentforce panel and get an answer in seconds.

## What it can do
| Ask | OrgLens |
| --- | --- |
| "What runs on Demo Order?" | Lists triggers and record-triggered Flows |
| "Which classes are under 75% coverage?" | Lists classes with their coverage |
| "Which Demo Order fields are unused?" | Finds custom fields that are rarely filled in |
| "Explain the Demo_Order_Amount_Checked flow" | Explains it in plain English with AI |
| "Save that as a high finding" | Asks first, then saves an Org Finding |
| "Delete the unused fields" | Refuses – OrgLens is read-only by design |

## Architecture
```mermaid
flowchart TD
    U["Admin or<br/>developer"] -->|"asks in<br/>Agentforce"| A["OrgLens<br/>Assistant<br/>(Agent Script)"]
    G["GitHub<br/>Actions"] -->|"scan, test,<br/>deploy"| C
    A --> C["5 Apex<br/>actions"]
    C --> T["Tooling API<br/>(Named<br/>Credential)"]
    C --> S["SOQL and<br/>Schema"]
    C --> M["Models API<br/>(AI)"]
    C --> F[("Org<br/>Findings")]
    F --> L["Findings<br/>LWC on<br/>Home page"]
```

## Built with
Agentforce · Agent Script · Agentforce DX · Apex (`@InvocableMethod`) · Tooling API via Named Credentials · Models API · Lightning Web Components · GitHub Actions · Salesforce Code Analyzer

## The five agent actions
| Action | What it does | How |
| --- | --- | --- |
| Find Automation | Triggers and record-triggered Flows on an object | Tooling API + `FlowDefinitionView` |
| Get Test Coverage | Classes below a coverage threshold | Tooling API (`ApexCodeCoverageAggregate`) |
| Check Field Usage | Custom fields that are rarely filled in | Schema describe + count queries |
| Explain Automation | Plain-English explanation of a class, trigger or Flow | Source from the Tooling API → Models API |
| Save Finding | Saves a problem as an `Org_Finding__c` record | DML in user mode |

## Project structure
| Folder | Contents | Deployed by |
| --- | --- | --- |
| `force-app/` | Apex, LWC, Org Finding object, permission set, Named/External Credential | The CI/CD pipeline |
| `agent/` | Agent Script bundles and agent test definitions | `sf agent publish` |
| `demo/` | Demo object, Flows, Apex and data with deliberate problems for OrgLens to find | Test org only |
| `specs/` | Agent design, agent spec and agent test spec | – |
| `.github/workflows/` | CI/CD pipeline | – |

## Security
- **Read-only by design:** no action can change or delete metadata, so the agent can't be talked into it.
- Runs as the **logged-in user** (employee agent); all SOQL and DML run in **user mode**.
- Object names from users are validated to prevent SOQL injection.
- One permission set, `OrgLens_User`, controls all access (least privilege).
- No secrets in code: the Tooling API is called through a Named Credential; CI logs in with OAuth Client Credentials stored as GitHub secrets.

## Testing
- **Apex:** <26+> tests, 100% pass. Every OrgLens class has 90%+ coverage, except the AI client, which can't call real AI in tests – a `PromptClient` interface lets tests use a fake AI instead.
- **Agent tests:** 12 test cases in `specs/` check routing, action choice, confirm-before-save and refusals.
- **Code Analyzer:** 0 Critical, 0 High.
- **CI/CD:** every pull request runs Code Analyzer, a validation deploy and all Apex tests. Every merge to `main` deploys and runs the agent tests.

### Example conversations
| Explain automation | Field Unused |
| --- | --- |
| ![Agent explaining automation](docs/images/explain-automation.png) | ![Agent listing field unused](docs/images/field-unused.png) |
| **Saving a finding** |
| ![Agent asking before saving a finding](docs/images/saved-findings.png) |

### Findings
Saved findings appear in the **OrgLens Findings** table on the Home page, where they can be closed with **Mark fixed**.
![An Org Finding record saved by the agent](docs/images/finding-record.png)

## Install in another org
1. Create an External Client App and Auth. Provider, then authenticate the `OrgLens_Tooling` External Credential (see DECISIONS.md).
2. Update the `Tooling` Named Credential URL to that org's My Domain.
3. Deploy the tool:
   `sf project deploy start --source-dir force-app --target-org <alias>`
4. Publish and activate the agent:
   `sf agent publish authoring-bundle --api-name OrgLens_Assistant --target-org <alias>`
   `sf agent activate --api-name OrgLens_Assistant --target-org <alias>`
5. Assign the `OrgLens_User` permission set and add **OrgLens Findings** to the Home page.
6. Optional – demo data:
   `sf project deploy start --source-dir demo --target-org <alias>`
   `sf apex run --file demo/scripts/createOrders.apex --target-org <alias>`

## Design decisions
See [DECISIONS.md](DECISIONS.md) for the full story: why CI uses Client Credentials, why agent files are published rather than deployed, how Flows are matched by object ID, why AI calls go through the Models API, and more.

## Author
[**Vaishnavi Kubade**](https://www.linkedin.com/in/vaishnavi-kubade-9b7aa11bb/) – Salesforce Developer
