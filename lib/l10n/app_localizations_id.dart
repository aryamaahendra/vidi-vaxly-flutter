// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'AlDol – Aplikasi Imunisasi Dolo';

  @override
  String get navDashboard => 'Beranda';

  @override
  String get navScanner => 'Pindai';

  @override
  String get navChildren => 'Anak';

  @override
  String get navOverdue => 'Terlambat';

  @override
  String get navProfile => 'Profil';

  @override
  String get shellVisitAlreadyCommitted => 'Kunjungan Sudah Tercatat';

  @override
  String shellSyncConflictsBanner(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count konflik sinkronisasi perlu ditinjau',
      one: '1 konflik sinkronisasi perlu ditinjau',
    );
    return '$_temp0';
  }

  @override
  String get shellSyncConflictsReview => 'Tinjau';

  @override
  String get commonCancel => 'Batal';

  @override
  String get commonRetry => 'Coba Lagi';

  @override
  String get commonSignOut => 'Keluar';

  @override
  String get commonLanguage => 'Bahasa';

  @override
  String get commonViewAll => 'Lainnya';

  @override
  String get commonClearFilters => 'Hapus Filter';

  @override
  String get commonClearSearch => 'Hapus pencarian';

  @override
  String get cannotRecordVisitNoFacilities =>
      'Tidak dapat mencatat kunjungan: akun staf memiliki 0 fasilitas yang ditugaskan.';

  @override
  String get splashConnectionFailed => 'Koneksi Gagal';

  @override
  String get splashVerifyingSession => 'Memverifikasi sesi klinis…';

  @override
  String get outboxCheckFailed =>
      'Tidak dapat memverifikasi catatan yang belum tersinkronisasi. Coba lagi sebelum keluar.';

  @override
  String get outboxCleanupFailed =>
      'Tidak dapat menghapus data lokal. Coba lagi.';

  @override
  String get outboxUnsyncedTitle => 'Catatan Belum Tersinkronisasi';

  @override
  String outboxSplashDiscardPrompt(int count) {
    return 'Anda memiliki $count catatan yang belum tersinkronisasi di Antrean Sinkronisasi. Keluar sekarang akan menghapusnya secara permanen.';
  }

  @override
  String outboxDiscardAndSignOut(int count) {
    return 'Buang $count & Keluar';
  }

  @override
  String outboxProfileDiscardPrompt(int count) {
    return 'Anda memiliki $count catatan yang belum tersinkronisasi di Antrean Sinkronisasi. Sinkronkan sebelum keluar, atau buang untuk keluar sekarang.';
  }

  @override
  String get outboxSyncFirst => 'Sinkronkan Dulu';

  @override
  String get loginWelcomeTitle => 'Selamat datang kembali,\nTenaga Kesehatan.';

  @override
  String get loginMetaNetworkLabel => 'JARINGAN';

  @override
  String get loginMetaAccessLabel => 'AKSES';

  @override
  String get loginMetaAccessValue => 'KHUSUS STAF';

  @override
  String get loginEditorialSubtitle =>
      'Akses daftar sasaran Posyandu, catatan pertumbuhan KMS digital, dan jadwal imunisasi.';

  @override
  String get loginFeatureCaseloadsTitle => 'Sasaran Wilayah Kerja';

  @override
  String get loginFeatureCaseloadsSubtitle =>
      'Pantau imunisasi anak yang terjadwal dan terlambat.';

  @override
  String get loginFeatureKmsTitle => 'Grafik KMS Digital';

  @override
  String get loginFeatureKmsSubtitle =>
      'Catat kunjungan, berat badan, dan capaian pertumbuhan.';

  @override
  String get loginFeatureQrTitle => 'Triase QR Instan';

  @override
  String get loginFeatureQrSubtitle =>
      'Pindai kartu anak langsung di meja pelayanan.';

  @override
  String get loginFormTitle => 'Masuk Akun';

  @override
  String get loginFormSubtitle =>
      'Gunakan email staf dan kata sandi resmi dari wilayah Anda.';

  @override
  String get loginEmailLabel => 'Alamat Email';

  @override
  String get loginPasswordLabel => 'Kata Sandi';

  @override
  String get loginSignInButton => 'Masuk';

  @override
  String get loginDemoModeTitle => 'Mode Demo Aktif';

  @override
  String get loginDemoModeMessage =>
      'Autentikasi simulasi aktif.\nAkun bawaan: kader.dolo@aldol.local';

  @override
  String get loginAuthorizedOnly =>
      'Hanya untuk petugas wilayah & Posyandu yang berwenang.';

  @override
  String get loginCrossUserTitle =>
      'Catatan Belum Tersinkronisasi dari Akun Lain';

  @override
  String loginCrossUserMessage(int count, String email) {
    return 'Akun Staf lain memiliki $count catatan yang belum tersinkronisasi di Antrean Sinkronisasi. Masuk sebagai pengguna awal untuk menyinkronkannya, atau buang untuk melanjutkan sebagai $email.';
  }

  @override
  String loginCrossUserDiscardContinue(int count) {
    return 'Buang $count & Lanjutkan';
  }

  @override
  String get validatorEmailRequired => 'Masukkan email Anda';

  @override
  String get validatorEmailInvalid => 'Masukkan alamat email yang valid';

  @override
  String get validatorPasswordRequired => 'Masukkan kata sandi Anda';

  @override
  String validatorPasswordMinLength(int minLength) {
    return 'Kata sandi minimal $minLength karakter';
  }

  @override
  String get validatorRequired => 'Bidang ini wajib diisi';

  @override
  String validatorFieldRequired(String fieldName) {
    return '$fieldName wajib diisi';
  }

  @override
  String get validatorNikInvalid => 'NIK harus 16 digit angka';

  @override
  String get validatorPositiveNumber => 'Masukkan angka positif yang valid';

  @override
  String get profileFacilitiesCountLabel => 'Fasilitas';

  @override
  String get profileRoleLabel => 'Peran';

  @override
  String get profileThemeLabel => 'Tema';

  @override
  String get profileSwitchToLightTheme =>
      'Beralih ke tema terang Sage Botanical';

  @override
  String get profileSwitchToDarkTheme =>
      'Beralih ke tema gelap Obsidian Violet';

  @override
  String get profileAssignedFacilitiesTitle => 'Fasilitas Ditugaskan';

  @override
  String profileFacilityUnitCount(int count) {
    return '$count unit';
  }

  @override
  String get profileNoFacilitiesTitle => 'Belum Ada Fasilitas Ditugaskan';

  @override
  String get profileNoFacilitiesMessage =>
      'Belum ada fasilitas yang ditugaskan. Hubungi administrator untuk menugaskan Posyandu atau Puskesmas.';

  @override
  String get facilityStatusActive => 'Aktif';

  @override
  String get facilityStatusInactive => 'Nonaktif';

  @override
  String get errorAmbiguousWriteTimeout =>
      'Server terlalu lama merespons. Coba lagi sekarang atau simpan ke Antrean Sinkronisasi untuk menghindari data ganda.';

  @override
  String get errorValidation =>
      'Periksa kembali data yang dimasukkan lalu coba lagi.';

  @override
  String get errorNotFound => 'Data yang diminta tidak ditemukan.';

  @override
  String get errorConflict =>
      'Data ini bertentangan dengan data yang sudah ada.';

  @override
  String get errorUnauthorized =>
      'Sesi Anda telah berakhir atau kredensial tidak valid. Silakan masuk kembali.';

  @override
  String get errorForbidden =>
      'Anda tidak memiliki izin untuk melakukan tindakan ini.';

  @override
  String get errorInternal =>
      'Terjadi kesalahan pada server. Silakan coba lagi nanti.';

  @override
  String get errorNetwork =>
      'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';

  @override
  String get errorGeneric => 'Terjadi kesalahan. Silakan coba lagi.';

  @override
  String get dateMonthJanShort => 'Jan';

  @override
  String get dateMonthFebShort => 'Feb';

  @override
  String get dateMonthMarShort => 'Mar';

  @override
  String get dateMonthAprShort => 'Apr';

  @override
  String get dateMonthMayShort => 'Mei';

  @override
  String get dateMonthJunShort => 'Jun';

  @override
  String get dateMonthJulShort => 'Jul';

  @override
  String get dateMonthAugShort => 'Agu';

  @override
  String get dateMonthSepShort => 'Sep';

  @override
  String get dateMonthOctShort => 'Okt';

  @override
  String get dateMonthNovShort => 'Nov';

  @override
  String get dateMonthDecShort => 'Des';

  @override
  String ageMonthsShort(int months) {
    return '$months bln';
  }

  @override
  String ageYearsShort(int years) {
    return '$years thn';
  }

  @override
  String ageYearsMonthsShort(int years, int months) {
    return '$years thn $months bln';
  }

  @override
  String ageMonthsFull(int months) {
    return '$months bulan';
  }

  @override
  String ageYearsFull(int years) {
    return '$years tahun';
  }

  @override
  String ageYearsMonthsFull(String yearsLabel, String monthsLabel) {
    return '$yearsLabel $monthsLabel';
  }

  @override
  String overdueDaysDuration(int days) {
    return '${days}h terlambat';
  }

  @override
  String overdueDaysShort(int days) {
    return '${days}h';
  }

  @override
  String get roleAdmin => 'ADMIN';

  @override
  String get roleStaff => 'STAF';

  @override
  String get roleGuardian => 'Wali';

  @override
  String get userStatusActive => 'Aktif';

  @override
  String get userStatusInactive => 'Nonaktif';

  @override
  String get userStatusSuspended => 'Ditangguhkan';

  @override
  String get facilityTypePosyandu => 'Posyandu';

  @override
  String get facilityTypePuskesmas => 'Puskesmas';

  @override
  String get visitStatusCommitted => 'TERCATAT';

  @override
  String get visitStatusUncommitted => 'BELUM FINAL';

  @override
  String get visitStatusDraft => 'DRAF';

  @override
  String get immunizationStatusUpToDate => 'Sesuai Jadwal';

  @override
  String get immunizationStatusCompleteForAge => 'Lengkap Sesuai Usia';

  @override
  String get immunizationStatusCompleteShort => 'Lengkap';

  @override
  String get immunizationStatusOverdue => 'Terlambat';

  @override
  String get immunizationStatusDueSoon => 'Segera Jatuh Tempo';

  @override
  String get immunizationStatusDueOnDate => 'Jatuh Tempo Hari Ini';

  @override
  String get immunizationStatusNotYetDue => 'Belum Jatuh Tempo';

  @override
  String get immunizationStatusAdministered => 'Sudah Diberikan';

  @override
  String get immunizationStatusOffSchedule => 'Di Luar Jadwal';

  @override
  String get scheduleStatusAll => 'Semua';

  @override
  String get scheduleStatusToday => 'Hari Ini';

  @override
  String get scheduleStatusUpcoming => 'Akan Datang';

  @override
  String get scheduleStatusCompleted => 'Selesai';

  @override
  String get eligibleChildStatusPending => 'Menunggu';

  @override
  String get eligibleChildStatusPartial => 'Sebagian';

  @override
  String get eligibleChildStatusServed => 'Terlayani';

  @override
  String get relationshipMother => 'Ibu';

  @override
  String get relationshipFather => 'Ayah';

  @override
  String get relationshipGuardian => 'Wali';

  @override
  String get relationshipGrandmother => 'Nenek';

  @override
  String get relationshipGrandfather => 'Kakek';

  @override
  String get sexMale => 'Laki-laki';

  @override
  String get sexFemale => 'Perempuan';

  @override
  String get sexMaleShort => 'L';

  @override
  String get sexFemaleShort => 'P';

  @override
  String get wilayahLevelProvinsi => 'Provinsi';

  @override
  String get wilayahLevelKabupatenKota => 'Kabupaten / Kota';

  @override
  String get wilayahLevelKecamatan => 'Kecamatan';

  @override
  String get wilayahLevelDesaKelurahan => 'Desa / Kelurahan';

  @override
  String get overdueRangeUnder1Month => 'Kurang dari 1 bulan';

  @override
  String get overdueRange1To3Months => '1–3 bulan';

  @override
  String get overdueRangeOver3Months => 'Lebih dari 3 bulan';

  @override
  String get walkInLabel => 'Luar Wilayah';

  @override
  String statusBadgeSemantics(String label) {
    return 'Status: $label';
  }

  @override
  String get childCardProvisionalSync => 'Sementara · Menunggu Sinkronisasi';

  @override
  String get childCardAgeAndSex => 'Usia & JK';

  @override
  String get childCardDoses => 'Dosis';

  @override
  String get childCardSeries => 'Seri';

  @override
  String get childCardWeight => 'Berat';

  @override
  String get childCardNoGuardian => 'Tanpa wali';

  @override
  String get childCardNoVisits => 'Belum ada kunjungan';

  @override
  String get overdueCardDosesLabel => 'Dosis terlambat: ';

  @override
  String get overdueCardRecordVisit => 'Catat Kunjungan';

  @override
  String get overdueCardChildDetail => 'Detail Anak';

  @override
  String overdueCardCopiedPhone(String phone) {
    return 'Disalin $phone';
  }

  @override
  String overdueCardCopyPhoneSemantics(String phone) {
    return 'Salin $phone';
  }

  @override
  String get wilayahSelectProvince => 'Pilih provinsi';

  @override
  String get wilayahSelectKabupatenKota => 'Pilih kabupaten atau kota';

  @override
  String get wilayahSelectKecamatan => 'Pilih kecamatan';

  @override
  String get wilayahVillageRequiredLabel => 'Desa / Kelurahan (Wajib)';

  @override
  String get wilayahSelectDesaKelurahan => 'Pilih desa atau kelurahan';

  @override
  String get wilayahLoadingOptions => 'Memuat pilihan…';

  @override
  String get wilayahEmptyOptions => 'Tidak ada pilihan tersedia';

  @override
  String paginationTotalItems(int count) {
    return '$count total';
  }

  @override
  String get paginationPreviousPage => 'Halaman sebelumnya';

  @override
  String get paginationNextPage => 'Halaman berikutnya';

  @override
  String paginationPerPage(int size) {
    return '$size / hal';
  }

  @override
  String get timeoutDialogTitle => 'Koneksi Terputus';

  @override
  String get timeoutDialogSaveToOutbox => 'Simpan ke Antrean Sinkronisasi';

  @override
  String get datePickerClearDate => 'Hapus tanggal';

  @override
  String homeUserGreeting(String name) {
    return 'Hai, $name';
  }

  @override
  String get homeRefreshDashboardTooltip => 'Muat Ulang Beranda';

  @override
  String get homeDefaultStaffName => 'Petugas Lapangan';

  @override
  String get homeRoleAdmin => 'Admin';

  @override
  String get homeRoleStaff => 'Staf';

  @override
  String get homeRoleGuardian => 'Wali';

  @override
  String get homeNoFacilityAssigned => 'Belum ada fasilitas';

  @override
  String homeFacilitiesCount(int count) {
    return '$count Fasilitas';
  }

  @override
  String get homeNoFacilitiesMessage =>
      'Belum ada fasilitas yang ditugaskan. Hubungi administrator untuk menugaskan fasilitas ke akun Anda.';

  @override
  String get homeKpiTotalChildren => 'Total Anak';

  @override
  String get homeKpiOverdueChildren => 'Anak Terlambat';

  @override
  String get homeKpiAssignedFacilities => 'Fasilitas Ditugaskan';

  @override
  String get homeQuickActionScan => 'Pindai Kartu KMS';

  @override
  String get homeQuickActionScanSubtitle => 'QR / cari manual';

  @override
  String get homeQuickActionRegisterChild => 'Daftar Anak';

  @override
  String get homeQuickActionRegisterChildSubtitle => 'Tambah data baru';

  @override
  String get homeQuickActionSchedulesSubtitle => 'Sesi mendatang';

  @override
  String get homeQuickActionOverdue => 'Tindak Lanjut';

  @override
  String get homeQuickActionOverdueSubtitle => 'Kunjungan prioritas';

  @override
  String get homeSyncErrorBadge => 'GALAT SINKRON';

  @override
  String get homeErrorTitle => 'Gagal memuat dasbor lapangan';

  @override
  String get homeErrorHint => 'Periksa koneksi lalu coba lagi.';

  @override
  String get homeRecentChildrenTitle => 'Anak Terbaru';

  @override
  String get homeRecentChildrenEmptyTitle => 'Belum Ada Anak Terdaftar';

  @override
  String get homeRecentChildrenEmptyMessage =>
      'Ketuk \"Daftar Anak\" untuk mendaftarkan anak ke program imunisasi.';

  @override
  String get homeChildSeries => 'Seri vaksin';

  @override
  String get homeChildMeasuredOn => 'Tanggal pengukuran';

  @override
  String get homeChildLastVisit => 'Kunjungan terakhir';

  @override
  String get homeOverdueDetails => 'Detail Keterlambatan';

  @override
  String get homeGuardianParent => 'Wali/Ortu';

  @override
  String get homeMissedDoses => 'Dosis Terlewat';

  @override
  String homeMoreDoses(int count) {
    return '+$count dosis lainnya';
  }

  @override
  String get homeChildInfo => 'Informasi Anak';

  @override
  String get homeClose => 'Tutup';

  @override
  String get homeTopOverdueTitle => 'Imunisasi Tertunda';

  @override
  String get homeTopOverdueEmptyTitle => 'Semua Imunisasi Sesuai Jadwal!';

  @override
  String get homeTopOverdueEmptyMessage =>
      'Tidak ada anak di wilayah kerja Anda yang terlambat imunisasi saat ini.';

  @override
  String get homeUpcomingSchedulesTitle => 'Jadwal Posyandu';

  @override
  String get homeUpcomingSchedulesEmptyTitle => 'Tidak Ada Jadwal Akan Datang';

  @override
  String get homeUpcomingSchedulesEmptyMessage =>
      'Tidak ada sesi Posyandu aktif atau terencana yang dijadwalkan.';

  @override
  String get homeUpcomingSchedulesErrorTitle => 'Gagal memuat jadwal';

  @override
  String homeSchedulesEmptyDayMessage(String date) {
    return 'Tidak ada jadwal Posyandu pada $date';
  }

  @override
  String homeSchedulesJumpToNext(String date) {
    return 'Jadwal berikutnya ($date)';
  }

  @override
  String homeScheduleEligibleAndDoses(int eligibleCount, int dosesCount) {
    return '$eligibleCount anak sasaran • $dosesCount dosis';
  }

  @override
  String get connectivitySwitchOfflineTitle => 'Beralih ke Mode Luring?';

  @override
  String get connectivitySwitchOfflineMessage =>
      'Sinkronisasi otomatis akan dijeda, dan kunjungan atau perubahan baru akan disimpan secara lokal di perangkat ini hingga Anda kembali daring.';

  @override
  String get connectivityWorkOffline => 'Kerja Luring';

  @override
  String get connectivityGoOnline => 'Kembali Daring';

  @override
  String get connectivityOnline => 'Daring';

  @override
  String get connectivityOfflineAuto => 'Luring (Tanpa Sinyal)';

  @override
  String get connectivityOfflineManual => 'Mode Luring';

  @override
  String get connectivityOfflineSession => 'Sesi Luring';

  @override
  String get connectivityViewingCachedData => 'Menampilkan data tembolok';

  @override
  String connectivityPendingCount(int count) {
    return '$count tertunda';
  }

  @override
  String get connectivityLastSynced => 'Terakhir sinkron ';

  @override
  String get connectivityAllChangesSynced => 'Semua perubahan tersinkronisasi';

  @override
  String get connectivityChangesSavedLocally =>
      'Perubahan disimpan secara lokal';

  @override
  String get connectivitySyncing => 'Menyinkronkan…';

  @override
  String get connectivitySyncPaused =>
      'Sinkronisasi dijeda — masuk kembali untuk melanjutkan.';

  @override
  String get connectivitySyncFailed => 'Sinkronisasi gagal. Silakan coba lagi.';

  @override
  String connectivitySyncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count perubahan menunggu sinkronisasi',
      one: '1 perubahan menunggu sinkronisasi',
    );
    return '$_temp0';
  }

  @override
  String connectivitySyncConflictsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count konflik perlu ditinjau',
      one: '1 konflik perlu ditinjau',
    );
    return '$_temp0';
  }

  @override
  String get connectivitySyncUnavailableOffline =>
      'Anda sedang luring. Kembali daring untuk menyinkronkan perubahan.';

  @override
  String get connectivitySyncComplete => 'Sinkronisasi selesai.';

  @override
  String get connectivitySyncNow => 'Sinkronkan Sekarang';

  @override
  String get connectivitySyncQueue => 'Sinkron & Konflik';

  @override
  String connectivitySyncQueueWithConflicts(int count) {
    return 'Sinkron & Konflik ($count konflik)';
  }

  @override
  String get connectivityOpenSyncQueue => 'Buka antrean Sinkron & Konflik';

  @override
  String connectivityOpenSyncQueueWithConflicts(int count) {
    return 'Buka antrean Sinkron & Konflik ($count konflik)';
  }

  @override
  String get schedulesTitle => 'Jadwal Posyandu';

  @override
  String get schedulesSearchHint => 'Cari fasilitas, wilayah, atau staf...';

  @override
  String get schedulesFilterMySchedules => 'Jadwal Saya';

  @override
  String get schedulesEmptyTitle => 'Tidak ada Jadwal Posyandu ditemukan';

  @override
  String get schedulesEmptyMessage =>
      'Coba sesuaikan pencarian atau filter Anda.';

  @override
  String get schedulesColDateTime => 'Tanggal & Waktu';

  @override
  String get schedulesColFacilityWilayah => 'Fasilitas / Wilayah';

  @override
  String get schedulesColStatus => 'Status';

  @override
  String get schedulesColAssignedStaff => 'Staf Ditugaskan';

  @override
  String get schedulesColAttendance => 'Kehadiran';

  @override
  String get schedulesAllFacilities => 'Semua Fasilitas';

  @override
  String get schedulesRetryFacilities => 'Muat ulang fasilitas';

  @override
  String schedulesStaffLabel(String names) {
    return 'Staf: $names';
  }

  @override
  String schedulesAttendanceValue(int served, int eligible) {
    return 'Kehadiran: $served/$eligible';
  }

  @override
  String schedulesDosesValue(int count) {
    return 'Dosis: $count';
  }

  @override
  String schedulesPaginationTotal(int count) {
    return 'Total: $count jadwal';
  }

  @override
  String schedulesPaginationPageOf(int current, int total) {
    return 'Halaman $current dari $total';
  }

  @override
  String get scheduleDetailTitle => 'Detail Jadwal Posyandu';

  @override
  String get scheduleDetailChildrenServed => 'Anak Terlayani';

  @override
  String get scheduleDetailTotalDoses => 'Total Dosis';

  @override
  String get scheduleStaffConflictTitle => 'Konflik Jadwal Staf Terdeteksi';

  @override
  String scheduleStaffConflictItem(
    String staffName,
    String facilityName,
    String time,
  ) {
    return '$staffName juga ditugaskan di $facilityName ($time)';
  }

  @override
  String get scheduleVaccineSummaryTitle => 'Persiapan Vaksin';

  @override
  String get scheduleVaccineSummaryEmpty =>
      'Tidak ada persiapan dosis vaksin yang diperlukan untuk sesi ini.';

  @override
  String scheduleVaccineSuggested(int count) {
    return 'Disarankan: $count';
  }

  @override
  String scheduleVaccinePending(int count) {
    return 'Menunggu: $count';
  }

  @override
  String scheduleVaccineDone(int count) {
    return 'Selesai: $count';
  }

  @override
  String get scheduleVaccinePendingLabel => 'menunggu';

  @override
  String get scheduleVaccineDoneLabel => 'selesai';

  @override
  String get scheduleEligibleChildrenTitle => 'Daftar Sasaran';

  @override
  String get scheduleEligibleSearchHint =>
      'Cari nama anak atau No. Rekam Medis...';

  @override
  String get scheduleEligibleFilterButton => 'Filter';

  @override
  String get scheduleEligibleFilterTitle => 'Filter Daftar Sasaran';

  @override
  String get scheduleEligibleFilterServiceStatus => 'Status Layanan';

  @override
  String get scheduleEligibleFilterUrgency => 'Urgensi Dosis';

  @override
  String get scheduleEligibleUrgencyOverdue => 'Tertunda';

  @override
  String get scheduleEligibleUrgencyOnSchedule => 'Sesuai Jadwal';

  @override
  String get scheduleEligibleFilterAllVaccines => 'Semua Vaksin';

  @override
  String scheduleEligibleFilterApply(int count) {
    return 'Terapkan ($count)';
  }

  @override
  String get scheduleEligibleEmpty =>
      'Tidak ada anak sasaran yang terdaftar untuk Jadwal Posyandu ini.';

  @override
  String get scheduleEligibleEmptyFiltered =>
      'Tidak ada anak yang cocok dengan pencarian atau filter status aktif.';

  @override
  String get scheduleEligibleColChildNameId => 'Nama Anak & ID';

  @override
  String get scheduleEligibleColSuggestedDoses => 'Dosis Disarankan';

  @override
  String scheduleEligibleDob(String dob) {
    return 'Tgl Lahir: $dob';
  }

  @override
  String scheduleEligibleCompactMeta(String age, String dob, String sex) {
    return 'Usia: $age (Tgl Lahir: $dob) • JK: $sex';
  }

  @override
  String scheduleEligibleGuardianPrefix(String info) {
    return 'Wali: $info';
  }

  @override
  String get scheduleDoseDone => 'Selesai';

  @override
  String get scheduleDoseDueToday => 'Jatuh Tempo Hari Ini';

  @override
  String scheduleDoseDueTooltip(String date) {
    return 'Jatuh Tempo: $date';
  }

  @override
  String scheduleDoseAdministeredTooltip(String date) {
    return 'Diberikan: $date';
  }

  @override
  String get scheduleSessionDate => 'Tanggal Sesi';

  @override
  String get scheduleLastMeasurement => 'Pengukuran Terakhir';

  @override
  String get scheduleDoseEarly => 'Lebih Awal';

  @override
  String scheduleDoseDaysAhead(int days) {
    return '$days hari lagi';
  }

  @override
  String get overdueTitle => 'Penjangkauan Terlambat';

  @override
  String overdueTotalCount(int count) {
    return '$count Terlambat';
  }

  @override
  String get overdueNoFacilitiesMessage =>
      'Akun staf Anda memiliki 0 fasilitas yang ditugaskan. Pencatatan kunjungan saat ini dibatasi.';

  @override
  String get overdueSearchHint => 'Cari nama anak atau No. RM...';

  @override
  String get overdueToggleFiltersTooltip =>
      'Tampilkan/sembunyikan filter penjangkauan';

  @override
  String get overdueRangeShortUnder1Month => '< 1 Bln';

  @override
  String get overdueRangeShort1To3Months => '1–3 Bln';

  @override
  String get overdueRangeShortOver3Months => '> 3 Bln';

  @override
  String get overdueFilterSex => 'Jenis Kelamin';

  @override
  String get overdueFilterVaccine => 'Vaksin';

  @override
  String get overdueFilterAllVaccines => 'Semua Vaksin';

  @override
  String get overdueFilterFacility => 'Fasilitas';

  @override
  String get overdueFilterAllAssigned => 'Semua Ditugaskan';

  @override
  String get overdueFilterEvaluationDate => 'Tanggal Evaluasi';

  @override
  String get overdueFilterWilayah => 'Wilayah';

  @override
  String get overdueColChildNameMrid => 'Nama Anak / No. RM';

  @override
  String get overdueColAgeSex => 'Usia / JK';

  @override
  String get overdueColWilayahFacility => 'Wilayah / Fasilitas';

  @override
  String get overdueColOverdueDoses => 'Dosis Terlambat';

  @override
  String get overdueColPrimaryGuardian => 'Wali Utama';

  @override
  String get overdueColAction => 'Aksi';

  @override
  String get overdueEmptyFilteredTitle => 'Tidak ada hasil untuk filter aktif';

  @override
  String get overdueEmptyFilteredMessage =>
      'Hapus atau perluas filter penjangkauan untuk melihat anak yang terlambat.';

  @override
  String get overdueEmptyInScopeTitle =>
      'Tidak ada anak terlambat di wilayah kerja';

  @override
  String get overdueEmptyInScopeMessage =>
      'Semua anak di wilayah kerja Anda sudah sesuai jadwal.';

  @override
  String get overdueErrorTitle => 'Gagal memuat daftar terlambat';

  @override
  String get childrenSearchHint => 'Cari nama, NIK, atau MRID...';

  @override
  String get childrenToggleFilters => 'Tampilkan/sembunyikan filter';

  @override
  String childrenShowingCount(int shown, int total) {
    return 'Menampilkan $shown dari $total anak';
  }

  @override
  String get childrenColNameMrid => 'Nama Anak / MRID';

  @override
  String get childrenColDobAge => 'Tgl Lahir / Usia';

  @override
  String get childrenColSex => 'Jenis Kelamin';

  @override
  String get childrenColWilayah => 'Wilayah';

  @override
  String get childrenColPrimaryGuardian => 'Wali Utama';

  @override
  String get childrenColGrowthVisit => 'Pertumbuhan / Kunjungan';

  @override
  String get childrenColStatus => 'Status';

  @override
  String get childrenErrorTitle => 'Gagal memuat daftar anak';

  @override
  String get childrenEmptyTitle => 'Tidak ada anak ditemukan';

  @override
  String get childrenEmptyMessage =>
      'Sesuaikan filter aktif atau daftarkan anak baru.';

  @override
  String childrenRowVisitPrefix(String date) {
    return 'Kunjungan: $date';
  }

  @override
  String get childrenFacilityLoadError => 'Gagal memuat fasilitas';

  @override
  String get childrenFacilityEmpty => 'Tidak ada fasilitas ditugaskan';

  @override
  String childrenFacilitySelectedFallback(String id) {
    return 'Fasilitas terpilih ($id)';
  }

  @override
  String get childDetailTitle => 'Detail Klinis Anak';

  @override
  String get childDetailNotFoundTitle => 'Anak Tidak Ditemukan';

  @override
  String get childDetailErrorTitle => 'Gagal memuat profil klinis anak';

  @override
  String get childDetailBackToRoster => 'Kembali ke Daftar';

  @override
  String get childDetailBack => 'Kembali';

  @override
  String get childDetailEdit => 'Ubah';

  @override
  String childDetailEditSemantics(String name) {
    return 'Ubah $name';
  }

  @override
  String get childDetailVisit => 'Kunjungan';

  @override
  String childDetailRecordVisitSemantics(String name) {
    return 'Catat kunjungan untuk $name';
  }

  @override
  String get childDetailContraindications => 'Kontraindikasi Klinis';

  @override
  String get childDetailSpecialCare => 'Perawatan Khusus / Disabilitas';

  @override
  String get childDetailFacilitiesLoading =>
      'Memuat fasilitas yang ditugaskan…';

  @override
  String get childDetailFacilitiesError =>
      'Tidak dapat memverifikasi fasilitas yang ditugaskan. Silakan coba lagi.';

  @override
  String get childDemoDateOfBirth => 'Tanggal Lahir';

  @override
  String get childDemoSexBloodType => 'Jenis Kelamin & Gol. Darah';

  @override
  String get childDemoDomicileWilayah => 'Wilayah Domisili';

  @override
  String get childDemoRecordStatus => 'Status Catatan';

  @override
  String get childDemoPlaceOfBirth => 'Tempat Lahir';

  @override
  String get childDemoNik => 'NIK';

  @override
  String get kmsTiger => 'Harimau';

  @override
  String get kmsElephant => 'Gajah';

  @override
  String get kmsPanda => 'Panda';

  @override
  String get kmsLion => 'Singa';

  @override
  String get kmsRegion => 'Wilayah';

  @override
  String get kmsQrUnavailable => 'Kode QR tidak tersedia';

  @override
  String get kmsCopyMrid => 'Salin ID rekam medis';

  @override
  String get kmsCardTitle => 'Kartu Identitas KMS';

  @override
  String get kmsDownloadButton => 'Unduh PNG';

  @override
  String get kmsFullscreenButton => 'Layar Penuh';

  @override
  String kmsAdditionalGuardians(int count) {
    return '+$count lainnya';
  }

  @override
  String get kmsSaving => 'Menyimpan…';

  @override
  String get kmsSaved => 'Gambar KMS tersimpan';

  @override
  String get kmsSaveFailed => 'Gagal menyimpan gambar KMS. Silakan coba lagi.';

  @override
  String get kmsCopiedMrid => 'Medical Record ID disalin ke papan klip';

  @override
  String get kmsBarcodeUnavailable => 'Barcode tidak tersedia';

  @override
  String get kmsScannerTitle => 'Tampilan Pemindai Kartu KMS';

  @override
  String kmsScannerDobMeta(String dob, String age, String wilayah) {
    return 'Tgl Lahir: $dob ($age) • $wilayah';
  }

  @override
  String get kmsQrCodeHeader => 'KODE QR';

  @override
  String get kmsBarcodeHeader => 'BARCODE CODE 128';

  @override
  String get kmsLoadError => 'Gagal memuat kartu KMS';

  @override
  String get guardiansSectionTitle => 'Wali';

  @override
  String get guardiansEmpty => 'Belum ada wali tertaut.';

  @override
  String guardiansCopiedPhone(String phone) {
    return 'Nomor telepon disalin: $phone';
  }

  @override
  String get immunizationScheduleTitle => 'Jadwal Imunisasi';

  @override
  String get immunizationOverduePrefix => 'Terlambat: ';

  @override
  String get immunizationNextDuePrefix => 'Jatuh tempo berikutnya: ';

  @override
  String get immunizationEmptySchedules =>
      'Belum ada jadwal vaksin terdaftar untuk anak.';

  @override
  String get immunizationOfflineUnavailable =>
      'Kelayakan imunisasi tersedia saat daring';

  @override
  String get immunizationLoadError => 'Gagal memuat status imunisasi';

  @override
  String immunizationDoseLabel(int number) {
    return 'Dosis $number';
  }

  @override
  String get growthCardTitle => 'Tren & Riwayat Pertumbuhan';

  @override
  String growthRecordsCount(int count) {
    return '$count catatan';
  }

  @override
  String get growthEmptyMessage => 'Belum ada pengukuran pertumbuhan tercatat.';

  @override
  String get growthLoadError => 'Gagal memuat pengukuran pertumbuhan';

  @override
  String get growthWeightLabel => 'Berat (kg)';

  @override
  String get growthHeightLabel => 'Tinggi (cm)';

  @override
  String get growthTableColDate => 'Tanggal';

  @override
  String get growthTableColAge => 'Usia';

  @override
  String get growthTableColWeight => 'Berat';

  @override
  String get growthTableColHeight => 'Tinggi';

  @override
  String get growthTableColHeadCirc => 'Lingkar Kepala';

  @override
  String get growthTableColWeightDelta => 'Δ Berat';

  @override
  String get growthTableColHeightDelta => 'Δ Tinggi';

  @override
  String get visitTimelineTitle => 'Linimasa Kunjungan';

  @override
  String visitTimelineCount(int count) {
    return '$count kunjungan';
  }

  @override
  String get visitTimelineEmpty => 'Belum ada kunjungan tercatat.';

  @override
  String get visitTimelineLoadError => 'Gagal memuat kunjungan';

  @override
  String get visitCommitDialogTitle => 'Finalisasi Kunjungan Klinis?';

  @override
  String get visitCommitDialogBody =>
      'Setelah difinalisasi, kunjungan klinis ini menjadi permanen dan tidak dapat diubah lagi.';

  @override
  String get visitCommitButton => 'Finalisasi Kunjungan';

  @override
  String get visitCommittingButton => 'Memfinalisasi…';

  @override
  String get visitEditDraftButton => 'Ubah Draf';

  @override
  String get visitCommitQueuedToast =>
      'Finalisasi kunjungan masuk antrean Sinkronisasi.';

  @override
  String get visitCommittedToast =>
      'Kunjungan difinalisasi dan status imunisasi diperbarui.';

  @override
  String get visitEstimatedBadge => '(Perkiraan)';

  @override
  String visitRecordedBy(String name) {
    return 'Oleh $name';
  }

  @override
  String visitVaccinesPrefix(String list) {
    return 'Vaksin: $list';
  }

  @override
  String visitGrowthPrefix(String list) {
    return 'Pertumbuhan: $list';
  }

  @override
  String visitKipiReportsCount(int count) {
    return 'Laporan KIPI ($count)';
  }

  @override
  String get childFormCancelGoBack => 'Batal dan kembali';

  @override
  String get childFormDemographicsSection => 'Demografi Anak';

  @override
  String get childFormFullNameLabel => 'Nama Lengkap *';

  @override
  String get childFormFullNameHint => 'Nama lengkap anak';

  @override
  String get childFormFullNameRequired => 'Nama lengkap anak wajib diisi.';

  @override
  String get childFormNikLabel => 'NIK (16 digit)';

  @override
  String get childFormOptionalHint => 'Opsional';

  @override
  String get childFormDobLabel => 'Tanggal Lahir *';

  @override
  String get childFormDobRequired => 'Tanggal lahir wajib diisi.';

  @override
  String get childFormSexLabel => 'Jenis Kelamin *';

  @override
  String get childFormPlaceOfBirthLabel => 'Tempat Lahir';

  @override
  String get childFormBloodTypeLabel => 'Golongan Darah';

  @override
  String get childFormBloodTypeUnknown => 'Tidak Diketahui';

  @override
  String get childFormDisabilityLabel =>
      'Catatan Disabilitas / Perawatan Khusus';

  @override
  String get childFormDisabilityHint =>
      'Catatan disabilitas atau perawatan khusus (opsional)';

  @override
  String get childFormContraindicationsLabel => 'Catatan Kontraindikasi';

  @override
  String get childFormContraindicationsHint =>
      'Kontraindikasi klinis (opsional)';

  @override
  String get childFormDomicileLabel => 'Wilayah Domisili Anak *';

  @override
  String get childFormDomicileRequired =>
      'Desa/Kelurahan domisili anak wajib dipilih.';

  @override
  String get childFormGuardianSection => 'Wali Utama';

  @override
  String get childFormGuardianRelationship => 'Hubungan';

  @override
  String get childFormGuardianFullNameLabel => 'Nama Lengkap Wali';

  @override
  String get childFormGuardianFullNameHint => 'Nama wali';

  @override
  String get childFormGuardianFullNameRequired =>
      'Nama lengkap wali wajib diisi.';

  @override
  String get childFormGuardianNikLabel => 'NIK Wali';

  @override
  String get childFormGuardianNikHint => '16 digit';

  @override
  String get childFormGuardianNikRequired => 'NIK wali wajib diisi.';

  @override
  String get childFormGuardianPhoneLabel => 'Nomor Telepon';

  @override
  String get childFormGuardianPhoneRequired => 'Nomor telepon wajib diisi.';

  @override
  String get childFormGuardianAddressLabel => 'Alamat Jalan';

  @override
  String get childFormGuardianAddressHint => 'Alamat jalan (opsional)';

  @override
  String get childFormSameWilayahLabel => 'Wilayah wali sama dengan anak';

  @override
  String get childFormGuardianDomicileLabel => 'Wilayah Domisili Wali';

  @override
  String get childFormGuardianDomicileRequired =>
      'Desa/Kelurahan domisili wali wajib dipilih.';

  @override
  String get childFormRegistering => 'Mendaftarkan...';

  @override
  String childFormSavedOutbox(String name) {
    return 'Menyimpan $name ke Antrean Sinkronisasi.';
  }

  @override
  String childFormRegisteredSuccess(String name, String mrid) {
    return 'Berhasil mendaftarkan $name ($mrid).';
  }

  @override
  String get childFormExistingGuardianTitle => 'Wali Sudah Terdaftar';

  @override
  String get childFormExistingGuardianBody =>
      'Wali dengan NIK ini sudah ada. Tautkan anak ini ke profil wali yang sudah ada?';

  @override
  String get childFormLinkExistingGuardian => 'Tautkan ke Wali yang Ada';

  @override
  String get childFormDuplicateNikTitle => 'NIK Anak Duplikat';

  @override
  String childFormDuplicateNikBody(String mrid) {
    return 'NIK ini sudah terdaftar ($mrid).';
  }

  @override
  String childFormOpenExistingChild(String mrid) {
    return 'Buka Data Anak ($mrid)';
  }

  @override
  String childFormOpenExistingFailed(String mrid) {
    return 'Data anak ($mrid) tidak dapat dibuka. Silakan periksa data atau coba lagi.';
  }

  @override
  String get childFormDiscardTitle => 'Buang Perubahan?';

  @override
  String get childFormDiscardBody =>
      'Anda memiliki data pendaftaran yang belum disimpan. Keluar sekarang akan membuangnya.';

  @override
  String get childFormDiscardConfirm => 'Buang';

  @override
  String get childFormKeepEditing => 'Lanjutkan Mengisi';

  @override
  String get editChildTitle => 'Ubah Detail Anak';

  @override
  String get editChildLoadError => 'Gagal memuat data anak';

  @override
  String editChildSavedOutbox(String name) {
    return 'Menyimpan perubahan untuk $name ke Antrean Sinkronisasi.';
  }

  @override
  String editChildUpdatedSuccess(String name) {
    return 'Detail anak untuk $name diperbarui.';
  }

  @override
  String get editChildSaving => 'Menyimpan…';

  @override
  String get editChildSaveChanges => 'Simpan Perubahan';

  @override
  String get commonReset => 'Reset';

  @override
  String get commonApply => 'Terapkan';

  @override
  String get scanTitle => 'Triase Klinis & Pindai';

  @override
  String get scanNewScan => 'Pindai Baru';

  @override
  String scanLookingUp(String mrid) {
    return 'Mencari $mrid…';
  }

  @override
  String get scanReadyTitle => 'Siap untuk Triase';

  @override
  String get scanReadySubtitle =>
      'Pindai kode QR/barcode KMS, masukkan MRID di atas, atau pilih anak terbaru.';

  @override
  String get scanBarcodeLookupTitle => 'Pindai Barcode / QR';

  @override
  String get scanUseCamera => 'Gunakan Kamera';

  @override
  String get scanStopCamera => 'Hentikan Kamera';

  @override
  String get scanCameraUnavailable =>
      'Kamera tidak tersedia di perangkat ini. Gunakan input MRID manual atau pemindai barcode.';

  @override
  String get scanCodeCaptured => 'Kode terbaca · Mencari…';

  @override
  String get scanManualInputLabel => 'ID Rekam Medis atau URL KMS';

  @override
  String get scanSearchingMridSemantics => 'Mencari ID Rekam Medis';

  @override
  String get scanLookupMridSemantics => 'Cari ID Rekam Medis';

  @override
  String scanSearchingFor(String mrid) {
    return 'Mencari $mrid…';
  }

  @override
  String scanLookupCompleteFound(String name, String mrid) {
    return 'Pemindaian & pencarian selesai · $name ($mrid)';
  }

  @override
  String scanLookupCompleteNotFound(String mrid) {
    return 'Pencarian selesai · Tidak ada data untuk $mrid';
  }

  @override
  String scanLookupFailed(String message) {
    return 'Pencarian gagal · $message';
  }

  @override
  String get scanCameraPermissionDenied =>
      'Izin kamera ditolak. Masukkan ID Rekam Medis secara manual di bawah.';

  @override
  String get scanCameraUnsupported =>
      'Pemindaian kamera tidak didukung di perangkat ini. Masukkan ID Rekam Medis secara manual di bawah.';

  @override
  String get scanCameraFailed =>
      'Kamera gagal dijalankan. Coba lagi atau masukkan ID Rekam Medis secara manual di bawah.';

  @override
  String get scanRecentChildrenLoadError => 'Gagal memuat daftar anak terbaru';

  @override
  String get scanNotFoundTitle => 'Data Anak Tidak Ditemukan';

  @override
  String get scanNotFoundPrefix =>
      'Tidak ada anak yang cocok dengan ID Rekam Medis ';

  @override
  String get scanRecordWalkInVisit => 'Catat Kunjungan Luar Wilayah';

  @override
  String scanBloodType(String bloodType) {
    return 'Gol. Darah $bloodType';
  }

  @override
  String get scanStatusOffline => 'Status tersedia saat daring';

  @override
  String get scanDisabilitySpecialCare => 'Disabilitas / Perawatan Khusus';

  @override
  String get scanImmunizationSeries => 'Rangkaian Imunisasi';

  @override
  String get scanDueTodayPrefix => 'Jadwal hari ini: ';

  @override
  String get scanLatestGrowth => 'Pertumbuhan Terbaru';

  @override
  String scanHeadCircShort(String value) {
    return 'LK $value cm';
  }

  @override
  String get scanRecentVisits => 'Kunjungan Terbaru';

  @override
  String get scanZeroFacilityNotice =>
      'Catat Kunjungan dinonaktifkan karena akun Anda belum memiliki fasilitas yang ditugaskan.';

  @override
  String get scanOpenFullRecord => 'Buka Catatan Lengkap';

  @override
  String get visitNewTitle => 'Catat Kunjungan Klinis';

  @override
  String get visitEditDraftTitle => 'Ubah Draf Kunjungan';

  @override
  String get visitWalkInLuarTitle => 'Kunjungan Luar Wilayah';

  @override
  String visitWalkInLuarMessage(String mrid) {
    return 'Mencatat kunjungan luar wilayah luring untuk ID Rekam Medis $mrid.';
  }

  @override
  String get visitSubmissionFailedTitle => 'Pengiriman Gagal';

  @override
  String get visitUpdateFailedTitle => 'Pembaruan Gagal';

  @override
  String get visitEditLoadErrorTitle => 'Gagal memuat detail kunjungan';

  @override
  String get visitCommittedLockedTitle => 'Kunjungan Final Terkunci';

  @override
  String get visitCommittedLockedBody =>
      'Kunjungan yang sudah difinalisasi terkunci secara permanen dan tidak dapat diubah.';

  @override
  String get visitReturnToChildDetails => 'Kembali ke Detail Anak';

  @override
  String get visitDuplicateDoseError =>
      'Dosis duplikat terdeteksi! Tidak dapat mencatat vaksin dan nomor dosis yang sama dua kali.';

  @override
  String get visitSavedToOutboxToast =>
      'Kunjungan disimpan ke Antrean Sinkronisasi.';

  @override
  String get visitCommittedSuccessToast =>
      'Kunjungan klinis berhasil difinalisasi.';

  @override
  String get visitDraftSavedToast => 'Draf kunjungan disimpan.';

  @override
  String get visitDraftUpdatedToast => 'Perubahan draf disimpan.';

  @override
  String get visitGenericSavedToOutboxToast =>
      'Disimpan ke Antrean Sinkronisasi.';

  @override
  String visitPatientMeta(String age, String sex, String mrid) {
    return '$age · $sex · No. RM $mrid';
  }

  @override
  String get visitFacilitySectionTitle => 'Fasilitas Kunjungan';

  @override
  String get visitFacilityReadonlyLabel => 'Fasilitas';

  @override
  String get visitFacilityLabel => 'Fasilitas Kesehatan *';

  @override
  String get visitFacilityHint => 'Pilih fasilitas';

  @override
  String get visitFacilityRequired => 'Silakan pilih fasilitas';

  @override
  String get visitDateVitalsSectionTitle => 'Tanggal Kunjungan & Tanda Vital';

  @override
  String get visitDateLabel => 'Tanggal Kunjungan *';

  @override
  String get visitTempLabel => 'Suhu (°C, Opsional)';

  @override
  String get visitTempHint => 'mis. 36.8';

  @override
  String get visitInvalidNumber => 'Angka tidak valid';

  @override
  String get visitTempRangeError => '30.0 - 45.0 °C';

  @override
  String get visitDateEstimatedLabel =>
      'Tanggal kunjungan diperkirakan / perkiraan';

  @override
  String get visitImmunizationsTitle => 'Imunisasi';

  @override
  String visitSelectedCount(int count) {
    return '$count dipilih';
  }

  @override
  String get visitImmunizationsSubtitle =>
      'Ketuk dosis yang jatuh tempo untuk menandai pemberian hari ini. Tambahkan nomor lot hanya jika diperlukan.';

  @override
  String get visitRecommendedLoadError =>
      'Gagal mengevaluasi dosis yang direkomendasikan untuk tanggal ini.';

  @override
  String get visitRecommendedEmpty =>
      'Tidak ada dosis terjadwal yang jatuh tempo atau terlambat pada tanggal kunjungan ini.';

  @override
  String get visitExtraDosesTitle => 'Dosis Tambahan / Di Luar Jadwal';

  @override
  String get visitAddOtherVaccine => 'Tambah Vaksin Lainnya';

  @override
  String get visitUnknownVaccine => 'Vaksin Tidak Diketahui';

  @override
  String visitVaccineDoseTitle(String vaccineName, int doseNumber) {
    return '$vaccineName · Dosis $doseNumber';
  }

  @override
  String visitScheduledAtAge(int months) {
    return 'Dijadwalkan pada usia $months bln';
  }

  @override
  String get visitDoseDueBadge => 'Jatuh Tempo';

  @override
  String get visitLotBatchShortLabel => 'No. Lot / Batch (Opsional)';

  @override
  String get visitLotBatchFullLabel => 'Nomor Lot / Batch (Opsional)';

  @override
  String get visitVaccineLabel => 'Vaksin';

  @override
  String get visitVaccineRequiredLabel => 'Vaksin *';

  @override
  String get visitVaccineHint => 'Pilih vaksin';

  @override
  String get visitVaccineRequiredError => 'Pilih vaksin';

  @override
  String get visitSelectDoseNumber => 'Pilih Dosis #';

  @override
  String get visitDoseNumberRequiredLabel => 'Dosis # *';

  @override
  String get visitAddDoseButton => 'Tambah Dosis';

  @override
  String get visitRemoveDoseTooltip => 'Hapus Dosis';

  @override
  String get visitRecommendedSectionTitle =>
      'Dosis yang Direkomendasikan (per tanggal kunjungan)';

  @override
  String get visitRecommendedSectionSubtitle =>
      'Ketuk chip dosis di bawah untuk menambahkan atau menghapus dari catatan pemberian.';

  @override
  String get visitAdministeredTitle => 'Imunisasi yang Diberikan';

  @override
  String get visitAdministeredEmpty =>
      'Belum ada imunisasi ditambahkan untuk kunjungan ini.';

  @override
  String get visitGrowthSectionTitle => 'Pengukuran Pertumbuhan';

  @override
  String get visitGrowthSectionSubtitle =>
      'Catat parameter pertumbuhan fisik (berat badan, tinggi badan, dan lingkar kepala).';

  @override
  String get visitWeightLabel => 'Berat (kg) *';

  @override
  String get visitWeightHint => 'mis. 5.4';

  @override
  String get visitWeightRequired => 'Berat wajib diisi';

  @override
  String get visitHeightLabel => 'Tinggi (cm) *';

  @override
  String get visitHeightHint => 'mis. 62.0';

  @override
  String get visitHeightRequired => 'Tinggi wajib diisi';

  @override
  String get visitHeadCircLabel => 'Lingkar Kepala (cm, Opsional)';

  @override
  String get visitHeadCircHint => 'mis. 39.5';

  @override
  String get visitKipiSectionTitle => 'Laporan KIPI (Kejadian Ikutan)';

  @override
  String get visitKipiSectionSubtitle =>
      'Laporkan reaksi simpang terhadap dosis vaksin yang diberikan sebelumnya.';

  @override
  String get visitKipiPriorLoadError =>
      'Gagal memuat riwayat imunisasi sebelumnya';

  @override
  String get visitKipiNoPriorDoses =>
      'Tidak ada riwayat imunisasi sebelumnya untuk anak ini untuk ditautkan ke laporan KIPI.';

  @override
  String get visitKipiReportedEvents => 'Kejadian Dilaporkan';

  @override
  String get visitKipiAddEvent => 'Tambah Kejadian Ikutan';

  @override
  String get visitKipiEmptyRows =>
      'Ketuk \"Tambah Kejadian Ikutan\" untuk menautkan reaksi ke dosis sebelumnya.';

  @override
  String get visitKipiPriorDoseLabel => 'Dosis Sebelumnya *';

  @override
  String get visitKipiPriorDoseHint => 'Pilih dosis sebelumnya';

  @override
  String get visitKipiRemoveEventTooltip => 'Hapus Kejadian';

  @override
  String get visitKipiReactionTypeLabel => 'Jenis Reaksi *';

  @override
  String get visitKipiReactionTypeHint => 'Pilih jenis reaksi';

  @override
  String get visitKipiNotesLabel => 'Catatan Klinis (Opsional)';

  @override
  String get visitKipiNotesHint =>
      'Jelaskan awitan, gejala, atau tindakan yang dilakukan...';

  @override
  String get visitSaveAndCommitButton => 'Simpan & Finalisasi Kunjungan';

  @override
  String get visitSaveAsDraftButton => 'Simpan sebagai Draf';

  @override
  String get commonBack => 'Kembali';

  @override
  String get commonUnknown => 'Tidak Diketahui';

  @override
  String get shellVisitAlreadyCommittedDesc =>
      'Kunjungan sudah difinalisasi di server. Perubahan draf lokal dibuang karena kunjungan yang sudah difinalisasi tidak dapat diubah.';

  @override
  String get syncConflictsTitle => 'Sinkronisasi & Konflik';

  @override
  String get syncConflictsRetryNow => 'Coba Lagi';

  @override
  String get syncConflictsSyncing => 'Menyinkronkan…';

  @override
  String get syncConflictsLoading => 'Memuat antrean sinkronisasi…';

  @override
  String get syncConflictsLoadErrorTitle =>
      'Tidak dapat memuat antrean sinkronisasi';

  @override
  String get syncConflictsAllSyncedTitle => 'Semua Tersinkronisasi';

  @override
  String get syncConflictsAllSyncedSubtitle =>
      'Tidak ada operasi tertunda atau konflik sinkronisasi dalam antrean.';

  @override
  String syncConflictsCountPending(int count) {
    return '$count Menunggu';
  }

  @override
  String syncConflictsCountSyncing(int count) {
    return '$count Menyinkronkan';
  }

  @override
  String syncConflictsCountDependency(int count) {
    return '$count Menunggu Ketergantungan';
  }

  @override
  String syncConflictsCountConflict(int count) {
    return '$count Konflik';
  }

  @override
  String get syncOutboxStatusSyncing => 'Menyinkronkan';

  @override
  String get syncOutboxStatusDependency => 'Menunggu Ketergantungan';

  @override
  String get syncOutboxStatusConflict => 'Konflik';

  @override
  String get syncOutboxStatusPending => 'Menunggu';

  @override
  String syncOutboxOpRegisterChild(String name) {
    return 'Daftarkan Anak · $name';
  }

  @override
  String syncOutboxOpUpdateChild(String name) {
    return 'Perbarui Anak · $name';
  }

  @override
  String get syncOutboxOpNewVisit => 'Kunjungan Baru';

  @override
  String get syncOutboxOpUpdateVisit => 'Perbarui Kunjungan';

  @override
  String get syncOutboxOpCommitVisit => 'Finalisasi Kunjungan';

  @override
  String get syncOutboxUnnamedChild => 'Tanpa Nama';

  @override
  String syncOutboxNikSubtitle(String nik) {
    return 'NIK: $nik';
  }

  @override
  String syncOutboxDateSubtitle(String date) {
    return 'Tanggal: $date';
  }

  @override
  String syncOutboxOpMeta(String opId, int seq) {
    return 'Op $opId · urutan #$seq';
  }

  @override
  String get syncOutboxDiscardLocalChange => 'Buang Perubahan Lokal';

  @override
  String get syncOutboxResolveConflict => 'Selesaikan Konflik';

  @override
  String get syncOutboxDiscardDialogTitle => 'Buang perubahan lokal ini?';

  @override
  String get syncOutboxDiscardDialogBody =>
      'Operasi luring yang antre ini akan dihapus permanen dan tidak akan disinkronkan ke server.';

  @override
  String get syncOutboxDiscardConfirm => 'Buang';

  @override
  String get syncOutboxDiscardSuccessToast => 'Perubahan lokal dibuang.';

  @override
  String get syncErrorVersionConflict =>
      'Data ini telah diperbarui di server. Tinjau perbedaan dan pilih nilai yang ingin dipertahankan.';

  @override
  String get syncErrorDuplicateChildNik =>
      'Anak dengan NIK ini sudah terdaftar di server. Tautkan ke data yang ada atau perbarui NIK.';

  @override
  String get syncErrorDuplicateGuardianNik =>
      'Wali dengan NIK ini sudah terdaftar di server. Tautkan ke profil yang ada atau perbarui NIK.';

  @override
  String get syncErrorDuplicateDose =>
      'Dosis vaksin yang sama sudah tercatat di server. Hapus dosis duplikat atau timpa secara klinis.';

  @override
  String get syncErrorVisitAlreadyCommitted =>
      'Kunjungan ini sudah difinalisasi di server.';

  @override
  String get syncErrorUpstreamFailed =>
      'Menunggu operasi sebelumnya berhasil sebelum perubahan ini dapat disinkronkan.';

  @override
  String get syncErrorGeneric =>
      'Operasi ini tidak dapat disinkronkan. Tinjau atau buang perubahan lokal.';

  @override
  String get syncVersionConflictTitle => 'Selesaikan Konflik Versi';

  @override
  String syncVersionConflictSubtitle(int serverVersion, int baseVersion) {
    return 'Versi server $serverVersion lebih baru dari suntingan luring Anda (dasar v$baseVersion). Pilih nilai yang dipertahankan lalu kirim ulang.';
  }

  @override
  String get syncVersionConflictServerVisitState => 'Status Kunjungan Server';

  @override
  String get syncVersionConflictKeepMine => 'Pertahankan Milik Saya';

  @override
  String get syncVersionConflictKeepServer => 'Pertahankan Server';

  @override
  String get syncVersionConflictServerLabel => 'Server';

  @override
  String get syncVersionConflictMineLabel => 'Milik Saya';

  @override
  String get syncVersionConflictMergedHint => 'Nilai gabungan';

  @override
  String get syncVersionConflictDiscardLocal => 'Buang Suntingan Lokal';

  @override
  String get syncVersionConflictResubmitting => 'Mengirim ulang…';

  @override
  String get syncVersionConflictKeepMineRetryCommit =>
      'Pertahankan Milik Saya & Coba Finalisasi';

  @override
  String get syncVersionConflictSaveAndResubmit => 'Simpan & Kirim Ulang';

  @override
  String get syncDuplicateChildNikTitle => 'NIK Anak Duplikat';

  @override
  String get syncDuplicateChildNikSubtitle =>
      'Anak dengan NIK ini sudah terdaftar di server. Tautkan ke anak yang ada atau perbaiki NIK.';

  @override
  String get syncDuplicateChildExistingTitle => 'Data Anak di Server';

  @override
  String get syncUnknownChild => 'Anak Tidak Diketahui';

  @override
  String get syncDuplicateChildConfirmCheckbox =>
      'Saya mengonfirmasi ini anak yang sama dan ingin menautkan kunjungan antrean ke data yang ada';

  @override
  String get syncDuplicateChildLinkButton => 'Tautkan ke Anak yang Ada';

  @override
  String get syncDuplicateChildOrEditNik => 'Atau Ubah NIK Anak';

  @override
  String get syncDuplicateChildNikHint => 'NIK 16 digit';

  @override
  String get syncDuplicateChildEditNikButton => 'Ubah NIK & Kirim Ulang';

  @override
  String get syncDuplicateGuardianNikTitle => 'NIK Wali Duplikat';

  @override
  String get syncDuplicateGuardianNikSubtitle =>
      'Profil wali dengan NIK ini sudah terdaftar. Tautkan wali yang ada atau perbaiki NIK.';

  @override
  String get syncDuplicateGuardianExistingTitle => 'Profil Wali di Server';

  @override
  String get syncDuplicateGuardianLinkButton => 'Tautkan Wali yang Ada';

  @override
  String get syncDuplicateGuardianOrEditNik => 'Atau Perbaiki NIK Wali';

  @override
  String get syncDuplicateGuardianNikHint => 'NIK wali 16 digit';

  @override
  String get syncDuplicateGuardianEditNikButton => 'Perbarui NIK & Kirim Ulang';

  @override
  String get syncDuplicateDoseTitle => 'Dosis Imunisasi Duplikat';

  @override
  String get syncDuplicateDoseSubtitle =>
      'Server sudah mencatat dosis yang sama. Hapus dosis duplikat atau konfirmasi penimpaan klinis yang disengaja.';

  @override
  String get syncDuplicateDoseExistingTitle => 'Catatan Imunisasi yang Ada';

  @override
  String syncDuplicateDoseValue(String doseNumber) {
    return 'Dosis $doseNumber';
  }

  @override
  String get syncDuplicateDoseRemoveButton => 'Hapus Dosis Duplikat';

  @override
  String get syncDuplicateDoseOverrideButton => 'Timpa & Kirim Ulang';

  @override
  String get syncNikDigitsError => 'NIK harus tepat 16 digit.';

  @override
  String get syncFieldName => 'Nama';

  @override
  String get syncFieldFullName => 'Nama Lengkap';

  @override
  String get syncFieldNik => 'NIK';

  @override
  String get syncFieldMrn => 'No. Rekam Medis';

  @override
  String get syncFieldPlaceOfBirth => 'Tempat Lahir';

  @override
  String get syncFieldDateOfBirth => 'Tanggal Lahir';

  @override
  String get syncFieldSex => 'Jenis Kelamin';

  @override
  String get syncFieldBloodType => 'Golongan Darah';

  @override
  String get syncFieldDisability => 'Disabilitas';

  @override
  String get syncFieldContraindicationNotes => 'Catatan Kontraindikasi';

  @override
  String get syncFieldWilayah => 'Wilayah';

  @override
  String get syncFieldWilayahId => 'ID Wilayah';

  @override
  String get syncFieldVisitDate => 'Tanggal Kunjungan';

  @override
  String get syncFieldTemperature => 'Suhu (°C)';

  @override
  String get syncFieldDateEstimated => 'Tanggal Perkiraan';

  @override
  String get syncFieldStatus => 'Status';

  @override
  String get syncFieldVersion => 'Versi';

  @override
  String get syncFieldPhone => 'Telepon';

  @override
  String get syncFieldAddress => 'Alamat';

  @override
  String get syncFieldVaccine => 'Vaksin';

  @override
  String get syncFieldDose => 'Dosis';

  @override
  String get syncFieldDate => 'Tanggal';

  @override
  String get syncFieldFacility => 'Fasilitas';

  @override
  String get syncFieldVisitStatus => 'Status Kunjungan';

  @override
  String growthDaysSincePrev(int days) {
    return '+${days}h';
  }

  @override
  String get growthWeightShort => 'BB: ';

  @override
  String get growthHeightShort => 'TB: ';

  @override
  String get growthHeadCircShort => 'LK: ';

  @override
  String get visitLotBatchHint => 'cth. LOT-2024-X1';

  @override
  String get visitLotBatchShortHint => 'cth. OPV-26B4';

  @override
  String get visitLotBatchAltHint => 'cth. LOT-2026-A1';

  @override
  String get authShowPassword => 'Tampilkan kata sandi';

  @override
  String get authHidePassword => 'Sembunyikan kata sandi';

  @override
  String get wilayahNotFoundError => 'Wilayah tidak ditemukan';

  @override
  String get childContraindicationEmpty => 'Belum ada catatan kontraindikasi.';

  @override
  String immunizationDosesCompleted(int administered, int total) {
    return '$administered / $total dosis selesai';
  }

  @override
  String get immunizationRecommendedAgeLabel => 'Usia rekomendasi:';

  @override
  String immunizationMonthsCount(int count) {
    return '$count bulan';
  }

  @override
  String get immunizationExpectedScheduleLabel => 'Jadwal yang diharapkan:';

  @override
  String get immunizationAdministeredDateLabel => 'Tanggal diberikan:';

  @override
  String get immunizationDayStatusLabel => 'Status hari:';

  @override
  String immunizationDaysLate(int days) {
    return 'Terlambat $days hari';
  }

  @override
  String immunizationDaysLeft(int days) {
    return '$days hari lagi';
  }

  @override
  String get immunizationAlreadyDue => 'Sudah jatuh tempo';

  @override
  String immunizationGivenOn(String date) {
    return 'Diberikan pada $date';
  }

  @override
  String visitCommittedBy(String name) {
    return 'Dikunci oleh $name';
  }

  @override
  String visitLotBadge(String lotBatch) {
    return 'Lot: $lotBatch';
  }

  @override
  String get visitNoLot => 'Tanpa lot';

  @override
  String visitKipiFromImmunization(String vaccine, int dose) {
    return 'Dari $vaccine (Dosis $dose)';
  }

  @override
  String get guardiansNikLabel => 'NIK';

  @override
  String get guardiansPhoneLabel => 'Telepon';

  @override
  String get guardiansAddressLabel => 'Alamat';

  @override
  String get editChildOpenExistingShort => 'Buka Data yang Ada';

  @override
  String get kmsQrLoadError => 'Gagal memuat kode QR.';

  @override
  String get kmsBarcodeLoadError => 'Gagal memuat barcode.';

  @override
  String get kmsCodeFallbackHint =>
      'Gunakan ID Rekam Medis di atas jika kode tidak dapat dipindai.';

  @override
  String kmsCopyMridSemantics(String mrid) {
    return 'Salin ID Rekam Medis $mrid';
  }

  @override
  String get kmsCopyFailed => 'Gagal menyalin ID Rekam Medis.';

  @override
  String get scanOfflineNotFoundTitle => 'Tidak Tersedia Offline';

  @override
  String get scanOfflineNotFoundPrefix =>
      'Tidak ada data tersimpan di perangkat ini untuk ';

  @override
  String get scanOfflineNotFoundHint =>
      'Hubungkan kembali dan coba lagi untuk memeriksa registri pusat, atau catat kunjungan langsung.';

  @override
  String scanDosesRecorded(int count) {
    return '$count dosis tercatat';
  }

  @override
  String scanSeriesProgress(int completed, int total, int pct) {
    return '$completed/$total seri ($pct%)';
  }

  @override
  String scanDosesProgress(int completed, int total, int pct) {
    return '$completed/$total dosis ($pct%)';
  }

  @override
  String get scanPhoneCopyFailed => 'Gagal menyalin nomor telepon.';

  @override
  String get commonRefresh => 'Muat Ulang';

  @override
  String get schedulesStaffUnassigned => 'Belum ditugaskan';

  @override
  String get schedulesDateUnavailable => 'Tanggal tidak tersedia';

  @override
  String get scheduleStatusUnknown => 'Tidak diketahui';

  @override
  String get schedulesPreviousPage => 'Halaman Sebelumnya';

  @override
  String get syncConflictsOfflineNotice =>
      'Anda sedang offline. Sambungkan kembali untuk mencoba ulang antrean.';

  @override
  String get syncConflictsPausedNotice =>
      'Sinkronisasi dijeda sampai Anda masuk kembali.';

  @override
  String syncOutboxDiscardChildImpact(String childName, int visitCount) {
    String _temp0 = intl.Intl.pluralLogic(
      visitCount,
      locale: localeName,
      other: '$visitCount kunjungan lokal dalam antrean',
      one: '1 kunjungan lokal dalam antrean',
      zero: 'tidak ada kunjungan lokal',
    );
    return 'Membuang pendaftaran $childName juga akan menghapus permanen $_temp0 yang terhubung ke anak ini.';
  }

  @override
  String get syncDuplicateDoseSelectTitle => 'Imunisasi pada Kunjungan Antrean';

  @override
  String get syncDuplicateDoseAmbiguousWarning =>
      'Tidak ditemukan kecocokan persis antara dosis antrean dan data server. Pilih dosis tertentu yang akan dihapus atau ditimpa.';

  @override
  String syncDuplicateDoseKipiWarning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count laporan KIPI terkait juga akan dihapus.',
      one: '1 laporan KIPI terkait juga akan dihapus.',
    );
    return '$_temp0';
  }

  @override
  String get syncDuplicateDoseConfirmTitle =>
      'Konfirmasi penghapusan imunisasi';

  @override
  String syncDuplicateDoseConfirmBody(int doseCount, int kipiCount) {
    String _temp0 = intl.Intl.pluralLogic(
      kipiCount,
      locale: localeName,
      other:
          'Hapus $doseCount dosis imunisasi yang dipilih dan $kipiCount laporan KIPI terkait dari kunjungan antrean ini?',
      zero:
          'Hapus $doseCount dosis imunisasi yang dipilih dari kunjungan antrean ini?',
    );
    return '$_temp0';
  }

  @override
  String syncVersionConflictNestedNotice(String summary) {
    return 'Gunakan Server hanya memperbarui kolom utama di atas. Data kunjungan lokal bersarang ($summary) akan tetap dikirim kecuali Anda membuang perubahan lokal ini.';
  }

  @override
  String syncVersionConflictNestedImmunizations(
    int localCount,
    int serverCount,
  ) {
    return '$localCount imunisasi lokal vs $serverCount server';
  }

  @override
  String get syncVersionConflictNestedGrowth => 'pengukuran tumbuh kembang';

  @override
  String syncVersionConflictNestedKipi(int localCount, int serverCount) {
    return '$localCount laporan KIPI lokal vs $serverCount server';
  }

  @override
  String get profileSignOutSyncing => 'Menyinkronkan perubahan tertunda…';

  @override
  String get profileSignOutSyncSuccess =>
      'Perubahan tertunda berhasil disinkronkan.';

  @override
  String get profileSignOutSyncFailed =>
      'Tidak dapat menyinkronkan semua perubahan. Selesaikan item tertunda atau coba lagi.';

  @override
  String get dbRecoveryTitle => 'Basis Data Lokal Tidak Dapat Dibuka';

  @override
  String get dbRecoveryBody =>
      'Basis data lokal terenkripsi tidak dapat dibuka. Catatan klinis yang belum tersinkron mungkin masih tersimpan di perangkat ini. Coba lagi terlebih dahulu sebelum mereset data lokal.';

  @override
  String get dbRecoveryResetButton => 'Reset Data Lokal';

  @override
  String get dbRecoveryRetryFailed =>
      'Basis data lokal masih belum dapat dibuka. Silakan coba lagi atau reset data lokal.';

  @override
  String get dbRecoveryConfirmTitle => 'Reset Data Lokal?';

  @override
  String get dbRecoveryConfirmBody =>
      'Tindakan ini akan menghapus permanen basis data lokal terenkripsi dan semua catatan Sync Outbox yang belum tersinkron di perangkat ini, lalu menyinkronkan ulang dari server.';

  @override
  String get dbRecoveryConfirmAction => 'Reset & Sinkron Ulang';

  @override
  String get dbRecoveryResetFailed =>
      'Tidak dapat mereset basis data lokal. Silakan coba lagi.';

  @override
  String get shellDbResetNoticeTitle => 'Data lokal telah direset';

  @override
  String get shellDbResetNoticeBody =>
      'Ruang kerja Anda sedang dibangun ulang dari server. Perubahan yang sebelumnya belum tersinkron telah dihapus.';

  @override
  String connectivitySyncIncomplete(int count) {
    return 'Sinkronisasi belum selesai — $count perubahan masih tertunda';
  }

  @override
  String get syncOutboxRetryItem => 'Coba Lagi';
}
