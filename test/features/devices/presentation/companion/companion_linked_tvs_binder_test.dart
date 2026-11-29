import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mi_iptv/core/persistence/memory_local_media_store.dart';
import 'package:mi_iptv/core/theme/theme.dart';
import 'package:mi_iptv/core/widgets/mi_text_field.dart';
import 'package:mi_iptv/features/auth/presentation/companion/companion_login_pairing_copy.dart';
import 'package:mi_iptv/features/devices/data/repositories/local_linked_tv_status_store.dart';
import 'package:mi_iptv/features/devices/data/repositories/memory_devices_repository.dart';
import 'package:mi_iptv/features/devices/domain/entities/linked_tv.dart';
import 'package:mi_iptv/features/devices/domain/usecases/list_linked_tvs.dart';
import 'package:mi_iptv/features/devices/domain/usecases/rename_linked_tv.dart';
import 'package:mi_iptv/features/devices/domain/usecases/select_active_tv.dart';
import 'package:mi_iptv/features/devices/presentation/companion/companion_linked_tvs_binder.dart';

void main() {
  Future<void> pumpBinder(WidgetTester tester) async {
    final store = LocalLinkedTvStatusStore(MemoryLocalMediaStore());
    final devices = MemoryDevicesRepository(const [
      LinkedTv(
        id: 'tv-1',
        name: 'Living room',
        online: true,
        isActive: false,
      ),
      LinkedTv(
        id: 'tv-2',
        name: 'Bedroom',
        online: false,
        isActive: false,
      ),
    ]);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.companionLight(),
        home: CompanionLinkedTvsBinder(
          listLinkedTvs: ListLinkedTvs(
            devices: devices,
            activeTvStore: store,
          ),
          renameLinkedTv: RenameLinkedTv(
            devices: devices,
            activeTvStore: store,
          ),
          selectActiveTv: SelectActiveTv(activeTvStore: store),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('loads TVs after sign-in and selects active', (tester) async {
    await pumpBinder(tester);

    await tester.enterText(
      find.widgetWithText(MiTextField, CompanionLoginPairingCopy.emailLabel),
      'ada@example.com',
    );
    await tester.enterText(
      find.widgetWithText(MiTextField, CompanionLoginPairingCopy.passwordLabel),
      'secret',
    );
    await tester.tap(find.text(CompanionLoginPairingCopy.logInLabel));
    await tester.pumpAndSettle();

    expect(find.text('Living room'), findsOneWidget);
    expect(find.text('Bedroom'), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);

    await tester.tap(find.text('Bedroom'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Active'), findsOneWidget);
  });

  testWidgets('rename updates the row title', (tester) async {
    await pumpBinder(tester);

    await tester.enterText(
      find.widgetWithText(MiTextField, CompanionLoginPairingCopy.emailLabel),
      'ada@example.com',
    );
    await tester.enterText(
      find.widgetWithText(MiTextField, CompanionLoginPairingCopy.passwordLabel),
      'secret',
    );
    await tester.tap(find.text(CompanionLoginPairingCopy.logInLabel));
    await tester.pumpAndSettle();

    await tester.tap(find.text(CompanionLoginPairingCopy.renameLabel).first);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(MiTextField, CompanionLoginPairingCopy.renameTitle),
      'Den',
    );
    await tester.tap(find.text(CompanionLoginPairingCopy.saveNameLabel));
    await tester.pumpAndSettle();

    expect(find.text('Den'), findsOneWidget);
    expect(find.text('Living room'), findsNothing);
  });
}
