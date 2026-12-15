// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Vidi-Vaxly Klinis';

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
  String get splashConnectionFailed => 'Koneksi Gagal';

  @override
  String get splashVerifyingSession => 'Memverifikasi sesi klinis...';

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
      'Autentikasi simulasi aktif.\nDefault: kader.melati@vidi-vaxly.local';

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
}
