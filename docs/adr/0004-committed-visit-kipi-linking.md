# Committed-Visit Scope for KIPI Report Dose Linking

`PATCH /api/v1/visits/{id}` upserts Visit sub-records in place and rejects `kipiReports` entries that reference an `Immunization Record` removed in the same draft update (`400 VALIDATION_ERROR`). Allowing new KIPI Report selections to include doses from `UNCOMMITTED` draft Visits lets a draft link adverse reactions to unfinalized or self-contained doses that may still be edited or deleted before commitment.

We restrict selectable prior `Immunization Record` options (`childPriorImmunizationsProvider`) strictly to `COMMITTED` Visits while preserving any `KIPI Report` rows already persisted on an `UNCOMMITTED` draft during draft edits, and preserve the user's chosen `commit` mode (`true` vs `false`) across `POST /api/v1/visits` error retries.
