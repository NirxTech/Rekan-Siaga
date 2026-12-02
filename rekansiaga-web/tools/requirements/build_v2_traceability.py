"""Build the RekanSiaga v2 requirement and nomination registers from source DOCX files."""

from __future__ import annotations

import csv
import pathlib
import re
import zipfile
import xml.etree.ElementTree as ET


REPO = pathlib.Path(__file__).resolve().parents[2]
WORKSPACE = REPO.parent
SOURCE = WORKSPACE / "Alur RekanSiaga"
OUTPUT = REPO / "docs" / "requirements" / "v2"
NS = {"w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main"}
ID_RE = re.compile(r"^(OBJ-\d{2}|BR-\d{3}|FR-\d{3}|NFR-\d{3}|TEST-\d{3}|P\d|N\d{2}|R\d{2})\b")


def tables(path: pathlib.Path) -> list[list[list[str]]]:
    root = ET.fromstring(zipfile.ZipFile(path).read("word/document.xml"))
    result: list[list[list[str]]] = []
    for table in root.findall(".//w:tbl", NS):
        rows = []
        for row in table.findall("./w:tr", NS):
            cells = []
            for cell in row.findall("./w:tc", NS):
                paragraphs = [
                    "".join(node.text or "" for node in paragraph.findall(".//w:t", NS)).strip()
                    for paragraph in cell.findall("./w:p", NS)
                ]
                cells.append(" ".join(item for item in paragraphs if item))
            if cells:
                rows.append(cells)
        result.append(rows)
    return result


def rows_for(files: list[str]) -> list[tuple[str, list[str], str]]:
    found = []
    for filename in files:
        path = SOURCE / filename
        if not path.is_file():
            raise FileNotFoundError(path)
        for table in tables(path):
            for row in table:
                if row and ID_RE.match(row[0]):
                    identifier = ID_RE.match(row[0]).group(1)  # type: ignore[union-attr]
                    if identifier.startswith(("N", "R")) and row[0].strip() != identifier:
                        continue
                    found.append((identifier, row, filename))
    return found


def status_for(identifier: str) -> tuple[str, str, str, str, str]:
    """Return status, evidence, gap, dependency, acceptance target."""
    if identifier.startswith("OBJ-"):
        return ("PARTIALLY IMPLEMENTED", "Existing core and Gate 7 evidence; see development-status.md and Gate 7 QA.",
                "Outcome measures for official source freshness, Sentinel workflow and CV accuracy are not evidenced.",
                "Core baseline plus completion of the linked BR/FR requirements.",
                "Meet the linked BR/FR tests and record the objective metric before declaring achieved.")
    if identifier.startswith("BR-"):
        num = int(identifier[-3:])
        statuses = {
            201: "NOT IMPLEMENTED", 202: "NOT IMPLEMENTED", 203: "PARTIALLY IMPLEMENTED",
            204: "PARTIALLY IMPLEMENTED", 205: "PARTIALLY IMPLEMENTED", 206: "NOT IMPLEMENTED",
            207: "BLOCKED", 208: "PARTIALLY IMPLEMENTED", 209: "PARTIALLY IMPLEMENTED",
            210: "PARTIALLY IMPLEMENTED", 211: "PARTIALLY IMPLEMENTED", 212: "NOT IMPLEMENTED",
            213: "DEFERRED BY DOCUMENT", 214: "DEFERRED BY DOCUMENT",
        }
        evidence = "Existing public/Admin/mobile source; docs/development-status.md; location-alerts-status.md"
        if num in (207, 208, 209): evidence += "; docs/phase4a4-final-baseline-audit.md"
        gap = "V2 capability has not met its full business acceptance; current UI or legacy workflow alone is insufficient."
        if num == 207: gap = "Server-side TEST-to-public denial and security/API acceptance are not proven; Phase 4A remains BLOCKED."
        if num in (213, 214): gap = "Explicitly LATER in BRD v2; preserve in the backlog, outside the pilot MUST gate."
        dependency = "P0 baseline; relevant P1 source/user validation; existing backend contract and authorization evidence."
        if num in (201, 206): dependency = "Station/source health, cases, roles and review/audit contract; Cloud/security approval before writes."
        if num == 202: dependency = "Controlled CV dataset, calibrated marker, ground truth and OpenCV runtime."
        if num == 207: dependency = "P4 server-side namespace/RLS/API denial tests; explicit security and migration approval."
        if num == 208: dependency = "Existing shared Supabase and Location Alerts contract/postflight; no duplicate backend."
        if num == 209: dependency = "Canonical DTO/enum/time contract plus Web-Flutter parity tests."
        if num == 210: dependency = "Verified source geometry and explicit region mapping; unknown remains unavailable."
        if num == 211: dependency = "Approved offline content package and cache/error-state validation."
        if num == 212: dependency = "Adapter contracts and a second source/format compatibility test."
        acceptance = "Use BRD business criterion and its linked TRD requirement; preserve OFFICIAL/TEST separation."
        return statuses[num], evidence, gap, dependency, acceptance
    if identifier.startswith("FR-"):
        num = int(identifier[-3:])
        if 201 <= num <= 208 or num == 228:
            status = "PARTIALLY IMPLEMENTED"
            gap = "Edge source adapter and React reader exist locally; deployment/live BMKG acceptance remains outstanding."
            if num == 205: gap = "Bounded cache is per Edge worker plus HTTP cache headers; this is not a durable/distributed cache or guaranteed global BMKG rate limiter."
            if num == 206: gap = "CAP expiry/cancel states are parsed and labeled, but official message-reference chains are not reconciled end to end."
            if num == 207: gap = "The existing hierarchy sends regions.code unchanged and source ADM4 equality is enforced; live Padang registry coverage/value validation remains unverified."
            if num == 208: gap = "Local error/stale states are explicit; upstream timeout, 429 and stale fallback need deployed/fault-injection acceptance."
            if num == 228: gap = "CAP identifier/reference and cancel lifecycle are preserved; revised/cancelled reference chains are not reconciled across feeds."
            dep = "Deploy/read-only exercise on rekansiaga-dev, live source acceptance, durable cross-instance rate/cache plan, and verified ADM4 mapping. No persistence/migration required for this read-only milestone."
            evidence = "supabase/functions/bmkg-official-data; React public/Admin readers; Flutter Supabase Functions reader on exact ADM4 and CAP lifecycle states; 15 synthetic BMKG/Edge tests PASS; Flutter analyze PASS, 57 Flutter tests PASS including 8 focused repository-contract tests and the public article pagination test, debug APK build PASS. Cloud deployment and live BMKG request are not run."
        elif 209 <= num <= 216:
            status = "NOT IMPLEMENTED"
            gap = "No camera/OpenCV capture, calibration, quality gate, trend, idempotent observation, heartbeat, or private evidence pipeline found."
            dep = "OpenCV runtime, safe controlled fixture capture, ground truth, calibration, privacy/retention and device-scoped ingest design."
            evidence = "P0 source inventory; Python 3.10 present; cv2 is not installed; no Sentinel observation schema verified."
            if num in (210, 211, 212):
                status = "PARTIALLY IMPLEMENTED"
                gap = "Local OpenCV image PoC implements simple ROI waterline estimate, calibration-version output and blur/contrast/anchor-shift gates; physical camera dataset and accuracy acceptance remain absent."
                dep = "Capture controlled ruler frames, confirm calibration/thresholds, measure ground truth MAE/RMSE and valid-read rate; no backend ingest."
                evidence = "rekanvision-poc/rekanvision_poc.py and evaluate_dataset.py; six synthetic image/metric unit tests PASS; not camera/field evidence."
        elif 217 <= num <= 224:
            status = "NOT IMPLEMENTED"
            if num == 223: status = "PARTIALLY IMPLEMENTED"
            if num == 221: status = "BLOCKED"
            gap = "No Sentinel event/case/review/publisher integration found; visual Admin/Staff screens are not the Sentinel workflow."
            if num == 223: gap = "Existing Location Alerts has local contracts and operator-reported dev postflight, but alert activation/browser and official adapter integration are not accepted."
            if num == 221: gap = "Phase 4A authenticated API/RLS cross-role acceptance remains BLOCKED; UI guards do not prove the backend gate."
            dep = "P0 security and actual schema read-only reconciliation; explicit approved migration/RPC plan; server-side role and TEST isolation tests."
            evidence = "docs/qa/stage-e/location-alerts-status.md; docs/phase4a4-final-baseline-audit.md; source inventory."
            if num in (218, 220):
                status = "PARTIALLY IMPLEMENTED"
                gap = "Admin Sentinel screen demonstrates fixture station/provenance and local review interactions only; no verified case schema, authenticated backend decision, audit event, real source or operator acceptance."
                evidence = "src/pages/admin/AdminSentinelPage.tsx is super_admin-only and labeled SANDBOX TEST; decisions are ephemeral client state with no backend calls."
        else:
            status = {225: "PARTIALLY IMPLEMENTED", 226: "PARTIALLY IMPLEMENTED", 227: "PARTIALLY IMPLEMENTED"}.get(num, "NOT IMPLEMENTED")
            gap = "Core report/article/read states have local evidence; V2 canonical DTO parity, full offline behavior and end-to-end device state remain unverified."
            dep = "Shared DTO, enum, UTC/time and source/status conventions; Flutter runtime and browser integration acceptance."
            evidence = "docs/WEB-MOBILE-INTEGRATION-CONTRACT.md; docs/mobile-content-contract.md; Flutter public article feed now pages through the existing published-only stable-order query with retry after a failed next page; focused widget test and local Web/Flutter suites."
        return status, evidence, gap, dep, "Meet the exact TRD evidence and negative cases; no UI-only or synthetic-only acceptance."
    if identifier.startswith("NFR-"):
        num = int(identifier[-3:])
        status = "PARTIALLY IMPLEMENTED" if num in (202, 204, 211, 212, 214, 215) else "NOT IMPLEMENTED"
        if num in (201, 216): status = "BLOCKED"
        evidence = "docs/phase4a4-final-baseline-audit.md; docs/qa/phase4a; existing local Web/Flutter test evidence."
        gap = "V2 acceptance evidence is incomplete; the documented security baseline is not equivalent to API/runtime acceptance."
        dependency = "Applicable TRD/TEST criteria; authorization, privacy, integration and platform evidence before cloud/field status."
        if num == 202:
            evidence = "Existing local secret/config reviews; no service-role is intended for clients."
            gap = "A complete fresh secret scan of all repository/history/artifacts for this milestone is still required."
        if num == 201:
            gap = "Phase 4A remains BLOCKED; JWT positive/negative, session, RLS and concurrency acceptance are not complete."
        if num == 204:
            gap = "Existing report media protections do not yet define/test camera evidence and retention."
        if num == 211:
            gap = "Design-system accessibility work exists; not all app tasks, Android TalkBack, large text, or WCAG conformance are verified."
        if num == 212:
            gap = "React/Android source exists; full V2 data/status parity and Android runtime remain unverified."
        if num == 215:
            gap = "BMKG attribution/limits were verified from official pages for feasibility; operational rate/cache and source use need tests."
        if num == 216:
            gap = "No proven server-side V2 TEST-to-public deny path; keep release blocked until negative security E2E passes."
        acceptance = "Use the TRD NFR test; record PASS LOCAL, PASS CLOUD, and READY FOR FIELD separately."
        return status, evidence, gap, dependency, acceptance
    if identifier.startswith("TEST-"):
        num = int(identifier[-3:])
        status = "NOT IMPLEMENTED"
        if num in (206, 207, 208, 211): status = "BLOCKED"
        if num == 209: status = "PARTIALLY IMPLEMENTED"
        evidence = "Existing local tests are scoped to legacy features; the V2 acceptance test itself has not been completed."
        if num == 201: status = "PARTIALLY IMPLEMENTED"; evidence = "15 local BMKG parser/Edge tests; Flutter analyze, 57 tests (including 8 focused repository contract tests and the public article pagination/retry widget test), and debug APK pass with synthetic fixtures; live source/Cloud acceptance not run."
        if num == 202: status = "PARTIALLY IMPLEMENTED"; evidence = "Local CAP/feed tests cover malformed XML, TEST, expiry/cancel, stale suppression and allowlisted feed references; 8 Flutter repository tests verify stale/expired/nonpublic handling; deployed 429/timeout acceptance remains open."
        if num == 209: evidence = "Existing local report/tracking regression suites pass; full current Cloud regression is not established."
        gap = "No complete acceptance evidence for this V2 TEST ID."
        dependency = "Requirement implementation plus the stated unit/integration/security/UAT evidence; Cloud gates require approval."
        if num == 203: dependency = "CV runtime, labeled ruler dataset, calibration protocol and metrics."
        if num in (206, 207, 208, 211): dependency = "Phase 4A security clearance, approved Cloud contract, credentials/role tests, and authorized source/storage operations."
        return status, evidence, gap, dependency, "Run the TEST-xxx criterion from TRD with retained nonsecret logs/results."
    if identifier.startswith("P") and len(identifier) == 2:
        phase = int(identifier[1])
        status = {
            0: "PARTIALLY IMPLEMENTED", 1: "PARTIALLY IMPLEMENTED", 2: "PARTIALLY IMPLEMENTED",
            3: "BLOCKED", 4: "BLOCKED", 5: "PARTIALLY IMPLEMENTED", 6: "PARTIALLY IMPLEMENTED",
            7: "NOT IMPLEMENTED", 8: "DEFERRED BY DOCUMENT",
        }[phase]
        evidence = "Current repository evidence and this V2 traceability checkpoint."
        gap = "The phase exit gate is not fully met."
        dep = "Phase predecessor and listed Roadmap gate."
        if phase == 0:
            gap = "Local source/checkpoint reconciled; live dev metadata/security and operator status remain partially user-reported or blocked."
            dep = "Read-only Cloud catalog/role evidence supplied by authorized operator; no DDL/DML executed."
        if phase == 1:
            gap = "Local read-only BMKG Edge adapter, React public reader and Admin health card exist; deployment/live acceptance, durable shared cache and verified Padang ADM4 mapping remain open."
            dep = "Dev Edge deployment and source validation; owner confirms pilot region and exact ADM4 mapping."
        if phase == 2:
            gap = "Fetch/cache/read UI source is local only; no deployed scheduler, persistent cache, or database provenance writes."
            dep = "P1 live acceptance; approved durable cache/rate control and schema review only if persistence is required."
        if phase == 3:
            gap = "Isolated OpenCV image/calibration prototype and synthetic tests exist; controlled camera dataset, ground-truth accuracy results and Android camera pipeline are not complete."
            dep = "OpenCV environment, safe setup/ground truth, operator/device testing."
        if phase == 4:
            gap = "No verified V2 station/observation/case schema or safe backend ingest/review."
            dep = "Phase 4A closure, live schema inventory, explicit migration/RPC approval and P3 evidence."
        if phase == 5:
            gap = "Web/Admin and Android now have local BMKG readers over the shared DTO; deployed endpoint, live freshness, source-level acceptance, error parity and Android runtime remain unverified."
            dep = "P2 live source/deployment acceptance, verified region codes, and shared cache/rate controls."
        if phase == 6:
            gap = "Local V2 DTO/source states are integrated in Web/Flutter; Cloud security, live source, Android device and full cross-platform acceptance are not complete."
            dep = "P2/P4 backend, existing Location Alerts postflight and TEST-to-public denial tests."
        if phase == 8:
            gap = "Regional/national operational expansion is deferred."
            dep = "P7 results, official partners, licenses, funding, field validation."
        return status, evidence, gap, dep, "Meet phase exit gate in 04_ROADMAP_RekanSiaga_v2.docx."
    if identifier.startswith(("N", "R")):
        return (
            "NOMINATED/R&D",
            "Listed in 04_ROADMAP_RekanSiaga_v2.docx; no production implementation acceptance.",
            "Keep as nomination; do not create standalone menu/features without owner approval and an approved requirement.",
            "Depends on mapped BR/FR, evidence/data, privacy/security review, owner decision and complexity assessment.",
            "Nomination remains NOMINATED until approval record, requirement link, safety review and acceptance criteria are signed.",
        )
    return "NOT IMPLEMENTED", "No matching evidence located.", "Needs requirement owner mapping.", "Clarify dependency.", "Acceptance criteria to be agreed."


def priority_for(identifier: str, cells: list[str]) -> str:
    joined = " ".join(cells).lower()
    for priority in ("must", "should", "later", "critical", "high"):
        if re.search(rf"\b{priority}\b", joined):
            return priority.upper()
    if identifier.startswith(("N", "R")):
        return "NOMINATED/R&D"
    if identifier.startswith("P0"):
        return "CRITICAL"
    return "ROADMAP / OWNER DECISION"


def platform_for(identifier: str) -> str:
    if identifier.startswith("FR-") or identifier.startswith("TEST-") or identifier.startswith("NFR-"):
        return "Web/Admin, Android, Shared Supabase/Edge; exact scope by requirement"
    if identifier.startswith("N") or identifier.startswith("R"):
        return "Research/backlog; platform not committed"
    return "Public Web, Admin/Staff Web, Android, Shared Supabase"


def module_for(identifier: str) -> str:
    if identifier.startswith("OBJ-"): return "Business outcome"
    if identifier.startswith("BR-"): return "Business capability"
    if identifier.startswith("NFR-"): return "Cross-cutting quality/security"
    if identifier.startswith("TEST-"): return "Acceptance test"
    if identifier.startswith("P"): return "Roadmap phase"
    if identifier.startswith("N") or identifier.startswith("R"): return "Innovation nomination"
    num = int(identifier[-3:])
    if 201 <= num <= 208 or num == 228: return "Official source adapters"
    if 209 <= num <= 216: return "RekanVision / observation PoC"
    if 217 <= num <= 224: return "Sentinel / operator workflow"
    return "Cross-platform reader / core regression"


def traceability_for(identifier: str) -> str:
    br_map = {
        201: "FR-217-221; NFR-207; P4-P5", 202: "FR-209-213; P3",
        203: "FR-212/215; NFR-206; P3-P4", 204: "FR-201-208/228; NFR-205/215; P2",
        205: "FR-201-208/228; NFR-205/215; P2", 206: "FR-217-221; NFR-207; P4-P5",
        207: "FR-224; NFR-216; P4/P6", 208: "FR-223/226; P0/P6", 209: "FR-225; P6",
        210: "FR-220/227; NFR-211; P5-P8", 211: "FR-220/227; NFR-211; P5-P8",
        212: "NFR-213/214; P2/P8", 213: "Later backlog", 214: "Later backlog",
    }
    fr_test = {
        201: "TEST-201", 202: "TEST-201", 203: "TEST-201", 204: "TEST-201",
        205: "TEST-202", 206: "TEST-202", 207: "TEST-201", 208: "TEST-202",
        209: "TEST-203", 210: "TEST-203", 211: "TEST-203", 212: "TEST-204",
        213: "TEST-203", 214: "TEST-205", 215: "TEST-204", 216: "TEST-203",
        217: "TEST-205", 218: "TEST-206", 219: "TEST-205", 220: "TEST-210",
        221: "TEST-206", 222: "TEST-207", 223: "TEST-208", 224: "TEST-207",
        225: "TEST-208", 226: "TEST-209", 227: "TEST-210", 228: "TEST-201",
    }
    nfr_test = {
        201: "TEST-206", 202: "Repository/artifact secret scan", 203: "TEST-205",
        204: "TEST-207/211", 205: "TEST-201/207", 206: "TEST-202/204",
        207: "Correlated ingestion and case log tests", 208: "Pilot downtime log",
        209: "Baseline performance benchmark", 210: "TEST-211", 211: "TEST-210",
        212: "TEST-208/210", 213: "TEST-201/208", 214: "Migration/review CI gate",
        215: "TEST-211", 216: "TEST-207",
    }
    if identifier.startswith("OBJ-"):
        return {
            1: "BR-204/205/209/210; FR-201-208/225; TEST-201/208",
            2: "BR-201/206; FR-217-221; TEST-205/206/210",
            3: "BR-202; FR-209-213; TEST-203/204",
            4: "BR-203/207; FR-212/215/224; TEST-204/207",
            5: "BR-206; FR-217-219; TEST-205/206",
            6: "BR-204/205/207; FR-201-208/224/228; TEST-201/207",
            7: "BR-212; NFR-213/214; P2/P8",
        }[int(identifier[-2:])]
    if identifier.startswith("BR-"):
        return br_map[int(identifier[-3:])]
    if identifier.startswith("FR-"):
        return fr_test[int(identifier[-3:])]
    if identifier.startswith("NFR-"):
        return nfr_test[int(identifier[-3:])]
    if identifier.startswith("TEST-"):
        return {
            201: "FR-201/202/203/228", 202: "FR-205/206/208", 203: "FR-209/210/211",
            204: "FR-212/215", 205: "FR-214/219", 206: "FR-218/221; NFR-201",
            207: "FR-222/224; NFR-202/205/216", 208: "FR-223/225; NFR-212/213",
            209: "FR-226", 210: "FR-220/227; NFR-211", 211: "NFR-210/215",
        }[int(identifier[-3:])]
    if identifier.startswith("P"):
        return f"Roadmap phase {identifier}; predecessor and exit criteria in P0-P8 plan"
    return "Innovation nomination; see innovation-registry.csv for proposed BR/FR links"


def platform_statuses(identifier: str) -> dict[str, str]:
    """Keep required platform evidence explicit; local checks never imply cloud PASS."""
    values = {
        "web_public_status": "NOT ASSESSED",
        "admin_staff_status": "NOT ASSESSED",
        "flutter_android_status": "NOT ASSESSED",
        "backend_status": "NOT ASSESSED",
        "integration_test_status": "NOT ASSESSED",
    }
    if identifier in {"FR-226", "TEST-209", "CORE-REPORT", "CORE-TRACK"}:
        values.update({
            "web_public_status": "LOCAL GATEWAY FLOW EXISTS; live acceptance pending",
            "admin_staff_status": "EXISTING review workflow; cross-platform acceptance pending",
            "flutter_android_status": "LOCAL Gateway submit/track client implemented; live acceptance pending",
            "backend_status": "Existing report-gateway/RPC contract; Cloud status unverified",
            "integration_test_status": "Flutter analyzer + 57 tests + debug APK pass; live E2E not run",
        })
    elif identifier == "CORE-ADMIN-REPORTS":
        values.update({
            "admin_staff_status": "Existing React review UI/RPC; live role acceptance pending",
            "backend_status": "Existing review RPC; security/RLS acceptance remains separate",
            "integration_test_status": "Local React review tests; Cloud role E2E not verified",
        })
    elif identifier in {"CORE-WEATHER", "TEST-201"} or identifier in {f"FR-{number}" for number in range(201, 209)}:
        values.update({
            "web_public_status": "Local BMKG adapter integrated; live source pending",
            "admin_staff_status": "Local source health integrated; live source pending",
            "flutter_android_status": "Local BMKG reader integrated; device/live source pending",
            "backend_status": "Read-only Edge Function local; deployment pending",
            "integration_test_status": "15 synthetic parser/Edge tests pass; live source not run",
        })
    elif identifier in {"FR-218", "FR-220", "CORE-SENTINEL"}:
        values.update({
            "web_public_status": "NOT APPLICABLE; internal monitoring only",
            "admin_staff_status": "Super Admin fixture dashboard; ephemeral review prototype only",
            "flutter_android_status": "NOT IMPLEMENTED; no live Sentinel workflow",
            "backend_status": "No verified Sentinel schema or persistence; unchanged",
            "integration_test_status": "React lint/build pass; live operator/backend flow not tested",
        })
    elif identifier in {"FR-210", "FR-211", "FR-212", "CORE-CV", "TEST-203"}:
        values.update({
            "web_public_status": "NOT APPLICABLE; isolated PoC",
            "admin_staff_status": "No CV observation UI",
            "flutter_android_status": "Camera integration not implemented",
            "backend_status": "No ingest or public connection",
            "integration_test_status": "6 generated-image/metric unit tests pass; camera/ground-truth accuracy not tested",
        })
    return values


def main() -> None:
    files = [
        "01_BRD_RekanSiaga_v2.docx", "02_TRD_RekanSiaga_v2.docx",
        "03_TDD_RekanSiaga_v2.docx", "04_ROADMAP_RekanSiaga_v2.docx",
    ]
    if not SOURCE.is_dir():
        raise FileNotFoundError(f"Source requirements folder not found: {SOURCE}")
    for name in files:
        if not (SOURCE / name).is_file():
            raise FileNotFoundError(SOURCE / name)
    items = rows_for(files)
    # Remove repeated traceability rows; preserve the canonical requirement descriptions.
    canonical: dict[str, tuple[list[str], str]] = {}
    for identifier, row, source in items:
        if identifier not in canonical and not (identifier.startswith("BR-") and ";" in identifier):
            canonical[identifier] = (row, source)

    records = []
    for identifier, (row, source) in canonical.items():
        status, evidence, gap, dependency, acceptance = status_for(identifier)
        requirement = " — ".join(value for value in row[1:] if value)
        records.append({
            "id": identifier, "type": module_for(identifier), "requirement_or_concept": requirement,
            "document_decision_or_priority": "BUSINESS OUTCOME" if identifier.startswith("OBJ-") else "ACCEPTANCE TEST" if identifier.startswith("TEST-") else priority_for(identifier, row),
            "module": module_for(identifier), "platform": platform_for(identifier),
            "status": status, "evidence": evidence, "gap": gap,
            "dependency": dependency, "acceptance_criteria": acceptance,
            "traceability": traceability_for(identifier),
            "source_document": source,
            **platform_statuses(identifier),
        })

    core = [
        ("CORE-REPORT", "Public anonymous reporting", "PARTIALLY IMPLEMENTED", "Web/Flutter forms, Gateway/RK2, local regression and operator evidence exist; some Cloud/Turnstile/Flutter acceptance remains limited.", "Do not retry uncertain live submissions; finish exact guarded acceptance and security gates."),
        ("CORE-TRACK", "RK2 report tracking", "PARTIALLY IMPLEMENTED", "Single-code compatibility and local tests; live CAPTCHA/tracking and some operator-reported outcome remain bounded.", "Use existing Gateway and RPC; complete approved, exact-scope acceptance."),
        ("CORE-ADMIN-REPORTS", "Admin/staff report workflow", "PARTIALLY IMPLEMENTED", "React review UI/RPC tests exist; Phase 4A role/RLS cross-role acceptance remains blocked.", "Do not use UI guard as authorization proof; close backend role tests."),
        ("CORE-CMS", "Article CMS / public content", "PARTIALLY IMPLEMENTED", "Existing articles schema, read policies, media/featured packages are operator-reported deployed; canonical Flutter public list now pages through published rows with a tested retry state; no fresh full live acceptance.", "Keep remote write flag/role and postflight safeguards; no duplicate content table."),
        ("CORE-MAP", "Disaster event map", "PARTIALLY IMPLEMENTED", "Database-backed public events/locations and map source exist; event/source freshness and full acceptance are partial.", "Use verified existing coordinates; do not fabricate markers or warning geometry."),
        ("CORE-GUIDES", "Preparedness guides", "PARTIALLY IMPLEMENTED", "Public guide/detail/checklist Web and Flutter source exists; offline package and content validation are incomplete.", "Validate source/content; cache only approved emergency guidance."),
        ("CORE-AUTH", "Supabase Auth and staff RBAC/RLS", "BLOCKED", "Phase4A audit documents open security/API/JWT/concurrency findings; React local guards fail closed.", "Phase4A must pass authenticated API/RLS positive and negative tests before related public readiness."),
        ("CORE-ALERTS", "Existing Location Alerts", "PARTIALLY IMPLEMENTED", "Local 8/8 checks and operator-reported dev postflight; local activation/browser acceptance and no-duplicate publisher acceptance pending.", "Reuse this module only; preserve flags, no duplicate publisher or TEST writes without approval."),
        ("CORE-FLUTTER", "Web–Flutter shared backend/content contract", "PARTIALLY IMPLEMENTED", "Article/report contracts plus local BMKG DTO reader exist in canonical Flutter source; published article pagination/retry is implemented; 57 Flutter tests pass (including 8 BMKG contract tests and the pagination widget test), analyze and debug APK pass. Live Cloud/device parity remains unverified.", "Same rekansiaga-dev and canonical mobile repository; verify exact live DTO/time/status parity and runtime on device."),
        ("CORE-NOTIFY", "Notifications and delivery", "PARTIALLY IMPLEMENTED", "Location alert queue/reader exists; push provider/delivery receipt is not proven.", "Never label a queued alert delivered; require provider and receipt tests."),
        ("CORE-DONATION", "Donations", "IMPLEMENTED & VERIFIED", "Explicitly client-side SIMULASI per repository rules; no payment or backend transfer.", "Retain simulation label; payments are outside current approved scope."),
        ("CORE-SOS", "SOS and emergency channels", "PARTIALLY IMPLEMENTED", "SOS channels/relay status exist; no official rescue dispatch integration.", "Keep non-dispatch semantics; future integration requires legal/official provider agreement."),
        ("CORE-WEATHER", "Direct BMKG forecast/CAP/earthquake integration", "PARTIALLY IMPLEMENTED", "Read-only local Edge adapter, React public/Admin readers and canonical Flutter reader integrated; 15 synthetic BMKG/Edge tests PASS. No Cloud deployment or live BMKG request.", "Exact-scope rekansiaga-dev deployment approval; validate live source, ADM4 pilot mapping, cross-worker quota/cache, timeout/429 and source freshness."),
        ("CORE-CV", "RekanVision/OpenCV water-level PoC", "PARTIALLY IMPLEMENTED", "Isolated OpenCV local image prototype, calibration contract and six synthetic quality-gate/metric tests exist; no physical camera dataset or measured accuracy.", "Run supervised controlled-container camera capture, label ruler ground truth, calculate MAE/RMSE and valid-read rate; keep TEST only."),
        ("CORE-SENTINEL", "Evidence-to-Action Sentinel", "PARTIALLY IMPLEMENTED", "Local super_admin-only fixture dashboard for station health/provenance and ephemeral review; no verified schema, real device integration, persistence or Cloud workflow.", "P0 security/schema reconciliation, explicit migration approval, P3 baseline measurement, TEST isolation."),
    ]
    for identifier, name, status, evidence, gap in core:
        records.append({
            "id": identifier, "type": "Existing core", "requirement_or_concept": name,
            "document_decision_or_priority": "EXISTING / reuse first", "module": name,
            "platform": "Public Web, Admin/Staff Web, Android, Shared Supabase as applicable",
            "status": status, "evidence": evidence, "gap": gap,
            "dependency": "Source and Cloud contract must be verified before treating visible UI as an integrated feature.",
            **platform_statuses(identifier),
            "acceptance_criteria": "Existing feature regression plus applicable security/API/Cloud evidence; separate local/cloud/field acceptance.",
            "traceability": "BRD v2 §2, §6; TRD FR-223/226/227; roadmap §5.",
            "source_document": "Current source and repository checkpoint",
        })

    OUTPUT.mkdir(parents=True, exist_ok=True)
    columns = ["id", "type", "requirement_or_concept", "document_decision_or_priority", "module", "platform", "status", "evidence", "gap", "dependency", "acceptance_criteria", "traceability", "source_document", "web_public_status", "admin_staff_status", "flutter_android_status", "backend_status", "integration_test_status"]
    with (OUTPUT / "master-feature-traceability.csv").open("w", encoding="utf-8-sig", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=columns)
        writer.writeheader()
        writer.writerows(records)

    nominations = [row for row in records if row["id"].startswith(("N", "R")) and len(row["id"]) == 3]
    with (OUTPUT / "innovation-registry.csv").open("w", encoding="utf-8-sig", newline="") as stream:
        columns_n = ["id", "name_and_cluster", "status", "related_requirement", "merge_or_existing_module", "dependency", "validation_and_safety", "complexity_and_recommendation", "owner_approval"]
        writer = csv.DictWriter(stream, fieldnames=columns_n)
        writer.writeheader()
        for row in nominations:
            identifier = row["id"]
            category = row["requirement_or_concept"]
            linked = "Nominated concept; BRD/TRD links must be explicitly approved before production scope."
            merge = "Keep one module; combine overlapping technical components where acceptance is shared."
            if identifier in {"N02", "N07", "N08", "N09", "N10", "N11"} or identifier in {"R04", "R05", "R07", "R16"}:
                linked = "BR-202/203; FR-209–216; TEST-203/204"
                merge = "Group as one controlled RekanVision PoC workstream; do not make separate product menus."
            elif identifier in {"N03", "N14", "N22", "N23"} or identifier in {"R02", "R08", "R09", "R10", "R11", "R19", "R27"}:
                linked = "BR-204/205/210/212; FR-201–208/228; TEST-201/202"
                merge = "Group under multi-hazard source engine/authority and georelevance; no standalone apps."
            elif identifier in {"N12", "N15", "N17", "N18", "N21"} or identifier in {"R01", "R06", "R20", "R21", "R22", "R23"}:
                linked = "BR-201/203/206; FR-214–222; TEST-205–207/210"
                merge = "Group as Sentinel evidence provenance, health, review and action workflow components."
            elif identifier in {"N01", "N04", "N05", "N06", "N24", "N25", "N26"} or identifier in {"R12", "R13", "R24", "R25", "R26", "R28", "R29"}:
                linked = "BR-211/213/214; NFR-204/211; TEST-210/211"
                merge = "Reuse guides/SOS/Location Alerts/accessibility where applicable; consent or official provider is required."
            else:
                linked = "Related BR/FR to be confirmed from concept validation; nomination alone is not an approved requirement."
                merge = "Evaluate within an existing module; preserve distinct ID and concept in this registry."
            if identifier in {"N01", "N04", "N05", "N06", "N16", "N19", "N22", "N24", "N25"} or identifier in {"R08", "R09", "R10", "R12", "R13", "R14", "R15", "R17", "R18", "R19", "R22", "R23", "R24", "R25", "R26", "R28", "R29", "R30"}:
                complexity = "LATER/R&D; do not schedule in the one-month pilot without new evidence and owner priority."
            else:
                complexity = "Research candidate; feasibility first; keep nomination status unchanged."
            writer.writerow({
                "id": identifier, "name_and_cluster": category, "status": "NOMINATED/R&D",
                "related_requirement": linked, "merge_or_existing_module": merge,
                "dependency": row["dependency"],
                "validation_and_safety": "Map data rights/provenance, privacy, authority, abuse/failure modes, acceptance tests and TEST-to-public isolation before approval.",
                "complexity_and_recommendation": complexity,
                "owner_approval": "Still NOMINATED; approval record required before standalone implementation.",
            })

    print(f"Wrote {len(records)} traceability rows ({len(nominations)} nominations) to {OUTPUT}")


if __name__ == "__main__":
    main()
