# SPDX-License-Identifier: Apache-2.0
"""Checks the example files of the FPSOT permits specification.

Usage: python3 -I examples/check-examples.py [ROOT]

ROOT is the repository root, by default the parent of this folder. The check reads
model/permits.yaml with its imports, packs/permits.yaml, profiles/, vocabularies/, registry/events/
and examples/. It needs the Python standard library and PyYAML (examples/requirements.txt).

It runs three kinds of checks, and reports every failure with the rule it breaks.

- Schema checks: each file against its class of the LinkML model, through a small reader of the
  parts of LinkML that the model uses (class attributes, required slots, ranges, types, patterns,
  enumerations, lists and inheritance). It is not a LinkML validator; examples/test-examples.sh
  also runs linkml-validate when it is installed. Events are checked against the JSON Schemas of
  their types. The concept schemes in vocabularies/ must hold the same codes as the enumerations of
  the model. Thirteen names are defined differently in two or more imported models; the check
  tolerates those and refuses any other name defined twice, and refuses a slot of the permits model
  that ranges over one of the thirteen (PRM-005).
- Integrity: no file names MD5 or SHA-1; links and telephone numbers in the examples are synthetic,
  apart from the texts of law that the profiles cite; no record names a reporter.
- Structural checks of the rules: the core profile holds no value of a law, and every other
  profile cites its sources; a permit type names rules of its profiles; the four axes stay apart
  and no record stores a time-driven state; every act on a permit is a filing of the pack on one
  entitlement, and the replay of the pack transitions gives the expected states and revisions;
  issue, suspension, revocation and cancellation rest on decision records, after the notice of
  intent that the profile asks for; close-out as completed needs every required stage passed or
  waived, no open life-safety deficiency, no open blocking condition and no open order; a
  condition has a legal basis or is flagged, an allowed imposing authority, a due date and a
  decision record behind each discharge, waiver or not-met; an inspection has its origin, its
  requester, its approved document set, its checklist, its sealed report and, for a third party,
  its attestation; results come from the closed list with a next step; a later stage passes only
  after its prerequisites or with an override; a deficiency has a comply-by date; the plan counts
  its outstanding stages and follows each revision; stalled and expiry flags are raised;
  completeness is a dated event; a request for information suspends the clock only when every item
  is on the required-document list; a body-initiated reschedule never suspends the inspection
  clock; figures count open files and give three measures; the export is nameless, gives a point
  source per point and no mixed status column; a deemed decision needs a profile rule and a clock
  expiry among its inputs; notices follow a rule of a profile and compute the appeal end; events
  name their actor and hold no personal value; the English and French features match.
"""
import glob
import json
import os
import re
import sys
from datetime import datetime, timedelta, timezone

import yaml

BUILTIN = {"string", "integer", "boolean", "uri", "date", "datetime", "double", "float"}
URI = re.compile(r"^(https?://|mailto:|tel:)\S+$")
WEAK_DIGEST = re.compile(r"(?i)(md5|sha-?1)(?![0-9])")
SYNTHETIC_HOST = re.compile(r"(^|\.)(example\.(org|com|net)|[a-z0-9-]+\.example)$")
UUID4 = re.compile(r"^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")
REPORTER_KEY = re.compile(r"(?i)(reporter|complainant|plaignant|informant)")
NAME_KEY = re.compile(r"(?i)(^|[^a-z])(name|nom)($|[A-Z])|fullName|holderName|ownerName|applicantName")
STATUS_KEY = re.compile(r"(?i)^(status|statut|permitStatus|currentStatus)$")

# The thirteen names that two or more imported models define differently (PRM-005).
SHARED_NAMES = {"Any", "LegalSource", "Profile", "ProfileDefaults", "ProfileSource", "Verification", "JurisdictionCode",
                "VisibilityClass", "OpaqueId", "SemanticVersion", "Sha256Digest", "MonthDay", "LanguageTag"}
NEVER_DEFINED = {"Condition", "Deadline", "Notice"}
# Values of a law that only a jurisdiction profile may hold (PRM-012).
LAW_KEYS = ("sources", "jurisdiction", "calendars", "registers", "decisionRules", "preconditions", "validityTerms", "lapseRules",
            "expiryNotices", "stageLists", "inspectionDeadlines", "entryPowers", "conditionAuthorities", "adverseDecisionNotices",
            "deemedDecisionRules", "publicNoticeRules", "appealRoutes", "namePublicityRules", "feePreconditions", "transferMechanisms",
            "conformityWindows", "finalInspectionClocks", "retentionRules", "publicRegisters", "addressSchemes", "rules")
CORE_DEFAULTS = {"namelessExport": True, "groupingThreshold": 10, "figuresMethod": "receipt-to-issue-with-applicant-wait",
                 "deemedDecisionEffect": "none", "postingDuty": False, "inspectionOutcomes": "counts-per-stage",
                 "dwellingGeneralizationForBuildingPermits": False, "holderNamePublic": False, "conformityWindowSupported": True,
                 "stalledAfter": "P6M", "lateEntryAfter": "P1D"}
DECIDED_FILINGS = {"issue", "amend", "extend", "renew", "suspend", "reinstate", "revoke", "cancel", "occupancy-issue"}
ADVERSE_FILINGS = {"suspend": "suspend", "revoke": "revoke", "cancel": "revoke"}
PASSED = {"passed", "passed-with-deficiencies"}
OPEN_FILE_STATES = {"draft", "submitted", "in-review", "information-requested"}
ENFORCEMENT_PURPOSES = {"enforcement", "stop-work"}

failures = []


def fail(where, message, rule):
    failures.append(f"FAIL: {where}: {message} ({rule})")


def load(path):
    with open(path, encoding="utf-8") as f:
        if path.endswith((".yaml", ".yml")):
            return yaml.safe_load(f)
        return json.load(f)


def instant(s):
    return datetime.strptime(s[:19], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)


def day(s):
    return datetime.strptime(s[:10], "%Y-%m-%d").replace(tzinfo=timezone.utc)


def duration(iso):
    """An ISO 8601 duration as a timedelta; months count 30 days and years 365 for the flags."""
    m = re.fullmatch(r"P(?:(\d+)Y)?(?:(\d+)M)?(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?", iso or "")
    if not m or not any(m.groups()):
        return None
    y, mo, w, d, h, mi, s = (int(g or 0) for g in m.groups())
    return timedelta(days=y * 365 + mo * 30 + w * 7 + d, hours=h, minutes=mi, seconds=s)


def add_months(d, months):
    y, m = d.year, d.month + months
    while m > 12:
        y, m = y + 1, m - 12
    return d.replace(year=y, month=m)


class Model:
    """The parts of a LinkML schema that the check reads."""

    def __init__(self, path):
        self.types, self.classes, self.enums = {}, {}, {}
        self.seen = set()
        self.own = set()
        self.own_path = os.path.normpath(path)
        self._read(path)

    def _read(self, path):
        path = os.path.normpath(path)
        if path in self.seen:
            return
        self.seen.add(path)
        schema = load(path)
        for imp in schema.get("imports") or []:
            if not imp.startswith("linkml:"):
                self._read(os.path.join(os.path.dirname(path), imp + ".yaml"))
        for key, store in (("types", self.types), ("classes", self.classes), ("enums", self.enums)):
            for name, spec in (schema.get(key) or {}).items():
                if path == self.own_path:
                    self.own.add(name)
                if name in store:
                    old, new = dict(store[name] or {}), dict(spec or {})
                    old.pop("description", None)
                    new.pop("description", None)
                    if old != new and name not in SHARED_NAMES:
                        fail(os.path.relpath(path), f"{name} is defined twice, in this schema and in an import", "PRM-005")
                store.setdefault(name, spec)

    def check_own(self, where):
        for name in self.own & (SHARED_NAMES | NEVER_DEFINED):
            fail(where, f"the permits model defines {name}, a name of an imported model", "PRM-005")
        for cls in self.own:
            spec = self.classes.get(cls) or {}
            for sname, slot in (spec.get("attributes") or {}).items():
                if (slot or {}).get("range") in SHARED_NAMES:
                    fail(where, f"{cls}.{sname} ranges over {slot['range']}, one of the thirteen shared names", "PRM-005")

    def attrs(self, cls):
        chain, c = [], cls
        while c:
            chain.append(c)
            c = self.classes[c].get("is_a")
        merged = {}
        for c in reversed(chain):
            spec = self.classes[c]
            for m in spec.get("mixins") or []:
                for sname in self.classes[m].get("slots") or []:
                    merged[sname] = {"range": "string"}
            for sname in spec.get("slots") or []:
                merged[sname] = {"range": "string"}
            for name, slot in (spec.get("attributes") or {}).items():
                merged[name] = dict(slot or {})
            for name, usage in (spec.get("slot_usage") or {}).items():
                merged.setdefault(name, {}).update(usage or {})
        return merged

    def identifier(self, cls):
        for slot in self.attrs(cls).values():
            if slot.get("identifier"):
                return slot
        return None

    def base(self, rng):
        patterns = []
        while rng not in BUILTIN:
            t = self.types[rng]
            if t.get("pattern"):
                patterns.append(t["pattern"])
            rng = t["typeof"]
        return rng, patterns

    def check(self, obj, cls, where, rule, path="$"):
        spec = self.classes[cls]
        if spec.get("class_uri") == "linkml:Any":
            return
        if not isinstance(obj, dict):
            fail(where, f"{path} must be an object of class {cls}", rule)
            return
        attrs = self.attrs(cls)
        # A row of a superclass, such as an Asset in a filing, may be a record of a subclass of the pack.
        subclasses = [c for c, s in self.classes.items() if s.get("is_a") == cls]
        if subclasses and any(k not in attrs for k in obj):
            for sub in subclasses:
                if all(k in self.attrs(sub) for k in obj):
                    attrs = self.attrs(sub)
                    cls = sub
                    break
        for key in obj:
            if key not in attrs:
                fail(where, f"{path}.{key} is not a slot of {cls}", rule)
        for name, slot in attrs.items():
            if name not in obj:
                if slot.get("required") or slot.get("identifier"):
                    fail(where, f"{path}.{name} is required in {cls}", rule)
                continue
            value = obj[name]
            if slot.get("multivalued"):
                if not isinstance(value, list) or not value:
                    fail(where, f"{path}.{name} must be a list with at least one item", rule)
                    continue
                for i, item in enumerate(value):
                    self.value(item, slot, where, rule, f"{path}.{name}[{i}]")
            else:
                self.value(value, slot, where, rule, f"{path}.{name}")

    def value(self, v, slot, where, rule, path):
        rng = slot.get("range", "string")
        if rng in self.enums:
            if v not in (self.enums[rng].get("permissible_values") or {}):
                fail(where, f"{path} has {v!r}, which is not a value of {rng}", rule)
            return
        if rng in self.classes:
            ident = self.identifier(rng)
            if slot.get("inlined") or slot.get("inlined_as_list") or ident is None:
                self.check(v, rng, where, rule, path)
            else:
                self.value(v, ident, where, rule, path)
            return
        base, patterns = self.base(rng)
        if slot.get("pattern"):
            patterns.append(slot["pattern"])
        ok = {"integer": isinstance(v, int) and not isinstance(v, bool),
              "boolean": isinstance(v, bool),
              "double": isinstance(v, (int, float)) and not isinstance(v, bool),
              "uri": isinstance(v, str) and bool(URI.match(v))}.get(base, isinstance(v, str))
        if not ok:
            fail(where, f"{path} has {v!r}, which is not a {rng}", rule)
            return
        for p in patterns:
            if isinstance(v, str) and not re.search(p, v):
                fail(where, f"{path} has {v!r}, which does not match the pattern of {rng}", rule)
        for key, cmp in (("minimum_value", lambda a, b: a < b), ("maximum_value", lambda a, b: a > b)):
            limit = slot.get(key, (self.types.get(rng) or {}).get(key))
            if limit is not None and isinstance(v, (int, float)) and cmp(v, limit):
                fail(where, f"{path} is out of the range of {rng}", rule)


def json_schema_check(value, schema, where, path, rule):
    kinds = {"object": dict, "string": str, "array": list, "boolean": bool, "integer": int, "number": (int, float)}
    t = schema.get("type")
    if t in kinds and (not isinstance(value, kinds[t]) or (t in ("integer", "number") and isinstance(value, bool))):
        fail(where, f"{path} must be of type {t}", rule)
        return
    if "enum" in schema and value not in schema["enum"]:
        fail(where, f"{path} has {value!r}, which the schema does not allow", rule)
    if "pattern" in schema and isinstance(value, str) and not re.search(schema["pattern"], value):
        fail(where, f"{path} does not match the pattern of the schema", rule)
    if "minimum" in schema and isinstance(value, (int, float)) and value < schema["minimum"]:
        fail(where, f"{path} is below the minimum of the schema", rule)
    if t == "object":
        for k in schema.get("required") or []:
            if k not in value:
                fail(where, f"{path}.{k} is required by the schema", rule)
        for k, v in value.items():
            if k in (schema.get("properties") or {}):
                json_schema_check(v, schema["properties"][k], where, f"{path}.{k}", rule)
            elif schema.get("additionalProperties") is False:
                fail(where, f"{path}.{k} is not allowed by the schema", rule)


# ---------------------------------------------------------------------------------------------
# Pack, profiles and concept schemes


def check_pack(model, root):
    path = os.path.join(root, "packs", "permits.yaml")
    pack = load(path)
    where = os.path.relpath(path, root)
    model.check(pack, "DomainPack", where, "PRM-025")
    classes = {c["code"]: c for c in pack.get("entitlementClasses") or []}
    if set(classes) != {"permit", "occupancy-certificate"}:
        fail(where, "the pack declares the classes permit and occupancy-certificate", "PRM-025")
    for c in classes.values():
        for t in c.get("transitions") or []:
            if t.get("scheduledEvent") and t["to"] not in c["timeStates"]:
                fail(where, f"transition to {t['to']} on a scheduled event names an act-driven state", "PRM-032")
            if t.get("filingType") and t["to"] not in c["actStates"]:
                fail(where, f"transition to {t['to']} on a filing names a time-driven state: a filing never stores one", "PRM-032")
    for kind in ("permit-kinds", "point-sources"):
        pass
    return pack


def check_profile(model, p, where, fixture=False):
    model.check(p, "PermitProfile", where, "PRM-010")
    code = p.get("code")
    ids = {s.get("id") for s in p.get("sources") or []}
    if code == "core":
        for key in LAW_KEYS:
            if p.get(key):
                fail(where, f"the core profile holds {key}, a value of a law", "PRM-012, PRM-014")
        if (p.get("defaults") or {}) != CORE_DEFAULTS:
            fail(where, "the defaults of core are not those of PRM-014", "PRM-014")
        for r in p.get("stalledPeriods") or []:
            if r.get("sourceIds"):
                fail(where, "the stalled period of core cites a source, so it is a value of a law", "PRM-014")
        return
    if p.get("defaults"):
        fail(where, "only the core profile sets defaults", "PRM-014")
    if not p.get("jurisdiction"):
        fail(where, "a jurisdiction profile names its jurisdiction", "PRM-010")
    if not ids:
        fail(where, "a jurisdiction profile lists its sources", "PRM-010")
    if fixture and not p.get("comparisonOnly"):
        fail(where, "a profile carried by a fixture is comparison only", "PRM-015")
    for s in p.get("sources") or []:
        if s.get("verification") == "read" and not s.get("date"):
            fail(where, f"source {s.get('id')} is read, so it states the date of the text in force", "PRM-010")
    for key in LAW_KEYS[4:]:
        for r in p.get(key) or []:
            sids = r.get("sourceIds")
            if key in ("expiryNotices", "finalInspectionClocks", "stalledPeriods") and not sids:
                continue
            if not sids:
                fail(where, f"{key} {r.get('code')} cites no source", "PRM-011")
            for sid in sids or []:
                if sid not in ids:
                    fail(where, f"{key} {r.get('code')} cites {sid}, which is not a source of the profile", "PRM-011")
    for r in p.get("stalledPeriods") or []:
        for sid in r.get("sourceIds") or []:
            if sid not in ids:
                fail(where, f"stalledPeriods {r.get('code')} cites {sid}, which is not a source of the profile", "PRM-011")
    for sl in p.get("stageLists") or []:
        check_stages(sl.get("stages") or [], where, f"stage list {sl.get('code')}")


def check_stages(stages, where, what):
    codes = {s["code"] for s in stages}
    for s in stages:
        if s.get("mandatory") and not s.get("legalSourceId"):
            fail(where, f"{what}: stage {s['code']} is mandatory and names no legal source", "PRM-061")
        for pre in s.get("prerequisiteCodes") or []:
            if pre not in codes:
                fail(where, f"{what}: stage {s['code']} needs {pre}, which is not a stage of the list", "PRM-061")
        if not s.get("sourceVerified") and "unverified" not in s["label"]["en"].lower():
            fail(where, f"{what}: stage {s['code']} was not read at its source and its label does not say [unverified]", "PRM-061")


def check_profiles(model, root):
    profiles = {}
    for path in sorted(glob.glob(os.path.join(root, "profiles", "*.yaml"))):
        p = load(path)
        check_profile(model, p, os.path.relpath(path, root))
        profiles[p.get("code")] = p
    if "core" not in profiles:
        fail("profiles", "the core profile is missing", "PRM-014")
    for path in sorted(glob.glob(os.path.join(root, "profiles", "exports", "*.yaml"))):
        e = load(path)
        if "StatusCurrentMapped" in json.dumps(e) and not e.get("statusMapped"):
            fail(os.path.relpath(path, root), "maps a status column and gives no meaning to its values", "PRM-105")
    return profiles


def check_vocabularies(model, root):
    for path in sorted(glob.glob(os.path.join(root, "vocabularies", "*.jsonld"))):
        where = os.path.relpath(path, root)
        for ext in (".ttl", ".csv"):
            if not os.path.exists(path[:-len(".jsonld")] + ext):
                fail(where, f"has no {ext} file of the same release", "VOC-050, VOC-052")
        graph = load(path).get("@graph") or []
        scheme = [g for g in graph if g.get("@type") == "skos:ConceptScheme"]
        if len(scheme) != 1:
            fail(where, "holds one concept scheme", "VOC-001")
            continue
        notes = scheme[0].get("skos:scopeNote") or []
        notes = notes if isinstance(notes, list) else [notes]
        if sorted(n.get("@language") for n in notes if "minor" in n.get("@value", "") or "mineure" in n.get("@value", "")) != ["en", "fr"]:
            fail(where, "does not say whether a minor release can add concepts", "VOC-037")
        sid = scheme[0]["@id"]
        codes = []
        for g in graph:
            if g.get("@type") != "skos:Concept":
                continue
            code = g.get("skos:notation")
            codes.append(code)
            if g.get("@id") != f"{sid}/concepts/{code}":
                fail(where, f"concept {code} has the URI {g.get('@id')}", "VOC-003")
            pref = {x.get("@language") for x in g.get("skos:prefLabel") or []}
            if pref != {"en", "fr"}:
                fail(where, f"concept {code} has no label in English and in French", "VOC-010")
        enums = [n for n, e in model.enums.items() if sid in (e.get("see_also") or [])]
        if len(enums) != 1:
            fail(where, "no enumeration of the model names this scheme in see_also", "VOC-061")
            continue
        values = list((model.enums[enums[0]].get("permissible_values") or {}).keys())
        if sorted(values) != sorted(codes):
            fail(where, f"the enumeration {enums[0]} does not hold the codes of the scheme", "VOC-060, VOC-062")


# ---------------------------------------------------------------------------------------------
# One example


class Ctx:
    def __init__(self, where, folder, doc, profiles, pack):
        self.where, self.folder, self.doc, self.pack = where, folder, doc, pack
        self.profiles = dict(profiles)
        for path in sorted(glob.glob(os.path.join(folder, "profile-*.yaml"))):
            p = load(path)
            self.profiles[p.get("code")] = p
        self.exported = instant(doc["exportedAt"])
        self.types = {t["code"]: t for t in doc.get("permitTypes") or []}
        self.persons = {p["id"]: p for p in doc.get("persons") or []}
        self.orgs = {o["id"]: o for o in doc.get("organizations") or []}
        self.subjects = {s["id"]: s for s in doc.get("subjects") or []}
        self.ents = {e["id"]: e for e in doc.get("entitlements") or []}
        self.filings = sorted(doc.get("filings") or [], key=lambda f: f.get("sequence", 0))
        self.apps = {a["fileId"]: a for a in doc.get("applications") or []}
        self.decisions = {d["id"]: d for d in doc.get("decisions") or []}
        self.cases = {c["caseId"]: c for c in doc.get("cases") or []}
        self.conditions = {c["id"]: c for c in doc.get("conditions") or []}
        self.clauses = {c["code"]: c for c in doc.get("conditionClauses") or []}
        self.inspections = {i["id"]: i for i in doc.get("inspections") or []}
        self.deficiencies = {d["id"]: d for d in doc.get("deficiencies") or []}
        self.overrides = doc.get("overrides") or []
        self.plans = {p["id"]: p for p in doc.get("plans") or []}
        self.flags = doc.get("flags") or []
        self.bookings = doc.get("bookings") or []
        self.close_outs = {c["filingId"]: c for c in doc.get("closeOuts") or []}
        self.adverse = {a["filingId"]: a for a in doc.get("adverseActs") or []}
        self.encumbrances = doc.get("encumbrances") or []
        self.pack_types = {f["code"]: f for f in pack["filingTypes"]}
        self.pack_classes = {c["code"]: c for c in pack["entitlementClasses"]}
        self.person_names = {n["fullName"] for p in self.persons.values() for n in p.get("names") or []}

    # -- lookups --
    def type_of_ent(self, ent_id):
        for a in self.apps.values():
            if a.get("entitlementId") == ent_id:
                return self.types.get(a["permitTypeCode"])
        for t in self.types.values():
            return t
        return None

    def profiles_of(self, ptype):
        out = []
        for ref in (ptype or {}).get("profiles") or []:
            p = self.profiles.get(ref["code"])
            if p is None or p.get("version") != ref["version"]:
                fail(self.where, f"permit type {ptype['code']} names the profile {ref['code']} {ref['version']}, which does not exist", "PRM-010")
                continue
            out.append(p)
        return out

    def rules(self, ptype, key, kind=None):
        out = []
        for p in self.profiles_of(ptype):
            for r in p.get(key) or []:
                if kind is None or kind in (r.get("kinds") or [kind]):
                    out.append(r)
        return out

    def stages_of(self, ptype):
        if ptype is None:
            return []
        if ptype.get("stages"):
            return ptype["stages"]
        for p in self.profiles_of(ptype):
            for sl in p.get("stageLists") or []:
                if sl["code"] == ptype.get("stageListCode"):
                    return sl["stages"]
        return []

    def filings_of(self, ent_id):
        out = []
        for f in self.filings:
            ch = f.get("changes") or {}
            ids = {e["id"] for e in (ch.get("opens") or {}).get("entitlements") or []} | {r["entityId"] for r in ch.get("ends") or [] if r["kind"] == "entitlement"}
            if ent_id in ids:
                out.append(f)
        return out

    def act_state_at(self, ent_id, at):
        state = None
        cls = self.pack_classes.get((self.ents.get(ent_id) or {}).get("entitlementClass", "permit"))
        for f in self.filings_of(ent_id):
            if f.get("processingStatus") != "completed" or instant(f["completedAt"]) > at:
                continue
            for t in cls["transitions"]:
                if t.get("filingType") == f["filingType"] and (state is None and f["filingType"] in ("issue", "occupancy-issue", "migrate") or t["from"] == state):
                    state = t["to"]
                    break
            else:
                if f["filingType"] in ("issue", "occupancy-issue", "migrate"):
                    state = "issued"
        return state


def check_permit_types(c):
    for t in c.types.values():
        w = f"permit type {t['code']}"
        profs = c.profiles_of(t)
        if not any(p.get("code") == "core" for p in profs):
            fail(c.where, f"{w} does not name the core profile", "PRM-014")
        if not c.rules(t, "decisionRules", t["kind"]) or t["decisionRuleCode"] not in {r["code"] for r in c.rules(t, "decisionRules", t["kind"])}:
            fail(c.where, f"{w} names the decision rule {t['decisionRuleCode']}, which no profile of the type gives for the kind {t['kind']}", "PRM-026")
        for key, field, rule in (("validityTerms", "validityTermCode", "PRM-032"), ("lapseRules", "lapseRuleCode", "PRM-033")):
            if t.get(field) and t[field] not in {r["code"] for r in c.rules(t, key, t["kind"])}:
                fail(c.where, f"{w} names {t[field]}, which no profile of the type gives for the kind {t['kind']}", rule)
        if t.get("holderNamePublic"):
            rules = [r for r in c.rules(t, "namePublicityRules", t["kind"]) if r["code"] == t.get("namePublicityRuleCode") and r["scope"] != "none"]
            if not rules:
                fail(c.where, f"{w} opens the name of the holder with no name publicity rule of a profile", "PRM-102")
        stages = c.stages_of(t)
        if t.get("stages") and t.get("stageListCode"):
            fail(c.where, f"{w} holds stages and names a stage list", "PRM-061")
        if t.get("stageListCode") and not stages:
            fail(c.where, f"{w} names the stage list {t['stageListCode']}, which no profile of the type publishes", "PRM-061")
        check_stages(stages, c.where, w)
        if not t.get("requiredDocuments"):
            fail(c.where, f"{w} publishes no required-document list", "PRM-024")


def check_filings_and_states(c):
    seqs = [f.get("sequence") for f in c.filings]
    if seqs and seqs != list(range(1, len(seqs) + 1)):
        fail(c.where, "the filings do not run from sequence 1 with no gap", "REG-030")
    numbers = {}
    for f in c.filings:
        w = f"filing {f['sequence']} ({f['filingType']})"
        if f["filingType"] not in c.pack_types:
            fail(c.where, f"{w} has a type outside the catalog of the pack", "PRM-025, REG-021")
            continue
        if f["filingType"] in DECIDED_FILINGS:
            decs = [c.decisions.get(d) for d in f.get("decisionIds") or []]
            if not decs or any(d is None for d in decs):
                fail(c.where, f"{w} rests on no decision record of the example", "PRM-034, REG-026")
            elif f["filingType"] == "issue" and not any(d["resultKind"] == "decided" and d["outcome"] == "granted" for d in decs):
                fail(c.where, f"{w} rests on no grant decision", "PRM-034")
        if f["filingType"] == "transfer":
            causes = c.pack_types["transfer"].get("transferCauses") or []
            if f.get("transferCause") not in causes:
                fail(c.where, f"{w} states no cause of the catalog", "PRM-036, REG-055")
        if f["filingType"] in ADVERSE_FILINGS:
            act = c.adverse.get(f["id"])
            if act is None or act["decisionId"] not in c.decisions:
                fail(c.where, f"{w} has no adverse act record with a decision record of the example", "PRM-038")
            else:
                check_adverse(c, f, act)
        if f["filingType"] == "close-out":
            co = c.close_outs.get(f["id"])
            if co is None:
                fail(c.where, f"{w} has no close-out record with its reason", "PRM-039")
            else:
                check_close_out(c, f, co)
        for e in ((f.get("changes") or {}).get("opens") or {}).get("entitlements") or []:
            num = e["number"]["value"]
            if num in numbers and numbers[num] != e["id"]:
                fail(c.where, f"{w} opens the permit {num} as a new entitlement {e['id']}: every act stays on one entitlement", "PRM-034")
            numbers.setdefault(num, e["id"])
            if f["filingType"] in ("amend", "extend", "renew", "transfer", "reinstate", "works-started", "works-completed", "suspend", "revoke", "close-out", "cancel", "surrender"):
                earlier = [x for x in c.filings_of(e["id"]) if x["sequence"] < f["sequence"]]
                if not earlier:
                    fail(c.where, f"{w} acts on an entitlement that no earlier filing opened: a renewal, an amendment or a transfer never creates a new permit", "PRM-034")
            cls = c.pack_classes.get(e["entitlementClass"])
            if cls and e["lifecycleState"] not in cls["actStates"]:
                fail(c.where, f"{w} stores the lifecycle state {e['lifecycleState']}, which is not an act-driven state of {e['entitlementClass']}", "PRM-032, REG-045")
    for e in c.ents.values():
        cls = c.pack_classes.get(e["entitlementClass"])
        if cls and e["lifecycleState"] not in cls["actStates"]:
            fail(c.where, f"entitlement {e['number']['value']} stores the lifecycle state {e['lifecycleState']}: a time-driven state is computed at query time", "PRM-032, REG-045")
        if e.get("entitlementClass") == "permit":
            codes = {x["code"] for x in e.get("conditions") or []}
            attached = {x["code"] for x in c.conditions.values() if x["entitlementId"] == e["id"]}
            if not codes <= attached:
                fail(c.where, f"entitlement {e['number']['value']} lists the condition codes {sorted(codes - attached)}, which no attached condition carries", "PRM-051")
        for key in e:
            if STATUS_KEY.match(key):
                fail(c.where, f"entitlement {e['number']['value']} holds a mixed status field {key}", "PRM-030")
    replay = os.path.join(c.folder, "replay.json")
    if os.path.exists(replay):
        r = load(replay)
        ent_id = r["entitlementId"]
        for exp in r.get("expected") or []:
            at = max((instant(f["completedAt"]) for f in c.filings if f["sequence"] <= exp["afterSequence"]), default=c.exported)
            state = c.act_state_at(ent_id, at)
            if state != exp["lifecycleState"]:
                fail(os.path.relpath(replay), f"after sequence {exp['afterSequence']} the replay of the pack gives {state}, not {exp['lifecycleState']}", "PRM-031, REG-045")
            rev = 1 + sum(1 for f in c.filings_of(ent_id) if f["filingType"] == "amend" and f["sequence"] <= exp["afterSequence"])
            if rev != exp["revision"]:
                fail(os.path.relpath(replay), f"after sequence {exp['afterSequence']} the revision is {rev}, not {exp['revision']}", "PRM-035")


def check_adverse(c, f, act):
    w = f"filing {f['sequence']} ({f['filingType']})"
    if act["decisionId"] not in (f.get("decisionIds") or []):
        fail(c.where, f"{w} does not name the decision record of its adverse act", "PRM-038")
    dec = c.decisions[act["decisionId"]]
    ent = c.ents.get(act["entitlementId"]) or {}
    ptype = c.type_of_ent(act["entitlementId"])
    needs = [r for r in c.rules(ptype, "adverseDecisionNotices", (ptype or {}).get("kind")) if r.get("noticeOfIntent") and ADVERSE_FILINGS[f["filingType"]] in r["appliesTo"]]
    if needs:
        case = c.cases.get(act.get("caseId") or "")
        if not act.get("noticeOfIntentId") or case is None or not case.get("noticeOfIntentSentAt"):
            fail(c.where, f"{w} follows no notice of intent, which the profile asks for before a {f['filingType']}", "PRM-038, CAS-066")
        elif instant(case["noticeOfIntentSentAt"]) >= instant(dec["decidedAt"]):
            fail(c.where, f"{w} rests on a decision of {dec['decidedAt']} that came before its notice of intent of {case['noticeOfIntentSentAt']}", "PRM-038, CAS-066")
    if ent and ent.get("entitlementClass") == "permit" and f["filingType"] == "revoke" and ent["lifecycleState"] != "revoked" and f["sequence"] == c.filings[-1]["sequence"]:
        fail(c.where, f"{w} completed and the entitlement is not revoked", "PRM-031")


def check_close_out(c, f, co):
    w = f"close-out of {c.ents.get(co['entitlementId'], {}).get('number', {}).get('value', co['entitlementId'])}"
    ent_id = co["entitlementId"]
    if co["reason"] != "completed":
        return
    ptype = c.type_of_ent(ent_id)
    stages = c.stages_of(ptype)
    plan_ = c.plans.get(co.get("planId") or "")
    if plan_ is None or plan_["entitlementId"] != ent_id:
        fail(c.where, f"{w} as completed names no plan of the permit", "PRM-039, PRM-075")
    elif plan_["outstandingRequiredCount"] != 0:
        fail(c.where, f"{w} as completed while {plan_['outstandingRequiredCount']} required inspections are outstanding", "PRM-039")
    for s in stages:
        if not s.get("mandatory"):
            continue
        passed = any(i.get("entitlementId") == ent_id and i.get("stageCode") == s["code"] and i["result"] in PASSED for i in c.inspections.values())
        waived = plan_ is not None and any(ps["stageCode"] == s["code"] and ps["status"] == "waived" and ps.get("waivedByDecisionId") in c.decisions for ps in plan_["requiredStages"])
        if not passed and not waived:
            fail(c.where, f"{w} as completed while the required stage {s['code']} neither passed nor was waived by a decision record", "PRM-039")
    final = c.inspections.get(co.get("finalInspectionId") or "")
    kinds = {s["code"]: s["kind"] for s in stages}
    if final is None or final["result"] not in PASSED or kinds.get(final.get("stageCode")) not in ("final", "occupancy"):
        if not (plan_ and any(kinds.get(ps["stageCode"]) in ("final", "occupancy") and ps["status"] == "waived" for ps in plan_["requiredStages"])):
            fail(c.where, f"{w} as completed names no passed final inspection", "PRM-039")
    for d in c.deficiencies.values():
        if d["entitlementId"] == ent_id and d["severity"] == "life-safety" and d["state"] == "open":
            fail(c.where, f"{w} as completed while the life-safety deficiency {d['code']} is open", "PRM-039, PRM-070")
    for x in c.conditions.values():
        if x["entitlementId"] == ent_id and x["effect"] == "blocks-close-out" and x["state"] in ("open", "evidence-submitted", "not-met"):
            fail(c.where, f"{w} as completed while the condition {x['code']} that blocks close-out is {x['state']}", "PRM-039, PRM-056")
    for k in c.cases.values():
        if k.get("entitlementId") == ent_id and k["purpose"] in ENFORCEMENT_PURPOSES and k["state"] != "closed":
            fail(c.where, f"{w} as completed while the order case {k['reference']} is open", "PRM-039, PRM-094")
    for e in c.encumbrances:
        if e.get("entitlementId") == ent_id and e.get("encumbranceType") == "stop-work" and not (e.get("term") or {}).get("end"):
            fail(c.where, f"{w} as completed while a stop-work encumbrance holds", "PRM-037, PRM-039")


def check_conditions(c):
    for x in c.conditions.values():
        w = f"condition {x['code']} of {x['entitlementId'][-4:]}"
        has_basis = bool(x.get("legalBasisUri"))
        if x["legalBasisMissing"] == has_basis:
            fail(c.where, f"{w} has legalBasisMissing {x['legalBasisMissing']} while its legal basis is {'given' if has_basis else 'absent'}: a condition with no basis is flagged", "PRM-052")
        clause = c.clauses.get(x["clauseCode"])
        if clause is None:
            fail(c.where, f"{w} names the clause {x['clauseCode']}, which the example does not hold", "PRM-050")
        if x["imposedByDecisionId"] not in c.decisions:
            fail(c.where, f"{w} names no decision record of the example as the one that imposed it", "PRM-052")
        ptype = c.type_of_ent(x["entitlementId"])
        for r in c.rules(ptype, "conditionAuthorities", (ptype or {}).get("kind")):
            if r["authority"] == x["imposingAuthority"] and not r["allowed"]:
                fail(c.where, f"{w} was imposed by the {x['imposingAuthority']}, who may impose none under the rule {r['code']} of the profile", "PRM-052")
        if x["kind"] != "ongoing" and not x.get("dueOn"):
            fail(c.where, f"{w} has no due date", "PRM-053")
        if x["stateHistory"][-1]["state"] != x["state"]:
            fail(c.where, f"{w} is {x['state']} while its history ends in {x['stateHistory'][-1]['state']}", "PRM-055")
        for h in x["stateHistory"]:
            if h["state"] in ("discharged", "waived", "not-met") and h.get("decisionId") not in c.decisions:
                fail(c.where, f"{w} moved to {h['state']} with no decision record of the example", "PRM-055")
        if x["state"] == "not-met":
            ent = c.ents.get(x["entitlementId"]) or {}
            if ent.get("lifecycleState") in ("suspended", "revoked"):
                acts = [a for a in c.adverse.values() if a["entitlementId"] == x["entitlementId"]]
                if not acts:
                    fail(c.where, f"{w} is not met and the permit is {ent['lifecycleState']} with no decision record: a missed condition never alters the permit by itself", "PRM-057")
        if bool(x.get("acceptedAt")) != bool(x.get("acceptedBy")):
            fail(c.where, f"{w} records an acceptance without its actor or its instant", "PRM-057")
        if x["scope"] == "stage" and not x.get("stageCode"):
            fail(c.where, f"{w} has the scope stage and names no stage", "PRM-053")


def check_inspections(c):
    late_after = duration((c.profiles["core"].get("defaults") or {}).get("lateEntryAfter", "P1D"))
    for i in c.inspections.values():
        w = f"inspection {i['id'][-4:]} ({i.get('stageCode') or i['origin']})"
        ent_id = i.get("entitlementId")
        ptype = c.type_of_ent(ent_id) if ent_id else None
        stages = {s["code"]: s for s in c.stages_of(ptype)}
        if i["origin"] == "permit-stage":
            if not ent_id:
                fail(c.where, f"{w} has the origin permit-stage and no permit", "PRM-062")
            if i.get("stageCode") not in stages:
                fail(c.where, f"{w} names the stage {i.get('stageCode')}, which is not a stage of its permit type", "PRM-061")
            if not i.get("approvedDocumentSet") or not i.get("checklist"):
                fail(c.where, f"{w} records no approved document set or no checklist", "PRM-065")
        if i["origin"] in ("complaint", "referral") and i.get("caseId") not in c.cases:
            fail(c.where, f"{w} has the origin {i['origin']} and names no case of the example", "PRM-094")
        if i["origin"] != "unrequested" and (not i.get("requestedBy") or not i.get("requestedAt")):
            fail(c.where, f"{w} records no requester or no request instant", "PRM-063")
        if i["performedBy"] != "body-staff" and not i.get("attestationDigest"):
            fail(c.where, f"{w} was performed by a {i['performedBy']} and carries no attestation", "PRM-064")
        if " " in i["inspectorId"] or any(n.split()[0] in i["inspectorId"] for n in c.person_names):
            fail(c.where, f"{w} names its inspector by a name, not an opaque id", "PRM-064")
        if i["result"] not in PASSED and i["result"] != "passed" and not i.get("nextStep"):
            fail(c.where, f"{w} has the result {i['result']} and names no next step", "PRM-066")
        if i.get("reinspectionOfId"):
            prev = c.inspections.get(i["reinspectionOfId"])
            if prev is None or prev.get("stageCode") != i.get("stageCode"):
                fail(c.where, f"{w} repeats an inspection of the example of the same stage, which it does not name", "PRM-067")
        late = instant(i["recordedAt"]) - instant(i["performedAt"]) > late_after
        if late != i["lateEntry"]:
            fail(c.where, f"{w} was recorded {instant(i['recordedAt']) - instant(i['performedAt'])} after it took place and its late mark is {i['lateEntry']}", "PRM-068")
        for d in i.get("deficiencyIds") or []:
            if d not in c.deficiencies or c.deficiencies[d]["inspectionId"] != i["id"]:
                fail(c.where, f"{w} names the deficiency {d[-4:]}, which the example does not hold for it", "PRM-070")
        # Stage order (PRM-072).
        if i["origin"] == "permit-stage" and i["result"] in PASSED and i.get("stageCode") in stages:
            for pre in stages[i["stageCode"]].get("prerequisiteCodes") or []:
                before = any(x.get("entitlementId") == ent_id and x.get("stageCode") == pre and x["result"] in PASSED and instant(x["performedAt"]) <= instant(i["performedAt"]) for x in c.inspections.values())
                waived = any(ps["stageCode"] == pre and ps["status"] == "waived" for p in c.plans.values() if p["entitlementId"] == ent_id for ps in p["requiredStages"])
                over = [o for o in c.overrides if o["inspectionId"] == i["id"] and o["prerequisiteCode"] == pre]
                if not before and not waived and not over:
                    fail(c.where, f"{w} passed while its prerequisite {pre} had not passed, with no supervisor override", "PRM-072")
                for o in over:
                    if o["actor"]["role"] != "supervisor":
                        fail(c.where, f"{w} was overridden by an actor who is not a supervisor", "PRM-072")
        # An inspection on a permit that is not active needs a reason (PRM-062).
        if ent_id and i["origin"] in ("permit-stage", "proactive-programme"):
            state = c.act_state_at(ent_id, instant(i["performedAt"]))
            if state not in (None, "issued") and not i.get("accessReason"):
                fail(c.where, f"{w} took place while the permit was {state}, with no recorded reason", "PRM-062")
        # Clock and bookings (PRM-084).
        links = [b for b in c.bookings if b["inspectionId"] == i["id"]]
        holder_change = any(b.get("changeInitiator") == "holder" for b in links)
        for b in links:
            if (b.get("replacesBookingId") or b["state"].startswith("cancelled")) and not b.get("changeInitiator"):
                fail(c.where, f"{w}: the booking {b['bookingId'][-4:]} was changed and does not say who initiated it", "PRM-084")
        if i.get("clock"):
            suspended = [ch for ch in i["clock"]["changes"] if ch["change"] == "suspended"]
            if suspended and not holder_change:
                fail(c.where, f"{w}: its clock was suspended while no change of the holder is on record; a body-initiated reschedule never suspends", "PRM-084")
    for d in c.deficiencies.values():
        w = f"deficiency {d['code']}"
        if d["inspectionId"] not in c.inspections:
            fail(c.where, f"{w} names no inspection of the example", "PRM-070")
        if d["state"] == "cleared" and not (d.get("clearedByInspectionId") in c.inspections or d.get("clearedByDecisionId") in c.decisions):
            fail(c.where, f"{w} is cleared with no inspection or decision record that cleared it", "PRM-071")
        if d["state"] == "open" and d["severity"] == "life-safety":
            for f in c.filings:
                if f["filingType"] == "occupancy-issue" and d["entitlementId"] in {x["id"] for x in c.ents.values()}:
                    fail(c.where, f"{w} is open and an occupancy certificate issued", "PRM-039")


def check_plans_and_flags(c):
    for p in c.plans.values():
        w = f"plan {p['id'][-4:]} of {p['entitlementId'][-4:]}"
        ptype = c.type_of_ent(p["entitlementId"])
        stages = {s["code"] for s in c.stages_of(ptype)}
        if {ps["stageCode"] for ps in p["requiredStages"]} != stages:
            fail(c.where, f"{w} does not list the stages of the permit type", "PRM-074")
        outstanding = sum(1 for ps in p["requiredStages"] if ps["status"] == "outstanding")
        if outstanding != p["outstandingRequiredCount"]:
            fail(c.where, f"{w} counts {p['outstandingRequiredCount']} outstanding stages while {outstanding} are outstanding", "PRM-075")
        if outstanding and not p.get("nextExpectedEvent"):
            fail(c.where, f"{w} has outstanding stages and names no next expected event", "PRM-075")
        for ps in p["requiredStages"]:
            if ps["status"] == "passed":
                i = c.inspections.get(ps.get("inspectionId") or "")
                if i is None or i.get("stageCode") != ps["stageCode"] or i["result"] not in PASSED:
                    fail(c.where, f"{w} marks {ps['stageCode']} passed with no passed inspection of that stage", "PRM-074")
            if ps["status"] == "waived" and ps.get("waivedByDecisionId") not in c.decisions:
                fail(c.where, f"{w} marks {ps['stageCode']} waived with no decision record", "PRM-074")
        rev = 1 + sum(1 for f in c.filings_of(p["entitlementId"]) if f["filingType"] == "amend" and instant(f["completedAt"]) <= instant(p["derivedAt"]))
        if rev != p["revision"]:
            fail(c.where, f"{w} carries the revision {p['revision']} while the filings give {rev}", "PRM-035")
    for ent_id, ent in c.ents.items():
        if ent["entitlementClass"] != "permit":
            continue
        w = f"permit {ent['number']['value']}"
        ptype = c.type_of_ent(ent_id)
        mine = c.filings_of(ent_id)
        if not any(f["filingType"] == "issue" for f in mine):
            continue
        if ent["lifecycleState"] == "issued" and not c.plans or not any(p["entitlementId"] == ent_id for p in c.plans.values()):
            if c.stages_of(ptype):
                fail(c.where, f"{w} has no derived inspection plan", "PRM-074")
        for f in mine:
            if f["filingType"] == "amend" and not any(p["entitlementId"] == ent_id and p.get("supersedesPlanId") and instant(p["derivedAt"]) >= instant(f["completedAt"]) for p in c.plans.values()):
                fail(c.where, f"{w} was amended and its plan was not derived again", "PRM-035")
        # Stalled (PRM-076).
        started = [f for f in mine if f["filingType"] == "works-started"]
        if started and ent["lifecycleState"] == "issued":
            acts = [instant(f["completedAt"]) for f in mine] + [instant(i["performedAt"]) for i in c.inspections.values() if i.get("entitlementId") == ent_id]
            last = max(acts)
            periods = [duration(r["period"]) for r in c.rules(ptype, "stalledPeriods", (ptype or {}).get("kind")) if r.get("sourceIds")] or [duration(r["period"]) for r in c.rules(ptype, "stalledPeriods", (ptype or {}).get("kind"))]
            period = min(periods) if periods else duration(CORE_DEFAULTS["stalledAfter"])
            if c.exported - last > period:
                flags = [fl for fl in c.flags if fl["entitlementId"] == ent_id and fl["kind"] == "stalled" and not fl.get("clearedAt")]
                if not flags:
                    fail(c.where, f"{w} had no inspection and no act since {last.date()} and carries no stalled flag", "PRM-076")
                elif instant(flags[0]["raisedAt"]) > last + period + timedelta(days=7):
                    fail(c.where, f"{w} was flagged stalled late, on {flags[0]['raisedAt']}", "PRM-076")
        # Expiry notice (PRM-033).
        if ent["lifecycleState"] == "issued":
            befores = [duration(r["before"]) for r in c.rules(ptype, "expiryNotices")] or [timedelta(days=30)]
            end = day(ent["validity"]["end"]) if ent["validity"].get("end") else None
            if end and end - max(befores) <= c.exported:
                if not any(fl["entitlementId"] == ent_id and fl["kind"] == "expiry-notice" and fl.get("notificationId") for fl in c.flags):
                    fail(c.where, f"{w} expires on {ent['validity']['end']} and no expiry notice is on record", "PRM-033")
    for fl in c.flags:
        if fl["entitlementId"] not in c.ents:
            fail(c.where, f"flag {fl['kind']} names no permit of the example", "PRM-076")
        if fl["kind"] == "expiry-notice" and not fl.get("notificationId"):
            fail(c.where, f"the expiry notice flag of {fl['entitlementId'][-4:]} names no notification", "PRM-033")


def check_applications_and_clocks(c):
    for a in c.apps.values():
        w = f"application {a['reference']}"
        ptype = c.types.get(a["permitTypeCode"])
        if ptype is None:
            fail(c.where, f"{w} names the permit type {a['permitTypeCode']}, which the example does not hold", "PRM-020")
            continue
        if a.get("completeAt") and not a.get("completenessActor"):
            fail(c.where, f"{w} records completeness with no actor", "PRM-080")
        if a["state"] in ("decided", "closed") and not a.get("completeAt"):
            fail(c.where, f"{w} was decided and records no dated completeness event", "PRM-080")
        if a.get("decisionId") and a["decisionId"] not in c.decisions:
            fail(c.where, f"{w} names a decision record that the example does not hold", "PRM-034")
        if a["origin"] == "regularization":
            case = c.cases.get(a.get("regularizationCaseId") or "")
            if case is None or case["openingCause"] not in ("complaint", "own-motion", "referral"):
                fail(c.where, f"{w} regularizes works with no enforcement case of the example", "PRM-094")
        required = {d["code"] for d in ptype.get("requiredDocuments") or []}
        suspending = set()
        for r in a.get("informationRequests") or []:
            on_list = set(r["itemCodes"]) <= required
            if r["allOnRequiredList"] != on_list:
                fail(c.where, f"{w}: the request {r['requestId'][-4:]} says allOnRequiredList {r['allOnRequiredList']} while its items are {'' if on_list else 'not '}all on the list", "PRM-081")
            if (r["clockEffect"] == "suspends") != on_list:
                fail(c.where, f"{w}: the request {r['requestId'][-4:]} for items outside the published list suspends the clock", "PRM-081")
            if r["reviewRound"] > 1 and not r.get("lateItemReason"):
                fail(c.where, f"{w}: the request {r['requestId'][-4:]} of round {r['reviewRound']} records no reason for its late items", "PRM-081")
            if r["clockEffect"] == "suspends":
                suspending.add(r["requestId"])
        clocks = {k["code"]: k for k in a.get("clocks") or []}
        for k in clocks.values():
            for ch in k["changes"]:
                if ch["change"] == "suspended" and ch.get("requestId") and ch["requestId"] not in suspending:
                    fail(c.where, f"{w}: the clock {k['code']} is suspended for a request whose effect is none", "PRM-081")
        for r in a.get("resubmissions") or []:
            if r["clockCode"] not in clocks:
                fail(c.where, f"{w}: the resubmission {r['fileVersionId'][-4:]} names the clock {r['clockCode']}, which the file does not run", "PRM-082")
        for k in a.get("consultations") or []:
            if k["consultedBodyPartyId"] not in c.orgs:
                fail(c.where, f"{w}: the consultation {k['taskId'][-4:]} names no body of the example", "PRM-083")
    for d in c.decisions.values():
        w = f"decision {d['id'][-4:]} ({d['decisionType']})"
        if d.get("deemed"):
            a = c.apps.get(d.get("applicationFileId") or "")
            ptype = c.types.get((a or {}).get("permitTypeCode") or "") or (list(c.types.values()) or [None])[0]
            rules = [r for r in c.rules(ptype, "deemedDecisionRules", (ptype or {}).get("kind")) if r["effect"] != "none"]
            if not rules:
                fail(c.where, f"{w} is a deemed decision while no profile of the permit type gives silence an effect", "PRM-086")
            if not any(ref["kind"] == "clock-expiry" for ref in d.get("inputFactRefs") or []):
                fail(c.where, f"{w} is a deemed decision that names no clock expiry among its input facts", "PRM-086, DEC-042")
    for k in c.cases.values():
        w = f"case {k['reference']}"
        if k["purpose"] in ENFORCEMENT_PURPOSES and k["openingCause"] == "complaint" and not k.get("firstStepDueAt"):
            fail(c.where, f"{w} opened on a complaint and its first step has no due date", "PRM-094")
        if k["state"] == "closed" and k["purpose"] in ENFORCEMENT_PURPOSES and not k.get("closureBasis"):
            fail(c.where, f"{w} closed with no basis on record", "PRM-094")
        if k.get("issuePublicId") and not UUID4.match(k["issuePublicId"]):
            fail(c.where, f"{w} names the service request issue by something other than its public id", "PRM-094, SRQ-033")
        if k.get("linkedCaseId") and (k["linkedCaseId"] not in c.cases or not k.get("linkKind")):
            fail(c.where, f"{w} links a case that the example does not hold, or with no kind", "PRM-095, CAS-100")
    for fi in c.doc.get("feeInputs") or []:
        if fi["basis"] != "flat" and not (fi.get("quantity") and fi.get("unit")):
            fail(c.where, f"fee input {fi['feeItemCode']} has a basis other than flat and no quantity or unit", "PRM-022, FEE-022")
        if fi["quoteDecisionRecordId"] not in c.decisions:
            fail(c.where, f"fee input {fi['feeItemCode']} names no decision record of the example", "PRM-022, FEE-026")


def check_figures_and_export(c):
    for g in c.doc.get("figures") or []:
        w = f"figures of {g['permitTypeCode']}"
        if g.get("excludesOpen"):
            fail(c.where, f"{w} leave out open files", "PRM-085")
        open_files = sum(1 for a in c.apps.values() if a["state"] in OPEN_FILE_STATES and a["permitTypeCode"] == g["permitTypeCode"])
        if g["openAtEnd"] != open_files:
            fail(c.where, f"{w} count {g['openAtEnd']} open files, while the example holds {open_files}", "PRM-085")
        measures = {t["measure"] for t in g["processingTimes"]}
        if measures != {"total-elapsed", "applicant-wait", "body-processing"}:
            fail(c.where, f"{w} give {sorted(measures)} and not the three measures", "PRM-085")
        if g["method"] != (c.profiles["core"].get("defaults") or {}).get("figuresMethod"):
            fail(c.where, f"{w} follow the method {g['method']}, not the method of the core profile", "PRM-085")
    decls = {d["code"]: d for d in c.doc.get("exportDeclarations") or []}
    max_seq = max((f["sequence"] for f in c.filings), default=0)
    for d in decls.values():
        if d["lastFilingSequence"] != max_seq:
            fail(c.where, f"export {d['code']} reflects the filing {d['lastFilingSequence']} while the register is at {max_seq}", "PRM-100, REG-084")
        if instant(d["asOf"]) > c.exported:
            fail(c.where, f"export {d['code']} is as of an instant after the export", "PRM-100")
        if d["namePublicity"] != "none" and not d.get("namePublicityRuleCode"):
            fail(c.where, f"export {d['code']} opens names with no rule of a profile", "PRM-102")
    seen = set()
    for r in c.doc.get("exportRows") or []:
        w = f"export row {r['permitNumber']}"
        d = decls.get(r["exportCode"])
        if d is None:
            fail(c.where, f"{w} names no export declaration", "PRM-100")
            continue
        for key in r:
            if STATUS_KEY.match(key):
                fail(c.where, f"{w} holds a mixed status column {key}: the four axes stay apart", "PRM-030, PRM-101")
        if r.get("point") and not r.get("pointSource"):
            fail(c.where, f"{w} gives a point with no geolocation method", "PRM-101")
        if r.get("pointSource") and r["pointSource"] not in d["geolocationMethods"]:
            fail(c.where, f"{w} gives the point source {r['pointSource']}, which the declaration does not list", "PRM-100")
        text = json.dumps(r, ensure_ascii=False)
        for n in c.person_names:
            if n in text:
                fail(c.where, f"{w} names a natural person", "PRM-101")
        if (r.get("holderOrganizationName") or r.get("holderLicenseNumber")) and d["namePublicity"] == "none":
            fail(c.where, f"{w} gives a holder name or license number while the export opens none", "PRM-102")
        key = (r["permitNumber"], json.dumps(r.get("subjectIdentifiers"), sort_keys=True), r.get("filingType"))
        if key in seen:
            fail(c.where, f"{w} appears twice for the same subject", "PRM-100")
        seen.add(key)
        ent = next((e for e in c.ents.values() if e["number"]["value"] == r["permitNumber"]), None)
        if ent:
            plans = [p for p in c.plans.values() if p["entitlementId"] == ent["id"]]
            if plans:
                latest = max(plans, key=lambda p: p["derivedAt"])
                if latest["outstandingRequiredCount"] != r["outstandingRequiredInspections"]:
                    fail(c.where, f"{w} counts {r['outstandingRequiredInspections']} outstanding inspections while the plan counts {latest['outstandingRequiredCount']}", "PRM-075, PRM-101")
            flagged = sum(1 for x in c.conditions.values() if x["entitlementId"] == ent["id"] and x["legalBasisMissing"])
            if flagged != r["flaggedConditionCount"]:
                fail(c.where, f"{w} counts {r['flaggedConditionCount']} flagged conditions while the record holds {flagged}", "PRM-052")
    for n in c.doc.get("notices") or []:
        w = f"notice {n['kind']}"
        ptype = c.type_of_ent(n.get("entitlementId")) if n.get("entitlementId") else c.types.get((c.apps.get(n.get("applicationFileId") or "") or {}).get("permitTypeCode") or "")
        rules = [r for r in c.rules(ptype, "publicNoticeRules", (ptype or {}).get("kind")) if r["code"] == n["ruleCode"]]
        if not rules:
            fail(c.where, f"{w} follows the rule {n['ruleCode']}, which no profile of the permit type gives", "PRM-090")
            continue
        rule = rules[0]
        if rule.get("thirdPartyAppealWindow"):
            m = re.fullmatch(r"P(\d+)M", rule["thirdPartyAppealWindow"])
            expected = add_months(day(n["from"]), int(m.group(1))) if m else day(n["from"]) + duration(rule["thirdPartyAppealWindow"])
            if not n.get("thirdPartyAppealEndsOn") or day(n["thirdPartyAppealEndsOn"]) != expected:
                fail(c.where, f"{w} computes the appeal end {n.get('thirdPartyAppealEndsOn')} while the rule gives {expected.date()}", "PRM-091")
        if n.get("showsHolderName") and not rule.get("showsHolderName"):
            fail(c.where, f"{w} shows the name of the holder while the rule does not", "PRM-092")


def check_subjects(c):
    schemes = {s["code"] for s in c.pack["identifierSchemes"]}
    for s in c.subjects.values():
        w = f"subject {s['addressText']}"
        for i in s["identifiers"]:
            if i["scheme"] not in schemes:
                fail(c.where, f"{w} uses the identifier scheme {i['scheme']}, which the pack does not declare", "PRM-044, REG-051")
        if not s["identifiers"] and not s.get("addressText"):
            fail(c.where, f"{w} has no identifier and no address", "PRM-040")
        if bool(s.get("point")) == bool(s.get("noPointReason")):
            fail(c.where, f"{w} has neither a point nor a reason for its absence, or both", "PRM-042")
        if s.get("point") and not s.get("pointSource"):
            fail(c.where, f"{w} has a point and no point source", "PRM-042")
        if s.get("point"):
            for v in s["point"]["coordinates"]:
                if len(str(v).split(".")[-1]) > 6 and "." in str(v):
                    fail(c.where, f"{w} has a coordinate with more than six decimals", "DAT-082")


def scan_keys(c):
    def walk(node, path):
        if isinstance(node, dict):
            for k, v in node.items():
                if REPORTER_KEY.search(k):
                    fail(c.where, f"{path}.{k} names a reporter: the permit record never holds the identity of a 311 reporter", "PRM-094, SRQ-077")
                walk(v, f"{path}.{k}")
        elif isinstance(node, list):
            for i, v in enumerate(node):
                walk(v, f"{path}[{i}]")
    walk(c.doc, "$")


# ---------------------------------------------------------------------------------------------
# Events, features and integrity


def check_events(root, subjects):
    schemas = {}
    for path in glob.glob(os.path.join(root, "registry", "events", "*.schema.json")):
        s = load(path)
        schemas[s["title"]] = s
        if "actor" not in (s.get("required") or []):
            fail(os.path.relpath(path, root), "the schema does not require an actor", "PRM-111")
    for path in sorted(glob.glob(os.path.join(root, "examples", "*", "events", "*.json"))):
        where = os.path.relpath(path, root)
        e = load(path)
        for k in ("specversion", "id", "source", "type", "subject", "time", "data"):
            if k not in e:
                fail(where, f"the event lacks {k}", "API-101")
        s = schemas.get(e.get("type"))
        if s is None:
            fail(where, f"the type {e.get('type')} has no schema in registry/events", "PRM-111, API-103")
            continue
        json_schema_check(e["data"], s, where, "data", "PRM-111")
        text = json.dumps(e["data"], ensure_ascii=False)
        for n in subjects:
            if n and n in text:
                fail(where, "holds a name: events hold ids, codes and instants only", "PRM-111, REG-103")
        if re.search(r"\"(addressText|street|amount|value)\"", text):
            fail(where, "holds an address, an amount or the value of an identifier", "PRM-111, REG-103")


def check_features(root):
    en = os.path.join(root, "examples", "features", "en", "permits.feature")
    fr = os.path.join(root, "examples", "features", "fr", "permits.feature")
    if not (os.path.exists(en) and os.path.exists(fr)):
        fail("examples/features", "the scenarios exist in English and in French", "PRM-114")
        return
    tags = lambda p: [l.strip() for l in open(p, encoding="utf-8") if l.strip().startswith("@")]
    if tags(en) != tags(fr):
        fail("examples/features/fr/permits.feature", "its tags differ from the English feature", "PRM-114, TST-032")
    quoted = lambda p: re.findall(r'"([^"]*)"', open(p, encoding="utf-8").read())
    if quoted(en) != quoted(fr):
        fail("examples/features/fr/permits.feature", "its quoted values differ from the English feature", "PRM-114, TST-032")


def check_integrity(root, profiles):
    law_hosts = set()
    fixture_profiles = [load(fp) for fp in glob.glob(os.path.join(root, "examples", "*", "profile-*.yaml"))]
    for p in list(profiles.values()) + fixture_profiles:
        for s in p.get("sources") or []:
            for u in (s.get("url"), s.get("archive")):
                law_hosts |= set(re.findall(r"https?://([^/\s\"']+)", u or ""))
    law_hosts |= {"www.legisquebec.gouv.qc.ca", "laws-lois.justice.gc.ca", "www.ontario.ca", "www.legifrance.gouv.fr", "web.archive.org",
                  "schema.org", "creativecommons.org", "fpsot.org", "www.rfc-editor.org"}
    for path in sorted(glob.glob(os.path.join(root, "examples", "**", "*.*"), recursive=True)) + sorted(glob.glob(os.path.join(root, "profiles", "**", "*.yaml"), recursive=True)) + [os.path.join(root, "model", "permits.yaml"), os.path.join(root, "packs", "permits.yaml")]:
        if path.endswith((".py", ".sh")):
            continue
        where = os.path.relpath(path, root)
        text = open(path, encoding="utf-8").read()
        if WEAK_DIGEST.search(text):
            fail(where, "names a weak digest: MD5 and SHA-1 are not used at all", "APP-062")
        if "examples" + os.sep in path:
            for host in re.findall(r"https?://([^/\s\"']+)", text):
                if host not in law_hosts and not SYNTHETIC_HOST.search(host):
                    fail(where, f"links to {host}, which is not a domain reserved for documentation", "PRM-115")
            for m in re.findall(r"\b\d{3}[ -]\d{3}[ -]\d{4}\b", text):
                if "555-01" not in m and "555 01" not in m:
                    fail(where, f"holds the telephone number {m}, which is not in 555-01xx", "PRM-115")


# ---------------------------------------------------------------------------------------------


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), ".."))
    model = Model(os.path.join(root, "model", "permits.yaml"))
    model.check_own("model/permits.yaml")
    pack = check_pack(model, root)
    profiles = check_profiles(model, root)
    check_vocabularies(model, root)
    paths = sorted(glob.glob(os.path.join(root, "examples", "*", "permits.json")))
    if len(paths) < 10:
        fail("examples", f"holds {len(paths)} examples, fewer than the ten of the conformance suite", "PRM-114")
    names = set()
    for path in paths:
        where = os.path.relpath(path, root)
        doc = load(path)
        model.check(doc, "PermitContainer", where, "PRM-007")
        folder = os.path.dirname(path)
        for fp in glob.glob(os.path.join(folder, "profile-*.yaml")):
            check_profile(model, load(fp), os.path.relpath(fp, root), fixture=True)
        c = Ctx(where, folder, doc, profiles, pack)
        names |= c.person_names
        check_permit_types(c)
        check_subjects(c)
        check_filings_and_states(c)
        check_conditions(c)
        check_inspections(c)
        check_plans_and_flags(c)
        check_applications_and_clocks(c)
        check_figures_and_export(c)
        scan_keys(c)
    check_events(root, names)
    check_features(root)
    check_integrity(root, profiles)
    for f in failures:
        print(f)
    if failures:
        print(f"{len(failures)} failure(s)")
        return 1
    print(f"ok: {len(paths)} examples, {len(profiles)} profiles")
    return 0


if __name__ == "__main__":
    sys.exit(main())
