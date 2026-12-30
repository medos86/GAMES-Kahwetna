import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/profile_store.dart';
import 'package:kahwetne/features/friends/friends_tab.dart';
import 'package:kahwetne/features/settings/profile_section.dart';
import 'package:material_ui/material_ui.dart' as mu;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('deux amis homonymes se distinguent par leur tag', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendsTab(
            friends: Stream.value(const ['a', 'b']),
            onRemove: null,
            nameOf: (_) async => 'Sami',
            tagOf: (uid) async => uid == 'a' ? '4827' : '1093',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Sami'), findsNWidgets(2));
    expect(find.text('#4827'), findsOneWidget);
    expect(find.text('#1093'), findsOneWidget);
  });

  testWidgets('le profil affiche le tag sous le pseudo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await saveProfile(const PlayerProfile(name: 'Sami', avatarId: 'x'));
    await tester.pumpWidget(
      mu.MaterialApp(
        home: mu.Scaffold(body: ProfileSection(loadTag: (_) async => '4827')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('#4827'), findsOneWidget);
  });
}
