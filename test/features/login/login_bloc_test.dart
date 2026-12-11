import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:olimp_2_interview/features/login/bloc/login_bloc.dart';

import 'fakes/fake_login_repository.dart';

void main() {
  const submit = LoginSubmitted(username: '  test-user  ', password: ' pass ');

  test('Submits a trimmed username and the exact password', () async {
    final calls = <(String, String)>[];
    final bloc = LoginBloc(
      FakeLoginRepository((username, password) async {
        calls.add((username, password));
      }),
    );
    addTearDown(bloc.close);
    expect(bloc.state, LoginState.restoring);
    expect(await bloc.stream.first, LoginState.signedOut);

    final states = expectLater(
      bloc.stream,
      emitsInOrder([LoginState.submitting, LoginState.signedIn]),
    );
    bloc.add(submit);
    await states;

    expect(calls, [('test-user', ' pass ')]);
  });

  test('A failed request can be retried', () async {
    var calls = 0;
    final bloc = LoginBloc(
      FakeLoginRepository((username, password) async {
        if (++calls == 1) throw Exception('Login failed');
      }),
    );
    addTearDown(bloc.close);
    expect(await bloc.stream.first, LoginState.signedOut);

    final firstAttempt = expectLater(
      bloc.stream,
      emitsInOrder([LoginState.submitting, LoginState.failure]),
    );
    bloc.add(submit);
    await firstAttempt;

    final retry = expectLater(
      bloc.stream,
      emitsInOrder([LoginState.submitting, LoginState.signedIn]),
    );
    bloc.add(submit);
    await retry;
    expect(calls, 2);
  });

  testWidgets('Ignores a second submission while the first is pending', (
    tester,
  ) async {
    final pending = Completer<void>();
    var calls = 0;
    final bloc = LoginBloc(
      FakeLoginRepository((username, password) {
        calls++;
        return pending.future;
      }),
    );
    addTearDown(bloc.close);
    await tester.pump();

    bloc.add(submit);
    await tester.pump();
    expect(bloc.state, LoginState.submitting);

    bloc.add(submit);
    await tester.pump();
    pending.complete();
    await tester.pump();

    expect(bloc.state, LoginState.signedIn);
    expect(calls, 1);
  });

  test('A storage read failure still allows a new sign-in', () async {
    final bloc = LoginBloc(
      FakeLoginRepository(
        (username, password) async {},
        onHasStoredSession: () async => throw Exception('Storage unavailable'),
      ),
    );
    addTearDown(bloc.close);
    expect(await bloc.stream.first, LoginState.failure);

    final retry = expectLater(
      bloc.stream,
      emitsInOrder([LoginState.submitting, LoginState.signedIn]),
    );
    bloc.add(submit);
    await retry;
  });

  test('Sign-out can be retried if clearing the session fails', () async {
    var attempts = 0;
    final bloc = LoginBloc(
      FakeLoginRepository(
        (username, password) async {},
        onHasStoredSession: () async => true,
        onSignOut: () async {
          if (++attempts == 1) throw Exception('Storage unavailable');
        },
      ),
    );
    addTearDown(bloc.close);
    expect(await bloc.stream.first, LoginState.signedIn);

    final failed = expectLater(
      bloc.stream,
      emitsInOrder([LoginState.signingOut, LoginState.signOutFailure]),
    );
    bloc.add(const LogoutRequested());
    await failed;

    final retried = expectLater(
      bloc.stream,
      emitsInOrder([LoginState.signingOut, LoginState.signedOut]),
    );
    bloc.add(const LogoutRequested());
    await retried;
    expect(attempts, 2);
  });

  test(
    'An expired session opens the login form and allows signing in again',
    () async {
      final bloc = LoginBloc(
        FakeLoginRepository(
          (username, password) async {},
          onHasStoredSession: () async => true,
        ),
      );
      addTearDown(bloc.close);
      expect(await bloc.stream.first, LoginState.signedIn);

      final afterExpiry = bloc.stream.first;
      bloc.add(const SessionExpired());
      expect(await afterExpiry, LoginState.signedOut);

      final signingIn = expectLater(
        bloc.stream,
        emitsInOrder([LoginState.submitting, LoginState.signedIn]),
      );
      bloc.add(submit);
      await signingIn;
    },
  );
}
