# Vidi-Vaxly

Immunization records and clinical field workflow application for Indonesian Posyandu and Puskesmas. Tracks child registration, point-of-care triage, immunizations, growth measurements, and adverse events (KIPI) against the national immunization schedule.

## Language

### Core Entities

**Child**:
A person receiving immunizations and growth monitoring, uniquely identified by a Medical Record ID and registered administratively to a Wilayah at the Desa/Kelurahan level.
_Avoid_: Patient, bayi, balita

**Medical Record ID**:
The single unique identifier for a child (`{PREFIX}-{YEAR}-{NNNN}`, e.g., `IMN-2026-0001`), encoded identically in both the barcode and QR code on the KMS Card.
_Avoid_: Kode Barcode, QR Code, Kode Anak, MRN

**Guardian**:
A parent or legal caregiver linked to a child via a typed relationship (`MOTHER`, `FATHER`, `GUARDIAN`, `GRANDMOTHER`, `GRANDFATHER`).
_Avoid_: Orang Tua, Parent

**GuardianProfile**:
The demographic record for a Guardian (name, NIK, phone, address, Wilayah) captured at child registration, which exists independently of whether the Guardian has a login account.
_Avoid_: ParentProfile, AccountProfile

**NIK**:
The optional 16-digit Indonesian National Identity Number (*Nomor Induk Kependudukan*) for a Child or GuardianProfile, unique per person when provided.
_Avoid_: National ID, KTP Number

**Visit**:
A clinical session at a Facility grouping any combination of Immunization Records, a Growth Measurement, and KIPI Reports recorded for a Child; progresses from `UNCOMMITTED` (editable draft) to `COMMITTED` (finalized permanent record).
_Avoid_: Encounter, Appointment, Session, Kunjungan, Checkup

**Immunization Record**:
A permanent record of a specific Vaccine dose administered to a Child during a Visit, snapshotting the vaccine name and optional lot/batch number.
_Avoid_: Vaccination, Vaksinasi, Immunization Entry

**Growth Measurement**:
A record of a Child's physical measurements (weight, height/length, and optional head circumference) taken during a Visit, independent of whether vaccines were administered.
_Avoid_: Pengukuran, Antropometri

**KIPI Report**:
A record of an adverse event following immunization (*Kejadian Ikutan Pasca Imunisasi*) reported during a Visit and linked back to the prior Immunization Record that caused it, capturing a Reaction Type and optional notes.
_Avoid_: AEFI, Adverse Event, Side Effect Report

### Vaccines and Schedule

**Vaccine**:
An immunization product (e.g., BCG, DPT-HB-Hib, Polio, MR) containing one or more scheduled doses.
_Avoid_: Vaksin type, Immunization type

**Vaccine Dose Schedule**:
A rule defining when a numbered dose of a Vaccine is recommended by age in months and minimum interval in days.
_Avoid_: Jadwal Imunisasi, Vaccine Schedule

**Reaction Type**:
A standardized category of adverse post-immunization reaction (e.g., Demam Ringan, Bengkak Lokal) referenced by KIPI Reports.
_Avoid_: Adverse Event Type, Side Effect Type

### Facilities, Regions, and Access

**Facility**:
A healthcare site (`POSYANDU` community health post or `PUSKESMAS` primary health center) where Visits take place and to which Staff are assigned.
_Avoid_: Faskes, Clinic, Location, Place

**Wilayah**:
An Indonesian four-tier administrative region (`PROVINSI`, `KABUPATEN_KOTA`, `KECAMATAN`, `DESA_KELURAHAN`); Children, GuardianProfiles, and Posyandu Facilities attach at the leaf `DESA_KELURAHAN` level.
_Avoid_: Region, District, Area

**Staff-Facility Assignment**:
The link between a Staff member and the one or more Facilities where they are authorized to record Visits and whose catchment Wilayah scopes their default Child roster.
_Avoid_: FacilityMembership, WorkPlace

**Role**:
The single authorization role on an account (`ADMIN`, `STAFF`, or `GUARDIAN`); field clinical operations are restricted to active `STAFF` and `ADMIN` accounts.
_Avoid_: Mode

**Posyandu Schedule**:
A planned field session (`UPCOMING`, `TODAY`, `COMPLETED`) created by an Admin assigning one or more Staff members to a Posyandu Facility on a scheduled date and time, surfacing Eligible Children in that Facility's Wilayah.
_Avoid_: Jadwal Imunisasi, Appointment, Visit

### Clinical Workflows and Derived Views

**Eligible Child**:
A Child in a Posyandu Facility's Wilayah who has one or more Vaccine doses due or overdue on a Posyandu Schedule's session date, tracked for that session as `PENDING`, `PARTIAL`, or `SERVED`.
_Avoid_: Scheduled Child, Attendee, Patient

**Triage**:
Rapid point-of-care lookup of a Child by scanning or entering their Medical Record ID, presenting profile details, live Immunization Status, doses due today, latest Growth Measurement, and recent Visits in one view.
_Avoid_: Quick Check, Scan Result

**Immunization Status**:
An on-demand evaluation of a Child's administered doses against Vaccine Dose Schedules and age, producing per-dose status (`administered`, `not_yet_due`, `overdue`, `administered_off_schedule`), series completion, and overall status (`up_to_date`, `overdue`, `complete_for_age`).
_Avoid_: Vaccination Status, ImmunizationState

**Overdue List**:
A follow-up outreach roster of Children who have missed scheduled Vaccine doses as of the evaluation date.
_Avoid_: Reminder List, Notification Queue

**KMS Card**:
A Child's identification card (*Kartu Menuju Sehat*) displaying core demographics, Guardian name, registered Wilayah, and the Medical Record ID as both a Code 128 barcode and QR code.
_Avoid_: Kartu Imunisasi, Digital Card

### Offline Sync

**Provisional Child**:
A Child registered while offline with a temporary client identifier, awaiting server sync to receive an authoritative ID and Medical Record ID.
_Avoid_: Local Child, Draft Child, Temp Child

**Walk-in (`LUAR`)**:
A Child outside the Facility's registered Wilayah scope who presents at a Posyandu or Puskesmas session, identified by scanning their KMS Card Medical Record ID.
_Avoid_: External Patient, Out-of-area Child

**Sync Outbox**:
The ordered, persistent queue of offline clinical write operations awaiting delivery to the server, each identified by an idempotent Operation ID.
_Avoid_: Pending Queue, Offline Buffer

**Sync Conflict**:
A server rejection of a queued Sync Outbox operation due to concurrent edits, duplicate NIK, an already-committed Visit, or a duplicate Immunization Record dose, requiring staff resolution.
_Avoid_: Sync Error, Merge Error
