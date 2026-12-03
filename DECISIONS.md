# Decisions log

## 1. Separate `force-app` and `demo` folders
**Decision:** The tool lives in `force-app/`, test data in `demo/`.
**Why:** Only the tool should be deployed to other orgs. Demo data stays in the test org.

## 2. Tooling API through a Named Credential
**Decision:** Apex calls `callout:Tooling` instead of using a session ID or stored password.
**Why:** No secrets in code; Salesforce stores and refreshes the token. Works in any org.

## 3. CI login with OAuth Client Credentials
**Decision:** GitHub Actions logs in with the Client Credentials flow and a Run As user.
**Why:**
- The SFDX auth URL kept failing: the org enforces refresh token rotation, so a stored refresh token stops working after use.
- JWT bearer flow was rejected with "user hasn't approved this consumer", even with pre-authorization and a recorded approval.
- Client Credentials needs no stored refresh token and no user approval.

## 4. Node 22 in the pipeline
**Decision:** `node-version: 22` in `ci.yml`.
**Why:** The current Salesforce CLI crashed on Node 20.

## 5. Week 2, Task 1: how this org stores metadata
| Query | Works with Tooling API? | Result |
| --- | --- | --- |
| Q1 EntityDefinition | | DurableId = |
| Q2 ApexTrigger | | TableEnumOrId shows: |
| Q3 FlowDefinitionView | | TriggerObjectOrEventId shows: |
| Q4 ApexClass | | |
| Q5 Flow (Metadata) | | |