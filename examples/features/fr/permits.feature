# language: fr
# SPDX-License-Identifier: Community-Spec-1.0
# Scénarios de la spécification FPSOT sur les permis (PRM-114), sur les fichiers synthétiques de
# examples/. Chaque scénario donne ses dates, ses états et ses identifiants, et la version anglaise
# tient les mêmes étapes avec les mêmes valeurs citées (TST-032).
Fonctionnalité: Tenir les permis d’un organisme public, de la demande à la fermeture

  @PRM-034 @PRM-039 @PRM-055
  Scénario: Un permis de construction du Québec se ferme pour travaux achevés après son inspection finale
    Soit la demande "7K2M-9QPX-4" complète le "2026-02-03T16:00:00Z" et accordée le "2026-03-02T15:00:00Z" par le fonctionnaire
    Et le permis "PC-2026-0001" délivré le "2026-03-02" avec la condition "fence-screen" de la résolution du conseil
    Quand l’inspecteur "inspecteur-0107" réussit l’étape "final" le "2026-10-14T14:00:00Z"
    Alors la condition est "discharged" par un enregistrement de décision et le certificat d’occupation "CO-2026-0001" est délivré le "2026-10-20"
    Et le permis se ferme avec le motif "completed" le "2026-10-20T15:30:00Z"

  @PRM-066 @PRM-070 @PRM-072
  Scénario: Une étape ultérieure n’est réussie qu’avec une dérogation du superviseur, et une non-conformité de sécurité reçoit une échéance
    Soit le permis "BP-2026-0404" dont l’étape "framing" a été réussie le "2026-06-10T14:00:00Z" avant l’étape "foundation"
    Quand le superviseur "superviseur-0003" consigne la dérogation avec le motif "foundation-report-of-engineer-received"
    Alors le plan garde l’étape "final" en attente
    Et la non-conformité "vapor-barrier-gap" de gravité "life-safety" doit être corrigée au plus tard le "2026-07-29"

  @PRM-064
  Scénario: Un professionnel inspecte une étape clé et dépose une attestation
    Soit le permis "PC-2026-0088" avec la condition "key-stage-attestation"
    Quand le professionnel "ing-0042" réussit l’étape "foundation" le "2026-06-16T14:00:00Z"
    Alors l’inspection porte l’empreinte d’une attestation et l’inspecteur figure par un identifiant opaque

  @PRM-032 @PRM-033 @PRM-076
  Scénario: Un permis commencé sans inspection est signalé en souffrance, et son expiration est calculée
    Soit le permis "PC-2025-0301" délivré le "2025-11-03" et valide jusqu’au "2026-11-03", dont les travaux ont commencé le "2025-12-01"
    Quand le service lit le registre le "2026-12-11T10:00:00Z"
    Alors l’indicateur "stalled" a été levé le "2026-05-30T05:00:00Z" et l’indicateur "expiry-notice" le "2026-10-04T05:00:00Z"
    Et le permis montre l’état par le temps "expired" tandis que son état enregistré reste "issued"

  @PRM-035 @PRM-036
  Scénario: Une modification, un transfert et un renouvellement restent sur un seul permis
    Soit le permis "PC-2025-0007" délivré le "2025-06-02"
    Quand l’organisme consigne la modification du "2025-09-15T14:00:00Z", le transfert avec la cause "sale" et le renouvellement du "2026-06-01T14:00:00Z"
    Alors le permis garde son numéro et sa révision devient "2"
    Et le plan est dérivé de nouveau après la modification

  @PRM-093 @PRM-094
  Scénario: Un signalement de travaux sans permis devient une affaire, une régularisation et un permis
    Soit l’affaire "8RT3-K9HD-$" ouverte le "2026-03-10T15:00:00Z" sur la plainte du problème signalé "0b0c0d0e-5a1e-4a01-9061-000000000061"
    Quand l’inspection d’origine "complaint" du "2026-03-12T14:00:00Z" constate les travaux et le propriétaire demande avec l’origine "regularization"
    Alors le permis "PC-2026-0140" est délivré le "2026-06-15" et l’affaire se ferme sur le fondement "permit-issued-and-inspected"
    Et le dossier du permis ne tient jamais l’identité de l’auteur du signalement

  @PRM-080 @PRM-081 @PRM-084 @PRM-085
  Scénario: Une demande hors liste ne suspend jamais le décompte, et les chiffres comptent les dossiers ouverts
    Soit la demande "4HJ6-M2ZT-J" complète le "2026-02-03T16:00:00Z"
    Quand la demande de "energy-opinion" du tour "2" a l’effet "none" et que le titulaire déplace l’inspection du "2026-06-03T14:00:00Z"
    Alors seule la demande des pièces listées suspend le décompte, et seul le changement du titulaire suspend le décompte de l’inspection
    Et les chiffres trimestriels donnent "3" mesures en médianes et centiles et comptent "1" dossier ouvert

  @PRM-100 @PRM-101 @PRM-102
  Scénario: L’export public est sans nom et donne une source du point par ligne
    Soit l’export "saint-exemple-permits-open-data" au "2026-09-01T05:00:00Z" à la déclaration "3"
    Quand l’organisme publie "3" lignes pour deux permis et deux emplacements visés
    Alors aucune ligne ne nomme une personne physique et chaque point porte sa source "parcel-centroid" ou "street-segment"

  @PRM-086 @PRM-091
  Scénario: Un permis tacite de France repose sur une décision réputée qui nomme l’expiration du décompte
    Soit la demande "3VB8-T6NM-N" reçue le "2026-03-16T09:00:00Z" dont le décompte "instruction" a expiré le "2026-06-16T09:00:00Z"
    Quand l’organisme consigne la décision réputée avec l’effet "deemed-acceptance"
    Alors la décision nomme l’expiration du décompte parmi ses intrants et l’affichage du "2026-06-22" clôt le recours le "2026-08-22"

  @PRM-038
  Scénario: Un permis de parc est suspendu, rétabli et révoqué sur des décisions après des préavis
    Soit le permis "PA-2025-0012" délivré le "2025-05-05" dans un parc national
    Quand le préavis du "2026-04-02T14:00:00Z" précède la deuxième suspension et la révocation du "2026-04-20T15:00:00Z"
    Alors le permis est "revoked" pour le motif "second-suspension" et le titulaire demande une révision dans l’affaire "8HJ5-C2KM-5"
