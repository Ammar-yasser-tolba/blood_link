# Project rules (AGENTS.md)

## Project
- Flutter project. Keep the existing state management. Do not change it.
- Do not commit or push unless I explicitly ask.
- Do not delete or rename old files unless required, and tell me if you do.
- Never modify the visual design of old screens.
- Do not stop to ask me questions. If something is unclear, make the safest decision, keep going, and list it under "Missing or unclear details" in the final report. The only exception: an image-limit error (see Images).

## Decisions already made (standing rules)
- Design inconsistencies (e.g. Login says "email address" but the field is Mobile): keep the design exactly as is, only note it in the report.
- Missing assets (blood drop avatar, brand logos, unknown font): keep the placeholder or the project's default font, and list them in the report. Never invent assets.
- Placeholder lists (gender, country, city): keep the placeholders.
- Backend, API, Firebase: do NOT add unless the task explicitly asks for it.
- Unused assets (e.g. DividerTopPages.svg): keep them, do not delete.

## Build and run policy
- While working on the task (Phases 0 to 3): NEVER run `flutter build` or `flutter run`.
- During the task, the only allowed check is `flutter analyze`, once at the end of each phase.
- Build only after the ENTIRE task is complete: `flutter build apk --debug`.
- After the build: collect ALL errors, save them to docs/build_errors.md, fix ALL of them in one batch, then rebuild. Never fix one error and rebuild.
- Stop after 4 build rounds and report the remaining errors to me.
- Running the app on a device is allowed ONLY in the "Final device check" below.

## Final device check (once, only after the build passes)
- Test ONLY the screens built in this session. Do not navigate through older screens. If this session built no new screens, skip this step and tell me.
- Do NOT edit main.dart. Create a temporary file lib/main_preview.dart that uses the same providers and MaterialApp setup as main.dart and opens the new screen directly. If the screen needs user data (name, mobile...), put sample values in the provider inside main_preview.dart only.
- Run `flutter devices`. If no physical device is connected, skip this step and tell me.
- Run: `flutter run -d <device_id> -t lib/main_preview.dart`. Run it in the background, read the logs, then stop it.
- Watch the logs for about 60 seconds per screen. Collect ALL runtime errors (exceptions, RenderFlex overflow, Provider errors, missing assets) and save them to docs/runtime_errors.md.
- Fix ALL of them in one batch, run `flutter analyze`, then do ONE more device run to confirm. Maximum 2 device runs per screen.
- Take at most ONE screenshot per new screen. Compare it to the written spec in docs/specs/, NOT to the design image.
- When finished, DELETE lib/main_preview.dart. It must not remain in the project.
- Never loop. If errors remain after the second run, report them to me.

## Images
- Open each design image ONCE only, at the moment you build that screen.
- Right after opening it, write its full text spec to docs/specs/<screen_name>.md (one file per screen), then build from the spec.
- After every screen, update docs/specs/INDEX.md: screen name + one line + code file path.
- Never re-open a design image. Never take screenshots to compare with the design (the only screenshots allowed are in the Final device check).
- Max 5 images in the conversation at once.
- If you hit an image-limit error, stop and tell me. Do not retry.

## Specs memory
- If docs/specs/INDEX.md exists, read ONLY it first to know what is already built.
- Open an individual spec file only when you need that screen's details.
- Never rebuild a screen that is already listed in INDEX.md.

## Screens built out of order
- Screens are not always built in flow order. A screen may have no destination yet.
- If a button or link points to a screen that does not exist yet, leave it as an empty callback (onPressed: () {}). Do NOT ask me about it and do NOT invent a placeholder screen.
- Only connect navigation between screens that already exist (listed in docs/specs/INDEX.md).
- List every waiting button once in the final report under "Pending connections" (button name + screen it will go to later).
- When a new screen is added later, connect it to the existing screens that were waiting for it, and remove it from "Pending connections".

## Reuse and merging (clean architecture first)
- If docs/existing_inventory.md does not exist, create it first (file path + one line per reusable widget, controller, model, and style).
- If it exists, reuse it and only add new entries.
- Before creating any widget, style, constant, or controller, check docs/existing_inventory.md.
- If an old one does the same job, use it. Do not duplicate.
- If an old widget is close but missing something, extend the OLD one with an optional parameter and a safe default so old usages keep working.
- After editing any old shared widget or class, search for all its usages and make sure they still work.
- After finishing the task, look for new files that can be merged with each other or into old files.
- Merge ONLY if it keeps clean architecture. If merging mixes responsibilities or makes a file too big, leave it separate.
- Before finishing, update docs/existing_inventory.md with the new files you created.

## Files you must not read
- build/, .dart_tool/, pubspec.lock, *.g.dart, android/.gradle/

## Efficiency
- Do not cat large files fully. Read only the parts you need.
- Do not re-read files you already read in this session.
- Keep replies short. No long explanations unless I ask.

## Output
- Final report: short bullet points only.