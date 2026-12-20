import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rdrps_mobile/app/app.dart';

void main() {
  testWidgets('shows login/signup screen and allows entering demo mode',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RdrpsApp());
    await tester.pumpAndSettle();

    expect(find.text('RaastaCare'), findsOneWidget);
    expect(find.text('Log In'), findsWidgets);
    expect(find.text('Sign Up'), findsOneWidget);

    await tester.tap(find.text('Sign Up'));
    await tester.pumpAndSettle();
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.tap(find.text('Continue in Demo Mode'));
    await tester.pumpAndSettle();
    expect(find.text('Recent Issues'), findsOneWidget);
  });

  testWidgets('shows citizen home and 5-option floating nav bar',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RdrpsApp(skipAuth: true));
    await tester.pumpAndSettle();

    expect(find.text('Recent Issues'), findsOneWidget);
    expect(find.text('Report road damage'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Community'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);

    await tester.tap(find.text('Community'));
    await tester.pumpAndSettle();
    expect(find.text('Community Feed'), findsOneWidget);
    expect(find.text('Active Issues'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('My Reports'), findsOneWidget);
  });

  testWidgets('plus button opens report wizard and shows map step',
      (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RdrpsApp(skipAuth: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Where is the damage?'), findsOneWidget);
    expect(find.text('Area / sector'), findsOneWidget);
    expect(find.text('Road or street'), findsOneWidget);
    expect(find.text('Map preview'), findsOneWidget);
  });

  testWidgets('role navigation opens operations dashboards', (tester) async {
    tester.view.physicalSize = const Size(1100, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const RdrpsApp(skipAuth: true));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Admin').last);
    await tester.pumpAndSettle();
    expect(find.text('Verification queue'), findsOneWidget);
    expect(find.text('Deep pothole near bus stop'), findsOneWidget);

    await tester.tap(find.text('Planner').last);
    await tester.pumpAndSettle();
    expect(find.text('Area maintenance'), findsOneWidget);
    expect(find.text('Reports by area'), findsOneWidget);
  });
}
