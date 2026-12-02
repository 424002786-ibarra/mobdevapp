// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ebookconnect_week14/main.dart' as app;
import 'package:ebookconnect_week14/screens/bookshelf_screen.dart';
import 'package:ebookconnect_week14/screens/login_screen.dart';
import 'package:ebookconnect_week14/screens/register_screen.dart';
import 'package:ebookconnect_week14/screens/splash_screen.dart';
import 'package:ebookconnect_week14/screens/welcome_screen.dart';

void main() {
  testWidgets('application starts on the splash screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const app.EbookConnectApp());

    expect(find.text('Connect,Share,Discover'), findsOneWidget);
  });

  testWidgets('bookshelf offers EPUB import when empty', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: BookshelfScreen()));

    expect(find.text('Your bookshelf is empty'), findsOneWidget);
    expect(find.text('Choose EPUB file'), findsOneWidget);
  });

  testWidgets('each screen renders its main content', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));
    expect(find.text('Connect,Share,Discover'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));
    expect(find.text('WELCOME!'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text('Login to your account'), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));
    expect(find.text('Create an account'), findsOneWidget);
  });

  testWidgets('login and register links navigate between screens', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    await tester.ensureVisible(find.text('Register'));
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    expect(find.text('Create an account'), findsOneWidget);

    await tester.ensureVisible(find.text('Login'));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Login to your account'), findsOneWidget);
  });

  testWidgets('social continue buttons navigate to the login screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: WelcomeScreen()));

    for (final label in [
      'Continue with Google',
      'Continue with Github',
      'Continue with Facebook',
    ]) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();

      expect(find.text('Login to your account'), findsOneWidget);
      Navigator.of(tester.element(find.text('Login to your account'))).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('login fields accept input and expose their controls', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    final checkbox = find.byType(Checkbox);
    expect(tester.widget<Checkbox>(checkbox).value, isTrue);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(checkbox).value, isFalse);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText).at(1)).obscureText,
      isFalse,
    );

    final emailField = find.byType(TextFormField).at(0);
    await tester.enterText(emailField, 'reader@example.com');
    expect(find.text('reader@example.com'), findsOneWidget);
  });

  testWidgets('registration rejects mismatched passwords', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

    await tester.enterText(find.byType(TextFormField).at(0), 'reader');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'reader@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'password-one');
    await tester.enterText(find.byType(TextFormField).at(3), 'password-two');

    await tester.ensureVisible(find.text('CREATE ACCOUNT'));
    await tester.tap(find.text('CREATE ACCOUNT'));
    await tester.pumpAndSettle();

    expect(find.text('Passwords do not match.'), findsOneWidget);
  });

  testWidgets('valid registration shows the confirmation screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: RegisterScreen()));

    await tester.enterText(find.byType(TextFormField).at(0), 'reader');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'reader@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'password-one');
    await tester.enterText(find.byType(TextFormField).at(3), 'password-one');

    await tester.ensureVisible(find.text('CREATE ACCOUNT'));
    await tester.tap(find.text('CREATE ACCOUNT'));
    await tester.pumpAndSettle();

    expect(find.text('Registration complete!'), findsOneWidget);
    expect(find.text('Username: reader'), findsOneWidget);
    expect(find.text('Email: reader@example.com'), findsOneWidget);
    expect(
      find.textContaining('not connected to a backend yet.'),
      findsOneWidget,
    );
  });
}
