---
name: fpsot-permits
description: Permit rules for FPSOT software. Use when writing or reviewing code that declares permit types, issues or amends permits as register filings, records conditions, inspections, deficiencies or plans, runs permit clocks, publishes permit exports or figures, records public notices, hands non-compliance to a case, or emits permit events.
---

# FPSOT permits

Summary of the FPSOT permits specification. It adds no rules of its own.
The spec text in `spec/` wins on any difference. Each line cites its requirement ID.
The model is `model/permits.yaml`, the pack `packs/permits.yaml`; concept schemes are in `vocabularies/`, profiles in `profiles/`, event schemas in `registry/events/`; `examples/check-examples.py` checks the examples in `examples/`.

Each line keeps the strength of its rule: "must" and "must not" are MUST and MUST NOT, "should" and "should not" are SHOULD and SHOULD NOT, "may" is MAY.

Other specs own dates, identifiers, money and geometry (DAT), parties and issued identifiers (DMO), entitlements, filings, assets, encumbrances, extracts and packs (REG), file states, requests, clocks, representation and notifications (APP), cases, notices of intent, exhibits and links (CAS), fee schedules and orders (FEE), bookings (APT), decision records (DEC), 311 issues and handoffs (SRQ), concept schemes (VOC), idempotency and events (API), authorization (IAM), access and business events (OBS), seals (LOG) and scenarios (TST). Cite them; never redefine them (PRM-005).

## Scope, boundary and legal status

- Applies to software that issues and follows the permits of a public body for a place, in any channel; codes, zoning, plan review, discretionary approvals, intake, disputes, scheduling, money, 311, appeals and licensing registers are out of scope (PRM-001).
- A permit is an entitlement of a register, each act a filing; the application is a file, decisions are decision records, enforcement and appeals are cases, fees are fee orders, visits are bookings, a 311 report stays an issue handed off to a case; never redefine APP-030, DEC-024, REG-045 or CAS-060 to CAS-065 (PRM-002).
- State your conformance classes: `permit-service`, `inspection-service`, `export-publisher`, `front-end`, `profile`, `operator` (PRM-003).
- Never claim that a permit, a condition, an inspection or a figure meets a law (PRM-004).
- Take each part from its owner; use the shared definitions of the data types model (DAT-090 to DAT-098), never define a name that an import defines nor a bare `Profile` or `ProfileDefaults`, never define `Condition`, `Deadline` or `Notice` (PRM-005); follow the pinned versions (PRM-006); suites check output only (PRM-007).

## Profiles

- Name the profiles of each permit type; each is a `PermitProfile` in `profiles/`, sources marked read (with the date in force) or `to-be-verified`, archived copies older than the text marked (PRM-010).
- Every value cites a source of its profile, including stalled periods, final-inspection clocks and expiry notices; profiles have their own SemVer; a value that rests only on the by-law, audit or practice of one body (a source marked `exampleOnly`) is `exampleOnly` (PRM-011).
- Take the decision rule, terms, lapse rules, stage lists, deadlines, entry powers, condition authorities, notices of intent, deemed effects, posting duties, appeal routes, name publicity, fee preconditions, transfer mechanism, conformity window, retention and address scheme from a profile; never hard-code one (PRM-012).
- Never activate a permit type while a value it needs is missing (PRM-013).
- `core` defaults: nameless export, counts under ten grouped, the Montréal measure, no deemed decision, no posting duty, counts per stage, exact location for building permits, conformity window supported, stalled and not-started after six months, awaiting close-out after 90 days, expiry notice 30 days before, flags raised within seven days, late entry after one day (PRM-014).
- Ontario and France are comparison data and comparison-only fixture profiles marked `comparisonOnly`; unread values carry `[unverified]` (PRM-015).
- A profile may add a rule, in both languages with sources, and never removes a value of a closed list (PRM-016).

## Permit types and the pack

- A `PermitType` per kind per authority, with a code, SemVer and status `draft`, `active` or `retired`; permits name their type and version (PRM-020).
- One type per issuing authority, one schema for a city with boroughs (PRM-021).
- A type declares its service and form, grant decision type, required documents, stage list, clauses, decision rule, term, lapse rule, service standards, fee schedule, sanctions, name publicity and generalization, and profiles; value-based fees keep their inputs, unit and rule version (PRM-022).
- Two axes: kind from `permit-kinds`, work classes from `permit-work-classes`; a process route or an act is never a kind (PRM-023).
- One required-document list feeds the page, the form and the by-law citation (PRM-024).
- Use `packs/permits.yaml`: asset kind `permit-subject`, identifier schemes, the filing catalog, the classes `permit` and `occupancy-certificate` with their lifecycles; no law in the pack (PRM-025).
- The decision rule (`bound`, `discretionary`, `bound-with-tacit-grant`) and the preconditions come from a profile; evaluate them at completeness; a discretionary grant names its instrument (PRM-026).
- Publish when a permit is needed, the documents, the fee rule, the standard and the sanctions; the permit document prints conditions, inspections, validity and sanctions (PRM-027).

## Lifecycle and filings

- Four separate fields: file state, decision result and outcome, lifecycle state, inspection progress; never one mixed status; plan review, fee due, amendment, appeal and occupancy are not states (PRM-030).
- Store only act-driven states (`issued`, `suspended`, `revoked`, `surrendered`, `cancelled`, `closed`), moved by pack transitions on completed filings; a replay gives the state (PRM-031).
- Compute `not-yet-valid`, `active`, `expired` and `lapsed` at query time from the profile term; never store them (PRM-032).
- Inactivity rules are profile data, `automatic` (lapsed at query time) or `discretionary` (a revoke filing on a decision); notify before expiry and record the `expiry-notice` flag (PRM-033).
- Every act is a filing on the same entitlement naming its decision record; renewal, extension, reinstatement, amendment and transfer never create a new permit; works-started and works-completed are REG-035 holder declarations with `declaredFor` the permit and no row change, effective at the declared instant; a works-started declaration received after an automatic inactivity rule was met never ends `lapsed` (PRM-034).
- Revision = 1 + amendments, shown in the export; an amendment opens a new document set by digest and re-derives the plan (PRM-035).
- A transfer states its cause (`sale`, `succession`, `corporate-reorganization`, `court-order`) and both holders; the mechanism is profile data: by-law, order, none, or `unknown` with a counsel question (PRM-036).
- A stop-work order is a `stop-work` encumbrance with a term, opened and ended by filings, holding until the ending filing or its term end; it blocks stages and close-out on the permit or its subject and is never a state (PRM-037).
- Suspension, revocation and cancellation are filings on a decision record with a `PermitAdverseAct` (ground, case, notice of intent); the notice of intent precedes the decision where the profile asks; the decision is `decided` with an outcome outside the `fullGrantOutcomes` of the permit type, under CAS-066; a failed inspection or missed condition never suspends by itself (PRM-038).
- Close with a `close-out` filing and a `PermitCloseOut` reason; `completed` needs every required stage passed (only by an inspection with its stage, document set and checklist) or waived, a passed or waived final, no open life-safety deficiency, no open blocking condition, no open order or stop-work on the permit or its subject; every other reason holds its proof (computed expiry or lapse with the rule, revoke or surrender filing, holder actor, successor, decision record, stalled flag held plus holder notice); `dormant`, `superseded` and `entered-in-error` are decided filings; works-completed starts the final-inspection clock and the conformity window; an occupancy certificate is a separate entitlement that names its permit in an `OccupancyCertificateLink` and waits for its blocking conditions and life-safety deficiencies (PRM-039).

## Subject

- A `PermitSubject` is_a `Asset`, kind `permit-subject`, with an identifier or address text and a point or a reason (PRM-040).
- Address text in its original language; structured address and geocoding reference from the profile (PRM-041).
- GeoJSON WGS 84 point, longitude first, six decimals, with a `pointSource`; no point needs a reason; projected pairs only in `extensions` (PRM-042).
- An optional site outline by address, never the cadastral polygon; never require a parcel polygon (PRM-043).
- Identifiers in pack schemes, exact issuer form with a search key; formats only when read at the source (PRM-044).
- Never judge zoning, plan or code conformity; record checklist and rule versions and the instrument (PRM-045).

## Conditions

- A `ConditionClause` has a code, version, text and reason in both languages, a legal basis URI and a maintaining body; a type lists its clauses; flag a clause with no basis (PRM-050).
- A `PermitCondition` names its permit, clause and version; its code is the REG condition code; the entitlement lists no code without a condition; acceptance is a recorded consent (PRM-051).
- Each condition has a legal basis URI or `legalBasisMissing`, shown and counted; it names the imposing decision and authority; who may impose is profile data (PRM-052).
- Kind from `permit-condition-kinds`, a trigger, a due date unless `ongoing`, a scope and a stage when scoped (PRM-053).
- A verification method, a security fee order where held, evidence by id and SHA-256 digest (PRM-054).
- State from `permit-condition-states` with history; `discharged`, `not-met` and `waived` need a decision record that names the condition among its input facts (PRM-055).
- Effect from `permit-condition-effects`, applied while open; parcel conditions are encumbrances on the subject (PRM-056).
- `not-met` never alters the permit; it may open an own-motion case; acceptance carries actor and instant, should precede issue (PRM-057).

## Inspections

- An `Inspection` names its permit or subject and case, origin, performer, inspector, mode, result, instants and sealed report (PRM-060).
- Stages come from a profile list or the type, with kind, mandatory flag, source, order and prerequisites; unread stages carry `[unverified]` (PRM-061).
- A stage inspection follows a notice of readiness recorded as requester and instant; the visit is a booking keyed by the application reference, with the inspector as resource; an inspection or a booking on a permit whose stored state is not `issued` or whose computed state is not `active` records why, except a complaint or referral inspection with its case (PRM-062).
- Origin from `inspection-origins`; referral and complaint name their case, except a complaint that an SRQ issue handed off as `inspection`, which names its permit and `issuePublicId`, never the reporter; unrequested inspections are still recorded; others record who asked and when (PRM-063).
- Performer from `inspection-performers`, inspector by an opaque id in lower-case letters, digits and separators, attestation digest for third parties, mode from `inspection-modes`, prior notice recorded where the profile asks; a dwelling inspection records consent or a warrant while the profile marks its entry power to be verified (PRM-064).
- Every inspection that names a stage, whatever its origin, names the approved document set by version and digest and holds a versioned checklist with `yes`, `no` or `not-applicable` items; only such an inspection passes a stage; no free-text result (PRM-065).
- Result from `inspection-results`, never "in progress"; `passed-with-deficiencies`, `not-passed` and `partial` name a deficiency list or a case, `not-ready` and `no-access` a re-inspection or a case, and only cancellations may name `none`; a result never alters the permit (PRM-066).
- A re-inspection names the inspection it repeats; re-inspection fees are fee items (PRM-067).
- Keep the device instant and the record instant; mark late entries; never let a device edit them after sealing (PRM-068).
- Seal each report under LOG-010 with its manifest; correct by a new sealed record; emit the inspection events (PRM-069).

## Deficiencies, overrides and the plan

- A `Deficiency` has a code, provision, severity, comply-by date, finding inspection and state; never free text; life-safety open blocks occupancy and close-out (PRM-070).
- Only a clearing inspection or a decision record clears it; record `coveredBeforeInspection`; orders are cases (PRM-071).
- A later stage passes only after its prerequisites or with a `StageOverride` by a supervisor, never the inspector of that inspection, with a reason and the event (PRM-072).
- Should require supervisor sign-off on a share of results and sample second visits; results never become final by the system alone when such a rule applies (PRM-073).
- Derive an `InspectionPlan` at issue and after each amendment from type, stage list and document set, anchored on the declared work period; with no declared period, no expected date and no overdue stage (PRM-074).
- The plan counts outstanding required stages, gives the next expected event and date, feeds the inspection progress, is core output and appears in the holder view and export (PRM-075).
- Raise `stalled` after the profile period (shorter than the lapse interruption) with no inspection and no filing, `not-started` after the core period with no works-started and no inspection, `overdue` per stage, `awaiting-close-out` once the computed state is expired or lapsed with no close-out; raise each within the core period; flags are events, cleared when their condition ends, shown in the holder view and the export; risk ranking is a profile should (PRM-076).

## Clocks, figures and deemed decisions

- Receipt and completeness are two dated events with actors; the decision clock starts at completeness; decision, issue, declarations and close-out are dated events; no PRM clock class (PRM-080).
- Requests name list items by code; suspend only when every item is on the list; off-list requests have effect `none`; one request per round; late items record a reason (PRM-081).
- Each resubmission is a new file version with its own clock and target (PRM-082).
- Consultations are CAS-083 tasks; the holder view shows who holds the file; dependent approvals are decision links counted apart (PRM-083).
- The inspection clock runs from the notice of readiness; only holder-initiated changes suspend, each suspension matching such a change at its instant; nothing restarts a stopped clock; record the initiator and the instant and emit `inspection.changed` (PRM-084).
- Should publish per type and quarter: received, decided, issued, closed by reason, open count and age, outstanding inspections, processing times as median, p80 and p90 in business days; three measures with median ≤ p80 ≤ p90; count open files; give as-of-right and discretionary apart whenever a discretionary file exists; statutory and agreed-extension shares; computable from the export (PRM-085).
- A deemed decision needs a profile rule, a CAS-065 expiry and a decision record naming the expiry and the sealed set, never written by the permit service; the record is marked `deemed` under DEC-049 and the `PermitDecisionLink` copies it into `deemed`, as CAS-065 does, which follows from a clock expiry with an effect among the input facts; a certificate where the profile gives one (PRM-086).
- Never present intake speed as processing time; never drop a review path silently (PRM-087).

## Notices, enforcement and parties

- A `PublicNotice` has a kind from `public-notice-kinds`, the profile rule and its days; no posting duty in the core (PRM-090).
- Evidence by digest; compute the third-party appeal end from the rule; online publication never replaces a site posting (PRM-091).
- No natural person's name on a notice unless the profile rule says so (PRM-092).
- Non-compliance opens an own-motion case with a notice and due date; orders are case decisions, stop-work also an encumbrance; link cases by id, purpose and state without setting them (PRM-093).
- Work without a permit stays an SRQ issue handed off as `case`; a report about works under a permit may hand off as `inspection`; the case opens on `complaint` with a due date; the inspection has origin `complaint`; a regularization application records its origin and case; the case closes on one of four bases; never hold the reporter (PRM-094).
- Objections are case exhibits of `interested-party`; appeals and reviews are linked cases; the package is the sealed set, decision and conditions; routes are profile data; a derogation is its own case (PRM-095).
- Parties are `Party` records by id; licenses are `PartyIdentification` in issuer form with recorded checks; no competence judgment; representatives act under IAM-061 to IAM-064; no free-text contractor (PRM-096).

## Public export

- A search view of public fields under an `ExportDeclaration`: license, refresh (a duration or `as-needed`, `irregular`, `not-planned`), asOf, last filing, grain, point sources, generalization, threshold, name publicity, inspection outcomes (PRM-100).
- Rows are `PermitExportRow` with number, revision, reference, the axes (lifecycle as `storedState` and `computedState` at `asOf`), the open flags, dates, subject identifiers, point and source, value, dwelling units, outstanding inspections, occupancy date, flagged conditions and link, each column matching the record at `asOf`; no mixed status, no natural person (PRM-101).
- Never a natural person's name; an organization name only on a row whose own permit type sets `holderNamePublic` under a rule of one of its profiles for its kind with a scope other than `none`; professionals stay closed in this release (PRM-102).
- Exact parcel and address for building permits unless the type or a profile generalizes; the point source is one the declaration lists (PRM-103).
- Group counts under the threshold; inspection outcomes as counts per stage only, never an individual result (PRM-104).
- BLDS mapping through `profiles/exports/blds.yaml` and schema.org are informative; mapped statuses derive from the axes; never claim conformance to BLDS (PRM-105).
- Statistics feeds are declared exports (PRM-106).

## Interfaces, events and conformance

- `POST` with `Idempotency-Key` under `/permits`; no in-place change; no delete except a `destroy` filing under REG-093; `POST` searches on persons; `404` for unknown items (PRM-110).
- Send the ten CloudEvents types with actor by opaque id and role, ids, codes and instants only, also as business events (PRM-111).
- Append-only history that cannot be disabled; the permit document is a sealed REG extract; reports are sealed; no own integrity mechanism (PRM-112).
- Retention from the profile under REG-090; never purge a permanent register; migrate open permits with filings, inspections, deficiencies, conditions, plan and cases; states keep changing; a replacement passes the same suite (PRM-113).
- Suites hold types, permits with ordered filings and expected states, subjects, conditions, inspections, deficiencies, overrides, plans, flags, notices, export, figures and bilingual scenarios (PRM-114).
- Synthetic data only; parcel identifiers in forms no register issues; documentation domains; 555-01xx numbers (PRM-115).
- The holder view is an APP projection showing outstanding inspections, open deficiencies and conditions with dates, consultations, the file holder and the clock; no queue, score or staff name; the public page shows existence, scope, axes and close-out by address (PRM-116).
