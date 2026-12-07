# OrgLens – Decisions Log

This file records the important technical decisions in OrgLens: what was decided, why, and what was learned along the way.

---

## 1. Project structure: three package directories

**Decision:** The project is split into three folders:
- `force-app/` – the OrgLens tool itself (Apex, LWC, object, permission set, credentials, prompt template). Deployed by the CI/CD pipeline.
- `demo/` – dummy metadata and data used only to test OrgLens (Demo_Order__c, demo flows, DemoDiscountService, demo trigger, scripts, OrgLens_Demo_Access permission set).
- `agent/` – Agent Script bundles and generated agent metadata (agents, versions, test definitions).

**Why:**
- OrgLens is a generic tool that should work in any org. Keeping demo data separate means the tool can be installed without the demo.
- Agent metadata is *published* with `sf agent publish`, not deployed. Deploying an active agent version fails ("Can't edit an active bot version"), so agent files must stay out of the pipeline.

**How:** `.forceignore` blocks agent metadata inside `force-app/` (`aiAgents`, `aiAgentDefinitionVersions`, `aiAuthoringBundles`, `aiEvaluationDefinitions`). `force-app` stays the default package directory.

---

## 2. Reading metadata through the Tooling API with a Named Credential

**Decision:** Apex calls the Tooling API through the Named Credential `Tooling` → External Credential `OrgLens_Tooling` (OAuth browser flow, principal `OrgLensPrincipal`) → Auth. Provider → External Client App.

**Why:**
- Apex can't read objects like `ApexCodeCoverageAggregate` or `ApexTrigger` metadata with normal SOQL.
- A Named Credential keeps tokens out of code and lets Salesforce handle authentication.
- Access is controlled by a permission set (External Credential principal access).

**Implementation:** `ToolingClient.query(soql)` builds the callout, checks for HTTP 200 and returns the records. Errors throw `ToolingException`, which every action catches and turns into a friendly message.

**Testing:** `ToolingMock` implements `HttpCalloutMock`. It can return one fixed body or different bodies by keyword, so one test can mock several Tooling queries.

---

## 3. Security: user mode everywhere

**Decision:** All queries and DML run in user mode: `WITH USER_MODE`, `insert as user`, `update as user`, `AccessLevel.USER_MODE`.

**Why:** The agent and the UI must never show or change data the user is not allowed to see. This also passes Code Analyzer CRUD/FLS rules.

**Extra protection:** object names typed by users are checked with `Pattern.matches('[A-Za-z0-9_]+', ...)` and `String.escapeSingleQuotes` to prevent SOQL injection.

---

## 4. CI/CD with GitHub Actions

**Decision:** Every pull request runs: Code Analyzer → `sf project deploy validate` with `RunLocalTests`. Every push to `main` runs: Code Analyzer → deploy → agent tests. `main` is protected; all work goes through feature branches and pull requests.

**Node version:** Node 20 crashed the Salesforce CLI (`markAsUncloneable`), so the pipeline uses Node 22.

**Logging in from CI – what was tried:**
1. SFDX auth URL → failed (`RefreshTokenAuthError`) because the org enforces refresh token rotation.
2. JWT bearer flow (External Client App, then Connected App) → failed with "user hasn't approved this consumer", even with pre-authorization and permission sets.
3. **Client Credentials flow → works.** The Connected App "OrgLens CI JWT" has a "Run As" user. The pipeline gets an access token with `curl` and logs in with `sf org login access-token`.

**Secrets:** `SF_CONSUMER_KEY` and `SF_CONSUMER_SECRET` are stored only as GitHub secrets. The token is masked in logs. No keys or certificates are committed (`certs/` is in `.gitignore`).

---

## 5. Test coverage action (Week 1)

**Decision:** `GetTestCoverageAction` reads `ApexCodeCoverageAggregate` and lists classes below a threshold (default 75%).

**Learned:** Coverage data is stale after a deploy until tests run in the org, so new classes showed 0%. Running `sf apex run test --test-level RunLocalTests` fixes it.

---

## 6. Find Automation action

**Decision:** `FindAutomationAction` lists the triggers and record-triggered flows on an object.

**What was learned while building it:**
- Triggers come from the Tooling API (`ApexTrigger WHERE TableEnumOrId = '<object>'`).
- Flows are read from `FlowDefinitionView` with **normal SOQL**, because that query didn't work through the Tooling API.
- In Apex, `TriggerObjectOrEventId` contains the object's **DurableId** (e.g. `01I...`), not its API name. So the service first gets the DurableId from `EntityDefinition` and matches flows by name **or** id.
- The real demo flow API name was `Demo_Order_Amount_Checked`. A query using a guessed name returned nothing.

**Code Analyzer:** the FlowDefinitionView query needed `WITH USER_MODE`, a WHERE clause and a LIMIT to pass the CRUD rule.

---

## 7. Field usage action

**Decision:** `CheckFieldUsageAction` counts how often each custom field is filled in and reports fields below a threshold (default 5%).

**Details:**
- Uses `Schema.describeSObjects(..., SObjectDescribeOptions.DEFERRED)` to avoid eager loading (Code Analyzer rule).
- Skips formula fields and checkboxes, and fields that can't be filtered (e.g. long text), which are reported as "not checked".
- Checks at most 80 fields to stay within query limits.
- The logic is split into small helper methods to keep complexity low.

**Learned:** a test failed because the field was created as `Types__c` instead of `Type__c`. The field was renamed to match the design.

---

## 8. Explaining automation with AI

**Decision:** `ExplainAutomationAction` gets the source of an Apex class, trigger or flow and asks an LLM to explain it in plain English.

**What changed:**
- First version: Prompt Builder template `Explain_Automation` called through `ConnectApi.EinsteinLLM`. It worked in Prompt Builder preview but **failed when called from Apex**, even with the Prompt Template User permission.
- Final version: the **Models API** (`aiplatform.ModelsAPI`, GPT-4o mini) via `ModelsApiPromptClient`.

**Design:** a `PromptClient` interface with two implementations (`ModelsApiPromptClient`, `EinsteinPromptClient`). The service uses the interface, so tests inject a fake client and the AI provider can be swapped without changing the service. Source text is trimmed to 20,000 characters.

---

## 9. Saving findings

**Decision:** `SaveFindingAction` creates an `Org_Finding__c` record (Type, Item, Severity, Suggested Fix, Status; auto-number `F-0000`).

**Details:**
- Invalid types and severities fall back to `Other` and `Medium`.
- The action returns the real finding number, e.g. "Saved finding F-0003…", so the agent can prove the save happened.
- A test with a Minimum Access user proves users without permission can't save.

---

## 10. Agent design (Agent Script)

**Decision:** The agent is written in Agent Script with a **router plus subagents**: `org_analysis`, `findings`, `off_topic`, `ambiguous_question`.

**Problems and fixes:**
- The agent *pretended* to save findings because the router answered by itself → the router now only routes (transitions), and the Findings subagent must call `save_finding` and must never claim a save without a finding number.
- The agent always asks "Save this finding?" before saving, and refuses requests to change or delete metadata (OrgLens is read-only).
- Integer inputs needed `object` + `complex_data_type_name: "lightning__integerType"`.
- The service agent needed an `access:` block with an agent user (Einstein Agent licence) that has the OrgLens User permission set.

---

## 11. Agent tests

**Decision:** 12 agent test cases in `specs/orglens-agent-tests.yaml` (topic, actions and expected outcome), run in the pipeline after deploy with `sf agent test run`.

**Learned:**
- `sf agent generate test-spec` found no agents, so the YAML was written by hand.
- Two tests failed because the agent user couldn't see `Demo_Order__c` → added the `OrgLens_Demo_Access` permission set in `demo/`.
- Two tests expected the wrong topic: "save" requests correctly go to `findings`, so the tests were updated.
- `sf agent test create` needed the `aiEvaluationDefinitions` line in `.forceignore` disabled temporarily; the file was then moved to `agent/`.

---

## 12. Employee agent instead of service agent (Week 3)

**Decision:** Created **OrgLens Assistant** as an **employee agent** (`AgentforceEmployeeAgent`) in addition to the Week 2 service agent.

**Why:**
- Service agents don't appear in the Lightning Agentforce panel. Employee agents do.
- An employee agent runs as the **logged-in user**, so the user-mode security in all actions applies to that real user.

**How:** The CLI template still created a service agent even with `agentType: internal`, so the agent was created in Agent Builder, retrieved into `tmp-retrieve/`, merged with the OrgLens script and moved to `agent/`.

**Publishing rule:** commands that write agent files (`sf agent publish`, `sf agent test create`) need `agent` as the default package directory for a moment; afterwards `sfdx-project.json` and `.forceignore` are set back. Locally the bundle is called `OrgLens_Assistant`; the org adds version suffixes (`_1`, `_2`).

---

## 13. Findings table on the Home page (LWC)

**Context:** Findings saved by the agent were only visible on the Org Findings tab, so users had to leave the Home page to see and close them.

**Decision:** Built the LWC `orgLensFindings` with the Apex controller `FindingController` and placed it on the Home page next to the Agentforce panel.

**Why an LWC and not a standard List View:**
- A List View can show records but has no one-click "Mark fixed" action.
- An LWC refreshes itself and shows success/error toasts.
- It shows front-end skills (LWC, `@wire`, `refreshApex`) next to Apex and Agent Script.

**Design details:**
- `getOpenFindings` is `cacheable=true` so the LWC can use `@wire`. `markFixed` is not cacheable because it changes data.
- Both methods run in user mode, like the agent actions.
- Errors are re-thrown as `AuraHandledException` with `setMessage`, so users see a readable message.
- After "Mark fixed", `refreshApex` reloads the data so the row disappears without reloading the page.

**Tests:** `FindingControllerTest` checks that only open findings are returned, that Mark fixed works, and that a Minimum Access user can't update findings.

**Result:** a finding saved through the Agentforce panel appears in the Home page table and can be closed with one click.