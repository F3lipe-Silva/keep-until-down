import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepuntildown/repositories/gym_repository.dart';
import 'package:keepuntildown/repositories/weekly_routine_repository.dart';
import 'package:keepuntildown/screens/rotina/weekly_routine_screen.dart';
import 'package:keepuntildown/services/local_storage_service.dart';
import 'package:keepuntildown/services/storage_persistence.dart';
import 'package:keepuntildown/theme/app_theme.dart';

class _MemoryStorage implements StoragePersistence {
  String? content;

  @override
  Future<String?> read() async => content;

  @override
  Future<void> write(String data) async => content = data;
}

void main() {
  setUpAll(() async {
    await LocalStorageService().initialize(storage: _MemoryStorage());
  });

  setUp(() async {
    await LocalStorageService().switchToGuest();
    await LocalStorageService().replaceActiveData({});
    await WeeklyRoutineRepository().load();
    await GymRepository().loadAll();
  });

  testWidgets('routine opens already positioned on the current day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.darkTheme, home: const WeeklyRoutineScreen()),
    );
    await tester.pumpAndSettle();

    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    expect(scrollable.position.pixels, greaterThan(0));

    final now = DateTime.now();
    const weekdayLabels = ['DOM', 'SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SAB'];
    final todayLabel = tester.getRect(
      find.text(weekdayLabels[now.weekday % 7]),
    );
    expect(todayLabel.top, greaterThanOrEqualTo(0));
    expect(todayLabel.bottom, lessThanOrEqualTo(640));
    expect(tester.takeException(), isNull);
  });
}
