# Phase 0–VII repository readiness

This checklist compares the current local repository with the supplied course requirements. “Present” means the corresponding files are in this checkout; it does not certify that an instructor has received them or that an external service has been tested.

| Phase | Repository evidence | Status in this checkout | Remaining action |
|---|---|---|---|
| 0 — Research, proposal and initial presentation | docs/research/research_log.md, docs/proposal/phase0_proposal.docx, initial presentation, dataset references and root README | Main files present; the research log still has unchecked source-review items and the GitHub URL is a placeholder | Personally read and verify each cited source; replace the placeholder with the real public repository URL; submit the proposal and presentation as instructed |
| I — Business process modeling | Editable diagrams.net source, published viewer URL in README, business_process_diagram.pdf, business_process_explanation.pdf | Required local diagram and PDF files present | Open the published link in a private browser window and verify it is viewable without signing in; retain the editable draw.io source |
| II — Data sourcing and logical design | Raw NISR and GBIF CSVs, dataset card, normalization, ERD and logical dictionary | Files and 900-record GBIF extract present; normalization includes real source rows and field mapping | At the in-class demonstration, trace a raw record through the designed tables; confirm dataset licence and provenance wording against the source |
| III — Oracle PDB creation | Numbered setup scripts and PDB, user, tablespace and EM/DBA evidence in screenshots/ | Scripts and local text/image evidence present | Re-run database/setup/05_verify.sql on the intended lab PDB if required by the instructor; ensure screenshots show your own PDB and current date |
| IV — Tables and data loading | DDL, staging/clean/load scripts, validation queries, ERD/dictionary and SQL*Plus/SQL*Loader evidence | Build scripts and clean-build evidence present | For submission, confirm the instructor accepts the included clean-build transcript alongside the live-PDB screenshots; do not overwrite the original raw CSVs |
| V — PL/SQL development | Procedures, functions, package, explicit/bulk cursor work, four analytic queries, exception/transaction tests and result files | Required code and recorded results are present | Make sure the submitted test evidence identifies the target PDB and can be reproduced using the documented order |
| VI — Advanced programming and auditing | Holiday policy, simple/compound triggers, audit/security code, privilege and injection tests, two TKPROF outputs, report PDF and screenshots | Required code and evidence files are present | Keep the holiday dates labelled as candidates until officially confirmed; explain that limitation in the defense |
| VII — Documentation, innovation and presentation | Final presentation and innovation/powerbi/ connection guide/DAX measures | Presentation and guide present. The saved .pbix imports six read-only Oracle reporting objects and has Overview, Audit Monitor and Visitation pages. Three genuine Desktop screenshots plus the Navigator connection capture are present. The database role was verified to have SELECT only; Power BI uses Database authentication on this workstation | Refresh the saved report from the local PDB before class and demonstrate the interactive pages live |

## Submission blockers to resolve

1. Replace the GitHub URL placeholder in README.md and presentations with the actual repository link, then push the final files.
2. Complete the research source-review checklist in docs/research/research_log.md only after personally opening and reading the sources you cite.
3. Reopen and refresh innovation/powerbi/NPC_PowerBI_Dashboard.pbix on the project workstation before class; demonstrate all three pages and explain the prototype data limitations.
4. Test the published Phase I diagram URL in a private browser window. A link recorded in a file is not proof that anonymous access works.
5. Check the final presentation in PowerPoint and confirm its links, slide count and live demo plan before submission.

No missing local Phase 0–VI source-code or report folder was identified in this inspection. The outstanding items above require your real account, source review, database/Power BI session, or external submission and must not be represented by fabricated evidence.

