# Blood Link — Full Bug-Fix Prompt

You are fixing a Flutter + Firebase project at the project root. Fix EVERY bug listed below, in the order given. Do not refactor unrelated code, do not change the visual design of existing screens, do not add new features, and do not change the state-management approach (Provider). After each group of fixes run `flutter analyze` and keep it clean. Do NOT run `flutter build` or `flutter run`.

Project notes:
- Flutter, state management: `provider` package. Firebase (Auth, Firestore, Storage). Backend: `server/index.js` (Express + Gemini proxy).
- Many navigation destinations intentionally use empty callbacks (`onPressed: () {}`) — that is intentional, NOT a bug. Do not "fix" them.
- When a screen must open another screen that already exists, navigate normally; if the target does not exist, leave the callback empty.
- Keep code style consistent with the surrounding code. Prefer minimal diffs.

---

## GROUP 1 — Release-blocking / crash bugs (fix first)

### 1.1 Missing INTERNET permission in release builds
`android/app/src/main/AndroidManifest.xml` only has INTERNET in `src/debug` and `src/profile` manifests. Release APKs have no network → Firebase Auth/Firestore/Storage and the assistant proxy all fail.
Fix: add `<uses-permission android:name="android.permission.INTERNET"/>` to the MAIN `AndroidManifest.xml`.

### 1.2 Delete Account crashes on success path
`lib/screens/delete_account_screen.dart` (~lines 146-150 and 246-250): after a successful deletion both `_DeleteGoogleDialog._delete` and `_DeletePasswordDialog._delete` call `Navigator.of(context).pop()` and then use the SAME dialog `context` for `ScaffoldMessenger.of(context)` and `AppNavigator.resetTo(context, ...)`. That context is deactivated → "Looking up a deactivated widget's ancestor" crash exactly when deletion succeeds.
Fix: capture the PARENT screen's `context`/`ScaffoldMessenger`/`Navigator` BEFORE showing the dialog (pass them into the dialog or hoist the success handling into the parent), then use those after `pop()`.

### 1.3 Profile setup step 3 pops too many routes in edit mode
`lib/screens/profile_setup/profile_setup_step3_screen.dart` `_goHome` (~lines 179-191) unconditionally calls `nav.pop()` three times, assuming stack `[caller, step1, step2, step3]`. But `lib/screens/more_screen.dart` `_openMissingProfileStep` (~lines 64-71) can push `ProfileSetupStep2Screen(isEdit:true)` or `ProfileSetupStep3Screen(isEdit:true)` DIRECTLY → stack `[More, step2, step3]` or `[More, step3]`. Finishing pops the setup screens AND `MoreScreen` (and possibly the route beneath), leaving a blank navigator.
Fix: navigate home explicitly (e.g. `AppNavigator.resetTo(context, const HomeScreen())` or pop until the first route) instead of counting pops. Verify how other entry points reach step 3 and keep that flow working.

### 1.4 "Sign out & change email" traps the user
`lib/screens/verification_code.dart` `_ChangeEmailScreen` (~lines 271-278): calls `AuthSession.signOut()` then `AppNavigator.resetTo(context, const SignUpScreen())`. `SignUpScreen` becomes the root route; its only exit is "Already have an account? Login" which calls `Navigator.of(context).maybePop()` (`sign_up.dart` ~line 348) — a no-op on the root → user is trapped (only escape: kill app or sign up).
Fix: navigate to `WelcomeScreen` (or Login) as root instead of SignUp, OR make the SignUp back link navigate to Welcome/Login when it cannot pop. Pick the minimal safe fix consistent with app flow.

### 1.5 Leftover temp entry point
`lib/main_preview.dart` still exists (temporary device-check file). Delete it.

---

## GROUP 2 — Firestore security rules (`firestore.rules`)

These are real exploitable holes. Tighten rules WITHOUT breaking the legitimate client flows in `lib/services/` (pledge_service, donation_service, leaderboard_service, watch_service, notification_service, chat_service, health_log_service, user_service, auth_service). Read the rules file and the services together before editing. Prefer `get()`/`exists()` checks on related docs where needed.

### 2.1 `donors` non-owner update is fully open
~lines 131-188: any signed-in user can update `lastDonationAt`, `donationCount`, `verifiedDonor` (only constraint `lastDonationAt is timestamp`) or `ratingSum`/`ratingCount` on ANY donor doc. `donationCount`/`ratingSum` values unconstrained.
Fix: for the aggregate-stamping branches, require the writer to be the `ownerId`/`markedByUid` of a `fulfilled` request that references that donor (use `get()` on the request doc), and constrain numeric fields (non-negative ints, `donationCount` delta semantics if feasible). If full verification is impractical in rules, at minimum bind the write to a real fulfilled request owned by the caller.

### 2.2 `requests` create has no ownership/field allowlist
~lines 84-111: `allow create` only enforces string-size caps. Missing `ownerId == request.auth.uid`, status restrictions, unit-count sanity.
Fix: require `request.resource.data.ownerId == request.auth.uid`, force `status == 'open'` (or whatever the client actually sets — check `blood_request_model.dart`/`blood_data_provider.dart`), reasonable bounds on unit fields, and an allowlist of writable fields if practical.

### 2.3 `donors` create unrestricted
~lines 157-172: no `ownerId == auth.uid`, no field allowlist → users can preset `available`, `donationCount`, `verifiedDonor`, `ratingSum`.
Fix: require owner match; force aggregate fields to safe defaults on create (0/false) or omit them from client writes.

### 2.4 `leaderboard` create/update under-verified
~lines 337-412: requires only `markedByUid == auth.uid` + `uid` pledged on `requestId`; no check the request is `fulfilled` or owned by caller; update has NO field constraints → arbitrary `count`/`name`/`showOnLeaderboard` spoofing.
Fix: require the referenced request to exist, be `fulfilled`, and be owned by `markedByUid`; constrain update to only the counter field the client actually increments (check `leaderboard_service.dart` for exact fields — likely `count`/`month` via `FieldValue.increment`).

### 2.5 `notifications` create is spoofable
~lines 224-286 (notifications ~277): any signed-in user can write arbitrary `title`/`body`/`type`/`requestId` to any `userId`.
Fix: constrain fields the clients actually write (check `notification_service.dart`, `watch_service.dart`, `pledge_service.dart`, `booking_service.dart` for the exact shape), require `senderId == auth.uid` where the field exists, and size caps. If a `type` allowlist is feasible, add it.

### 2.6 `pledgedUnits` decrement abuse
~lines 40-58 (`pledgeCountUpdate`): the `-1` branch only checks `pledgedUnits == current-1` and that the caller's pledge doc does NOT exist → any user can repeatedly decrement `pledgedUnits` on any request (drives negative).
Fix: require positive proof — e.g. the caller's pledge doc previously existed can't be checked after delete, so instead require a `cancelledByUid`/marker field written atomically by the client in the same batch, OR restructure: have `cancelPledge` write a tombstone the rules can verify. Coordinate with the client fix in 3.4 — pick ONE consistent scheme and implement both sides.

### 2.7 `health_logs` update cross-user
~lines 274-275: `allow create, update` checks only `request.resource.data.userId == auth.uid`; update never checks `resource.data.userId` → attacker can update another user's log, reassign `userId` to self, then read victim's medical data.
Fix: add `resource.data.userId == request.auth.uid` to the update path (and ensure `userId` is immutable on update: `request.resource.data.userId == resource.data.userId`).

### 2.8 Additional lower-risk gaps (fix if cheap, don't break clients)
- `conversations` update (~168): participants can rewrite `participantIds` → restrict update to the fields clients actually change (check `chat_service.dart` — likely `lastMessage`, `lastMessageAt`, `blockedBy`, `unreadCount` map). Never allow `participantIds` changes on update.
- `conversations` create (~210): constrain `participantIds` to exactly 2 entries containing `auth.uid`.
- `users/{uid}` invitedCount branch (~51): only allows +1 — acceptable, but ensure it can't be combined with other fields (verify `hasOnly`).
- `blocks` create (~285): bind doc id to `{blockerId}_{blockedId}` pattern or at least validate `blockedId is string` and `blockedId != blockerId`.
- `volunteers/{id}/private` create (~453): also verify parent volunteer doc `ownerId == auth.uid` via `get()`.
- `pledge_index` create (~372): if feasible, verify a pledge doc exists for the uid+request.
- `watches` readable by all signed-in users (~384): if the client only needs own watches + `WatchService.notifyMatches` needs others' — check `watch_service.dart` first; if notifyMatches reads others' watches, keep read open but document it; otherwise restrict to owner.
- `bookings` create (~321): no duplicate/day limit — enforcement is client-side; acceptable, note it.

---

## GROUP 3 — Service-layer bugs (`lib/services/`)

### 3.1 `pledge_service.dart`
- `cancelPledge` (~209-231): deletes pledge + decrements `pledgedUnits` unconditionally → stale/double calls drive counter negative; can cancel after fulfilment. Fix: guard on request status `open`, make decrement conditional (only if pledge doc existed — it does via transaction/batch read), and coordinate the rules scheme from 2.6.
- `myPledgesIndexStream` (~37-41): `limit(100)` applied before client-side newest-first sort → newest pledges can be missing. Fix: add `orderBy('createdAt', descending: true)` + matching composite index in `firestore.indexes.json`, or fetch without pre-limit then sort (bounded reasonable size).
- `setOnMyWay` (~171-184): no open-request guard → stale callers resurrect flag after fulfilment. Fix: check request status before writing; also tighten rules update branch for pledger `onMyWay` if feasible.
- `pledge` (~117): does not check `isExpired` — see 4.4.

### 3.2 `donation_service.dart` — idempotency
- `recordDonation` (~55-65): uses `set` on deterministic doc; repeated fulfilment becomes denied update (rules `if false`) → not idempotent. Fix: use merge/set with merge or check existence first.
- `stampLastDonation` (~91-103): increments `donationCount` whenever donation doc exists, no per-request counted marker → repeated fulfilment inflates badges. Fix: track counted requests (e.g. a `countedRequests` array/field or check a marker on the donation doc) so each request counts once.

### 3.3 `leaderboard_service.dart`
- `recordDonation` (~83-96): increments monthly leaderboard on every repeated fulfilment for same `requestId`. Fix: same per-request counted marker as 3.2 (share the marker so both stay consistent).

### 3.4 `blood_data_provider.dart`
- `_maybeSendExpiryNudges` (~384-416): no in-flight guard → overlapping snapshot calls send duplicate notifications. Fix: add a `_nudgesInFlight` bool/future guard.
- Donor upserts (~800-822, 852-879): query-then-add without transaction/deterministic id → concurrent calls create duplicate donor docs. Fix: use deterministic doc id (e.g. `donors/{uid}` or `donors_{uid}`) with `set(merge:true)` if rules allow, or a transaction.
- `_donorFromDoc` (~285-289): accepts any ints in `availableDays` → feeds bug 4.5. Fix: filter to 1..7 here AND clamp in the widget.
- `updateRequest`/edit path (~766-768): always writes `'neededBy': null` explicitly and `'city': city` (null clears). `create_request.dart` (~104-107) only seeds `_city` when stored city ∈ `profileGovernorates` → legacy city value gets erased on edit save. Fix: don't write `city`/`neededBy` keys when the caller didn't change them (pass sentinel or only include changed fields).

### 3.5 `notification_service.dart`
- `markAllRead` (~203-219): puts ALL unread docs in ONE WriteBatch → >500 unread fails commit. Fix: chunk batches at 500.

### 3.6 `watch_service.dart`
- `notifyMatches` (~143-174): writes notifications directly, bypassing recipient preference checks in `NotificationService.notify`. Fix: route through `NotificationService.notify` (or replicate its preference check).
- Watches not deduplicated (~97-117): identical watches → duplicate notifications. Fix: check for existing identical watch (same userId+type+values) before add, or dedupe in notifyMatches.

### 3.7 `booking_service.dart`
- `book` (~134-151): check-then-add, no transaction/deterministic id → concurrent calls create duplicate bookings; `myBookingStream` shows only newest, hiding uncancellable duplicates. Fix: deterministic doc id per user+bank+day (or transaction) so re-book is idempotent.

### 3.8 `chat_service.dart`
- `blockUser`/`unblockUser` (~731-782): updates `blocks` doc and conversation `blockedBy` non-atomically → partial failure leaves inconsistent state. Fix: use a WriteBatch for both writes.

### 3.9 `auth_service.dart`
- `signUp` (~35-47): can return error AFTER Firebase account created (updateDisplayName/sendVerificationEmail fail) → partial account + confusing retry. Fix: treat profile-update/email-verification failures as non-fatal (log + continue) OR roll back cleanly; pick minimal safe behavior.
- Account deletion (~198-238, 387-464): deletes parent docs but NOT subcollections → orphaned `users/{uid}/donations/*`, `requests/{id}/pledges/*`, conversation/message data. Fix: delete subcollections too (recursive delete via collection-group queries or cloud function note — implement client-side collection deletes for the user's own data where rules permit).
- `persistAll` path in `user_service.dart` (~160-180, 255-271): writes every provider field including nulls → if called before `loadCurrentUser` completes it wipes `inviteCode`, `favourites`, `invitedCount`, `supplyScopeAll`. Fix: only write fields that are loaded/set (merge semantics), or guard persistAll until load completes.

### 3.10 `assistant_service.dart` + `assistant_nav_tracker.dart`
- `assistant_service.dart` (~109-113): timeout only covers `req.close()`; `utf8.decodeStream(res)` has no timeout → stalled body hangs request, UI stuck. Fix: wrap whole request+decode in the timeout.
- `_historyCap` (~54-58, 85-108): doesn't limit caller-supplied `history` → 12-turn cap ineffective. Fix: cap `history` too.
- `assistant_nav_tracker.dart` (~35-38): consecutive pushes of same screen type treated as replace → wrong underlying screen after pop. Fix: track actual route instances/arguments, not just type.

### 3.11 Misc services
- `volunteer_service.dart` (~42-59): `volunteersStream` returns full docs exposing `mobile`/`email` PII to every signed-in user; UI only needs name/role. Fix: strip PII fields in the stream mapping (don't change stored data).
- `voice_player.dart` (~91-93): `_player.play()` errors unhandled → `activeId` stuck. Fix: try/catch, clear `activeId` on error, expose error state.
- `in_app_notifier.dart` (~40-45, 101-105): reopen-banner `Timer`s untracked/uncancelled; `stop()` doesn't clear `_ctx` → banners can fire after teardown. Fix: track timers, cancel in `stop()`, null `_ctx`.
- `blood_data_provider.dart` `_ensureScheduleLoaded`-adjacent donor upserts — covered in 3.4.

---

## GROUP 4 — Screen/UI bugs

### 4.1 `lib/widgets/paged_list_view.dart` — pagination state never resets on growth
`didUpdateWidget` (~60-68, 88-97) only clamps `_visible` DOWN when `itemCount` shrinks; when list grows again `_visible` stays small and if first N items fit without scrolling, loader unreachable → items permanently hidden. Affects `blood_donor.dart` (gov/favourites pills ~151-168, `resetKey` only bumped on pull-refresh ~201/238), `blood_request_screen.dart` (group/gov/sort, `resetKey` ~309), `search_results_screen.dart` (debounced `_query` ~63-73, `resetKey` ~181).
Fix: reset `_visible` to `widget.pageSize` whenever `itemCount` identity changes (compare old vs new itemCount source) OR bump `resetKey` on every filter change at call sites. ALSO fix `_visible` initial value: `initState` hardcodes `20` while reset uses `widget.pageSize` (~line 47) → use `widget.pageSize`.

### 4.2 Expired requests still accept pledges
`BloodRequestModel.isExpired` (>7 days past `neededBy`) doesn't affect `isOpen` (`blood_request_model.dart` ~48-51, 123-135). `_DonatePledgeButton` shows "I can donate" when `isOpen` (`post_details_screen.dart` ~1357-1365); `_onICanDonate` only checks `!item.isOpen` (~207); `PledgeService.pledge` same (~117); rules only check `status=='open'`.
Fix: gate on `!item.isExpired` (and `!isPastDue` if that flag exists and is stricter) consistently in the button, `_onICanDonate`, and `PledgeService.pledge`. Rules can't check dates — service-side is the enforcement point.

### 4.3 `availableDays` RangeError crash
`lib/widgets/blood_donor_widgets.dart:427` `_availabilityLabel` does `dayKeys[d - 1]` for each value in `donor.availableDays`; Firestore data unvalidated → `0` or `8` crashes card build for every viewer. (Provider-side filter is in 3.4.)
Fix: clamp/filter `d` to `1..7` in `_availabilityLabel` (defense in depth even after provider fix).

### 4.4 Campaign pledges bypass quiz + notify + store base64 avatars
`lib/screens/campaigns_screen.dart:211-231` `_togglePledge` calls `PledgeService.pledge` directly — no `DonationQuizDialog`, no `quizAnswers`/`quizPassed`, no `NotificationService.notify` to owner. Contrast `post_details_screen.dart:195-286` `_onICanDonate` which does all three. Also `user.avatarUrl` can be `data:image/...;base64` (`user_avatar.dart:84-85`); post_details omits it deliberately (~264-266) but campaigns stores it → huge docs.
Fix: route campaign pledges through the same quiz+notify flow as post_details; drop/sanitize non-URL `avatarUrl` before storing.

### 4.5 `DonationRecord.bloodType` stores request's group, displayed as donor's
`blood_data_provider.dart:608-617` passes `bloodType: request.bloodType` to `recordDonation`; `certificate_screen.dart:103` prefers `record.bloodType` over `user.bloodGroup`; `my_donations_screen.dart` (~234-266) uses it for card meta. Compatible-but-different donation (O− donor for A+ request) prints wrong group.
Fix: store the DONOR's own blood group at fulfilment (from users/donors doc) — or if schema change is risky, relabel usage so UI doesn't present it as donor's group. Prefer storing donor group; check all readers.

### 4.6 `OptionPickerScreen` confirms hidden selection
`lib/widgets/option_picker_screen.dart` (~41-47, 56-64, 156-169): `_selected` survives search filtering; Confirm enabled and returns value not in `_visibleOptions`; `initialSelection` not in `options` silently selectable.
Fix: disable Confirm unless `_selected ∈ _visibleOptions` (or clear `_selected` on query change).

### 4.7 `_BankCard` stale booking stream on governorate change
`lib/screens/blood_banks_screen.dart` (~line 92): `late final _bookingStream = BookingService.myBookingStream(bankIdFor(widget.item))` created once per State; cards have no keys → when `_city` changes, State reused for different banks → stream targets wrong bank.
Fix: add `key: ValueKey(BookingService.bankIdFor(item))` to the card, or recompute stream in `didUpdateWidget`.

### 4.8 `CreateDonorBloodScreen._applyAvailability` ignores write failure
`lib/screens/create_donor_blood_screen.dart:85-103`: awaits `UserService.updateField` (returns `Future<bool>`) but discards result, returns only `setDonorAvailability` → if users write fails but donors write succeeds, `donateBloodEnabled` and donors doc diverge (Home's `_setDonateAvailability` rolls back both — see `home_screen.dart` ~315-349 for the correct pattern). Also `_saveSchedule` (~109-115) rewrites same fields redundantly.
Fix: check the bool; on failure don't write donors doc / roll back, mirroring home_screen pattern.

### 4.9 Chat screen issues (`lib/screens/chat_screen.dart`)
- No initial scroll-to-bottom (~1027-1133): messages render oldest→newest, nothing jumps to `maxScrollExtent`; `_scrollToEndIfNearBottom` refuses since pixels=0. Fix: after first frame/data load, `jumpTo(maxScrollExtent)` (post-frame callback).
- `_markersSub = _markersStream!.listen(...)` (~205-213) has no `onError` → Firestore listener error = unhandled async error. Fix: add `onError` handler.
- `didUpdateWidget` (~107-116, 387-408): `_blockedStreams`, `_pendingImages`, `_pendingVoices`, `_decodedMedia` not reset when conversation id changes → stale listeners + retry sends to NEW conversation. Fix: reset per-conversation state in `didUpdateWidget`.
- `_olderMessages`/`_seenMessageIds` (~93-96, 230-291) grow unboundedly → memory growth. Fix: prune `_seenMessageIds` (e.g. cap or clear when window slides) and only rescue to `_olderMessages` when needed.

### 4.10 Leaderboard rank compaction wrong
`lib/screens/leaderboard_screen.dart:105-111`: `_RankRow(rank: i+1)` ranks within opted-in `board` subset → when any donor has `showOnLeaderboard == false`, displayed ranks compacted/wrong; `_MyRankCard` uses `all.indexOf(mine)+1` (full list) → inconsistent. Fix: compute rank against the full sorted list, display only opted-in rows.

### 4.11 Assistant screens — missing mounted checks
- `lib/screens/assistant/ai_chat_screen.dart:253-265`: STT `onResult` writes `_controller.text`/`.selection` with no `mounted` check → crash if disposed while dictating. Fix: guard with `if (!mounted) return;`.
- `lib/screens/assistant/ai_chat_screen.dart:234-241`: fallback `_speech.initialize()` in `_toggleListen` passes no `onStatus`/`onError` → re-init may drop status listener, `_listening` stuck true, mic permanently disabled. Fix: pass same callbacks as `_initSpeech`.
- `lib/widgets/assistant_floating_button.dart:286-298, 302-328`: `_handleCommand` calls `t(context,…)` and `Navigator.of(context).pop()` without mounted guard → late `finalResult` after sheet dismissed throws. Fix: `if (!mounted/context.mounted) return;` guards.

### 4.12 Smaller screen fixes
- `lib/screens/post_details_screen.dart:595-637` `_postThanks`: `TextEditingController ctrl` disposed only on success path → leak on cancel/`!mounted`. Fix: dispose before every return / in finally (match `_ratePledger` ~733-735).
- `lib/screens/settings_screen.dart:110-157` `_editEmergencyContact`: `nameCtrl`/`phoneCtrl` never disposed → dispose them.
- `lib/screens/profile_details.dart:541-554`: "Chat Now" enabled on OWN profile (`viewingOther == false`) → pushes `ChatScreen(otherUserId: null, ...)` dead self-chat. Fix: disable/hide for self like the unlinked-donor guard.
- `lib/screens/profile_setup/profile_setup_step1_screen.dart:205-215`: Next enabled when `isPersonalInfoComplete && _mobileError == null`, but `_mobileError` starts null and only recomputed in `onChanged` → prefilled invalid mobile passes. Fix: validate on init/first build.
- `lib/screens/emergency_screen.dart:132-141`: `_saveEmergencyContact` ignores `updateField` false result but always shows "saved". Fix: show error on failure.
- `lib/screens/search_screen.dart:459-468` `_DonorRow`: shows `donors.first` regardless of `available == false` (unlike `blood_donor.dart` which filters). Fix: filter `d.available`.
- `lib/screens/donor_search_results_screen.dart:53`: `_query` falls back to `'B+'` when `bloodGroup` null; docs imply null = all donors. Fix: handle null as all (latent — low priority).
- `lib/screens/announcements_screen.dart:165`, `thankyou_wall_screen.dart:44`, `blocked_users_screen.dart:42`: `late final` streams + `onRetry: () {}` → stream errors can't be retried. Fix: make stream re-creatable (field reassigned in retry) like `data.retry` pattern elsewhere.
- `lib/screens/inbox_screen.dart:99-106`: pull-to-refresh is no-op (`late final` stream, `setState` doesn't resubscribe) + misleading comment. Fix: either recreate stream on refresh or fix comment/behavior.
- `lib/screens/volunteer_form_screen.dart:51-56, 152-153`: `_submit` re-entry guard via `_busy` set inside setState → fast double-tap fires two `signUp` writes. Fix: synchronous guard flag before await.
- `lib/screens/login_screen.dart:115-117`: back link `maybePop()` no-ops (Login only reached via pushReplacement/resetTo). Fix: navigate to Welcome or hide the link.
- `lib/screens/verification_code.dart:39-50` `_openMailApp`: `launchUrl` bool ignored → silent failure with no mail handler. Fix: check result, show snackbar fallback.
- `lib/widgets/bank_booking_sheet.dart:73-81`: `_book` pops then uses same `context` for `ScaffoldMessenger` → fragile deactivated-ancestor. Fix: capture messenger before pop.
- `lib/widgets/health_log_dialog.dart:45-49`: `_num` returns null for both empty and unparseable input → malformed values silently dropped. Fix: distinguish invalid (show error) from empty.
- `lib/widgets/user_avatar.dart:99-118`: image-stream listener never removed on url→null transition → minor leak. Fix: `_unwatch` when url becomes empty.
- `lib/widgets/chat_message_bubble.dart:331-335` + `voice_player.dart`: `_toggle` awaits play with no error surfacing → unhandled async error on corrupt audio. Fix: try/catch in bubble or surface player error.
- `lib/core/donor_model.dart:64-66` `isAvailableAt`: half-set window (only one bound) → always available; `from == to` → never available. Fix: define sane semantics (treat missing bound as open-ended; same-day = that day only or document).
- `lib/core/auth_session.dart:14-24,77-80`: `_restoredSession` never cleared when Firebase auth goes null externally; `restore()` never called (dead code). Fix: clear flag on auth-state-null; wire or remove dead path.
- `lib/core/app_validators.dart:21-26` `mobile()`: accepts non-digits and >11 chars (`"01abcdefghijk"` passes). Fix: require `RegExp(r'^01\d{9}$')` (verify against actual expected format used in UI hints first).
- `lib/navigation/app_navigator.dart:20-30`: `_isDuplicatePush` keys only on `screen.runtimeType` → legit pushes of same type with different args within 500ms dropped. Fix: include route arguments in key or only dedupe truly identical pushes.
- `lib/main.dart:33-36`: cold start clears `AppPrefs.loggedIn` + profile cache when `AuthService.isSignedIn` false, but Firebase session may still be restoring async → wipes legit session cache. Fix: wait for `authStateChanges` first emission / `authStateReady()` before deciding.
- `lib/providers/user_provider.dart:64-97` `updateProfileField`: unsafe `as` casts throw on mismatched runtime types (latent). Fix: type-check before cast.
- `lib/core/text_controller_sync.dart`, `lib/core/auth_form_controller.dart`: reviewed — no confirmed bugs; only touch if a listed bug requires it.

---

## GROUP 5 — Backend (`server/index.js`) + storage rules

### 5.1 `server/index.js`
- `POST /assistant/chat` (~line 70): NO authentication — anyone with URL burns owner's `GEMINI_API_KEY` quota; only per-IP 20 req/min. `trust proxy` + `req.ip` may be XFF-spoofable. Fix: add a shared-secret header check (env `ASSISTANT_API_KEY` or similar) that the Dart client sends; keep rate limit as secondary. Update `lib/core/constants/assistant_config.dart` + `assistant_service.dart` to send the header. If adding a required secret would break existing deployed clients, make it optional-but-recommended via env flag — decide minimally and document in `server/README-server.md`.
- `.env` loader (~8-10): values not unquoted/trimmed of inline comments → `GEMINI_API_KEY="abc"` keeps quotes → all upstream calls fail. Fix: strip surrounding quotes + trailing comments.
- History starting with `assistant` turn (~84-98) → Gemini rejects (first turn must be `user`) → opaque 502. Fix: drop leading non-`user` turns or merge them into the first user turn.
- Per-string size caps allow 12×4000-char history to exceed payload. Fix: cap total serialized history size.

### 5.2 `storage.rules`
- `request_reports` (~29-33): `allow read: if request.auth != null` → every signed-in user reads every medical report photo; `create` has no size/type cap. Fix: tighten read to request owner/participants where path allows (path likely `request_reports/{requestId}/...` — you CAN `get()` the request doc to check `ownerId`/participants), add content-type allowlist (image/*) and size cap (`request.resource.size < N`).

---

## GROUP 6 — Hygiene
- Delete dead duplicate `android/app/src/main/kotlin/com/example/blood_link/MainActivity.kt` (real one is `com/yourname/blood_link/`). Verify `applicationId` in `build.gradle.kts` first.
- `lib/core/constants/assistant_config.dart:7`: default `assistantBaseUrl = 'http://10.0.2.2:3000'` is emulator-only; release builds on `http://` LAN URLs blocked by cleartext policy. Add a comment documenting this; do NOT change behavior.

---

## Rules for the fix pass
1. Work group by group. After each group run `flutter analyze` — must stay clean.
2. For every rules change, re-check the corresponding client service code paths so legitimate flows still work (sign-up, pledge, fulfil, cancel, chat, notifications, health logs, watches, bookings, leaderboards, donations).
3. Where a bug needs client+rules coordination (2.6/3.1, 3.2/3.3, 5.1), implement BOTH sides consistently.
4. Do not delete/rename files except `lib/main_preview.dart` and the dead `MainActivity.kt`. Do not change visual design. Do not commit.
5. If a listed "bug" turns out to be intentional on inspection, leave it and note it in your final report instead of changing behavior.
6. Final report: per bug — FIXED / SKIPPED (why) / NEEDS-DECISION, with file+line references.
