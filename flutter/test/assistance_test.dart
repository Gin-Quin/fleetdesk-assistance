import 'package:flutter/material.dart';
import 'package:flutter_hbb/mobile/pages/assistance_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget screen(Widget child) => MaterialApp(
        home: AssistanceFrame(title: 'FleetDesk Assistance', child: child),
      );

  testWidgets('Client opens with just the two modes', (tester) async {
    AssistanceMode? selected;
    await tester
        .pumpWidget(screen(ModePicker(choose: (value) => selected = value)));
    expect(find.bySubtype<FilledButton>(), findsNWidgets(2));
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Je veux partager mon écran'));
    expect(selected, AssistanceMode.view);
    await tester.tap(find.text('Je veux donner le contrôle à\u00a0distance'));
    expect(selected, AssistanceMode.control);
  });

  testWidgets(
      'Only control requires accessibility. Capture is needed each time',
      (tester) async {
    Access? requested;
    var starts = 0;
    Widget permissions(AssistanceMode mode, Set<Access> granted) =>
        screen(PermissionList(
          mode: mode,
          granted: granted,
          request: (value) => requested = value,
          start: () => starts++,
        ));
    const basic = {Access.notifications, Access.capture};
    await tester.pumpWidget(
        permissions(AssistanceMode.view, {Access.notifications, Access.input}));
    expect(find.text('Accessibilité'), findsNothing);
    expect(find.bySubtype<FilledButton>(), findsNothing);
    await tester.tap(find.text('Capture d’écran'));
    expect(requested, Access.capture);
    await tester.pumpWidget(permissions(AssistanceMode.view, basic));
    await tester.tap(find.text('Partager mon écran'));
    expect(starts, 1);
    await tester.pumpWidget(permissions(AssistanceMode.control, basic));
    expect(find.bySubtype<FilledButton>(), findsNothing);
    await tester.tap(find.text('Accessibilité'));
    expect(requested, Access.input);
    await tester.pumpWidget(
        permissions(AssistanceMode.control, {...basic, Access.input}));
    expect(find.text('Accès autorisé'), findsNWidgets(3));
    await tester.ensureVisible(find.text('Donner le contrôle à distance'));
    await tester.tap(find.text('Donner le contrôle à distance'));
    expect(starts, 2);
  });

  testWidgets('Session identifies the phone, then asks before granting control',
      (tester) async {
    bool? response;
    var stopped = false;
    Widget panel({String? technician, bool connected = false}) =>
        screen(SessionPanel(
          phoneId: '1234567890',
          mode: AssistanceMode.control,
          technician: technician,
          connected: connected,
          respond: (value) => response = value,
          stop: () => stopped = true,
        ));
    await tester.pumpWidget(panel());
    expect(find.text('1 234 567 890'), findsOneWidget);
    expect(find.text('Accepter'), findsNothing);
    await tester.pumpWidget(panel(technician: '1999000000'));
    expect(find.text('1 999 000 000'), findsOneWidget);
    expect(response, isNull);
    for (final label in ['Accepter', 'Refuser']) {
      final text = tester.widget<RichText>(find.descendant(
          of: find.text(label), matching: find.byType(RichText)));
      expect(text.text.style?.color, Colors.white, reason: label);
    }
    await tester.ensureVisible(find.text('Refuser'));
    await tester.tap(find.text('Refuser'));
    expect(response, isFalse);
    await tester.tap(find.text('Accepter'));
    expect(response, isTrue);
    await tester.pumpWidget(panel(technician: '1999000000', connected: true));
    expect(find.text('Accepter'), findsNothing);
    await tester.ensureVisible(find.text('Arrêter la session'));
    await tester.tap(find.text('Arrêter la session'));
    expect(stopped, isTrue);
  });

  testWidgets('Control submits a phone ID without grouping spaces',
      (tester) async {
    String? target;
    await tester.pumpWidget(screen(ControlForm(
        technician: '1000000000', connect: (value) => target = value)));
    await tester.enterText(find.byType(TextField), '123');
    await tester.pump();
    await tester.tap(find.text('Se connecter'));
    expect(target, isNull);
    await tester.enterText(find.byType(TextField), '1000000000');
    await tester.pump();
    await tester.tap(find.text('Se connecter'));
    expect(target, isNull);
    await tester.enterText(find.byType(TextField), '1 234 567 890');
    await tester.pump();
    await tester.tap(find.text('Se connecter'));
    expect(target, '1234567890');
  });

  testWidgets('iPhone number pad can be dismissed without starting a session',
      (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    String? target;
    await tester.pumpWidget(MaterialApp(
      home: AssistanceFrame(
        title: 'FleetDesk Assistance Control',
        child: ControlForm(
            technician: '1000000000', connect: (value) => target = value),
      ),
    ));
    await tester.enterText(find.byType(TextField), '123456789');
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.tap(find.text('FleetDesk Assistance Control'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
    expect(target, isNull);
    await tester.tap(find.text('Se connecter'));
    expect(target, '123456789');
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Control shows the technician ID while waiting for approval',
      (tester) async {
    await tester.pumpWidget(screen(assistanceDialog(
        'wait-remote-accept-nook', '', () async => '1234567890')!));
    await tester.pumpAndSettle();
    expect(find.text('En attente d’accord'), findsOneWidget);
    expect(find.text('1 234 567 890'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Permissions remain reachable on a compact phone with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var started = false;
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: AssistanceFrame(
          title: 'Contrôle à distance',
          back: () {},
          child: PermissionList(
            mode: AssistanceMode.control,
            granted: Access.values.toSet(),
            request: (_) {},
            start: () => started = true,
          ),
        ),
      ),
    ));
    final button = find.text('Donner le contrôle à distance');
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    expect(started, isTrue);
    expect(tester.takeException(), isNull);
  });
}
