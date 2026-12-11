# OLIMP Flutter Take-Home

Flutter product catalog for Android and iOS.

## Run the app

Verified with Flutter 3.50.3 and Dart 3.14.3. On a fresh checkout, generate the Retrofit clients, JSON serializers and dependency registrations before running the app or tests.

```sh
flutter pub get
dart run build_runner build
flutter run
```

## Run the tests

```sh
flutter test
```

- Two protected requests receive `401`. The test checks that only one refresh is sent and both requests retry with the new token. [Auth interceptor test](test/features/auth/auth_interceptor_test.dart)
- The user types `tab`, then `table`. The tests deliver a late success or error for `tab` and check that the current search still shows results for `table`. [Product list BLoC tests](test/features/products/product_list_bloc_test.dart)
- A delete returns `503`. The widget test checks that the detail screen shows an error and the product reappears in the list. After a successful retry, it checks that pulling to refresh keeps the product hidden. [Catalog widget test](test/features/products/product_session_test.dart)

## Design decisions

### State management

I chose event-based BLoC (`flutter_bloc`) so I can follow a user action from the event to the state the screen displays. For example, `LoginSubmitted` moves sign-in into `submitting`, then into `invalidCredentials` if the server rejects the credentials. I can test that sequence without building the form. View models handle presentation rules such as input validation and price formatting.

### API client

I kept Retrofit declarations in each feature's service so a BLoC can ask for a `ProductPage` without constructing a URL or decoding JSON. Both services use the same Dio client and authentication interceptor.

### Dependency injection

Injectable registers the shared client and session dependencies with GetIt. This lets a widget test substitute a fake HTTP client, make a request fail on demand and exercise the same BLoCs, screens and routing as the app.

### Session handling

I store the access and refresh tokens together in secure storage. On restart, the first catalog request checks the saved session and loads the first page. A connection error keeps the session available for retry.

The interceptor shares a single refresh across requests rejected for the same token and retries each request once. If the refresh fails, the app returns to sign-in. Signing out clears the tokens and cancels outstanding requests for that session.

### Catalog navigation

In AutoRoute, the signed-in catalog route owns the list BLoC. Opening a product and going back preserves the search and loaded pages. Signing out releases the list so the next user starts with a fresh catalog.

### Search

I wait for a 250 ms pause to avoid a request per keystroke. I also mark the previous query stale on each edit because its response can still arrive during that pause.

### Product deletion

I hide a product immediately by adding its ID to a set for the session. A refresh filters out those IDs. If deletion fails, removing the ID from the set restores the product in its original position.

### Pagination

I advance the offset by the number of rows the server returned. Deleting one item from a page of 20 leaves 19 visible, but the next request still uses `skip=20`. A failed page leaves the current products visible and the offset unchanged for retry.

## With more time

- I would add an Android and iOS integration test that restarts the app with an expired access token and verifies that it renews the session and opens the catalog.
- I would refine the catalog layout on narrow phones with larger text. I'd use long product names to check when the grid should switch to one column, then adjust spacing on the detail screen so the price and stock are easy to find.

## AI assistance

I made the architectural decisions. I chose a feature-first layout so each screen, its state and its API calls are easy to find together. I also decided how to split responsibilities between views, view models and BLoCs. I used Codex to help implement those decisions and draft tests. For sign-in, I asked for the screen first, reviewed the layout, then worked through validation, the BLoC and the API call in separate steps.

During review, I asked for the product list to use an explicit `BlocBuilder` so the state driving the grid is visible in the screen code. I checked the implementation with `flutter analyze` and `flutter test`, including the failure cases linked above. I also checked token expiry, refresh and simulated deletion against the live DummyJSON API.
