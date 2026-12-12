# Terms needed

Entries in the format of `termbase/terms.yaml` of fpsot-spec-writing, for a pull request to the term base.
The pages of this specification write these terms in plain text for now, and will use the term attributes once the term base has them.
French forms marked "to confirm" have no record that the writer could check in the Grand dictionnaire terminologique (GDT) of the Office québécois de la langue française or in TERMIUM Plus.
French forms that come from a text that the research read say so in their source.
The term base already holds *entitlement* (« droit »), *filing* (« déclaration »), *domain pack*, *encumbrance* (« charge »), *extract*, *register*, *asset* (« bien »), *case*, *stalled case* (« affaire en souffrance »), *clock* (« décompte »), *suspension*, *decision record*, *deemed acceptance*, *fee order* (« demande de paiement »), *fee item*, *booking* (« rendez-vous »), *service point*, *service standard*, *conformance class*, *deploying body*, *jurisdiction profile*, *status projection*, *request for information*, *reference number*, *notice of intent* (« préavis »), *exhibit* (« pièce »), *case link*, *legal hold*, *retention class*, *visibility class*, *issue* (« problème signalé »), *reporter*, *extension* (« prolongation »), *remission* and *refund*, which these pages reuse.

## Decisions for the lead (provisional French forms)

1. **permit → « permis »**, as call 1 of Plan 22 approved. The planning act of Québec names the *permis de construction*, the *certificat d’autorisation*, the *certificat d’occupation* and the *permis de lotissement* in article 119; this specification covers the four as kinds of one record. The site label is « Permis ».
2. **permit subject → « emplacement visé »**. The open data of Montréal names the field `emplacement`; « visé » keeps the link with the permit. *Lieu des travaux* is the plainer candidate, which the French statistics base uses. To confirm.
3. **condition clause → « libellé de condition »**, the reusable text with its reason and legal basis (PRM-050). To confirm.
4. **attached condition → « condition rattachée »**. The by-law of Saint-Amable read as an example says « conditions rattachées au permis » (article 29.1 e). Sourced in that text.
5. **inspection → « inspection »** and **inspection stage → « étape d’inspection »**. The Ontario building code says *notice stage*; the law of Québec of 2024 says *étape clé*. To confirm.
6. **inspection plan → « plan d’inspection »**, the derived list of required stages with their status and the next expected event (PRM-074). To confirm.
7. **deficiency → « non-conformité »**, as the Commission municipale du Québec and the auditor of Gatineau write it. *Déficience* was set aside until the GDT is checked; *anomalie* is the candidate of some cities. To confirm with the GDT.
8. **re-inspection → « réinspection »**. To confirm.
9. **works-started declaration → « déclaration de début des travaux »** and **works-completed declaration → « déclaration d’achèvement des travaux »**, after the French *déclaration d’ouverture de chantier* and *déclaration attestant l’achèvement et la conformité des travaux*. Since the term base translates *filing* as « déclaration », the filing types read « début des travaux » and « achèvement des travaux » in the pack, to avoid « déclaration de déclaration ».
10. **close-out → « fermeture du permis »**, the filing that ends the permit with a reason (PRM-039). To confirm.
11. **occupancy certificate → « certificat d’occupation »**, article 119, paragraph 3, of the planning act of Québec. Sourced.
12. **stalled permit → « permis en souffrance »**, after *affaire en souffrance* of the term base and CAS-038.
13. **lapse → « caducité »**. Québec by-laws say « nul et sans effet »; the French code says *péremption*. To confirm.
14. **extension → « prolongation »**, as the term base already has it; the French code says *prorogation*, noted in the comparison data only.
15. **revocation → « révocation »**. Québec texts also say *annulation* (environment quality act) and *retrait* (cultural heritage act); the pack keeps `revoke` for the act on a decision and `cancel` for an error. To confirm.
16. **site posting → « affichage sur le chantier »**; the French code says *affichage sur le terrain*, kept in the comparison data. To confirm.
17. **public notice → « avis public »**, article 145.6 of the planning act of Québec. Sourced.
18. **third-party inspector → « surveillant de chantier »**, after the law of Québec of 2024 as the Régie du bâtiment describes it; the model says `professional` and `registered-agency`. To confirm once the regulation is out.
19. **attestation → « attestation de conformité »**, the document of the third party (PRM-064); the French code says *déclaration attestant l’achèvement et la conformité*. To confirm.
20. **geolocation method → « méthode de géolocalisation »**, the field of the open data of Montréal; the model says `pointSource`. To confirm.
21. **parcel identifier → « identifiant de parcelle »**; Québec says « numéro de lot », kept in the labels of the scheme `qc-cadastre-lot`. To confirm.
22. **supervisor override → « dérogation du superviseur »**, the recorded decision to pass a stage before its prerequisite (PRM-072). *Dérogation* also names the *dérogation mineure* of the planning act; the pages say « dérogation du superviseur » in full where both appear. The lead may prefer « passer outre ». To confirm.
23. **flag → « indicateur »**, as the service requests specification already decided for `stale` and `overdue`; the flags here are `stalled`, `not-started`, `overdue`, `awaiting-close-out` and `expiry-notice`.
24. **conformity window → « fenêtre de conformité »**, the period after the works-completed declaration within which the body may contest conformity (PRM-039), after the French *délai de récolement*. To confirm.
25. **permit type → « type de permis »** and **permit kind → « genre de permis »**, the first axis; **work class → « classe de travaux »**, the second axis (PRM-023). To confirm.
26. **holder view → « vue du titulaire »** and **holder → « titulaire »**. To confirm.
27. **adverse act → « acte défavorable »**, the record behind a suspension, revocation or cancellation (`PermitAdverseAct`, PRM-038). To confirm.
28. **Class names.** The model names its profile `PermitProfile`, its source `PermitSource`, its verification `PermitVerification`, its version `PermitSemanticVersion`, its jurisdiction code `PermitJurisdictionCode` and its opaque id `PermitOpaqueId`, since the imported models define `Profile`, `ProfileSource`, `Verification`, `SemanticVersion`, `JurisdictionCode` and `OpaqueId` differently. It never defines `Condition`, `Deadline` or `Notice`.
29. **Concept scheme dates.** The Turtle sources of the eighteen schemes carry `dct:modified` 2026-12-11 and `dct:publisher` <https://fpsot.org/>, which VOC-035 and VOC-053 ask for; the release should set the date of the tag. `permit-kinds`, `permit-work-classes` and `permit-revocation-grounds` are open seeds; the fifteen others are closed lists, since the rules name each code (VOC-037).
30. **Ontario and France.** The comparison data puts Ontario in `jurisdictions/ca/on.yaml` and France in `jurisdictions/fr.yaml`; the fixtures `inspection-stages/` and `french-tacit-permit/` carry comparison-only profile files, since neither jurisdiction has a profile.
31. **US spelling of codes.** The codes say `license` (`contractor-license-lost`, `holderLicenseNumber`), `proactive-program` and `canceled` nowhere; the state is `cancelled` in the pack and the schemes because the registry specification already uses that spelling for its act-driven states and the fixtures replay its transitions. The lead may prefer to align both.
32. **export → « exportation »**, as the registry and service requests specifications write it and as the Office recommends; the French pages say « exportation » throughout, and « export » appears only in code identifiers.
33. **discharge of a condition → « acquittement »** is the current French form of the pages for a condition moved to `discharged` (PRM-055), after the English *discharged-by* of the planning data of England. « Acquittement » also reads as a payment or an acquittal; « exécution » or « levée » are the candidates. « Levée » already names a waiver (`waived`) on the pages, so « exécution d’une condition » is the candidate that clashes with nothing. To decide.
34. **occupancy certificate link → « lien de certificat d’occupation »**, the record that names the permit behind a certificate (`OccupancyCertificateLink`, PRM-039). To confirm.
35. **appeal window anchor → « point de départ de la fenêtre de recours »**, the day from which a third-party appeal window counts (`windowStartsAt`, PRM-091): first day of the notice, first day of a continuous posting, publication or notice of the decision. To confirm.
36. **dwelling entry basis → « fondement de l’entrée dans une habitation »**, the consent of the occupant or a warrant that an inspection of a dwelling records while the entry power of the profile is to be verified (PRM-064). To confirm.

```yaml
  - id: permit
    kind: term
    en: {full: "permit", definition: "A right that a public body grants for a place, such as to build, demolish, alter, change a use, divide a lot or occupy a building, kept as an entitlement of a register."}
    fr: {full: "permis", definition: "Droit qu’un organisme public accorde pour un lieu, comme construire, démolir, transformer, changer un usage, lotir ou occuper un bâtiment, tenu comme droit d’un registre."}
    source: {name: "FPSOT permits specification, PRM-001 and PRM-002; French form after article 119 of the Loi sur l'aménagement et l'urbanisme, RLRQ, c. A-19.1", url: "https://www.legisquebec.gouv.qc.ca/fr/document/lc/A-19.1", checked: "2026-12-10"}
  - id: permit-type
    kind: term
    en: {full: "permit type", definition: "The versioned data of one issuing authority for one kind of permit: its two axes, its required documents, its stages, its clauses and the profile rules it follows."}
    fr: {full: "type de permis", definition: "Donnée versionnée d’une autorité émettrice pour un genre de permis : ses deux axes, ses documents requis, ses étapes, ses libellés et les règles de profil qu’il suit."}
    source: {name: "FPSOT permits specification, PRM-020; French form to confirm, see decision 25", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: permit-subject
    kind: term
    en: {full: "permit subject", definition: "The place that a permit covers, as an asset of the register, with its identifiers, its address, its point and its source."}
    fr: {full: "emplacement visé", definition: "Lieu que vise un permis, comme bien du registre, avec ses identifiants, son adresse, son point et sa source."}
    source: {name: "FPSOT permits specification, PRM-040; French form after the field emplacement of the open data of Montréal, to confirm, see decision 2", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: condition-clause
    kind: term
    en: {full: "condition clause", definition: "A reusable condition text with its reason, its legal basis and the body that maintains it, which a decision may attach to a permit."}
    fr: {full: "libellé de condition", definition: "Texte de condition réutilisable avec son motif, son fondement juridique et l’organisme qui le maintient, qu’une décision peut rattacher à un permis."}
    source: {name: "FPSOT permits specification, PRM-050; French form to confirm, see decision 3", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: attached-condition
    kind: term
    en: {full: "attached condition", definition: "A clause attached to one permit by a decision, with its legal basis, its kind, its due date, its state, its evidence and its effect."}
    fr: {full: "condition rattachée", definition: "Libellé rattaché à un permis par une décision, avec son fondement juridique, son genre, son échéance, son état, ses preuves et son effet."}
    source: {name: "Règlement sur les permis et certificats numéro 699-00-2012, Municipalité de Saint-Amable, article 29.1 e (conditions rattachées au permis); FPSOT permits specification, PRM-051", url: "https://www.st-amable.qc.ca/wp-content/uploads/2025/06/saint-amable-reglement-permis-certificat-699-10-2025-codification.pdf", checked: "2026-12-10"}
  - id: inspection-stage
    kind: term
    en: {full: "inspection stage", definition: "A point of the works at which a profile or a permit type asks for an inspection, with its kind, its order and its prerequisites."}
    fr: {full: "étape d’inspection", definition: "Point des travaux auquel un profil ou un type de permis exige une inspection, avec son genre, son ordre et ses préalables."}
    source: {name: "FPSOT permits specification, PRM-061; French form to confirm, see decision 5", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: inspection-plan
    kind: term
    en: {full: "inspection plan", definition: "The list of required stages of a permit with their status, the next expected event and its date, derived at issue and after each amendment."}
    fr: {full: "plan d’inspection", definition: "Liste des étapes requises d’un permis avec leur état, le prochain événement attendu et sa date, dérivée à la délivrance et après chaque modification."}
    source: {name: "FPSOT permits specification, PRM-074; French form to confirm, see decision 6", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: deficiency
    kind: term
    en: {full: "deficiency", definition: "A breach that an inspection finds, with its code, its provision, its severity, the date by which it must be corrected and what cleared it."}
    fr: {full: "non-conformité", definition: "Manquement qu’une inspection constate, avec son code, sa disposition, sa gravité, la date à laquelle il doit être corrigé et ce qui l’a levé."}
    source: {name: "FPSOT permits specification, PRM-070; French form after the audits of the Commission municipale du Québec and of the Ville de Gatineau, to confirm with the GDT, see decision 7", url: "https://www.cmq.gouv.qc.ca/rapport-audit-gestion-permis-certificats", checked: "2026-12-10"}
  - id: re-inspection
    kind: term
    en: {full: "re-inspection", definition: "An inspection that repeats an earlier inspection of the same stage and names it."}
    fr: {full: "réinspection", definition: "Inspection qui répète une inspection antérieure de la même étape et la nomme."}
    source: {name: "FPSOT permits specification, PRM-067; French form to confirm, see decision 8", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: works-started-declaration
    kind: term
    en: {full: "works-started declaration", definition: "The filing by which the holder declares the date on which the works started."}
    fr: {full: "déclaration de début des travaux", definition: "Acte par lequel le titulaire indique la date à laquelle les travaux ont commencé."}
    source: {name: "FPSOT permits specification, PRM-034; after the French déclaration d’ouverture de chantier, read in a reproduction, to be verified; see decision 9", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: works-completed-declaration
    kind: term
    en: {full: "works-completed declaration", definition: "The filing by which the holder declares that the works are complete, which starts the final-inspection clock and the conformity window of the profile."}
    fr: {full: "déclaration d’achèvement des travaux", definition: "Acte par lequel le titulaire indique que les travaux sont achevés, qui fait courir le décompte de l’inspection finale et la fenêtre de conformité du profil."}
    source: {name: "FPSOT permits specification, PRM-034 and PRM-039; after the French déclaration attestant l’achèvement et la conformité des travaux, read in a reproduction, to be verified; see decision 9", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: close-out
    kind: term
    en: {full: "close-out", definition: "The filing that ends a permit with a reason from a closed list, after the gates of a completed permit are met."}
    fr: {full: "fermeture du permis", definition: "Déclaration qui met fin à un permis avec un motif d’une liste fermée, une fois remplies les conditions d’un permis achevé."}
    source: {name: "FPSOT permits specification, PRM-039; French form to confirm, see decision 10", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: occupancy-certificate
    kind: term
    en: {full: "occupancy certificate", definition: "A separate entitlement that lets a building or a part of it be occupied, linked to its permit by id and never a state of the permit."}
    fr: {full: "certificat d’occupation", definition: "Droit distinct qui permet d’occuper un bâtiment ou une partie de celui-ci, lié à son permis par son identifiant et jamais un état du permis."}
    source: {name: "Loi sur l'aménagement et l'urbanisme, RLRQ, c. A-19.1, article 119, paragraphe 3; FPSOT permits specification, PRM-039", url: "https://www.legisquebec.gouv.qc.ca/fr/document/lc/A-19.1", checked: "2026-12-10"}
  - id: stalled-permit
    kind: term
    en: {full: "stalled permit", definition: "A permit whose works started and that had no inspection and no filing for the period of its profile, which is shorter than the interruption period of its lapse rule."}
    fr: {full: "permis en souffrance", definition: "Permis dont les travaux ont commencé et qui n’a eu ni inspection ni déclaration pendant la période de son profil, plus courte que la période d’interruption de sa règle de caducité."}
    source: {name: "FPSOT permits specification, PRM-076, after the stalled case of CAS-038 (affaire en souffrance)", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: occupancy-certificate-link
    kind: term
    en: {full: "occupancy certificate link", definition: "The record that names the permit behind an occupancy certificate and the filing that opened the certificate, since one subject serves several permits over time."}
    fr: {full: "lien de certificat d’occupation", definition: "Enregistrement qui nomme le permis derrière un certificat d’occupation et la déclaration qui a ouvert le certificat, puisqu’un emplacement visé sert à plusieurs permis au fil du temps."}
    source: {name: "FPSOT permits specification, PRM-039; French form to confirm, see decision 34", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: appeal-window-anchor
    kind: term
    en: {full: "appeal window anchor", definition: "The day from which a third-party appeal window counts under a rule of a profile: the first day of the notice, the first day of a continuous posting, the publication or the notice of the decision."}
    fr: {full: "point de départ de la fenêtre de recours", definition: "Jour à partir duquel une fenêtre de recours des tiers se compte selon une règle d’un profil : le premier jour de l’avis, le premier jour d’un affichage continu, la publication ou la notification de la décision."}
    source: {name: "FPSOT permits specification, PRM-091; French form to confirm, see decision 35", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: lapse
    kind: term
    en: {full: "lapse", definition: "The time-driven end of a permit under an automatic inactivity rule of a profile, computed at query time."}
    fr: {full: "caducité", definition: "Fin par le temps d’un permis selon une règle automatique d’inactivité d’un profil, calculée à la consultation."}
    source: {name: "FPSOT permits specification, PRM-033; French form to confirm, see decision 13", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: revocation
    kind: term
    en: {full: "revocation", definition: "The act-driven end of a permit by a filing that rests on a decision record and states its ground."}
    fr: {full: "révocation", definition: "Fin par acte d’un permis par une déclaration qui repose sur un enregistrement de décision et énonce son motif."}
    source: {name: "FPSOT permits specification, PRM-038; French form to confirm, see decision 15", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: site-posting
    kind: term
    en: {full: "site posting", definition: "A notice posted at the place of the works, where a profile asks for one, with its dates and its evidence."}
    fr: {full: "affichage sur le chantier", definition: "Avis affiché sur les lieux des travaux, quand un profil l’exige, avec ses dates et sa preuve."}
    source: {name: "FPSOT permits specification, PRM-090; French form to confirm, see decision 16", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: public-notice
    kind: term
    en: {full: "public notice", definition: "A notice that a profile asks a body to publish about an application or a permit, such as a derogation notice or a deposit notice."}
    fr: {full: "avis public", definition: "Avis qu’un profil demande à un organisme de publier sur une demande ou un permis, comme un avis de dérogation ou un avis de dépôt."}
    source: {name: "Loi sur l'aménagement et l'urbanisme, RLRQ, c. A-19.1, article 145.6; FPSOT permits specification, PRM-090", url: "https://www.legisquebec.gouv.qc.ca/fr/document/lc/A-19.1", checked: "2026-12-10"}
  - id: third-party-inspector
    kind: term
    en: {full: "third-party inspector", definition: "A registered agency or a professional, not the body, who inspects a stage and gives an attestation."}
    fr: {full: "surveillant de chantier", definition: "Agence agréée ou professionnel, non l’organisme, qui inspecte une étape et donne une attestation."}
    source: {name: "FPSOT permits specification, PRM-064; French form after the law of Québec of 2024 as the Régie du bâtiment describes it, to confirm, see decision 18", url: "https://www.rbq.gouv.qc.ca/salle-de-presse/les-nouvelles/nouvelles-detail/item/2025-04-29-communique-surveillance-des-chantiers-au-quebec-un-comite-dexperts-reuni-pour-elaborer-un-guide-de-bonnes-pratiques/", checked: "2026-12-10"}
  - id: conformity-attestation
    kind: term
    en: {full: "conformity attestation", definition: "The document by which a third-party inspector attests the works of a stage, kept by its SHA-256 digest."}
    fr: {full: "attestation de conformité", definition: "Document par lequel un surveillant de chantier atteste les travaux d’une étape, gardé par son empreinte SHA-256."}
    source: {name: "FPSOT permits specification, PRM-064; French form to confirm, see decision 19", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: point-source
    kind: term
    en: {full: "point source", definition: "How the point of a subject was obtained: parcel centroid, address point, street segment, building footprint or placed by staff."}
    fr: {full: "méthode de géolocalisation", definition: "Façon dont le point d’un emplacement visé a été obtenu : centroïde de la parcelle, point d’adresse, tronçon de rue, empreinte du bâtiment ou placé par le personnel."}
    source: {name: "FPSOT permits specification, PRM-042; French form after the open data of Montréal, to confirm, see decision 20", url: "https://donnees.montreal.ca/api/3/action/package_show?id=permis-construction", checked: "2026-12-10"}
  - id: parcel-identifier
    kind: term
    en: {full: "parcel identifier", definition: "The identifier of a parcel in the scheme of its cadastre, kept in the exact form of its issuer."}
    fr: {full: "identifiant de parcelle", definition: "Identifiant d’une parcelle dans le schéma de son cadastre, gardé dans la forme exacte de son émetteur."}
    source: {name: "FPSOT permits specification, PRM-044; Québec says numéro de lot; French form to confirm, see decision 21", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: supervisor-override
    kind: term
    en: {full: "supervisor override", definition: "The recorded decision of a supervisor to let a stage pass while a prerequisite stage has not passed, with its reason."}
    fr: {full: "dérogation du superviseur", definition: "Décision consignée d’un superviseur de laisser une étape réussir alors qu’une étape préalable n’est pas réussie, avec son motif."}
    source: {name: "FPSOT permits specification, PRM-072; French form to confirm, see decision 22", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: conformity-window
    kind: term
    en: {full: "conformity window", definition: "The period after a works-completed declaration within which a body may contest the conformity of the works, where a profile gives one."}
    fr: {full: "fenêtre de conformité", definition: "Période après une déclaration d’achèvement des travaux pendant laquelle un organisme peut contester la conformité des travaux, quand un profil en donne une."}
    source: {name: "FPSOT permits specification, PRM-039; after the French délai de récolement, read in a reproduction, to be verified; see decision 24", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
  - id: holder-view
    kind: term
    en: {full: "holder view", definition: "What a permit holder or a representative sees: the outstanding inspections, the open deficiencies and conditions with their dates, the consultations and the clock."}
    fr: {full: "vue du titulaire", definition: "Ce qu’un titulaire de permis ou un représentant voit : les inspections en attente, les non-conformités et les conditions ouvertes avec leurs échéances, les consultations et le décompte."}
    source: {name: "FPSOT permits specification, PRM-116; French form to confirm, see decision 26", url: "https://github.com/fpsot-org/fpsot-spec-permits", checked: "2026-12-11"}
```
