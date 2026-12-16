#!/usr/bin/env bash
# SPDX-License-Identifier: Apache-2.0
# Tests examples/check-examples.py: the repository passes, and each broken copy fails
# for the reason that its case names. Each case copies the files that the check reads,
# breaks one rule, and expects the check to report that rule. When linkml-validate is on
# the PATH, the examples, the profiles and the pack are also validated against the LinkML model.
#
# FPSOT_EXAMPLE_TOOLS=required, which the action setup-example-tools of fpsot-org/GitHub-Actions
# sets in CI, makes a missing LinkML, rdflib or pyshacl fail the run. Without it, as on a
# workstation, the steps that need a missing tool are skipped with a note.
set -uo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
check="$here/examples/check-examples.py"
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

missing=""
command -v linkml-validate >/dev/null 2>&1 || missing="$missing linkml-validate"
python3 -c 'import rdflib' >/dev/null 2>&1 || missing="$missing rdflib"
python3 -c 'import pyshacl' >/dev/null 2>&1 || missing="$missing pyshacl"
if [ -n "$missing" ] && [ "${FPSOT_EXAMPLE_TOOLS:-}" = required ]; then
  echo "FAIL: FPSOT_EXAMPLE_TOOLS=required, but these tools are missing:$missing"
  echo "Install them with the action setup-example-tools of fpsot-org/GitHub-Actions, or unset the variable."
  exit 1
fi

if ! python3 -I "$check" "$here"; then
  echo "FAIL: the repository itself does not pass"; fail=1
fi

# LinkML validation against the model. A field inspection booked as a full booking of the
# appointments model (gap 3) is validated against the imported appointments model.
if command -v linkml-validate >/dev/null 2>&1; then
  lfail=0
  lv() {
    local out
    if ! out=$(linkml-validate -s "$1" -C "$2" "$3" 2>&1); then
      echo "FAIL: linkml-validate $2 ${3#"$here"/}:"; echo "$out" | head -5; lfail=1
    fi
  }
  for f in "$here"/examples/*/permits.json; do lv "$here/model/permits.yaml" PermitContainer "$f"; done
  for f in "$here"/profiles/*.yaml "$here"/examples/*/profile-*.yaml; do lv "$here/model/permits.yaml" PermitProfile "$f"; done
  lv "$here/model/permits.yaml" DomainPack "$here/packs/permits.yaml"
  for f in "$here"/examples/*/appointments.json; do lv "$here/model/imports/appointments.yaml" AppointmentsContainer "$f"; done
  if [ $lfail -eq 0 ]; then echo "ok: linkml-validate accepts the examples, the profiles, the pack and the full bookings"; else fail=1; fi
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
CORE, QCP, FRP = 'profiles/core.yaml', 'profiles/ca-qc.yaml', FT + 'profile-fr-comparison.yaml'
def closeout(d, reason, at, role='staff', **extra):
    e = d['entitlements'][0]; f = json.loads(json.dumps(d['filings'][0])); n = len(d['filings']) + 1
    f.update({'id': '019b000d-0000-7000-8000-00000000009' + str(n), 'filingType': 'close-out', 'sequence': n, 'submittedAt': at, 'effectiveAt': at, 'completedAt': at, 'decisionIds': [d['decisions'][0]['id']]})
    f['changes'] = {'ends': [{'kind': 'entitlement', 'entityId': e['id']}], 'opens': {'entitlements': [dict(e, lifecycleState='closed')]}}
    d['filings'].append(f); e['lifecycleState'] = 'closed'
    co = {'id': '019b000f-0000-7000-8000-000000000099', 'createdAt': at, 'updatedAt': at, 'entitlementId': e['id'], 'filingId': f['id'], 'reason': reason, 'at': at, 'actor': {'actorId': 'agent-permis-0042', 'role': role}}
    co.update(extra); d.setdefault('closeOuts', []).append(co)
def flag(d, kind, at, **extra):
    f = {'id': '019b0012-0000-7000-8000-000000000099', 'createdAt': at, 'updatedAt': at, 'entitlementId': d['entitlements'][0]['id'], 'kind': kind, 'raisedAt': at, 'raisedBy': {'actorId': 'service-permis', 'role': 'service'}, 'ruleCode': 'core-defaults'}
    f.update(extra); d.setdefault('flags', []).append(f); return f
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
  'd = rj(IS + D); x = d["deficiencies"][0]; x["state"] = "open"; [x.pop(k, None) for k in ("clearedByInspectionId", "clearedAt")]; e = d["entitlements"][0]; f = json.loads(json.dumps(d["filings"][0])); f.update({"id": "019b000d-0000-7000-8000-000000000099", "filingType": "close-out", "sequence": 3, "submittedAt": "2026-08-10T14:00:00Z", "effectiveAt": "2026-08-10T14:00:00Z", "completedAt": "2026-08-10T14:00:00Z"}); f["changes"]["opens"]["entitlements"][0]["lifecycleState"] = "closed"; d["filings"].append(f); e["lifecycleState"] = "closed"; d["closeOuts"] = [{"id": "019b000f-0000-7000-8000-000000000099", "createdAt": "2026-08-10T14:00:00Z", "updatedAt": "2026-08-10T14:00:00Z", "entitlementId": e["id"], "filingId": f["id"], "reason": "completed", "at": "2026-08-10T14:00:00Z", "actor": {"actorId": "agent-permis-0042", "role": "staff"}, "planId": d["plans"][0]["id"]}]; wj(IS + D, d)'
case_fails blocking-condition-not-discharged 'condition fence-screen that blocks close-out is open \(PRM-039, PRM-056\)' \
  'd = rj(QC + D); c = d["conditions"][0]; c["state"] = "open"; c["stateHistory"] = c["stateHistory"][:1]; c["effect"] = "blocks-close-out"; wj(QC + D, d)'
case_fails occupancy-as-permit-state 'stores the lifecycle state occupancy: a time-driven state is computed at query time' \
  'd = rj(QC + D); d["entitlements"][0]["lifecycleState"] = "occupancy"; wj(QC + D, d)'
case_fails close-out-while-order-case-open 'while the order case .* is open \(PRM-039, PRM-094\)' \
  'd = rj(WW + D); k = d["cases"][0]; k["state"] = "open"; del k["closedAt"]; del k["closureBasis"]; wj(WW + D, d)'
case_fails enforcement-case-on-subject-open-at-close-out 'while the order case .* is open \(PRM-039, PRM-094\)' \
  'd = rj(WW + D); k = d["cases"][0]; k["state"] = "open"; del k["closedAt"]; del k["closureBasis"]; del k["entitlementId"]; wj(WW + D, d)'
# Every close-out reason other than completed rests on the fact that it names.
case_fails dormant-with-open-life-safety 'as dormant while the life-safety deficiency vapor-barrier-gap is open \(PRM-039, PRM-070\)' \
  'd = rj(IS + D); x = d["deficiencies"][0]; x["state"] = "open"; [x.pop(k, None) for k in ("clearedByInspectionId", "clearedAt")]; fl = flag(d, "stalled", "2026-02-01T05:00:00Z"); closeout(d, "dormant", "2026-08-10T14:00:00Z", decisionId=d["decisions"][0]["id"], stalledFlagId=fl["id"], holderNoticeNotificationId="019b0009-0000-7000-8000-000000000099"); wj(IS + D, d)'
case_fails dormant-before-stalled-period 'as dormant before the stalled flag held for the period of the profile \(PRM-039, PRM-076\)' \
  'd = rj(IS + D); fl = flag(d, "stalled", "2026-07-01T05:00:00Z"); closeout(d, "dormant", "2026-08-10T14:00:00Z", decisionId=d["decisions"][0]["id"], stalledFlagId=fl["id"], holderNoticeNotificationId="019b0009-0000-7000-8000-000000000099"); wj(IS + D, d)'
case_fails dormant-without-holder-notice 'as dormant names no notice to the holder \(PRM-039, APP-084\)' \
  'd = rj(IS + D); fl = flag(d, "stalled", "2026-02-01T05:00:00Z"); closeout(d, "dormant", "2026-08-10T14:00:00Z", decisionId=d["decisions"][0]["id"], stalledFlagId=fl["id"]); wj(IS + D, d)'
case_fails expired-before-validity-end 'as expired while the computed state at 2026-08-10T14:00:00Z is active: the validity had not ended \(PRM-032, PRM-039\)' \
  'd = rj(IS + D); closeout(d, "expired", "2026-08-10T14:00:00Z"); wj(IS + D, d)'
case_fails revoked-without-revoke-filing 'as revoked while the stored state before it is issued: no revoke filing ended the permit \(PRM-038, PRM-039\)' \
  'd = rj(IS + D); closeout(d, "revoked", "2026-08-10T14:00:00Z"); wj(IS + D, d)'
case_fails lapsed-without-lapse-rule 'as lapsed names no automatic inactivity rule of a profile of the permit type \(PRM-033, PRM-039\)' \
  'd = rj(IS + D); closeout(d, "lapsed", "2026-08-10T14:00:00Z", lapseRuleCode="on-discretionary-revocation"); wj(IS + D, d)'
case_fails superseded-without-successor 'as superseded names no other entitlement of the example that replaces it \(PRM-039\)' \
  'd = rj(IS + D); closeout(d, "superseded", "2026-08-10T14:00:00Z", decisionId=d["decisions"][0]["id"]); wj(IS + D, d)'
case_fails entered-in-error-without-decision 'as entered-in-error is a close-out that the body decides and rests on no decision record named by its filing \(PRM-034, PRM-039\)' \
  'd = rj(IS + D); closeout(d, "entered-in-error", "2026-08-10T14:00:00Z"); wj(IS + D, d)'
case_fails withdrawn-by-holder-by-staff 'as withdrawn-by-holder by an actor in the role staff, not the holder or the representative \(PRM-039\)' \
  'd = rj(IS + D); closeout(d, "withdrawn-by-holder", "2026-08-10T14:00:00Z"); wj(IS + D, d)'
# Stop-work orders hold until the filing that ends them and bind the permit and its subject.
case_fails stage-passed-under-stop-work 'passed while a stop-work encumbrance held on the permit or on its subject \(PRM-037\)' \
  'd = rj(WW + D); d["filings"][2]["changes"] = {"ends": [{"kind": "encumbrance", "entityId": "019b0017-0000-7000-8000-000000000099"}]}; wj(WW + D, d)'
case_fails close-out-under-future-stop-work 'as completed while a stop-work encumbrance holds on the permit or on its subject \(PRM-037, PRM-039\)' \
  'd = rj(WW + D); d["filings"][2]["changes"] = {"ends": [{"kind": "encumbrance", "entityId": "019b0017-0000-7000-8000-000000000099"}]}; d["encumbrances"][0]["term"]["end"] = "2027-09-01"; wj(WW + D, d)'
# The occupancy certificate names its permit and waits for the blocking conditions.
case_fails occupancy-with-open-blocking-condition 'issued while the condition fence-screen that blocks occupancy was open \(PRM-039, PRM-056\)' \
  'd = rj(QC + D); c = d["conditions"][0]; c["state"] = "open"; c["stateHistory"] = c["stateHistory"][:1]; wj(QC + D, d)'
case_fails occupancy-without-permit-link 'names no permit of the example: the certificate is linked to its permit by id, never through the subject alone \(PRM-039\)' \
  'd = rj(QC + D); del d["occupancyLinks"]; wj(QC + D, d)'
# A permit that never starts, or that expired or lapsed, is flagged and shown as such.
case_fails never-started-not-flagged 'has no works-started declaration and no inspection since its issue and carries no not-started flag \(PRM-076\)' \
  'd = rj(KA + D); d["filings"] = d["filings"][:1]; d["inspections"] = []; p = d["plans"][0]; p["requiredStages"][1] = {"stageCode": "foundation", "status": "outstanding", "expectedBy": "2026-07-15"}; p["outstandingRequiredCount"] = 3; p["nextExpectedEvent"] = "foundation"; p["nextExpectedBy"] = "2026-07-15"; d["flags"] = [f for f in d["flags"] if f["kind"] != "stalled"]; d["permitTypes"][0].pop("lapseRuleCode"); wj(KA + D, d)'
case_fails lapsed-not-flagged-for-close-out 'is lapsed since 2026-05-30 with no close-out and carries no awaiting-close-out flag \(PRM-076\)' \
  'd = rj(SE + D); d["flags"] = [f for f in d["flags"] if f["kind"] != "awaiting-close-out"]; wj(SE + D, d)'
case_fails expired-not-flagged-for-close-out 'is expired since 2028-04-01 with no close-out and carries no awaiting-close-out flag \(PRM-076\)' \
  'd = rj(IS + D); d["exportedAt"] = "2028-09-01T10:00:00Z"; wj(IS + D, d)'
case_fails lapsed-shown-active 'gives the computed state active while the dates and the lapse rules at 2026-09-01T05:00:00Z give lapsed \(PRM-032, PRM-101\)' \
  'd = rj(PE + D); d["filings"].pop(1); d["filings"][1]["sequence"] = 2; d["exportDeclarations"][0]["lastFilingSequence"] = 2; d["inspections"] = []; p = d["plans"][0]; p["requiredStages"][0] = {"stageCode": "footings", "status": "outstanding", "expectedBy": "2026-05-15"}; p["outstandingRequiredCount"] = 4; p["nextExpectedEvent"] = "footings"; p["nextExpectedBy"] = "2026-05-15"; [(r.pop("worksStartedOn"), r.update({"outstandingRequiredInspections": 4, "inspectionProgress": "not-started"})) for r in d["exportRows"][:2]]; wj(PE + D, d)'
case_fails expired-shown-active 'gives the computed state active while the dates and the lapse rules at 2027-05-01T05:00:00Z give expired \(PRM-032, PRM-101\)' \
  'd = rj(PE + D); d["exportedAt"] = "2027-05-01T05:00:00Z"; d["exportDeclarations"][0]["asOf"] = "2027-05-01T05:00:00Z"; d["permitTypes"][0].pop("lapseRuleCode"); wj(PE + D, d)'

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
  'd = rj(CM + D); d["flags"] = [f for f in d["flags"] if f["kind"] != "stalled"]; wj(CM + D, d)'
case_fails stalled-raised-late 'was flagged stalled late, on 2026-11-29T05:00:00Z \(PRM-076\)' \
  'd = rj(CM + D); f = [f for f in d["flags"] if f["kind"] == "stalled"][0]; f["raisedAt"] = "2026-11-29T05:00:00Z"; wj(CM + D, d)'
case_fails overdue-not-raised 'expected the stage final by 2026-11-30 and carries no overdue flag for the stage final \(PRM-076\)' \
  'd = rj(IS + D); d["flags"] = []; wj(IS + D, d)'
case_fails not-passed-without-follow-up 'has the result not-ready and names the next step none, which that result does not allow' \
  'd = rj(IS + D); d["inspections"][0]["nextStep"] = "none"; wj(IS + D, d)'
case_fails deficiency-list-without-deficiency 'names a deficiency list as its next step and records no deficiency \(PRM-066, PRM-070\)' \
  'd = rj(IS + D); i = d["inspections"][4]; del i["deficiencyIds"]; d["deficiencies"] = []; d["inspections"][5].pop("reinspectionOfId"); wj(IS + D, d)'
case_fails unrequested-inspection-passes-final 'required stage final was passed by an inspection with no approved document set or no checklist \(PRM-039, PRM-065\)' \
  'd = rj(QC + D); i = d["inspections"][3]; i["origin"] = "unrequested"; [i.pop(k) for k in ("requestedBy", "requestedAt", "approvedDocumentSet", "checklist", "bookingId")]; d["bookings"] = d["bookings"][:3]; wj(QC + D, d)'
case_fails stage-inspection-without-checklist-whatever-origin 'names a stage and records no approved document set or no checklist, whatever its origin \(PRM-065\)' \
  'd = rj(QC + D); i = d["inspections"][2]; i["origin"] = "unrequested"; [i.pop(k) for k in ("requestedBy", "requestedAt", "checklist")]; wj(QC + D, d)'
case_fails inspection-on-expired-permit-without-reason 'took place while the permit was expired, with no recorded reason \(PRM-062\)' \
  'd = rj(QC + D); d["entitlements"][0]["validity"]["end"] = "2026-05-01"; [e.__setitem__("validity", {"start": "2026-03-02", "end": "2026-05-01"}) for f in d["filings"] for e in f.get("changes", {}).get("opens", {}).get("entitlements", []) if e["entitlementClass"] == "permit"]; wj(QC + D, d)'
case_fails dwelling-inspection-without-consent-or-warrant 'entered a dwelling while the entry power lcv-411 of the profile is to be verified on dwellings, and records neither the consent of the occupant nor a warrant \(PRM-064\)' \
  'd = rj(QC + D); d["inspections"][0]["dwelling"] = True; wj(QC + D, d)'
case_fails inspection-without-requester 'records no requester or no request instant \(PRM-063\)' \
  'd = rj(QC + D); del d["inspections"][0]["requestedBy"]; wj(QC + D, d)'
case_fails inspection-without-document-set 'records no approved document set or no checklist, whatever its origin \(PRM-065\)' \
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
case_fails body-reschedule-restarts-clock 'its clock started twice; nothing restarts an inspection clock \(PRM-084\)' \
  'd = rj(CM + D); k = d["inspections"][1]["clock"]["changes"]; k[1:1] = [{"change": "stopped", "at": "2026-07-02T15:00:00Z"}, {"change": "started", "at": "2026-07-02T15:00:00Z"}]; wj(CM + D, d)'
case_fails suspension-without-holder-change-at-instant 'suspended at 2026-06-03T13:00:00Z while no change of the holder is on record at that instant' \
  'd = rj(CM + D); d["inspections"][0]["clock"]["changes"][1]["at"] = "2026-06-03T13:00:00Z"; wj(CM + D, d)'
case_fails booking-change-without-instant 'was changed and does not say when \(PRM-084\)' \
  'd = rj(CM + D); del d["bookings"][1]["changedAt"]; wj(CM + D, d)'
case_fails resubmission-outside-clock 'names the clock resubmission, which the file does not run \(PRM-082\)' \
  'd = rj(CM + D); d["applications"][0]["resubmissions"][0]["clockCode"] = "resubmission"; wj(CM + D, d)'
case_fails figures-drop-open-files 'leave out open files \(PRM-085\)' \
  'd = rj(CM + D); d["figures"][0]["excludesOpen"] = True; wj(CM + D, d)'
case_fails figures-wrong-open-count 'count 0 open files, while the example holds 1 \(PRM-085\)' \
  'd = rj(CM + D); d["figures"][0]["openAtEnd"] = 0; wj(CM + D, d)'
case_fails figures-missing-measures 'and not the three measures \(PRM-085\)' \
  'd = rj(CM + D); d["figures"][0]["processingTimes"] = d["figures"][0]["processingTimes"][:1]; wj(CM + D, d)'
case_fails figures-percentiles-out-of-order 'which are not in order \(PRM-085\)' \
  'd = rj(CM + D); d["figures"][0]["processingTimes"][0]["p80Days"] = 70; wj(CM + D, d)'
case_fails figures-mix-discretionary 'as-of-right and discretionary files are given apart \(PRM-085\)' \
  'd = rj(CM + D); g = d["figures"][0]; g["discretionaryCount"] = 1; g["asOfRightCount"] = 1; wj(CM + D, d)'

# Review focus 5: names that leak.
case_fails natural-person-in-export 'names a natural person \(PRM-101\)' \
  'd = rj(PE + D); d["exportRows"][0]["description"] = "New house of Prénom Exemple"; wj(PE + D, d)'
case_fails row-without-point-source 'gives a point with no geolocation method \(PRM-101\)' \
  'd = rj(PE + D); del d["exportRows"][0]["pointSource"]; wj(PE + D, d)'
case_fails mixed-status-column 'holds a mixed status column status: the four axes stay apart \(PRM-030, PRM-101\)' \
  'd = rj(PE + D); d["exportRows"][0]["status"] = "Inspection Phase"; wj(PE + D, d)'
case_fails organization-name-without-rule 'gives a holder name or license number while the export opens none \(PRM-102\)' \
  'd = rj(PE + D); d["exportRows"][2]["holderOrganizationName"] = "Constructions Exemple inc."; wj(PE + D, d)'
case_fails organization-name-on-building-permit 'gives a holder name or license number while its permit type construction-residentielle opens none under a rule of a profile for its kind \(PRM-102\)' \
  'd = rj(PE + D); x = d["exportDeclarations"][0]; x["namePublicity"] = "organizations"; x["namePublicityRuleCode"] = "qc-trade-license-establishment"; d["exportRows"][2]["holderOrganizationName"] = "Constructions Exemple inc."; wj(PE + D, d)'
case_fails name-rule-of-another-kind 'opens the name of the holder with no name publicity rule of a profile \(PRM-102\)' \
  'd = rj(PE + D); t = d["permitTypes"][0]; t["holderNamePublic"] = True; t["namePublicityRuleCode"] = "qc-trade-license-establishment"; wj(PE + D, d)'
case_fails professionals-named-in-export 'has .organizations-and-professionals., which is not a value of NamePublicity' \
  'd = rj(PE + D); x = d["exportDeclarations"][0]; x["namePublicity"] = "organizations-and-professionals"; x["namePublicityRuleCode"] = "qc-trade-license-establishment"; wj(PE + D, d)'
case_fails outcomes-per-stage-published 'has .outcomes-per-stage., which is not a value of InspectionOutcomePublication' \
  'd = rj(PE + D); d["exportDeclarations"][0]["inspectionOutcomes"] = "outcomes-per-stage"; wj(PE + D, d)'
case_fails export-row-stored-state-differs 'gives the stored state revoked while the replay of the filings at 2026-09-01T05:00:00Z gives issued \(PRM-031, PRM-101\)' \
  'd = rj(PE + D); d["exportRows"][0]["storedState"] = "revoked"; wj(PE + D, d)'
case_fails export-row-flags-missing 'gives the open flags None while the record holds \[.overdue., .stalled.\] at 2026-09-01T05:00:00Z \(PRM-076, PRM-101\)' \
  'd = rj(PE + D); del d["exportRows"][0]["openFlags"]; wj(PE + D, d)'
case_fails export-row-progress-differs 'gives the inspection progress complete while the plan gives not-started \(PRM-075, PRM-101\)' \
  'd = rj(PE + D); d["exportRows"][2]["inspectionProgress"] = "complete"; wj(PE + D, d)'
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
case_fails deemed-flag-false-with-expiry-fact 'names a clock expiry whose effect is deemed-acceptance among its input facts, and is not marked deemed: the mark follows from the facts \(PRM-086\)' \
  'd = rj(FT + D); d["decisions"][0]["deemed"] = False; wj(FT + D, d)'
case_fails appeal-end-without-continuous-posting 'is not recorded as a continuous posting, so the rule fr-site-posting gives no appeal end to compute \(PRM-091\)' \
  'd = rj(FT + D); d["notices"][0]["continuousPosting"] = False; wj(FT + D, d)'
case_fails appeal-window-without-anchor 'opens an appeal window and does not say from which day it counts \(PRM-091\)' \
  'y = ry(FRP); [r.pop("windowStartsAt") for r in y["publicNoticeRules"] if r["code"] == "fr-site-posting"]; wy(FRP, y)'
case_fails by-law-value-not-marked-example 'rests only on the by-law, audit or practice of one body and is not marked exampleOnly \(PRM-011\)' \
  'p = ry(QCP); p["feePreconditions"][1]["exampleOnly"] = False; wy(QCP, p)'
case_fails profile-period-without-source 'sourceIds is required in ExpiryNoticeRule' \
  'p = ry(QCP); p["expiryNotices"] = [{"code": "qc-expiry-notice-practice", "before": "P30D"}]; wy(QCP, p)'
case_fails stalled-period-not-before-lapse 'is not shorter than the interruption period of the lapse rule saint-amable-lapse, so the flag would fire on the day of the lapse and warn nobody \(PRM-076\)' \
  'p = ry(QCP); p["stalledPeriods"][0]["period"] = "P180D"; wy(QCP, p)'
case_fails transfer-mechanism-unknown-without-counsel-question 'is unknown and names no question for counsel \(PRM-036\)' \
  'p = ry(QCP); del p["transferMechanisms"][0]["counselQuestion"]; wy(QCP, p)'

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

# Consolidation round: the shared definitions of the models (PRM-005).
case_fails model-defines-bare-profile 'the permits model defines Profile, a bare profile name that each specification prefixes \(PRM-005\)' \
  'm = ry("model/permits.yaml"); m["classes"]["Profile"] = {"description": "A profile."}; wy("model/permits.yaml", m)'
case_fails model-ranges-bare-profile-defaults 'ranges over ProfileDefaults, a bare profile name that no specification defines any more \(PRM-005\)' \
  'm = ry("model/permits.yaml"); m["classes"]["PermitProfile"]["attributes"]["defaults"]["range"] = "ProfileDefaults"; wy("model/permits.yaml", m)'
case_fails model-redefines-shared-type 'the permits model defines SemanticVersion, which an imported model also defines \(PRM-005\)' \
  'm = ry("model/permits.yaml"); m["types"]["SemanticVersion"] = {"typeof": "string", "pattern": "^[0-9.]+$"}; wy("model/permits.yaml", m)'

# Works started and works completed as holder declarations of REG-035 (PRM-034).
case_fails works-started-as-change 'filing 2 \(works-started\) has the category change, while the catalog of the pack gives holder-declaration \(PRM-034, REG-021\)' \
  'd = rj(QC + D); d["filings"][1]["category"] = "change"; wj(QC + D, d)'
case_fails declaration-restates-permit 'filing 3 \(works-completed\) is a holder declaration and opens, ends or restates a row \(PRM-034, REG-035\)' \
  'd = rj(QC + D); f = d["filings"][2]; f["changes"] = {"ends": [f["declaredFor"]]}; wj(QC + D, d)'
case_fails declaration-without-permit 'filing 2 \(works-started\) is a holder declaration and names no entitlement of the example in declaredFor \(PRM-034, REG-035\)' \
  'd = rj(QC + D); del d["filings"][1]["declaredFor"]; wj(QC + D, d)'
case_fails declaration-by-another-party 'filing 2 \(works-started\) is declared on behalf of a party that the permit does not name \(PRM-034, REG-035\)' \
  'd = rj(QC + D); d["filings"][1]["onBehalfOfPartyId"] = d["organizations"][0]["id"]; wj(QC + D, d)'
case_fails declaration-in-a-transition 'a transition of permit names the holder declaration works-started: a declaration changes no state \(PRM-034, REG-035\)' \
  'p = ry("packs/permits.yaml"); c = p["entitlementClasses"][0]; c["transitions"].append({"from": "issued", "to": "issued", "filingType": "works-started"}); wy("packs/permits.yaml", p)'
case_fails backdated-works-started-after-lapse 'gives the computed state active while the dates and the lapse rules at 2026-09-01T05:00:00Z give lapsed \(PRM-032, PRM-101\)' \
  'd = rj(PE + D); f = d["filings"].pop(1); f.update({"submittedAt": "2026-08-01T13:00:00Z", "completedAt": "2026-08-01T13:00:00Z", "createdAt": "2026-08-01T13:00:00Z", "updatedAt": "2026-08-01T13:00:00Z", "sequence": 3}); d["filings"][1]["sequence"] = 2; d["filings"].append(f); d["inspections"] = []; p = d["plans"][0]; p["requiredStages"][0] = {"stageCode": "footings", "status": "outstanding", "expectedBy": "2026-05-15"}; p["outstandingRequiredCount"] = 4; p["nextExpectedEvent"] = "footings"; p["nextExpectedBy"] = "2026-05-15"; [r.update({"outstandingRequiredInspections": 4, "inspectionProgress": "not-started"}) for r in d["exportRows"][:2]]; wj(PE + D, d)'

# Deferred checks of the first review: overrides, discharges, adverse acts and the inspector id.
case_fails override-by-own-inspector 'was overridden by its own inspector: an inspector never overrides alone \(PRM-072\)' \
  'd = rj(IS + D); d["overrides"][0]["actor"]["actorId"] = "inspecteur-0107"; wj(IS + D, d)'
case_fails discharge-decision-without-condition 'moved to discharged on a decision record that does not name the condition among its input facts \(PRM-055, DEC-042\)' \
  'd = rj(QC + D); x = d["conditions"][0]; k = next(k for k in d["decisions"] if k["id"] == x["stateHistory"][2]["decisionId"]); k["inputFactRefs"] = [r for r in k["inputFactRefs"] if r["kind"] != "condition"]; wj(QC + D, d)'
case_fails suspension-on-a-grant 'rests on a decision with the result kind decided and the outcome granted, which is not adverse \(PRM-038, CAS-066\)' \
  'd = rj(PS + D); a = d["adverseActs"][0]; k = next(k for k in d["decisions"] if k["id"] == a["decisionId"]); k["outcome"] = "granted"; wj(PS + D, d)'
case_fails adverse-act-type-without-full-grants 'acts on a permit whose type lists no full-grant outcomes, so its adversity cannot be derived \(PRM-038, CAS-066\)' \
  'd = rj(PS + D); del d["permitTypes"][0]["fullGrantOutcomes"]; wj(PS + D, d)'
case_fails suspension-on-a-reinstatement 'rests on a decision with the result kind decided and the outcome reinstated, which is not adverse \(PRM-038, CAS-066\)' \
  'd = rj(PS + D); a = d["adverseActs"][0]; k = next(k for k in d["decisions"] if k["id"] == a["decisionId"]); k["outcome"] = "reinstated"; wj(PS + D, d)'
case_passes issue-inspection-on-suspended-permit \
  'd = rj(PS + D); i = d["inspections"][1]; del i["accessReason"]; i["origin"] = "complaint"; i.pop("caseId", None); i["issuePublicId"] = "7c9e6679-7425-40de-944b-e07fc1f90ae7"; wj(PS + D, d)'
case_fails inspector-id-not-a-code 'inspectorId has .Gagnon., which does not match the pattern' \
  'd = rj(KA + D); d["inspections"][0]["inspectorId"] = "Gagnon"; wj(KA + D, d)'

# A plan with no declared work period (PRM-074), the refresh of an export (PRM-100), an inspection that a
# service request handed off (PRM-063) and a field inspection booked in full (PRM-062, gap 3).
case_fails plan-dates-without-work-period 'gives an expected date while the holder declared no work period \(PRM-074\)' \
  'd = rj(PE + D); del d["plans"][0]["declaredWorkPeriod"]; wj(PE + D, d)'
case_fails export-refresh-not-a-code 'refresh has .weekly., which is not a value of any of Duration, PermitExportRefresh' \
  'd = rj(PE + D); d["exportDeclarations"][0]["refresh"] = "weekly"; wj(PE + D, d)'
case_fails complaint-inspection-without-case-or-issue 'has the origin complaint and names no case of the example, nor a permit and the issue that handed it off \(PRM-063, PRM-094\)' \
  'd = rj(QC + D); i = json.loads(json.dumps(d["inspections"][0])); [i.pop(k) for k in ("stageCode", "approvedDocumentSet", "checklist")]; i.update({"id": "019b0008-0000-7000-8000-000000000099", "origin": "complaint", "performedAt": "2026-05-20T14:00:00Z", "recordedAt": "2026-05-20T14:00:00Z", "createdAt": "2026-05-20T14:00:00Z", "updatedAt": "2026-05-20T14:00:00Z"}); d["inspections"].append(i); wj(QC + D, d)'
case_fails issue-on-a-stage-inspection 'names a service request issue and has the origin permit-stage, not complaint \(PRM-063, SRQ-038\)' \
  'd = rj(QC + D); d["inspections"][0]["issuePublicId"] = "5b0e1c2a-7d3f-4e8a-9b6c-1f2e3d4c5b6a"; wj(QC + D, d)'
case_fails booking-link-differs-from-booking 'gives state fulfilled, while its booking in examples/quebec-construction-permit/appointments.json gives no-show \(PRM-062, APT-035\)' \
  'a = rj(QC + "appointments.json"); a["bookings"][0]["state"] = "no-show"; wj(QC + "appointments.json", a)'

# Changes that the rules allow.
case_passes final-stage-waived-by-decision \
  'd = rj(QC + D); p = d["plans"][1]; p["requiredStages"][3] = {"stageCode": "final", "status": "waived", "waivedByDecisionId": d["decisions"][3]["id"]}; d["inspections"] = d["inspections"][:3]; d["bookings"] = d["bookings"][:3]; del d["closeOuts"][0]["finalInspectionId"]; os.remove(QC + "events/inspection-recorded.json"); wj(QC + D, d)'
case_passes organization-name-on-trade-license-row \
  'p = ry(QCP); p["decisionRules"].append({"code": "test-trade-license-bound", "kinds": ["trade-business"], "rule": "bound", "issuer": "officer", "sourceIds": ["access-act"]}); wy(QCP, p); d = rj(PE + D); t = json.loads(json.dumps(d["permitTypes"][0])); t.update({"code": "permis-commerce", "kind": "trade-business", "workClasses": ["operation"], "holderNamePublic": True, "namePublicityRuleCode": "qc-trade-license-establishment", "decisionRuleCode": "test-trade-license-bound"}); [t.pop(k) for k in ("stages", "validityTermCode", "lapseRuleCode", "conditionClauseCodes")]; d["permitTypes"].append(t); x = d["exportDeclarations"][0]; x["namePublicity"] = "organizations"; x["namePublicityRuleCode"] = "qc-trade-license-establishment"; r = json.loads(json.dumps(d["exportRows"][2])); r.update({"permitNumber": "PE-2026-0003", "permitKindLocal": "permis-commerce", "permitKind": "trade-business", "workClass": "operation", "description": "Retail store", "holderOrganizationName": "Constructions Exemple inc.", "inspectionProgress": "not-applicable", "outstandingRequiredInspections": 0}); r.pop("applicationReference"); d["exportRows"].append(r); wj(PE + D, d)'
case_passes stage-override-by-supervisor-kept \
  'd = rj(IS + D); d["overrides"][0]["note"] = "Report filed."; wj(IS + D, d)'
case_passes late-entry-marked \
  'd = rj(QC + D); i = d["inspections"][0]; i["recordedAt"] = "2026-04-17T09:00:00Z"; i["updatedAt"] = i["recordedAt"]; i["lateEntry"] = True; wj(QC + D, d)'

case_passes export-refresh-irregular \
  'd = rj(PE + D); d["exportDeclarations"][0]["refresh"] = "irregular"; wj(PE + D, d)'
case_passes plan-without-work-period \
  'd = rj(QC + D); [(p.pop("declaredWorkPeriod"), p.pop("nextExpectedBy", None), [s.pop("expectedBy", None) for s in p["requiredStages"]]) for p in d["plans"]]; wj(QC + D, d)'
case_passes complaint-inspection-handed-off-by-issue \
  'd = rj(QC + D); i = json.loads(json.dumps(d["inspections"][0])); [i.pop(k) for k in ("stageCode", "approvedDocumentSet", "checklist")]; i.update({"id": "019b0008-0000-7000-8000-000000000099", "origin": "complaint", "issuePublicId": "5b0e1c2a-7d3f-4e8a-9b6c-1f2e3d4c5b6a", "performedAt": "2026-05-20T14:00:00Z", "recordedAt": "2026-05-20T14:00:00Z", "createdAt": "2026-05-20T14:00:00Z", "updatedAt": "2026-05-20T14:00:00Z"}); d["inspections"].append(i); wj(QC + D, d)'
case_passes backdated-works-started-within-period \
  'd = rj(PE + D); f = d["filings"][1]; f.update({"effectiveAt": "2026-04-06T12:00:00Z"}); wj(PE + D, d)'

if [ $fail -ne 0 ]; then
  echo "FAIL: at least one check of the examples failed"
  exit 1
fi
echo "ok: every broken copy fails for its rule"
