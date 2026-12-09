# CLAUDE.md

@AGENTS.md

## Claude Code notes

- Project skills: `/new-feature` (screen + REST layer), `/new-endpoint` (add a call to an existing API).
- Before finishing a task, run `flutter analyze` and `flutter test` yourself and fix what you broke.
- Generated files are large — don't read `*.g.dart` / `*.freezed.dart` unless debugging codegen.
- Ask before: adding new packages, editing anything under `lib/core/`, changing `android/` or `ios/`.
