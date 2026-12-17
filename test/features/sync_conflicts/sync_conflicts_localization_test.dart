import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/sync/sync_constants.dart';
import 'package:my_app/features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('SyncConflictsScreen localization (en & id)', () {
    testWidgets('renders empty state exclusively in active locale (en and id)', (
      tester,
    ) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const SyncConflictsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sinkronisasi & Konflik'), findsOneWidget);
      expect(find.text('Coba Lagi'), findsOneWidget);
      expect(find.text('Semua Tersinkronisasi'), findsOneWidget);
      expect(
        find.text(
          'Tidak ada operasi tertunda atau konflik sinkronisasi dalam antrean.',
        ),
        findsOneWidget,
      );
      expect(find.text('Sync & Conflicts'), findsNothing);
      expect(find.text('All Synced'), findsNothing);

      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('en'),
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const SyncConflictsScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sync & Conflicts'), findsOneWidget);
      expect(find.text('Retry Now'), findsOneWidget);
      expect(find.text('All Synced'), findsOneWidget);
    });

    testWidgets(
      'renders outbox counts, item labels, localized conflict explanation without leaking raw server errorMessage, and preserves clinical data in id',
      (tester) async {
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-pending-1',
                type: 'create_child',
                status: const Value('pending'),
                payloadJson: jsonEncode({
                  'fullName': 'Ayu Lestari',
                  'nik': '3201012025010001',
                }),
              ),
            );
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-syncing-1',
                type: 'create_visit',
                status: const Value('in_flight'),
                payloadJson: jsonEncode({'visitDate': '2026-12-13'}),
              ),
            );
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-dep-1',
                type: 'update_visit',
                status: const Value('dependency_failed'),
                errorCode: const Value('UPSTREAM_FAILED'),
                errorMessage: const Value('RAW_SERVER_UPSTREAM_MSG'),
                payloadJson: jsonEncode({'visitDate': '2026-12-14'}),
              ),
            );
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-conflict-1',
                type: 'update_child',
                status: const Value('conflict'),
                errorCode: const Value('VERSION_CONFLICT'),
                errorMessage: const Value('RAW_SERVER_VERSION_MSG'),
                payloadJson: jsonEncode({'fullName': 'Budi Santoso'}),
              ),
            );

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const SyncConflictsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        // Summary count badges in id
        expect(find.text('1 Menunggu'), findsOneWidget);
        expect(find.text('1 Menyinkronkan'), findsOneWidget);
        expect(find.text('1 Menunggu Ketergantungan'), findsOneWidget);
        expect(find.text('1 Konflik'), findsOneWidget);

        // Item titles & localized action
        expect(find.text('Daftarkan Anak · Ayu Lestari'), findsOneWidget);
        expect(find.text('NIK: 3201012025010001'), findsOneWidget);
        expect(find.text('Kunjungan Baru'), findsOneWidget);
        expect(find.text('Tanggal: 13 Des 2026'), findsOneWidget);
        expect(find.text('Perbarui Kunjungan'), findsOneWidget);
        expect(find.text('Perbarui Anak · Budi Santoso'), findsOneWidget);
        expect(find.text('Selesaikan Konflik'), findsOneWidget);

        // Raw server errorMessage must NEVER leak
        expect(find.text('RAW_SERVER_UPSTREAM_MSG'), findsNothing);
        expect(find.text('RAW_SERVER_VERSION_MSG'), findsNothing);

        // English strings must not appear
        expect(find.text('1 Pending'), findsNothing);
        expect(find.text('Resolve Conflict'), findsNothing);
      },
    );
  });

  group('Conflict resolution dialogs localization (id)', () {
    testWidgets('Clearing growth data uses a localized conflict label', (
      tester,
    ) async {
      await db
          .into(db.syncOutbox)
          .insert(
            SyncOutboxCompanion.insert(
              userId: 'user-1',
              operationId: 'op-clear-growth',
              type: OutboxOpType.updateVisit,
              status: const Value(OutboxStatus.conflict),
              errorCode: const Value(SyncErrorCode.versionConflict),
              payloadJson: jsonEncode({'growthMeasurement': null}),
              serverRecordJson: Value(jsonEncode({'version': 3})),
            ),
          );
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: const SyncConflictsScreen(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('resolve_conflict_op-clear-growth')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pengukuran Pertumbuhan'), findsOneWidget);
      expect(find.text('growthMeasurement'), findsNothing);
    });

    testWidgets(
      'VERSION_CONFLICT dialog renders in id and preserves clinical values',
      (tester) async {
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-ver-1',
                type: OutboxOpType.updateChild,
                status: const Value(OutboxStatus.conflict),
                errorCode: const Value(SyncErrorCode.versionConflict),
                errorMessage: const Value('RAW_VERSION_CONFLICT_MSG'),
                baseVersion: const Value(2),
                payloadJson: jsonEncode({
                  'fullName': 'Siti Aminah',
                  'contraindicationNotes': 'Alergi telur',
                  'sex': 'FEMALE',
                }),
                serverRecordJson: Value(
                  jsonEncode({
                    'version': 4,
                    'fullName': 'Siti Aminah Server',
                    'contraindicationNotes': 'Demam tinggi',
                  }),
                ),
              ),
            );

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const SyncConflictsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('resolve_conflict_op-ver-1')));
        await tester.pumpAndSettle();

        expect(find.text('Selesaikan Konflik Versi'), findsOneWidget);
        expect(
          find.text(
            'Versi server 4 lebih baru dari suntingan luring Anda (dasar v2). Pilih nilai yang dipertahankan lalu kirim ulang.',
          ),
          findsOneWidget,
        );
        expect(find.text('Pertahankan Milik Saya'), findsOneWidget);
        expect(find.text('Pertahankan Server'), findsOneWidget);
        expect(find.text('Buang Suntingan Lokal'), findsOneWidget);
        expect(find.text('Simpan & Kirim Ulang'), findsOneWidget);
        expect(find.text('Perempuan'), findsWidgets);
        expect(find.text('FEMALE'), findsNothing);
        expect(find.text('Nama Lengkap'), findsOneWidget);
        expect(find.text('Catatan Kontraindikasi'), findsOneWidget);

        // Clinical data preserved untranslated
        expect(find.text('Siti Aminah Server'), findsOneWidget);
        expect(find.text('Alergi telur'), findsWidgets);
        expect(find.text('Demam tinggi'), findsOneWidget);

        // English dialog labels must not appear
        expect(find.text('Resolve Version Conflict'), findsNothing);
        expect(find.text('Keep Mine'), findsNothing);
      },
    );

    testWidgets(
      'DUPLICATE_CHILD_NIK dialog renders in id and preserves clinical values',
      (tester) async {
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-child-1',
                type: OutboxOpType.createChild,
                status: const Value(OutboxStatus.conflict),
                errorCode: const Value(SyncErrorCode.duplicateChildNik),
                errorMessage: const Value('RAW_CHILD_DUP_MSG'),
                payloadJson: jsonEncode({
                  'fullName': 'Rina Kartika',
                  'nik': '3201012025010002',
                }),
                serverRecordJson: Value(
                  jsonEncode({
                    'fullName': 'Rina Kartika',
                    'dateOfBirth': '2025-01-10',
                    'wilayahName': 'Desa Sukamaju',
                    'nik': '3201012025010002',
                    'medicalRecordId': 'IMN-2025-0099',
                  }),
                ),
              ),
            );

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const SyncConflictsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('resolve_conflict_op-child-1')));
        await tester.pumpAndSettle();

        expect(find.text('NIK Anak Duplikat'), findsOneWidget);
        expect(find.text('Data Anak di Server'), findsOneWidget);
        expect(find.text('Tautkan ke Anak yang Ada'), findsOneWidget);
        expect(find.text('Ubah NIK & Kirim Ulang'), findsOneWidget);
        expect(find.text('Tanggal Lahir'), findsOneWidget);
        expect(find.text('No. Rekam Medis'), findsOneWidget);

        // Clinical data preserved
        expect(find.text('Rina Kartika'), findsOneWidget);
        expect(find.text('Desa Sukamaju'), findsOneWidget);
        expect(find.text('IMN-2025-0099'), findsOneWidget);

        expect(find.text('Duplicate Child NIK'), findsNothing);
      },
    );

    testWidgets(
      'DUPLICATE_GUARDIAN_NIK dialog renders in id and preserves clinical values',
      (tester) async {
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-guard-1',
                type: OutboxOpType.createChild,
                status: const Value(OutboxStatus.conflict),
                errorCode: const Value(SyncErrorCode.duplicateGuardianNik),
                errorMessage: const Value('RAW_GUARD_DUP_MSG'),
                payloadJson: jsonEncode({
                  'fullName': 'Dewi',
                  'guardian': {'nik': '3201011990010003'},
                }),
                serverRecordJson: Value(
                  jsonEncode({
                    'name': 'Ibu Sari Dewi',
                    'nik': '3201011990010003',
                    'phone': '081234567890',
                    'address': 'Jl. Melati No. 5',
                    'wilayahName': 'Kecamatan Cibinong',
                  }),
                ),
              ),
            );

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const SyncConflictsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('resolve_conflict_op-guard-1')));
        await tester.pumpAndSettle();

        expect(find.text('NIK Wali Duplikat'), findsOneWidget);
        expect(find.text('Profil Wali di Server'), findsOneWidget);
        expect(find.text('Tautkan Wali yang Ada'), findsOneWidget);
        expect(find.text('Perbarui NIK & Kirim Ulang'), findsOneWidget);
        expect(find.text('Telepon'), findsOneWidget);
        expect(find.text('Alamat'), findsOneWidget);

        // Clinical data preserved
        expect(find.text('Ibu Sari Dewi'), findsOneWidget);
        expect(find.text('Jl. Melati No. 5'), findsOneWidget);

        expect(find.text('Duplicate Guardian NIK'), findsNothing);
      },
    );

    testWidgets(
      'DUPLICATE_IMMUNIZATION_DOSE dialog renders in id and preserves vaccine name',
      (tester) async {
        await db
            .into(db.syncOutbox)
            .insert(
              SyncOutboxCompanion.insert(
                userId: 'user-1',
                operationId: 'op-dose-1',
                type: OutboxOpType.createVisit,
                status: const Value(OutboxStatus.conflict),
                errorCode: const Value(SyncErrorCode.duplicateImmunizationDose),
                errorMessage: const Value('RAW_DOSE_DUP_MSG'),
                payloadJson: jsonEncode({
                  'immunizations': [
                    {'vaccineId': 'vac-1', 'doseNumber': 1},
                  ],
                }),
                existingImmunizationsJson: Value(
                  jsonEncode([
                    {
                      'vaccineId': 'vac-1',
                      'vaccineName': 'DPT-HB-Hib 1',
                      'doseNumber': 1,
                      'visitDate': '2026-10-01',
                      'facilityName': 'Posyandu Melati',
                      'visitStatus': 'COMMITTED',
                    },
                  ]),
                ),
              ),
            );

        await tester.pumpWidget(
          ForuiTestWrapper(
            locale: const Locale('id'),
            overrides: [appDatabaseProvider.overrideWithValue(db)],
            child: const SyncConflictsScreen(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('resolve_conflict_op-dose-1')));
        await tester.pumpAndSettle();

        expect(find.text('Dosis Imunisasi Duplikat'), findsOneWidget);
        expect(find.text('Catatan Imunisasi yang Ada'), findsOneWidget);
        expect(find.text('Hapus Dosis Duplikat'), findsOneWidget);
        expect(find.text('Timpa & Kirim Ulang'), findsOneWidget);
        expect(find.text('Vaksin'), findsOneWidget);
        expect(find.text('TERCATAT'), findsOneWidget);
        expect(find.text('COMMITTED'), findsNothing);
        expect(find.text('Dosis 1'), findsOneWidget);
        expect(find.text('Fasilitas'), findsOneWidget);

        // Clinical data preserved
        expect(find.text('DPT-HB-Hib 1'), findsOneWidget);
        expect(find.text('Posyandu Melati'), findsOneWidget);

        expect(find.text('Duplicate Immunization Dose'), findsNothing);
      },
    );
  });
}
