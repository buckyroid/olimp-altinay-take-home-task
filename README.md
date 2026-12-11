# OLIMP Flutter Take-Home

A Flutter app for Android and iOS. Sign in to browse the DummyJSON catalog, search for products and open a product to see its details or delete it.

## Run the app

Use Flutter 3.47.0 or later with Dart 3.14.3 or a newer 3.x release. From the project root, install the dependencies and generate the API clients, JSON serializers and dependency registrations.

```sh
flutter pub get
dart run build_runner build
```

Start an Android emulator or iOS simulator, or connect a device. Then launch the app.

```sh
flutter run
```

Sign in with the public demo account from the [DummyJSON login documentation](https://dummyjson.com/docs/auth).

## Run the tests

After the setup steps above, run the suite from the project root.

```sh
flutter test
```

The tests use a fake HTTP adapter to control when requests succeed or fail. For example, one widget test makes a deletion fail, retries it successfully, then pulls to refresh. It checks that the product reappears after the failure and stays hidden after the successful retry.

## Design decisions

- **Session handling.** Access and refresh tokens are kept in secure storage so the user can stay signed in after restarting the app. The Retrofit services share a Dio client. When several requests receive a `401`, they wait for the same token refresh. Each request gets one retry. If the refresh fails, the app returns to sign-in.
- **Navigation and state.** AutoRoute keeps the product list BLoC alive while a detail screen is open. Going back preserves the search text, results and loaded pages. Injectable and GetIt supply the dependencies, so tests can exercise the same screens with a test HTTP client.
- **Search and pagination.** The list waits for a 250 ms pause in typing before sending a search. Changing the query immediately invalidates earlier requests, so even a response that arrives during that pause cannot replace the new results. If loading the next page fails, the current products stay visible and retry starts at the same offset.
- **Deletion.** DummyJSON simulates deletion. The app hides the product immediately and keeps its ID in memory for the current session. Pull-to-refresh fetches the list again and filters out deleted IDs. If the delete request fails, the detail screen shows an error and the product returns to its original position in the list.

## With more time

I would add an integration test on Android and iOS that reopens the app with an expired access token and a valid refresh token. It would verify that the app reads the saved session, renews the token and opens the catalog without asking the user to sign in again.

## AI assistance

I used Codex to help implement the API client and screens, draft tests and review how the app handles overlapping requests. I checked the resulting behavior with static analysis, Flutter tests and live DummyJSON requests. During review, I revised the product screens to use the same event-based BLoC pattern as the sign-in screen.
