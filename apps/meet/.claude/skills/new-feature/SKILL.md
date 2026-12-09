---
name: new-feature
description: Create a new screen/feature in this Flutter app (page, controller, optional REST layer, route, translations) following AGENTS.md. Use when the user asks for a new page, screen or feature.
---

1. Pick a snake_case name. Decide if it talks to the API.
2. Scaffold: `appgen make feature <name> --api` (or `--no-api`); a page opened per item (`/product/:id`) → add `--param id` (or `--param slug:String`) for a family controller `build(int id)`. This creates the page, controller, model, retrofit API (+ provider), the route in `lib/routes.dart` and translation keys.
3. If the user gave a sample response, replace the model: delete `data/models/<name>.dart`, then `appgen make model <Name> --json <file> --feature <name>`.
4. Adjust the retrofit endpoints in `data/<name>_api.dart` to the real API; remove unused ones and the `archive…` example if not needed.
5. Build the UI in the page using `AsyncValueView` (`lib/core/widgets/`), widgets from `lib/shared/widgets/` and theme tokens. Add every new string to ALL `lib/i18n/*.i18n.yaml`.
6. `dart run slang && dart run build_runner build -d && flutter analyze && flutter test`.
7. Report the files created and how to navigate to the page (`context.pushNamed(<Name>Page.name)`).
