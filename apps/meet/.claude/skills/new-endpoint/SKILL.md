---
name: new-endpoint
description: Add an API call to an existing feature (retrofit method returning Result, or a hand-written Dio function). Use when the user asks to call a new endpoint.
---

1. Find the feature's `data/<name>_api.dart`. If another feature already has this endpoint, use that feature's API provider instead of adding a copy.
2. Standard REST (GET/POST/PUT/PATCH/DELETE with JSON): add ONE annotated method to the `@RestApi(callAdapter: ResultCallAdapter)` interface, returning `Future<Result<T>>`:
   `@GET('orders/{id}/') Future<Result<Order>> getById(@Path('id') int id);`
3. Non-standard (custom signing, streaming, raw bytes): add a top-level function below the interface:
   `Future<Result<T>> x(Dio dio, ...) => safeCall(() async { final r = await dio.post<Map<String, dynamic>>('path', data: ...); return T.fromJson(r.data!); });`
4. Extra headers for this endpoint: `@Headers({'X-Key': 'value'})` on the method (fixed) or a `@Header('X-Key') String key` parameter (dynamic); in a hand-written call `options: Options(headers: {...})`. The api file imports `package:dio/dio.dart' hide Headers` — keep it. Headers for every request belong in `lib/config/http_config.dart`, not here.
5. New response shape → `appgen make model <Name> --json <file> --feature <feature>`.
6. Call it from a controller: `await ref.read(xApiProvider).method(...)` → `switch` on `Ok`/`Err` (or `.getOrThrow()` inside `build()`). No try/catch; never show raw exception text.
7. `dart run build_runner build -d && flutter analyze`.
