# language: en
# SPDX-License-Identifier: Community-Spec-1.0
# Scenarios of the FPSOT permits specification (PRM-114), on the synthetic files of examples/.
# Each scenario states its dates, its states and its identifiers, and the French version holds the
# same steps with the same quoted values (TST-032).
Feature: Keep the permits of a public body, from the application to the close-out

  @PRM-034 @PRM-039 @PRM-055
  Scenario: A construction permit of Québec closes as completed after its final inspection
    Given the application "7K2M-9QPX-4" complete on "2026-02-03T16:00:00Z" and granted on "2026-03-02T15:00:00Z" by the officer
    And the permit "PC-2026-0001" issued on "2026-03-02" with the condition "fence-screen" of the council resolution
    When the inspector "inspecteur-0107" passes the stage "final" on "2026-10-14T14:00:00Z"
    Then the condition is "discharged" by a decision record and the occupancy certificate "CO-2026-0001" issues on "2026-10-20"
    And the permit closes with the reason "completed" on "2026-10-20T15:30:00Z"

  @PRM-066 @PRM-070 @PRM-072
  Scenario: A later stage passes only with a supervisor override, and a life-safety deficiency gets a date
    Given the permit "BP-2026-0404" whose stage "framing" passed on "2026-06-10T14:00:00Z" before the stage "foundation"
    When the supervisor "superviseur-0003" records the override with the reason "foundation-report-of-engineer-received"
    Then the plan keeps the stage "final" outstanding
    And the deficiency "vapor-barrier-gap" of severity "life-safety" must be corrected by "2026-07-29"

  @PRM-064
  Scenario: A professional inspects a key stage and files an attestation
    Given the permit "PC-2026-0088" with the condition "key-stage-attestation"
    When the professional "ing-0042" passes the stage "foundation" on "2026-06-16T14:00:00Z"
    Then the inspection carries an attestation digest and the inspector appears by an opaque id

  @PRM-032 @PRM-033 @PRM-076
  Scenario: A started permit with no inspection is flagged stalled, and its expiry is computed
    Given the permit "PC-2025-0301" issued on "2025-11-03" and valid until "2026-11-03", whose works started on "2025-12-01"
    When the service reads the register on "2026-12-11T10:00:00Z"
    Then the flag "stalled" was raised on "2026-05-30T05:00:00Z" and the flag "expiry-notice" on "2026-10-04T05:00:00Z"
    And the permit shows the time-driven state "expired" while its stored state stays "issued"

  @PRM-035 @PRM-036
  Scenario: An amendment, a transfer and a renewal stay on one permit
    Given the permit "PC-2025-0007" issued on "2025-06-02"
    When the body records the amendment of "2025-09-15T14:00:00Z", the transfer with the cause "sale" and the renewal of "2026-06-01T14:00:00Z"
    Then the permit keeps its number and its revision becomes "2"
    And the plan is derived again after the amendment

  @PRM-093 @PRM-094
  Scenario: A report of work without a permit becomes a case, a regularization and a permit
    Given the case "8RT3-K9HD-$" opened on "2026-03-10T15:00:00Z" on the complaint of the service request issue "0b0c0d0e-5a1e-4a01-9061-000000000061"
    When the inspection of origin "complaint" on "2026-03-12T14:00:00Z" finds the works and the owner applies with the origin "regularization"
    Then the permit "PC-2026-0140" issues on "2026-06-15" and the case closes with the basis "permit-issued-and-inspected"
    And the permit record never holds the identity of the reporter

  @PRM-080 @PRM-081 @PRM-084 @PRM-085
  Scenario: A request outside the list never suspends the clock, and the figures count open files
    Given the application "4HJ6-M2ZT-J" complete on "2026-02-03T16:00:00Z"
    When the request for "energy-opinion" of round "2" has the effect "none" and the holder reschedules the inspection of "2026-06-03T14:00:00Z"
    Then only the request for the listed items suspends the clock, and only the change of the holder suspends the inspection clock
    And the quarterly figures give "3" measures as medians and percentiles and count "1" open file

  @PRM-100 @PRM-101 @PRM-102
  Scenario: The public export is nameless and gives a point source per row
    Given the export "saint-exemple-permits-open-data" as of "2026-09-01T05:00:00Z" at the filing "3"
    When the body publishes "3" rows for two permits and two subjects
    Then no row names a natural person and each point carries its source "parcel-centroid" or "street-segment"

  @PRM-086 @PRM-091
  Scenario: A tacit permit of France rests on a deemed decision that names the clock expiry
    Given the application "3VB8-T6NM-N" received on "2026-03-16T09:00:00Z" whose clock "instruction" expired on "2026-06-16T09:00:00Z"
    When the body records the deemed decision with the effect "deemed-acceptance"
    Then the decision names the clock expiry among its inputs and the posting of "2026-06-22" ends the appeal on "2026-08-22"

  @PRM-038
  Scenario: A park permit is suspended, reinstated and revoked on decisions after notices of intent
    Given the permit "PA-2025-0012" issued on "2025-05-05" in a national park
    When the notice of intent of "2026-04-02T14:00:00Z" precedes the second suspension and the revocation of "2026-04-20T15:00:00Z"
    Then the permit is "revoked" on the ground "second-suspension" and the holder asks for a review in the case "8HJ5-C2KM-5"
