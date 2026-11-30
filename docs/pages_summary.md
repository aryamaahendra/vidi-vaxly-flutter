# Vidi-Vaxly Clinical Flutter App — Pages & Mechanics Summary

This document provides a detailed summary of every page/screen in the **Vidi-Vaxly Clinical** Flutter application, including its route, purpose, all data available on the page (with exact **Field Name**, **Type**, and **Description**), and its UI/state mechanics.

---

## Architecture & Navigation Overview

### Routing & Auth Guard ([router.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/app/router.dart))
- **Router**: `GoRouter` provided once via `routerProvider` (`initialLocation: '/splash'`), listening to `sessionProvider` via `RouterRefreshNotifier`.
- **Auth Redirect Rules**:
  - `SessionUnknown` or `SessionBootError` → redirects to `/splash`.
  - `SessionUnauthenticated` → redirects to `/login`.
  - `SessionAuthenticated` → redirects away from `/splash` and `/login` to `/home`.
- **Adaptive Shell ([app_shell.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/app/shell/app_shell.dart))**:
  - Uses `StatefulShellRoute.indexedStack` with 5 top-level branches (`appDestinations`):
    1. **Dashboard** (`/home`, with sub-routes `/schedules`, `/schedules/:id`)
    2. **Scanner** (`/scan`)
    3. **Children** (`/children`, with sub-routes `/children/new`, `/children/:id`, `/children/:id/edit`, `/children/:id/kms`, `/children/:id/visits/new`, `/children/:id/visits/:visitId/edit`)
    4. **Overdue** (`/overdue`)
    5. **Profile** (`/profile`)
  - **Responsive Navigation**:
    - **Compact (`< 600px`)**: Bottom `NavigationBar`.
    - **Medium (`600–839px`)**: Left `NavigationRail` (labels shown when selected).
    - **Expanded+ (`>= 840px`)**: Left `NavigationRail` with `extended: true` (labels always visible).

### Cross-Cutting Mechanics
- **Clinical Mutation Sync (`clinicalEpochProvider`)**: When clinical mutations occur (e.g., creating/updating/committing a visit, registering/updating a child), `clinicalEpochProvider` increments, automatically refreshing dashboard summaries, upcoming schedules, children roster, and overdue roster.
- **No Auto-Retry**: Riverpod 3 `FutureProvider` / `AsyncNotifierProvider` instances configure `retry: (retryCount, error) => null` so errors surface immediately with explicit **Retry** buttons.
- **Staff 0-Facility Guard**: Staff (`UserRole.staff`) with 0 assigned facilities are blocked from recording visits (shows warning banner on Dashboard, snackbar guard on Child Detail / Overdue, and disabled button/tooltip on Scan Triage & New Visit).

---

## 1. Splash Screen (`/splash`)
- **Widget**: `SplashScreen` ([router.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/app/router.dart))
- **What it is about**: Cold-start session verification screen shown while checking stored auth tokens/session or if startup encounters a transient network error (`SessionBootError`).
- **Data Available**:

  | Field Name | Type | Description |
  |---|---|---|
  | `sessionProvider` | `SessionState` | Sealed union: `SessionUnknown`, `SessionUnauthenticated`, `SessionAuthenticated(user)`, or `SessionBootError(message)`. |
  | `SessionBootError.message` | `String` | Friendly error message displayed when cold-start token validation fails due to a transient network error. |

- **Mechanics**:
  - Shows a centered `CircularProgressIndicator` during `SessionUnknown` (or other non-error states before redirect).
  - On `SessionBootError(:final message)`: displays an error icon, `"Connection Failed"` title, error `message`, and two action buttons:
    - **Sign Out** (`sessionProvider.notifier.logout()`)
    - **Retry** (`sessionProvider.notifier.retryStartupCheck()`)

---

## 2. Login Page (`/login`)
- **Widget**: `LoginPage` ([login_page.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/auth/presentation/login_page.dart))
- **What it is about**: Authentication screen allowing clinical staff and admins to sign in with email and password.
- **Data Available**:

  | Field Name | Type | Description |
  |---|---|---|
  | `_emailController` | `TextEditingController` | User email input, validated via `Validators.validateEmail`. |
  | `_passwordController` | `TextEditingController` | User password input (obscured), validated via `Validators.validatePassword`. |
  | `authNotifierProvider` | `AsyncValue<void>` | Tracks login submission state (idle, loading, or error). |
  | `AppConfig.useMockAuth` | `bool` | When `true`, displays a demo credentials helper banner (`kader.melati@vidi-vaxly.local`). |

- **Mechanics**:
  - Validates form via `_formKey`, unfocuses keyboard, and calls `authNotifierProvider.notifier.login(email, password)`.
  - On error (`AppException` or generic error): renders an inline error banner above the fields.
  - On success: updates `sessionProvider` via `setAuthenticated(response.user)`, which triggers `GoRouter` redirect to `/home`.
  - **Responsive**: Wrapped in `ContentConstraint(maxWidth: 440)`; renders inside a `Card` on `expanded+` (`>= 840px`) and flat on smaller screens.

---

## 3. Home Dashboard (`/home`)
- **Widget**: `HomePage` ([home_page.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/home/presentation/home_page.dart))
- **What it is about**: Primary field dashboard for healthcare staff summarizing catchment caseload, overdue immunizations, upcoming Posyandu sessions, and quick-action entry points.
- **Data Available**:
  - **`dashboardProvider` (`DashboardSummary`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `totalChildren` | `int` | Total number of registered children in scope (`GET /api/v1/children?page=1&pageSize=5`). |
    | `overdueCount` | `int` | Total number of children with overdue immunizations (`GET /api/v1/immunizations/overdue?page=1&pageSize=5`). |
    | `assignedFacilityCount` | `int` | Number of facilities assigned to the current user (`CurrentUser.facilities.length`). |
    | `assignedFacilities` | `List<AssignedFacility>` | List of facility summaries assigned to the current user. |
    | `topOverdueChildren` | `List<OverdueChild>` | Up to 5 overdue children previewed on the dashboard (`name`, `medicalRecordId`, `daysOverdue`, `overdueDoses`). |
    | `recentChildren` | `List<ChildListItem>` | Up to 5 recently registered children (`name`, `wilayah.name`, `immunizationStatus.childOverallStatus`). |

  - **`dashboardUpcomingSchedulesProvider` (`List<PosyanduScheduleListItem>`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `id` | `String` | Schedule unique identifier. |
    | `facilityName` | `String` | Name of the Posyandu facility hosting the session. |
    | `wilayahName` | `String?` | Village/sub-district name for the session. |
    | `scheduledDate` | `DateTime` | UTC midnight calendar date of the session (`formattedDate`). |
    | `startTime` / `endTime` | `String` / `String?` | Session time window (`formattedTime`). |
    | `status` | `PosyanduScheduleStatus` | Session status (`today`, `upcoming`, `completed`), ordered `today` ahead of `upcoming`, capped at 5 items. |
    | `eligibleChildrenCount` | `int` | Number of children eligible for this session. |
    | `servedChildrenCount` | `int` | Number of eligible children already served. |

  - **`sessionProvider` (`SessionState`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `user.role` | `UserRole` | Used with `assignedFacilityCount == 0` to show `NoFacilitiesWarningBanner` for `UserRole.staff`, and to scope upcoming schedules (`mySchedules = true` for `staff`, `false` for `admin`). |

- **Mechanics**:
  - **Refresh**: AppBar refresh button & `RefreshIndicator` pull-to-refresh invalidate/refresh both `dashboardProvider` and `dashboardUpcomingSchedulesProvider`.
  - **Quick Actions (`DashboardQuickActions`)**:
    - `Scan KMS Card` → `context.go('/scan')`
    - `Register Child` → `context.push('/children/new')`
    - `Posyandu Schedules` → `context.push('/schedules')`
  - **Preview Navigation**:
    - `View All Schedules` → `context.push('/schedules')`; tapping a schedule item → `context.push('/schedules/${schedule.id}')`.
    - `View All Overdue` → `context.go('/overdue')`; tapping an overdue child → `context.push('/children/${child.id}')`.
    - `View All Children` → `context.go('/children')`; tapping a recent child → `context.push('/children/${child.id}')`.
  - **Responsive**:
    - KPI Grid: 3 stacked cards on `compact`; 2+1 grid on `medium`; 3-column row on `expanded+`.
    - Quick Actions: vertical stack on `compact`; 3-column row on `medium+`.
    - Overdue & Recent Children previews: stacked on `< 840px`; side-by-side on `expanded+` (`>= 840px`).
    - Max width constrained to `1200px`.

---

## 4. Posyandu Schedules List (`/schedules`)
- **Widget**: `SchedulesScreen` ([schedules_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/schedules/presentation/views/schedules_screen.dart))
- **What it is about**: Paginated, filterable roster of Posyandu outreach sessions.
- **Data Available**:
  - **`schedulesListProvider` (`PaginatedPosyanduSchedules`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `items` | `List<PosyanduScheduleListItem>` | Current page of schedules (`id`, `facilityId`, `facilityName`, `scheduledDate`, `startTime`, `endTime`, `status`, `notes`, `active`, `wilayahId`, `wilayahName`, `staff`, `eligibleChildrenCount`, `servedChildrenCount`, `totalSuggestedDoses`, `vaccineSummary`). |
    | `total` | `int` | Total matching schedule count across all pages. |
    | `page` | `int` | Current 1-based page number. |
    | `pageSize` | `int` | Number of items per page (`15`). |
    | `totalPages` | `int` | Total available pages. |

  - **`schedulesFilterProvider` (`SchedulesFilterState`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `page` | `int` | Current page number (defaults to `1`; resets to `1` on filter change). |
    | `pageSize` | `int` | Page size (`15`). |
    | `status` | `PosyanduScheduleQueryStatus` | Filter by session timeframe (`all`, `today`, `upcoming`, `completed`). |
    | `mySchedules` | `bool?` | Scopes to user's assigned schedules (`true` by default for `staff`, `false` for `admin`). |
    | `facilityId` | `String?` | Selected Posyandu facility ID from `posyanduFacilitiesProvider` (active `POSYANDU` facilities sorted A–Z). |
    | `search` | `String?` | Search query matching facility, wilayah, or assigned staff. |
    | `defaultMySchedules` | `bool?` | Role-based baseline used to determine `hasActiveFilters`. |

- **Mechanics**:
  - Every filter change resets `page` to `1`.
  - **Clear Filters** `ActionChip` appears whenever `filter.hasActiveFilters` is true (resets search, status, facility, and restores role-default `mySchedules`).
  - **Navigation**: Tapping any schedule card/row pushes `/schedules/${item.id}`. Back button pops or falls back to `/home`.
  - **Responsive**: `ScheduleCard` list on `< 840px`; multi-column table (`ScheduleTableRow`) on `>= 840px`, plus `SchedulesPaginationControls`. Max width `1200px`.

---

## 5. Posyandu Schedule Detail (`/schedules/:id`)
- **Widget**: `ScheduleDetailScreen` ([schedule_detail_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/schedules/presentation/views/schedule_detail_screen.dart))
- **What it is about**: Read-only operational detail view for a single Posyandu session, including logistics, cold-chain vaccine preparation quantities, staff double-booking alerts, and the eligible children roster.
- **Data Available**:
  - **`scheduleDetailProvider(scheduleId)` (`PosyanduScheduleDetail`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `id` | `String` | Schedule unique identifier. |
    | `facilityId` / `facilityName` | `String` / `String` | Hosting facility ID and display name. |
    | `facilityCode` / `facilityAddress` | `String?` / `String?` | Optional facility administrative code and street address. |
    | `wilayahId` / `wilayahName` | `String?` / `String?` | Catchment Wilayah ID and name. |
    | `scheduledDate` | `DateTime` | Session calendar date (`formattedDate`). |
    | `startTime` / `endTime` | `String` / `String?` | Session time window (`formattedTime`). |
    | `status` | `PosyanduScheduleStatus` | Current session status (`today`, `upcoming`, `completed`). |
    | `notes` | `String?` | Optional operational notes for the session. |
    | `active` | `bool` | Whether the schedule is active. |
    | `staff` | `List<ScheduleStaff>` | Assigned healthcare workers (`assignedStaffNames`). |
    | `eligibleChildrenCount` | `int` | Total children expected at the session. |
    | `servedChildrenCount` | `int` | Number of eligible children already served. |
    | `totalSuggestedDoses` | `int` | Total vaccine doses projected across eligible children. |
    | `staffConflicts` | `List<ScheduleStaffConflict>` | Double-booking alerts (`staffId`, `staffName`, `conflictingScheduleId`, `conflictingFacilityName`, `conflictingStartTime`, `conflictingEndTime`). |
    | `vaccineSummary` | `List<ScheduleVaccineSummary>` | Cold-chain prep counts per vaccine (`vaccineId`, `vaccineName`, `totalSuggestedDoses`, `pendingDoses`, `administeredDoses`). |
    | `eligibleChildren` | `List<EligibleChild>` | Roster of expected children (`id`, `canonicalChildId`, `name`, `medicalRecordId`, `dateOfBirth`, `gender`, `serviceStatus`, `guardianName`, `guardianPhone`, `guardianRelationship`, `suggestedDoses`). |

- **Mechanics**:
  - **Client-side Roster Filtering**: Local search (`_searchController` matching child name or MRID) and `EligibleChildrenRosterStatusFilter` chips (`All`, `Pending`, `Partial`, `Served`) via `filterEligibleChildren(...)`.
  - **Navigation**:
    - Tapping a staff conflict banner item pushes `/schedules/$conflictScheduleId`.
    - Tapping an eligible child pushes `/children/${child.canonicalChildId}`.
  - **Responsive**: Eligible children render as cards on `< 840px` and a table on `>= 840px`. Max width `1200px`.

---

## 6. Clinical Triage & Scan (`/scan`)
- **Widget**: `ScanScreen` ([scan_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/scan/presentation/views/scan_screen.dart))
- **What it is about**: Fast clinical intake screen for scanning a child's KMS barcode/QR code (or entering their Medical Record ID manually / picking from recent children) to immediately view their triage summary before recording a visit.
- **Data Available**:
  - **`triageLookupProvider` (`TriageLookupState`)**:
    - Sealed union: `TriageLookupIdle`, `TriageLookupLoading(medicalRecordId)`, `TriageLookupFound(triage)`, `TriageLookupNotFound(medicalRecordId)`, `TriageLookupError(message, medicalRecordId)`.
  - **`ClinicalTriage` (inside `TriageLookupFound`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `id` | `String` | Child unique identifier. |
    | `name` | `String` | Child full name. |
    | `medicalRecordId` | `String` | Medical Record ID (e.g., `IMN-YYYY-NNNN`). |
    | `dateOfBirth` | `DateTime` | Child date of birth (used to compute age). |
    | `sex` | `ChildSex` | Child sex (`male`, `female`). |
    | `bloodType` | `ChildBloodType?` | Optional blood type (`a`, `b`, `ab`, `o`). |
    | `active` | `bool` | Whether the child record is active. |
    | `disability` | `String?` | Optional disability/special-care note shown as an amber banner. |
    | `contraindications` | `String?` | Optional clinical contraindication alert shown as a red warning banner. |
    | `wilayah` | `ChildWilayahSummary` | Child domicile Wilayah (`id`, `name`, `code`, `level`). |
    | `guardians` | `List<TriageGuardian>` | Linked guardians (`id`, `name`, `relationship`, `phone` with copy action). |
    | `immunizationStatus` | `TriageImmunizationStatus` | Overall status (`childOverallStatus`), `dosesCompleted`, `vaccines`, `overdueDoses`, `nextDueDoses`, `dosesDueToday`, `seriesCompletion`. |
    | `latestGrowthMeasurement` | `TriageGrowthMeasurement?` | Most recent measurements (`weightKg`, `heightCm`, `headCircumferenceCm`, `visitDate`). |
    | `recentVisits` | `List<TriageRecentVisit>` | Recent encounters (`id`, `visitDate`, `facilityName`, `administeredVaccines`). |

  - **Supporting Providers**:

    | Field Name | Type | Description |
    |---|---|---|
    | `recentChildrenProvider` | `AsyncValue<List<ChildListItem>>` | Up to 5 recently accessed/registered children for one-tap triage in `RecentChildrenQuickPick`. |
    | `sessionProvider` | `SessionState` | Checks `user.facilities.length > 0` to enable/disable the `Record Visit` button. |

- **Mechanics**:
  - **Scanner Input (`BarcodeScannerView`)**:
    - Uses `MobileScanner` camera on Android/iOS/Web (with torch & camera switch).
    - Gracefully falls back to manual text input (`IMN-YYYY-NNNN`) + USB/Bluetooth barcode keyboard wedge (Enter key) on Desktop (Linux/macOS/Windows) or when camera permission is denied.
    - If a scanned barcode is a URL, `_onBarcodeScanned` extracts the last path segment (`uri.pathSegments.last`) as the lookup ID.
  - **Actions on `TriageSummaryCard`**:
    - `New Scan` / AppBar refresh icon → resets `triageLookupProvider` to `TriageLookupIdle`.
    - `Record Visit` → pushes `/children/${triage.id}/visits/new` (disabled if staff has 0 assigned facilities).
    - `Open Full Record` → pushes `/children/${triage.id}`.
  - **Responsive**: Single-column stacked layout on `< 840px` (`maxWidth: 600`); two-column side-by-side layout on `>= 840px` (`maxWidth: 1400`, left: scanner + quick-pick, right: triage result).

---

## 7. Children Roster (`/children`)
- **Widget**: `ChildrenScreen` ([children_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/children/presentation/views/children_screen.dart))
- **What it is about**: Paginated master roster for searching, filtering, and browsing all registered children.
- **Data Available**:
  - **`childrenRosterProvider` (`PaginatedChildren`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `items` | `List<ChildListItem>` | Current page of children (`id`, `name`, `medicalRecordId`, `dateOfBirth`, `sex`, `wilayah`, `guardians`, `immunizationStatus`, `lastVisitDate`, `latestGrowthMeasurement`). |
    | `total` | `int` | Total matching children across all pages. |
    | `page` | `int` | Current 1-based page number. |
    | `pageSize` | `int` | Number of items per page (`15`). |
    | `totalPages` | `int` | Total available pages. |

  - **`childrenFilterProvider` (`ChildrenFilterState`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `page` | `int` | Current page number (defaults to `1`; resets to `1` on filter change). |
    | `pageSize` | `int` | Page size (`15`). |
    | `search` | `String?` | Search query matching child name, NIK, or MRID. |
    | `sex` | `ChildSex?` | Sex filter (`null` = All, `male`, `female`). |
    | `immunizationStatus` | `ChildOverallStatus?` | Immunization status filter (`null` = All, `upToDate`, `completeForAge`, `overdue`). |
    | `facilityId` | `String?` | Selected facility ID from `myFacilitiesProvider`. |
    | `wilayahId` | `String?` | Selected administrative region ID. |

- **Mechanics**:
  - Any filter change resets `page` to `1`.
  - **Navigation**:
    - AppBar `Register Child` button (icon-only on `compact`, filled button with label on `medium+`) → `context.push('/children/new')`.
    - Tapping a child card/row → `context.push('/children/${child.id}')`.
  - **Empty State**: Offers `Clear Filters` and `Register Child` buttons.
  - **Responsive**: `ChildCard` list on `< 840px`; 7-column table (`ChildTableRow`) on `>= 840px`, plus `ChildrenPaginationControls`. Max width `1200px`.

---

## 8. Register Child (`/children/new`)
- **Widget**: `RegisterChildScreen` ([register_child_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/children/presentation/views/register_child_screen.dart))
- **What it is about**: Enrollment form to register a new child along with their primary guardian and domicile Wilayah.
- **Data Available**:
  - **Child Demographics Inputs (`CreateChildRequest`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `name` | `String` | Child full name (required, `_childNameController`). |
    | `nik` | `String?` | Optional 16-digit Indonesian National ID (`_childNikController`). |
    | `dateOfBirth` | `DateTime` | Child date of birth (required, picked via `showDatePicker`, up to 18 years ago). |
    | `sex` | `ChildSex` | Child sex (`male` or `female`, via `SegmentedButton`). |
    | `placeOfBirth` | `String?` | Optional place of birth (`_placeOfBirthController`). |
    | `bloodType` | `ChildBloodType?` | Optional blood type (`a`, `b`, `ab`, `o`, or `null` for Unknown). |
    | `disability` | `String?` | Optional disability notes (`_disabilitiesController`). |
    | `contraindicationNotes` | `String?` | Optional clinical contraindication notes (`_contraindicationsController`). |
    | `wilayahId` | `String` | Required leaf `DESA_KELURAHAN` Wilayah ID via `CascadingWilayahPicker` (`'child_domicile'`). |

  - **Guardian Inputs (`ChildGuardianInput`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `relationshipType` | `ChildRelationshipType` | Relationship to child (`mother`, `father`, `guardian`, `grandmother`, `grandfather`; defaults to `mother`). |
    | `name` | `String?` | Guardian full name. |
    | `nik` | `String?` | Guardian 16-digit NIK. |
    | `phone` | `String?` | Guardian phone number. |
    | `address` | `String?` | Guardian street address. |
    | `wilayahId` | `String?` | Guardian domicile Wilayah ID (copied from child when `_sameWilayahAsChild` is `true`, or picked via `'guardian_domicile'`). |
    | `guardianProfileId` | `String?` | Existing guardian profile ID used when linking after a 409 guardian NIK conflict. |

- **Mechanics**:
  - **Smart Wilayah Prefill**: On init, pre-populates `'child_domicile'` from the current user's primary active facility Wilayah.
  - **Submission & Conflict Resolution**: Calls `childActionsControllerProvider.registerChild(request)` which returns a sealed `ChildRegistrationResult`:
    - `ChildRegistrationSuccess`: Shows snackbar and navigates via `context.pushReplacement('/children/${child.id}')`.
    - `ChildRegistrationGuardianConflict`: Opens `AlertDialog` (`guardian_conflict_dialog`) offering to **Link to Existing Guardian** (`guardianProfileId`) and re-submits.
    - `ChildRegistrationDuplicateNikConflict`: Opens `AlertDialog` (`duplicate_child_nik_dialog`) with an **Open Existing Child** button that looks up the child by `medicalRecordId` and navigates to `/children/${triage.id}`.
  - **Responsive**: Constrained to `maxWidth: 800`; NIK/DOB and Place of Birth/Blood Type fields switch between side-by-side `Row` (`> 500px`) and stacked `Column`.

---

## 9. Child Clinical Detail (`/children/:id`)
- **Widget**: `ChildDetailScreen` ([child_detail_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/children/presentation/views/child_detail_screen.dart))
- **What it is about**: Comprehensive clinical profile for an individual child, aggregating demographics, KMS barcode/QR, guardians, immunization schedule matrix, growth chart & history, and visit timeline.
- **Data Available**:
  - **`childDetailProvider(childId)` (`ChildDetail`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `id` | `String` | Child unique identifier. |
    | `name` | `String` | Child full name. |
    | `medicalRecordId` | `String` | Unique Medical Record ID (tap-to-copy on `KmsCard`). |
    | `dateOfBirth` | `DateTime` | Child date of birth (formatted with computed age). |
    | `sex` | `ChildSex` | Child sex (`male`, `female`). |
    | `bloodType` | `ChildBloodType?` | Optional blood type (`a`, `b`, `ab`, `o`). |
    | `nik` | `String?` | Optional 16-digit NIK. |
    | `placeOfBirth` | `String?` | Optional place of birth. |
    | `active` | `bool` | Whether the child record is active. |
    | `contraindicationNotes` | `String?` | Conditional red alert banner for clinical contraindications. |
    | `disability` | `String?` | Conditional amber alert banner for special care/disabilities. |
    | `wilayah` | `ChildWilayahSummary` | Child domicile Wilayah (`id`, `name`, `code`, `level`). |
    | `guardians` | `List<ChildGuardian>` | Linked guardians (`id`, `name`, `relationshipType`, `nik`, `phone`, `address`). |

  - **Supporting Providers**:

    | Field Name | Type | Description |
    |---|---|---|
    | `childBarcodeSvgProvider(id)` | `AsyncValue<String>` | Code 128 barcode SVG string rendered on `KmsCard`. |
    | `childQrCodeSvgProvider(id)` | `AsyncValue<String>` | QR code SVG string rendered on `KmsCard`. |
    | `immunizationStatusProvider(id)` | `AsyncValue<ImmunizationStatus>` | Live evaluation (`childOverallStatus`, `seriesCompletion`, `overdueDoses`, `nextDueDoses`, `vaccines` dose matrix). |
    | `childGrowthHistoryProvider(id)` | `AsyncValue<List<GrowthMeasurementPoint>>` | Chronological growth points (`measurement` [`weightKg`, `heightCm`, `headCircumferenceCm`], `visitDate`, `weightDeltaKg`, `heightDeltaCm`, `headCircumferenceDeltaCm`, `daysSincePrevious`) rendered in `GrowthTrendChart` and history table. |
    | `childVisitsProvider(id)` | `AsyncValue<List<Visit>>` | Chronological visits (`id`, `status` [`uncommitted`/`committed`], `visitDate`, `isDateEstimated`, `temperature`, `facility`, `recordedBy`, `immunizations`, `growthMeasurement`, `kipiReports`). |

- **Mechanics**:
  - **AppBar Actions**:
    - `Edit Child` → `context.push('/children/$childId/edit')`
    - `Record Visit` → checks `myFacilitiesProvider` (shows red snackbar if 0 facilities, else `context.push('/children/$childId/visits/new')`).
  - **KMS Fullscreen**: `KmsCard` button navigates to `/children/$childId/kms`.
  - **Draft Visit Actions in Timeline**: Uncommitted `DRAFT` visits can be **Edited** (`/children/$childId/visits/${visit.id}/edit`) or **Committed** inline via confirmation dialog (`visitsRepositoryProvider.commitVisit(visit.id)`), which invalidates all child sections and notifies `clinicalEpochProvider`.
  - **Responsive**: Stacked single column on `< 840px`; 1/3 left (`KmsCard`, `GuardianCard`) + 2/3 right (`ImmunizationStatusCard`, `GrowthMeasurementCard`, `VisitTimelineCard`) split on `>= 840px`. Max width `1200px`.

---

## 10. Edit Child Details (`/children/:id/edit`)
- **Widget**: `EditChildScreen` ([edit_child_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/children/presentation/views/edit_child_screen.dart))
- **What it is about**: Form for updating an existing child's demographic details, clinical alerts, and transferring their administrative domicile Wilayah.
- **Data Available**:
  - **`childDetailProvider(childId)` (`ChildDetail`)** → pre-populates **`UpdateChildRequest`**:

    | Field Name | Type | Description |
    |---|---|---|
    | `name` | `String?` | Child full name. |
    | `nik` | `String?` | Child 16-digit NIK. |
    | `placeOfBirth` | `String?` | Child place of birth. |
    | `dateOfBirth` | `DateTime?` | Child date of birth. |
    | `sex` | `ChildSex?` | Child sex (`male`, `female`). |
    | `bloodType` | `ChildBloodType?` | Child blood type (`a`, `b`, `ab`, `o`). |
    | `disability` | `String?` | Special care / disability notes. |
    | `contraindicationNotes` | `String?` | Clinical contraindication notes. |
    | `wilayahId` | `String?` | Leaf `DESA_KELURAHAN` Wilayah ID managed via `wilayahCascadeFamily('edit_child_domicile')`. |

- **Mechanics**:
  - Initializes form fields once (`_isInitialized`) when `childDetailProvider` resolves.
  - Submits `UpdateChildRequest` via `childActionsControllerProvider.updateChild(widget.childId, request)`.
  - Handles `409 Conflict` (`AppErrorCode.conflict`) with `conflictingMedicalRecordId` by showing the Duplicate Child NIK dialog to open the existing record.
  - On success: shows snackbar and pops back (or goes to `/children/${widget.childId}`).
  - Constrained to `maxWidth: 800`.

---

## 11. Fullscreen KMS Card Scanner View (`/children/:id/kms`)
- **Widget**: `FullscreenKmsScreen` ([fullscreen_kms_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/children/presentation/views/fullscreen_kms_screen.dart))
- **What it is about**: High-contrast, distraction-free white-background screen displaying the child's QR code and Code 128 barcode for physical scanning at health posts/clinics.
- **Data Available**:

  | Field Name | Type | Description |
  |---|---|---|
  | `childDetailProvider(childId)` | `AsyncValue<ChildDetail>` | Provides child `name`, `medicalRecordId`, `dateOfBirth` (with computed age), and `wilayah.name`. |
  | `childQrCodeSvgProvider(childId)` | `AsyncValue<String>` | High-contrast QR Code SVG rendered at `220x220`. |
  | `childBarcodeSvgProvider(childId)` | `AsyncValue<String>` | High-contrast Code 128 Barcode SVG rendered at `height: 90`. |

- **Mechanics**:
  - Forces white background (`Colors.white`) and dark foreground (`Colors.black87`) regardless of dark/light theme for optimal optical scanner readability.
  - Tapping the MRID pill copies `child.medicalRecordId` to clipboard with a 2-second snackbar.
  - Back button pops or falls back to `/children/$childId`. Constrained to `maxWidth: 600`.

---

## 12. Record Clinical Visit (`/children/:id/visits/new`)
- **Widget**: `NewVisitScreen` ([new_visit_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/visits/presentation/views/new_visit_screen.dart))
- **What it is about**: Multi-section clinical encounter form for recording vaccines administered, body temperature, growth measurements, and KIPI (AEFI) adverse event reports, supporting both **Save as Draft** and **Save & Commit Visit**.
- **Data Available**:
  - **Context & Reference Providers**:

    | Field Name | Type | Description |
    |---|---|---|
    | `childDetailProvider(childId)` | `AsyncValue<ChildDetail>` | Child context & `wilayah.id` used for smart facility defaulting. |
    | `myFacilitiesProvider` / `facilitiesProvider` | `AsyncValue<List<Facility>>` | Selectable facilities (`myFacilitiesProvider` for `staff`; `facilitiesProvider` up to 1000 for `admin`). |
    | `visitRecommendedDosesProvider(childId, asOfDate)` | `AsyncValue<List<DoseStatusResult>>` | Live due/overdue doses evaluated as of the selected `visitDate`. |
    | `vaccinesCatalogProvider` | `AsyncValue<List<Vaccine>>` | Active vaccines and their dose schedules. |
    | `kipiReactionTypesCatalogProvider` | `AsyncValue<List<ReactionType>>` | Active standardized KIPI adverse reaction categories. |
    | `childPriorImmunizationsProvider(childId)` | `AsyncValue<List<ImmunizationRecord>>` | Prior immunization records eligible for KIPI adverse event linkage. |
    | `idempotencyKey` | `String` | Client-generated UUIDv4 persisted across network retries to prevent duplicate visits. |

  - **Form Sections (`VisitFormData` & Section Controllers)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `facilityId` | `String?` | Selected facility ID (`FacilitySelectorSection`, smart-defaulted via `resolveSmartDefaultFacility`). |
    | `visitDate` | `DateTime` | Clinical encounter date (`VisitDateAndVitalsSection`). |
    | `isDateEstimated` | `bool` | Toggle indicating whether `visitDate` is approximated. |
    | `temperature` | `double?` | Optional child body temperature in °C. |
    | `administeredDoses` | `List<AdministeredDoseFormEntry>` | Vaccines administered (`vaccineId`, `doseNumber`, `lotBatch`) with duplicate vaccine+dose validation (`AdministeredDosesSection`, synced with `RecommendedDosesSection`). |
    | `growthEnabled` / `weightKg`, `heightCm`, `headCircumferenceCm` | `bool` / `double?` | Optional anthropometric measurements (`GrowthMeasurementSection`). |
    | `kipiEnabled` / `kipiEntries` | `bool` / `List<KipiFormEntry>` | Optional adverse event reports (`immunizationRecordId`, `reactionTypeId`, `notes`) (`KipiReportingSection`). |

- **Mechanics**:
  - **Idempotency**: Generates a fresh UUIDv4 `idempotencyKey` on init (`visitSubmissionProvider.notifier.resetKey()`) and reuses the exact same key across network retries (`retry_submission_button`) to prevent duplicate visits.
  - **Commit Confirmation**: Clicking **Save & Commit Visit** shows an `AlertDialog` warning that committed visits cannot be edited. **Save as Draft** submits immediately with `commit: false`.
  - **Responsive**: Action buttons stack vertically on `compact` and align horizontally on `medium+`. Max width `800px`.

---

## 13. Edit Visit Draft (`/children/:id/visits/:visitId/edit`)
- **Widget**: `EditVisitDraftScreen` ([edit_visit_draft_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/visits/presentation/views/edit_visit_draft_screen.dart))
- **What it is about**: Form for modifying an uncommitted (`UNCOMMITTED` / draft) clinical visit before finalizing/committing it.
- **Data Available**:
  - **`visitDetailProvider(visitId)` (`Visit`)** → pre-populates the editable draft:

    | Field Name | Type | Description |
    |---|---|---|
    | `id` | `String` | Visit unique identifier. |
    | `status` | `VisitStatus` | Must be `VisitStatus.uncommitted` to allow editing. |
    | `visitDate` | `DateTime` | Clinical date of the encounter. |
    | `isDateEstimated` | `bool` | Whether the visit date was approximated. |
    | `temperature` | `double?` | Body temperature in °C. |
    | `immunizations` | `List<ImmunizationRecord>` | Draft administered vaccine records (`id`, `vaccineId`, `doseNumber`, `lotBatch`, `vaccineNameSnapshot`). |
    | `growthMeasurement` | `GrowthMeasurement?` | Draft anthropometric measurements (`weightKg`, `heightCm`, `headCircumferenceCm`). |
    | `kipiReports` | `List<KipiReport>` | Draft KIPI reports (`id`, `immunizationRecordId`, `reactionTypeId`, `notes`). |

  - **Live Reference Providers**: Shares `visitRecommendedDosesProvider`, `vaccinesCatalogProvider`, `kipiReactionTypesCatalogProvider`, and `childPriorImmunizationsProvider` with `NewVisitScreen`.

- **Mechanics**:
  - Loads existing draft into `visitSubmissionProvider.notifier.setDraft(visit)`.
  - **Orphan KIPI Cleanup (`_syncOrphanKipi`)**: Removing an administered dose row from the draft automatically cleans up any KIPI rows referencing that draft dose's `recordId`.
  - Supports **Save Draft** (`commitAfterSave: false`) and **Save & Commit** (`commitAfterSave: true` with confirmation dialog).
  - Constrained to `maxWidth: 800`.

---

## 14. Overdue Outreach Roster (`/overdue`)
- **Widget**: `OverdueScreen` ([overdue_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/overdue/presentation/views/overdue_screen.dart))
- **What it is about**: Paginated outreach worklist of children who have missed scheduled immunizations, designed for field follow-up and quick visit recording.
- **Data Available**:
  - **`overdueListProvider` (`OverdueListResponse`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `items` | `List<OverdueChild>` | Current page of overdue children (`id`, `name`, `medicalRecordId`, `facilityId`, `facilityName`, `wilayahId`, `wilayahName`, `dateOfBirth`, `sex`, `daysOverdue`, `guardians` [`OverdueGuardian` with tap-to-copy `phone`], `overdueDoses` [`OverdueChildDose`]). |
    | `total` | `int` | Total matching overdue children (displayed in AppBar badge `"${response.total} Overdue"`). |
    | `page` / `pageSize` / `totalPages` | `int` | Pagination metadata (`pageSize: 15`). |
    | `hasNextPage` / `hasPreviousPage` | `bool` | Pagination navigation flags. |

  - **`overdueFilterProvider` (`OverdueFilterState`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `page` | `int` | Current page number (defaults to `1`; resets to `1` on filter change). |
    | `pageSize` | `int` | Page size (`15`). |
    | `search` | `String?` | Search query matching child name or MRID. |
    | `overdueRange` | `OverdueRange?` | Time-overdue bucket (`under1Month`, `oneToThreeMonths`, `overThreeMonths`). |
    | `sex` | `ChildSex?` | Child sex filter (`null` = All, `male`, `female`). |
    | `vaccineName` | `String?` | Vaccine name filter populated from `catalogsProvider`. |
    | `facilityId` | `String?` | Facility filter populated from `myFacilitiesProvider`. |
    | `wilayahId` | `String?` | Wilayah filter picked via expandable `CascadingWilayahPicker` (`'overdue_roster_wilayah'`). |
    | `asOf` | `DateTime?` | Optional reference evaluation date. |

- **Mechanics**:
  - Every filter change resets `page` to `1`.
  - **Actions**:
    - Tapping card/row → `context.push('/children/${child.id}')`.
    - `Record Visit` action → checks `myFacilitiesProvider` (shows red snackbar if 0 facilities, else `context.push('/children/$childId/visits/new')`).
  - **Empty States**: Distinguishes between `"No matches for active filters"` (with `Clear Filters` button) and `"No overdue children in scope"`.
  - **Responsive**: `OverdueCard` list on `< 840px`; multi-column table (`OverdueTableRow`) on `>= 840px`, plus `OverduePaginationControls`. Max width `1200px`.

---

## 15. Profile Page (`/profile`)
- **Widget**: `ProfilePage` ([profile_page.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/features/profile/presentation/profile_page.dart))
- **What it is about**: Displays the authenticated user's clinical identity, role/status, assigned health facilities, and sign-out control.
- **Data Available**:
  - **`currentUserProvider` (`CurrentUser?`)**:

    | Field Name | Type | Description |
    |---|---|---|
    | `id` | `String` | Authenticated user ID. |
    | `name` | `String` | User display name. |
    | `email` | `String` | User email address. |
    | `role` | `UserRole` | Account role (`admin`, `staff`, `guardian`), rendered as a `StatusBadge`. |
    | `status` | `UserStatus` | Account status (`active`, `inactive`, `suspended`), rendered as a `StatusBadge`. |
    | `facilities` | `List<AssignedFacility>` | Assigned facilities rendered via `FacilityCard` (`id`, `name`, `type` [`posyandu`/`puskesmas`], `code`, `address`, `wilayahId`, `wilayah` [`FacilityWilayahSummary`], `active`). |

- **Mechanics**:
  - If `user.facilities` is empty, displays an info card advising the user to contact an administrator.
  - **Sign Out**: Calls `sessionProvider.notifier.logout()`, which clears stored tokens and triggers `GoRouter` redirect to `/login`.
  - **Responsive**: Constrained to `maxWidth: 540`; wrapped in a `Card` on `expanded+` (`>= 840px`) and flat on smaller screens.

---

### Unused / Legacy Screen Note
- `RoutePlaceholderScreen` ([route_placeholder_screen.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/app/shell/route_placeholder_screen.dart)): Simple placeholder widget used during early shell scaffolding; not currently wired to any route in [router.dart](file:///home/meeatwork/Workspace/personal/vidi-vaxly-flutter/lib/app/router.dart).
