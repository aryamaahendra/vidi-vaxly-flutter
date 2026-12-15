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
}
