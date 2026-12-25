import 'package:first_cut/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('follows the app to the background and back', (tester) async {
    final container = ProviderContainer.test();
    final seenStates = <AppLifecycleState>[];
    container.listen(
      appLifecycleProvider,
      (previous, next) => seenStates.add(next),
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    expect(seenStates, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
  });
}
