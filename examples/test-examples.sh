#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Tests examples/check-examples.py: the repository passes, and each broken copy fails
# for the reason that its case names. Each case copies the files that the check reads,
# breaks one rule, and expects the check to report that rule. When linkml-validate is on
# the PATH, the examples and the profiles are also validated against the LinkML model.
set -uo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
check="$here/examples/check-examples.py"
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

if ! python3 -I "$check" "$here"; then
  echo "FAIL: the repository itself does not pass"; fail=1
fi

if command -v linkml-validate >/dev/null 2>&1; then
  for f in "$here"/examples/*/permits.json; do
    if ! out=$(linkml-validate -s "$here/model/permits.yaml" -C PermitContainer "$f" 2>&1); then
      echo "FAIL: linkml-validate ${f#"$here"/}:"; echo "$out" | head -5; fail=1
    fi
  done
  for f in "$here"/profiles/*.yaml "$here"/examples/*/profile-*.yaml; do
    if ! out=$(linkml-validate -s "$here/model/permits.yaml" -C PermitProfile "$f" 2>&1); then
      echo "FAIL: linkml-validate ${f#"$here"/}:"; echo "$out" | head -5; fail=1
    fi
  done
  if ! out=$(linkml-validate -s "$here/model/permits.yaml" -C DomainPack "$here/packs/permits.yaml" 2>&1); then
    echo "FAIL: linkml-validate packs/permits.yaml:"; echo "$out" | head -5; fail=1
  fi
  [ $fail -eq 0 ] && echo "ok: linkml-validate accepts the examples, the profiles and the pack"
else
  echo "note: linkml-validate is not installed, so only the structural check runs"
fi

# The concept schemes: each Turtle source passes the checks of the vocabularies specification
# (VOC-054), matches its enumeration of the model (VOC-060 to VOC-063), and its JSON-LD and CSV
# files are generated from it (VOC-050 to VOC-052). vocabularies/check-scheme.py is an unchanged
# copy of model/check-scheme.py of fpsot-spec-vocabularies v0.1.0; it needs rdflib, which comes
# with LinkML.
if python3 -c 'import rdflib' >/dev/null 2>&1; then
  vfail=0
  for ttl in "$here"/vocabularies/*.ttl; do
    n=${ttl%.ttl}
    enum=$(python3 -I -c 'import sys, yaml
m = yaml.safe_load(open(sys.argv[1], encoding="utf-8")); s = "https://fpsot.org/vocabularies/" + sys.argv[2]
print(next(k for k, e in m["enums"].items() if s in (e.get("see_also") or [])))' "$here/model/permits.yaml" "$(basename "$n")")
    if ! out=$(python3 -I "$here/vocabularies/check-scheme.py" "$ttl" "$here/model/permits.yaml" "$enum" 2>&1); then
      echo "FAIL: ${ttl#"$here"/}:"; echo "$out" | head -5; vfail=1
    fi
    for ext in jsonld csv; do
      if ! python3 -I "$here/vocabularies/check-scheme.py" "--$ext" "$ttl" | cmp -s - "$n.$ext"; then
        echo "FAIL: ${n#"$here"/}.$ext is not generated from its Turtle source"; vfail=1
      fi
    done
  done
  [ $vfail -eq 0 ] && echo "ok: the concept schemes pass the checks of the vocabularies specification" || fail=1
else
  echo "note: rdflib is not installed, so the concept schemes are checked only against the model"
fi

# setup_case NAME PYTHON: the script runs in a copy of the repository.
setup_case() {
  local name=$1 script=$2 dir="$tmp/$1"
  mkdir -p "$dir"
  cp -r "$here/model" "$here/packs" "$here/profiles" "$here/registry" "$here/examples" "$here/vocabularies" "$dir/"
  (cd "$dir" && python3 -I -c "import json, os, yaml
def rj(p): return json.load(open(p, encoding='utf-8'))
def wj(p, d): json.dump(d, open(p, 'w', encoding='utf-8'), indent=2, ensure_ascii=False)
def ry(p): return yaml.safe_load(open(p, encoding='utf-8'))
def wy(p, d): yaml.safe_dump(d, open(p, 'w', encoding='utf-8'), allow_unicode=True, sort_keys=False)
QC, IS, KA, SE, RA = 'examples/quebec-construction-permit/', 'examples/inspection-stages/', 'examples/key-stage-attestation/', 'examples/stalled-and-expiry/', 'examples/renewal-amendment-transfer/'
WW, CM, PE, FT, PS = 'examples/work-without-permit/', 'examples/clock-and-measure/', 'examples/public-export/', 'examples/french-tacit-permit/', 'examples/parks-suspension-revocation/'
D = 'permits.json'
CORE, QCP = 'profiles/core.yaml', 'profiles/ca-qc.yaml'
$script") || { echo "FAIL: case $name: the setup script failed"; fail=1; return 1; }
}

# case_fails NAME EXPECTED-REGEX PYTHON: the broken copy fails for the rule that the regex names.
case_fails() {
  local name=$1 want=$2 out
  setup_case "$name" "$3" || return
  if out=$(python3 -I "$check" "$tmp/$name" 2>&1); then
    echo "FAIL: case $name passed but should fail"; fail=1
  elif ! grep -qE -- "$want" <<<"$out"; then
    echo "FAIL: case $name failed for another reason:"; echo "$out" | head -5; fail=1
  else
    echo "ok: case $name fails"
  fi
}

# case_passes NAME PYTHON: the changed copy still passes, which shows that the check accepts it.
case_passes() {
  local name=$1 out
  setup_case "$name" "$2" || return
  if ! out=$(python3 -I "$check" "$tmp/$name" 2>&1); then
    echo "FAIL: case $name should pass:"; echo "$out" | head -5; fail=1
  else
    echo "ok: case $name passes"
  fi
}

# Review focus 1: a permit that never closes.
case_fails close-out-without-reason 'has no close-out record with its reason \(PRM-039\)' \
  'd = rj(QC + D); del d["closeOuts"]; wj(QC + D, d)'
case_fails completed-with-outstanding-inspection 'as completed while 1 required inspections are outstanding \(PRM-039\)' \
  'd = rj(QC + D); p = d["plans"][1]; p["requiredStages"][3] = {"stageCode": "final", "status": "outstanding", "expectedBy": "2026-12-15"}; p["outstandingRequiredCount"] = 1; p["nextExpectedEvent"] = "final"; p["nextExpectedBy"] = "2026-12-15"; wj(QC + D, d)'
case_fails completed-without-passed-final 'required stage final neither passed nor was waived by a decision record \(PRM-039\)' \
  'd = rj(QC + D); d["inspections"][3]["result"] = "not-passed"; d["inspections"][3]["nextStep"] = "re-inspection"; wj(QC + D, d)'
case_fails close-out-with-open-life-safety-deficiency 'while the life-safety deficiency vapor-barrier-gap is open \(PRM-039, PRM-070\)' \
  'd = rj(IS + D); x = d["deficiencies"][0]; x["state"] = "open"; [x.pop(k, None) for k in ("clearedByInspectionId", "clearedAt")]; e = d["entitlements"][0]; f = json.loads(json.dumps(d["filings"][1])); f.update({"id": "019b000d-0000-7000-8000-000000000099", "filingType": "close-out", "sequence": 3, "submittedAt": "2026-08-10T14:00:00Z", "effectiveAt": "2026-08-10T14:00:00Z", "completedAt": "2026-08-10T14:00:00Z"}); f["changes"]["opens"]["entitlements"][0]["lifecycleState"] = "closed"; d["filings"].append(f); e["lifecycleState"] = "closed"; d["closeOuts"] = [{"id": "019b000f-0000-7000-8000-000000000099", "createdAt": "2026-08-10T14:00:00Z", "updatedAt": "2026-08-10T14:00:00Z", "entitlementId": e["id"], "filingId": f["id"], "reason": "completed", "at": "2026-08-10T14:00:00Z", "actor": {"actorId": "agent-permis-0042", "role": "staff"}, "planId": d["plans"][0]["id"]}]; wj(IS + D, d)'
case_fails blocking-condition-not-discharged 'condition fence-screen that blocks close-out is open \(PRM-039, PRM-056\)' \
  'd = rj(QC + D); c = d["conditions"][0]; c["state"] = "open"; c["stateHistory"] = c["stateHistory"][:1]; c["effect"] = "blocks-close-out"; wj(QC + D, d)'
case_fails occupancy-as-permit-state 'stores the lifecycle state occupancy: a time-driven state is computed at query time' \
  'd = rj(QC + D); d["entitlements"][0]["lifecycleState"] = "occupancy"; wj(QC + D, d)'
case_fails close-out-while-order-case-open 'while the order case .* is open \(PRM-039, PRM-094\)' \
  'd = rj(WW + D); k = d["cases"][0]; k["state"] = "open"; del k["closedAt"]; del k["closureBasis"]; wj(WW + D, d)'

# Review focus 2: an inspection skipped or unrecorded.
case_fails later-stage-passed-without-override 'passed while its prerequisite foundation had not passed, with no supervisor override \(PRM-072\)' \
  'd = rj(IS + D); del d["overrides"]; wj(IS + D, d)'
case_fails deficiency-without-comply-by 'complyBy is required in Deficiency' \
  'd = rj(IS + D); del d["deficiencies"][0]["complyBy"]; wj(IS + D, d)'
case_fails in-progress-result 'has .in-progress., which is not a value of InspectionResult' \
  'd = rj(IS + D); d["inspections"][0]["result"] = "in-progress"; wj(IS + D, d)'
case_fails no-derived-plan 'has no derived inspection plan \(PRM-074\)' \
  'd = rj(SE + D); del d["plans"]; wj(SE + D, d)'
case_fails stalled-not-raised 'carries no stalled flag \(PRM-076\)' \
  'd = rj(SE + D); d["flags"] = [f for f in d["flags"] if f["kind"] != "stalled"]; wj(SE + D, d)'
case_fails inspection-without-requester 'records no requester or no request instant \(PRM-063\)' \
  'd = rj(QC + D); del d["inspections"][0]["requestedBy"]; wj(QC + D, d)'
case_fails inspection-without-document-set 'records no approved document set or no checklist \(PRM-065\)' \
  'd = rj(QC + D); del d["inspections"][0]["approvedDocumentSet"]; wj(QC + D, d)'
case_fails inspection-without-sealed-report 'reportSealManifestId is required in Inspection' \
  'd = rj(QC + D); del d["inspections"][0]["reportSealManifestId"]; wj(QC + D, d)'
case_fails third-party-without-attestation 'was performed by a professional and carries no attestation \(PRM-064\)' \
  'd = rj(KA + D); del d["inspections"][0]["attestationDigest"]; wj(KA + D, d)'
case_fails inspector-given-as-name 'names its inspector by a name, not an opaque id \(PRM-064\)' \
  'd = rj(KA + D); d["inspections"][0]["inspectorId"] = "Prénom Exemple"; wj(KA + D, d)'
case_fails outstanding-count-wrong 'counts 0 outstanding stages while 1 are outstanding \(PRM-075\)' \
  'd = rj(IS + D); d["plans"][0]["outstandingRequiredCount"] = 0; wj(IS + D, d)'

# Review focus 3: a condition never verified.
case_fails condition-without-legal-basis 'a condition with no basis is flagged \(PRM-052\)' \
  'd = rj(QC + D); del d["conditions"][0]["legalBasisUri"]; wj(QC + D, d)'
case_fails condition-without-due-date 'has no due date \(PRM-053\)' \
  'd = rj(QC + D); del d["conditions"][0]["dueOn"]; wj(QC + D, d)'
case_fails discharge-without-decision 'moved to discharged with no decision record of the example \(PRM-055\)' \
  'd = rj(QC + D); del d["conditions"][0]["stateHistory"][2]["decisionId"]; wj(QC + D, d)'
case_fails officer-imposed-condition-under-ca-qc 'was imposed by the officer, who may impose none under the rule qc-officer-none of the profile \(PRM-052\)' \
  'd = rj(QC + D); d["conditions"][0]["imposingAuthority"] = "officer"; wj(QC + D, d)'
case_fails suspension-without-decision-record 'has no adverse act record with a decision record of the example \(PRM-038\)' \
  'd = rj(PS + D); del d["adverseActs"]; wj(PS + D, d)'

# Review focus 4: a clock that resets or stretches.
case_fails completeness-not-dated 'was decided and records no dated completeness event \(PRM-080\)' \
  'd = rj(CM + D); a = d["applications"][0]; [a.pop(k) for k in ("completeAt", "completenessActor", "completenessNoticeId")]; wj(CM + D, d)'
case_fails out-of-list-request-suspends 'for items outside the published list suspends the clock \(PRM-081\)' \
  'd = rj(CM + D); d["applications"][0]["informationRequests"][1]["clockEffect"] = "suspends"; wj(CM + D, d)'
case_fails body-reschedule-suspends 'a body-initiated reschedule never suspends \(PRM-084\)' \
  'd = rj(CM + D); k = d["inspections"][1]["clock"]["changes"]; k[1:1] = [{"change": "suspended", "at": "2026-07-02T15:00:00Z"}, {"change": "resumed", "at": "2026-07-08T13:00:00Z"}]; wj(CM + D, d)'
case_fails resubmission-outside-clock 'names the clock resubmission, which the file does not run \(PRM-082\)' \
  'd = rj(CM + D); d["applications"][0]["resubmissions"][0]["clockCode"] = "resubmission"; wj(CM + D, d)'
case_fails figures-drop-open-files 'leave out open files \(PRM-085\)' \
  'd = rj(CM + D); d["figures"][0]["excludesOpen"] = True; wj(CM + D, d)'
case_fails figures-wrong-open-count 'count 0 open files, while the example holds 1 \(PRM-085\)' \
  'd = rj(CM + D); d["figures"][0]["openAtEnd"] = 0; wj(CM + D, d)'
case_fails figures-mean-only 'and not the three measures \(PRM-085\)' \
  'd = rj(CM + D); d["figures"][0]["processingTimes"] = d["figures"][0]["processingTimes"][:1]; wj(CM + D, d)'

# Review focus 5: names that leak.
case_fails natural-person-in-export 'names a natural person \(PRM-101\)' \
  'd = rj(PE + D); d["exportRows"][0]["description"] = "New house of Prénom Exemple"; wj(PE + D, d)'
case_fails row-without-point-source 'gives a point with no geolocation method \(PRM-101\)' \
  'd = rj(PE + D); del d["exportRows"][0]["pointSource"]; wj(PE + D, d)'
case_fails mixed-status-column 'holds a mixed status column status: the four axes stay apart \(PRM-030, PRM-101\)' \
  'd = rj(PE + D); d["exportRows"][0]["status"] = "Inspection Phase"; wj(PE + D, d)'
case_fails organization-name-without-rule 'gives a holder name or license number while the export opens none \(PRM-102\)' \
  'd = rj(PE + D); d["exportRows"][2]["holderOrganizationName"] = "Constructions Exemple inc."; wj(PE + D, d)'
case_fails reporter-in-permit-record 'names a reporter: the permit record never holds the identity of a 311 reporter \(PRM-094, SRQ-077\)' \
  'd = rj(WW + D); d["cases"][0]["reporterName"] = "Prénom Exemple"; wj(WW + D, d)'
case_fails event-holds-name 'holds a name: events hold ids, codes and instants only \(PRM-111, REG-103\)' \
  'p = QC + "events/inspection-recorded.json"; e = rj(p); e["data"]["actor"]["actorId"] = "Prénom Exemple"; wj(p, e)'
case_fails event-without-actor 'actor is required by the schema' \
  'p = QC + "events/plan-changed.json"; e = rj(p); del e["data"]["actor"]; wj(p, e)'

# Review focus 6: a legal point hard-coded in the core.
case_fails law-in-core 'the core profile holds decisionRules, a value of a law \(PRM-012, PRM-014\)' \
  'p = ry(CORE); p["decisionRules"] = [{"code": "x", "kinds": ["building"], "rule": "bound", "issuer": "officer", "sourceIds": ["x"]}]; wy(CORE, p)'
case_fails core-defaults-changed 'the defaults of core are not those of PRM-014 \(PRM-014\)' \
  'p = ry(CORE); p["defaults"]["groupingThreshold"] = 5; wy(CORE, p)'
case_fails profile-value-without-source 'cites unknown, which is not a source of the profile \(PRM-011\)' \
  'p = ry(QCP); p["decisionRules"][0]["sourceIds"] = ["unknown"]; wy(QCP, p)'
case_fails deemed-decision-under-ca-qc 'is a deemed decision while no profile of the permit type gives silence an effect \(PRM-086\)' \
  'd = rj(FT + D); t = d["permitTypes"][0]; t["profiles"] = [{"code": "core", "version": "0.1.0"}, {"code": "ca-qc", "version": "0.1.0"}]; t["decisionRuleCode"] = "qc-municipal-bound"; t["validityTermCode"] = "saint-amable-main-building-one-year"; t["lapseRuleCode"] = "saint-amable-lapse"; wj(FT + D, d)'
case_fails deemed-decision-without-expiry-fact 'names no clock expiry among its input facts \(PRM-086, DEC-042\)' \
  'd = rj(FT + D); d["decisions"][0]["inputFactRefs"] = [r for r in d["decisions"][0]["inputFactRefs"] if r["kind"] != "clock-expiry"]; wj(FT + D, d)'
case_fails unverified-stage-not-marked 'was not read at its source and its label does not say \[unverified\] \(PRM-061\)' \
  'p = IS + "profile-on-comparison.yaml"; y = ry(p); y["stageLists"][0]["stages"][0]["label"]["en"] = "Readiness to construct footings"; wy(p, y)'
case_fails fixture-profile-not-comparison-only 'a profile carried by a fixture is comparison only \(PRM-015\)' \
  'p = FT + "profile-fr-comparison.yaml"; y = ry(p); del y["comparisonOnly"]; wy(p, y)'

# Review focus 7: history broken by new records.
case_fails renewal-as-new-permit 'acts on an entitlement that no earlier filing opened: a renewal, an amendment or a transfer never creates a new permit \(PRM-034\)' \
  'd = rj(RA + D); f = d["filings"][4]; e = f["changes"]["opens"]["entitlements"][0]; e["id"] = "019b0003-0000-7000-8000-000000000099"; e["number"] = {"scheme": "permit-number", "value": "PC-2026-0099", "searchKey": "PC20260099"}; f["changes"]["ends"][0]["entityId"] = e["id"]; d["entitlements"].append(e); wj(RA + D, d)'
case_fails transfer-without-cause 'states no cause of the catalog \(PRM-036, REG-055\)' \
  'd = rj(RA + D); del d["filings"][3]["transferCause"]; wj(RA + D, d)'
case_fails expired-stored-on-permit 'stores the lifecycle state expired: a time-driven state is computed at query time \(PRM-032, REG-045\)' \
  'd = rj(SE + D); d["entitlements"][0]["lifecycleState"] = "expired"; wj(SE + D, d)'
case_fails amendment-without-rederived-plan 'was amended and its plan was not derived again \(PRM-035\)' \
  'd = rj(RA + D); d["plans"] = d["plans"][:1]; wj(RA + D, d)'
case_fails issue-without-decision-record 'filing 1 \(issue\) rests on no decision record of the example \(PRM-034, REG-026\)' \
  'd = rj(QC + D); del d["filings"][0]["decisionIds"]; wj(QC + D, d)'
case_fails revoke-without-decision-record 'filing 6 \(revoke\) rests on no decision record of the example \(PRM-034, REG-026\)' \
  'd = rj(PS + D); del d["filings"][5]["decisionIds"]; wj(PS + D, d)'
case_fails adverse-decision-before-notice-of-intent 'that came before its notice of intent of' \
  'd = rj(PS + D); d["cases"][1]["noticeOfIntentSentAt"] = "2026-04-25T14:00:00Z"; wj(PS + D, d)'
case_fails replay-state-differs 'the replay of the pack gives suspended, not issued \(PRM-031, REG-045\)' \
  'p = PS + "replay.json"; r = rj(p); r["expected"][1]["lifecycleState"] = "issued"; wj(p, r)'
case_fails filing-type-outside-catalog 'has a type outside the catalog of the pack \(PRM-025, REG-021\)' \
  'd = rj(SE + D); d["filings"][1]["filingType"] = "expire"; wj(SE + D, d)'

# Review focus 8: expired permits with work going on.
case_fails expiry-notice-missing 'and no expiry notice is on record \(PRM-033\)' \
  'd = rj(SE + D); d["flags"] = [f for f in d["flags"] if f["kind"] != "expiry-notice"]; wj(SE + D, d)'
case_fails inspection-on-suspended-permit-without-reason 'took place while the permit was suspended, with no recorded reason \(PRM-062\)' \
  'd = rj(PS + D); del d["inspections"][1]["accessReason"]; wj(PS + D, d)'

# Subjects, features and integrity.
case_fails subject-without-point-or-reason 'has neither a point nor a reason for its absence, or both \(PRM-042\)' \
  'd = rj(QC + D); del d["subjects"][0]["point"]; del d["subjects"][0]["pointSource"]; wj(QC + D, d)'
case_fails identifier-scheme-not-declared 'uses the identifier scheme qc-lot, which the pack does not declare \(PRM-044, REG-051\)' \
  'd = rj(QC + D); d["subjects"][0]["identifiers"][0]["scheme"] = "qc-lot"; wj(QC + D, d)'
case_fails features-differ 'its tags differ from the English feature \(PRM-114, TST-032\)' \
  'p = "examples/features/fr/permits.feature"; t = open(p, encoding="utf-8").read().replace("@PRM-039", "@PRM-038", 1); open(p, "w", encoding="utf-8").write(t)'
case_fails weak-digest 'names a weak digest: MD5 and SHA-1 are not used at all \(APP-062\)' \
  'd = rj(QC + D); d["inspections"][0]["approvedDocumentSet"]["digest"]["algorithm"] = "sha-1"; wj(QC + D, d)'
case_fails real-domain-in-example 'which is not a domain reserved for documentation \(PRM-115\)' \
  'd = rj(PE + D); d["exportRows"][0]["link"] = "https://permits.somecity.ca/PC-2026-0005"; wj(PE + D, d)'

# Changes that the rules allow.
case_passes final-stage-waived-by-decision \
  'd = rj(QC + D); p = d["plans"][1]; p["requiredStages"][3] = {"stageCode": "final", "status": "waived", "waivedByDecisionId": d["decisions"][3]["id"]}; d["inspections"] = d["inspections"][:3]; d["bookings"] = d["bookings"][:3]; del d["closeOuts"][0]["finalInspectionId"]; os.remove(QC + "events/inspection-recorded.json"); wj(QC + D, d)'
case_passes organization-name-under-profile-rule \
  'd = rj(PE + D); x = d["exportDeclarations"][0]; x["namePublicity"] = "organizations"; x["namePublicityRuleCode"] = "qc-trade-license-establishment"; d["exportRows"][2]["holderOrganizationName"] = "Constructions Exemple inc."; wj(PE + D, d)'
case_passes stage-override-by-supervisor-kept \
  'd = rj(IS + D); d["overrides"][0]["note"] = "Report filed."; wj(IS + D, d)'
case_passes late-entry-marked \
  'd = rj(QC + D); i = d["inspections"][0]; i["recordedAt"] = "2026-04-17T09:00:00Z"; i["updatedAt"] = i["recordedAt"]; i["lateEntry"] = True; wj(QC + D, d)'

if [ $fail -ne 0 ]; then
  echo "FAIL: at least one check of the examples failed"
  exit 1
fi
echo "ok: every broken copy fails for its rule"
