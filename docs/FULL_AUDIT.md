# Full Project Audit — blood_link

Date: audit of the ENTIRE codebase, file-by-file (6 parallel auditors, every file read fully).
Scope: `lib/` (176 dart files, ~40k lines) + `server/` + `scripts/` + `firebase rules` + Android/Gradle config + `vercel.json`/`api/`.
Method: static read-only audit. `flutter analyze` = clean (verified after audit).
Severity: **CRITICAL** = exploitable security / data loss / crash-on-common-path · **HIGH** = feature broken or silent data corruption in normal use · **MEDIUM** = wrong behavior in edge cases / latent traps / perf-cost · **LOW** = cosmetic, dead code, fragility.

Verified FALSE positives (do not fix):
- `lib/widgets/option_tile.dart:3` import `../../../core/...` — looks wrong but Dart resolves it correctly; `flutter analyze` clean. Still worth cleaning to `../core/...` for clarity (LOW).
- Vercel rewrite dropping `/api` subpath — disproven live: `/api/assistant/chat` works.
- Gemini model names `gemini-3.7-flash`/`gemini-3.1-flash-lite` — verified working live.

---

## CRITICAL (7)

1. **firestore.rules ~291–316, 617–637** — "Verified stamp" branches on `donors`/`leaderboard` are **replayable**: they only check a backing doc exists, never that it was consumed. One fulfilled request + one donation/ rating doc → unlimited `donationCount`, `ratingSum`, `ratingCount`, leaderboard `count` increments. Fake badges/ratings/rank.
2. **firestore.rules 104–116, 468–486, 650–655** — `users/{uid}/donations`, `ratings`, `thank_yous` create never verify the donor **pledged** on the request (only leaderboard does). Combined with #3/#4 → fabricated fulfilments, 5-star ratings, thank-yous for arbitrary uids.
3. **firestore.rules 206–212** — `pledges` create doesn't forbid `pledgeId == request ownerId`; self-pledging allowed server-side (enables the farming chain above).
4. **firestore.rules 197–199, 139** — `requests` update lets owner change ANY field (`pledgedUnits`, `ownerId`, `status`); `createdAt` client-writable on create → timestamps/expiry forgeable.
5. **auth_service.dart 212–334** — Delete-account ordering: Firestore docs + owned content + avatar deleted BEFORE `user.delete()`. If `user.delete()` fails (non-recent-login), account survives with all data destroyed → zombie account, unrecoverable.
6. **chat_service.dart 503–698 + firestore.rules** — `sendMessage` passes full text (≤4000) as notification `body`, but rules cap `body` at 1000 → PERMISSION_DENIED → **silent loss of in-app notification AND push** for long messages. `senderName` >100 chars same.
7. **Double-notification / missing dedupe**: `push_service._onForegroundMessage` shows InAppBanner AND the Firestore notification write also triggers `InAppNotifier._onItems` → **two banners per push** while app is open.

## HIGH (22)

8. **sign_up.dart 83–112** — After `AuthSession.signUp` succeeds, `createUserDoc`/`applyReferral`/`loadCurrentUser` awaited with NO try/catch → Firestore failure strands user (auth account + verification email exist, no users doc, no error shown).
9. **profile_details.dart 72–78** — `UserService.getUser(ownerId).then(...)` no `catchError` → `_loadingOther` stuck true → infinite spinner, no retry.
10. **auth_service.dart 434–442** — `_deleteOwnedContent` `collectionGroup('messages').where('senderId')` is **denied by rules** (can't prove per-parent participation) → deleted users' messages persist forever; catch just logs.
11. **login_screen.dart 57–68** — `AuthSession.signIn` never checks `emailVerified` → user who abandoned sign-up can log in and bypass verification entirely.
12. **in_app_notifier.dart 32–39** — stream bound to uid captured at `start()`; fresh in-session login or account switch → banners dead/permission errors for rest of session. Needs re-subscribe on `authStateChanges`.
13. **Non-atomic counter race cluster** (all check-then-write, double-tap/concurrent → double count):
    - `donation_service.dart 62–66` `recordDonation` get→exists→set non-transactional
    - `pledge_service.dart 106–135` `pledge()` both pass `!exists` → `pledgedUnits` +2 for one pledge
    - `pledge_service.dart 184–201` `confirmArrival` checks STALE passed-in model → `collectedUnits` +1 per tap
    - `rating_service.dart 71–92` `submitRating` both see `!exists` → aggregate +2
    - `leaderboard_service.dart 70–96` `recordDonation` increment not idempotent per (donor,request)
    - `donation_service.dart 116–125` `stampLastDonation` gated only by record existence → future re-call double-increments
    - `post_details_screen.dart 539–559` "Confirm arrival" button: static snapshot, no busy guard, never disappears while dialog open
14. **blood_data_provider.dart 818–889** — `updateRequest` forces `'urgency': 'urgent'?'urgent':'normal'` and `'requestType'` defaults → edits that omit params DOWNGRADE urgent/hospital requests; `campaignGoal` written `null` when `isCampaign==true && campaignGoal==null` → wipes stored goal. Also `createDonor` always writes `'available': true` (re-enables opted-out donors); `setDonorAvailability` writes `'phone': phone ?? ''` and `'city': city` unconditionally → wipes stored values; `updateDonorSchedule` nulls erase schedule bounds.
15. **notification_service.dart 254–323 `notifyNewRequestToAll`** — (a) reads ENTIRE `users` collection per post; (b) one HTTP POST per recipient unawaited → socket exhaustion; (c) never checks `blocks/{recipient}_{requester}` → blocked users still notified.
16. **watch_service.dart 182–189** — `notifyMatches` doesn't pass `senderId` → block check skipped; watchers who blocked requester still get "Saved search match".
17. **user_provider.dart 243–246** — `clear()` resets `_user` but NOT `_profileLoaded` → post-logout `persistAll` caches empty profile; next session may show blank profile until Firestore loads.
18. **blood_request_model.dart 48–51** — `neededBy` stored as midnight Timestamp; `isPastDue` uses `isBefore(now)` → becomes true at 00:00 ON the needed date → owner "past its date" nudge fires a full day early.
19. **app_validators.dart + sign_up/login/forget_password** — All validator messages hardcoded ENGLISH shown raw in Arabic UI; `'Password is required'` and `'Enter a valid 11-digit mobile number'` missing from `_ar` entirely.
20. **blood_data_provider.dart 748–783 `deleteRequest`** — deletes only request doc → orphans `requests/{id}/pledges`, `pledge_index`, `ratings`, `thank_yous`, `health_logs`, other users' notifications → Thank-you Wall shows notes for deleted requests; My Pledges points at missing requests.
21. **firestore.rules 409–462 notifications create** — any signed-in user can push a notification to ANY userId (only `senderId==self` checked) → spam vector; `requestOwnerId` can update/delete ALL fields of notifications about their requests.
22. **firestore.rules 492–499 bookings create** — only `userId==auth.uid` checked, no field validation → fake bookings corrupt `dayCountStream` counts for all users.
23. **firestore.rules 659–663, 481–484, 640–642** — "rename to Deleted user" branches use `hasOnly([name])` with NO value constraint → user can set public display name to ANYTHING (impersonation on leaderboard/ratings/thank-yous).
24. **firestore.rules 83–99** — `users` create allows arbitrary fields; owner update can set `invitedCount` arbitrarily; referral branch lets ANYONE bump ANY user's `invitedCount` +1 unlimited → Community Builder badge inflation.
25. **firestore.rules 197–199 + storage.rules 17–21** — `requests` update unrestricted (see #4); `conversations/{id}/` create allows ANY signed-in user ANY content/size, no participant check (legacy path — safest `allow create: if false`).
26. **android/app/build.gradle.kts:43** — Release builds sign with DEBUG keystore → blocks real distribution.
27. **emergency_screen.dart 127–146 + settings_screen.dart 106–165** — emergency phone accepts ANY non-empty string, no format validation → passed to `launchPhoneDialer` and embedded in QR payload. Settings version also lets empty string overwrite saved contact with no confirm.
28. **watchlist_screen.dart 33–118** — No validation: bloodGroup=Any + governorate=Any + urgent-only=off saves a watch matching EVERY request → notification spam; card title renders blank.
29. **weekly_digest_service.dart 84–97** — pledge count depends on `'donate-offer'` notifications that `PledgeService.pledge()` never writes → undercounts; counting notifications (user-deletable) is fragile metric.

## MEDIUM (~55)

### Services
30. `user_service.dart 231–251` — `updateFields` returns void (unlike `updateField`) → Firestore failure leaves provider+prefs diverged, callers can't detect.
31. `user_service.dart 298–341` — `toggleFavourite` optimistic update never rolled back on Firestore failure; `toggleFavouriteWithNotice` still fires "added to favourites" notification for un-persisted favourite.
32. `user_service.dart 442–455` — `getUser` caches confirmed-MISSING docs forever per session → user who creates profile after being looked up stays invisible until restart; `_existsCache` same staleness.
33. `user_service.dart 88–116` — `applyReferral` no re-apply guard → double-call overwrites `referredByUid` + double `invitedCount`.
34. `chat_service.dart 289–322` — `_ensureConversation` get-then-set race: concurrent first-sends → loser's `createdAt` lands in update → not in allowlist → PERMISSION_DENIED → second message lost.
35. `chat_service.dart 575–698` — voice/image payloads no client-side size validation vs rules caps (audio 1M chars, image 400k, duration 60s) → oversized sends silently return false.
36. `chat_service.dart 315–320` — `participantNames` write-once: first send with `otherName==null` leaves counterpart as 'User' forever; corrected names never update.
37. `chat_service.dart 359` — `olderMessages startAfter(createdAt)` — identical server timestamps can skip/duplicate across pages.
38. `notification_service.dart 149–167` — `notify` block check only tests `blocks/{recipient}_{sender}` one direction; ghost recipients (no users doc) still get notification+push; sequential awaits could be `Future.wait`.
39. `push_service.dart 179–198` — `sendPush` never reads/drains response body; `client.close()` (non-force) waits on active connection → socket stall/leak under broadcast fan-out.
40. `push_service.dart 41–71` — `_started=true` set before awaits; if `getInitialMessage`/`requestPermission` throws → listeners registered but token save skipped, no retry → pushes dead until restart.
41. `push_service.dart` + `auth_service.dart 572–582` — `unregister`/sign-out uses CURRENT FCM token; if rotated since save, stale token stays in `users/{uid}.fcmTokens` → pushes to signed-out device until FCM reports dead.
42. `assistant_service.dart 252` — cooldown `_lastSendAt` only set on HTTP 200 → after 429/quota failure client can immediately re-fire (the failure path needing throttle most).
43. `assistant_nav_tracker.dart 163–174` — `didReplace` with PopupRoute overwrites `_stack.last` (the page UNDER the popup) → underlying screen's entry destroyed, `currentScreenName` desyncs.
44. `screen_content_registry.dart 43–49` — register/unregister keyed by screen NAME only → two stacked instances of same screen share key; first dispose unregisters the live describer of second → "Read this screen" degrades.
45. `avatar_service.dart 39–48` — local file path persisted to Firestore `avatarPath` + AppPrefs; other devices get meaningless path; if encoding throws between writes, local path stays in cloud doc permanently.
46. `in_app_banner.dart 53–85` — `_pump`/`notifyDismissed` can throw on defunct overlay (navigator reset/logout) — including from `dispose()` → unhandled exception during teardown.
47. `in_app_notifier.dart 72` — only `fresh.first` bannered per snapshot; several unread arriving together → all but first silently dropped.
48. `voice_player.dart 77–115` — `_play` not serialized; rapid toggles on different messages interleave stop/play → `activeId`/`isPlaying` describe wrong message; stale `stop()` can cut newer playback.
49. `blood_data_provider.dart 191–229` — `_alignDonorCities` writes raw possibly-null/untrimmed `ownerCity` (line 221) instead of trimmed `owner` → can ERASE donor's city to null; per-donor redundant query inside loop.
50. `blood_data_provider.dart 462–477 vs 246–247` — legacy `date`/`neededBy` type mismatches: non-Timestamp `neededBy` silently null → breaks `isPastDue`/`isExpired`/nudges; `date` display string never written by createRequest.
51. `blood_data_provider.dart 880–889` — `createDonor` always `'available': true` (see #14).
52. `blood_data_provider.dart 145` — `donors` stream `.limit(1000)` NO orderBy → arbitrary subset once >1000 donors (nondeterministic visibility).
53. `blood_data_provider.dart 397` — expiry nudges only scan newest 300 requests; old past-due requests never nudged. Also nudge title/body hardcoded English.
54. `blood_data_service.dart 81–143` — `_cityAr`/`_expand` one-directional: stored ARABIC city ('القاهرة') won't match English query 'cairo' → invisible donors in Arabic-first app.
55. `booking_service.dart 99–107` — `myBookingStream` compound query needs composite index (verify `firestore.indexes.json`); `book()` same-day race → both callers get `booked` though one doc wins; `bankIdFor` slug collisions ('St. Mary' vs 'St Mary'); `slotsFor` degenerate fallback returns '09:00' possibly outside real hours.
56. `donation_service.dart 105–115` — legacy fallback `snap.docs.first` arbitrary when multiple legacy donor docs → stamps land on random doc.
57. `leaderboard_service.dart 110–123` — ties in `count` nondeterministic order → rank positions flap between emissions; month bucket uses fulfiller's device-local timezone (documented).
58. `pledge_service.dart 109–111` — existing-pledge early return skips counter/index repair → permanent inconsistency if earlier write partially failed.
59. `pledge_service.dart 212–270` — `cancelPledge` TOCTOU vs fulfilment: status checked `open` then pledge deleted; fulfil between → donor silently loses donation/thank-you/rating eligibility.
60. `rating_service.dart 103–135` — same arbitrary `docs.first` legacy fallback; `myRatingsStream` needs composite index (requestId+requestOwnerId).
61. `thankyou_service.dart 74–87` — check-then-set race vs `_postAutoThanks`: custom owner note can be overwritten by default auto message in the gap.
62. `thankyou_service.dart` + `blood_data_provider.dart 748` — thank-yous survive request/user deletion → `wallStream` leaks donorName PII indefinitely.
63. `volunteer_service.dart 30–46` — `signUp` uses `_col.add` no dedupe → duplicate public docs; non-atomic two-write (public doc persists if private contact write fails → phantom volunteer); `role` field read but never written (dead branch).
64. `watch_service.dart 166–167` — `collection('watches').get()` fetches ENTIRE watches collection per request creation → unbounded read cost; stored governorate spelling variants ('Cairo' vs 'cairo' vs 'القاهرة') → duplicate watches → duplicate notifications.
65. `weekly_digest_service.dart 52–57, 84–87, 135` — reads ALL user notifications unbounded then filters client-side; `setRawString` marks week shown BEFORE dialog displays → crash between = digest skipped whole week; boundary inconsistency `>= since` vs `isAfter(start-1s)`.
66. `server/index.js 110–122` — rate limiter in-memory Map per serverless instance → effective limit = 20 × instance count, resets on cold start.
67. `server/index.js 388–392` — token pruning treats `invalid-argument` as dead token — can also mean malformed MESSAGE → bad payload could prune all valid tokens; only first 20 tokens sent/pruned (`slice(0,20)`).
68. `server/index.js 378` — APNs `badge: 1` hardcoded → every push sets badge to 1 regardless of real unread count.
69. `server/index.js 279–290` — any upstream 503 triggers second paid Gemini call → persistent outage doubles quota burn.
70. `firestore.rules 83–84` — `users` docs (incl `fcmTokens`, `referredByUid`) readable by EVERY signed-in user; `watches` saved-searches world-readable — privacy leaks vs least-privilege.
71. `firestore.rules 395–400` — `messages` delete allows EITHER participant to hard-delete ANY message (evidence loss); `update` doesn't validate `deletedFor` map shape; create has no key allowlist.
72. `firestore.rules 352–357` — `conversations` update lets participants write `blockedBy` arbitrarily (spoofable block state).
73. `firestore.rules 504–516, 659–700` — `health_logs` create/update only checks userId (no field validation); `volunteers` create no field allowlist — `mobile` CAN be stored on world-readable doc despite comment; `bookings` delete lets booker delete any state.
74. `firestore.rules 715–718` — `settings/{seeded,volunteers_seeded}` readable/writable by any signed-in user.
75. `firestore.rules 523–544` — `blocks` create doesn't verify `blockedId` is a real user (junk docs); `notifications` update/delete by requestOwnerId can edit content post-creation.
76. `storage.rules 8–12, 31–38` — `users/{uid}/` write no contentType/size cap; `request_reports` create doesn't verify request exists or uploader is participant → anyone can drop ≤10MB images into any request folder.
77. `scripts/cleanup-firebase.js 44–58, 67, 97` — `deleteCollection` only recurses ONE subcollection level; storage bucket hardcoded `${PROJECT_ID}.appspot.com` but project uses `blood-link-5535e.firebasestorage.app` → storage wipe silently skips; `listUsers` verification only first page.
78. `firestore.indexes.json` — likely MISSING composite indexes for: `bookings(bankId,userId,createdAt)`, `ratings(requestId,requestOwnerId)`, `pledge_index`, `notifications` queries, `requests` status+createdAt filters → runtime "requires an index" errors possible.
79. `locale_provider.dart 14,20–26` — default locale `en` not `ar` for Arabic-first app; `setLanguageCode` accepts any string (no validation vs supportedLocales).
80. `theme_provider.dart 76–81` — `setAutoDarkHours` doesn't reject `start==end` → auto-dark silently never activates; timer notifies every minute even when window state unchanged.
81. `user_provider.dart 128–132` — `updateProfileFields` calls `updateProfileField` per entry → ~20 `notifyListeners()` per profile load; should batch.
82. `user_provider.dart` + `user_model.dart` — `copyWith`/`updateProfileField` treat `null` as "unchanged" → NO nullable field can ever be cleared (bloodGroup, city, avatarUrl, emergencyPhone, about, dateOfBirth) — "remove photo/clear field" impossible.
83. `auth_session.dart 16,32–37` — `_restoredSession` never initialized from `AppPrefs.loggedIn` → `isLoggedIn` can return false during session-restore window → early guards may misroute logged-in user to Login.
84. `profile_options.dart` — `profileGenderOptions` ('Male','Female','Other') and 27 English governorate names have no Arabic display translation → English labels in Arabic UI (stored values fine, display needs translation layer).
85. `chat_screen.dart 268–299` — `_deletedForMeIds` only tracks THIS device's deletes; message deleted-for-me on another device gets `_insertOlder`'d and renders all session.
86. `chat_screen.dart 304–311` — pending bubbles matched by `imageBase64`/`audioBase64` equality → sending identical media twice removes BOTH pending bubbles.
87. `emergency_screen.dart 245–312` — phone input only renders when BOTH name+phone empty; name-only contact (settable via Settings) shows name but no phone field/Call button → phone can never be added here.
88. `home_screen.dart 300–355` — `_setDonateAvailability` no busy guard; rapid toggles interleave writes; rollback assumes single flip (`value: !value`) → user doc and donors doc can disagree.
89. `post_details_screen.dart` — `_DonatePledgeButton` shows "Cancel pledge" on closed/fulfilled/expired requests where `cancelPledge` always fails → always errors; "I'm on my way" toggle no busy/error feedback.
90. `settings_screen.dart 167–204` — `_loadNotifyPrefs` can overwrite just-toggled category with stale Firestore value (race); `rollbackLocal` assumes prior `!value`.
91. `blood_request_screen.dart 116,264–267,149–163` — city filter no `trim()`; sort PopupMenu exists but pill always reads "Newest" regardless of `_sort`; `_pickBloodGroup` has no "All groups" → can't return to unfiltered list.
92. `create_request.dart 235–253,290–295,353–360` — edit mode uploads report photos BEFORE `updateRequest`; null/empty `request.id` uploads to `request_reports//...`; create mode ignores `attachReportImages` bool → failed attach leaves request silently without photos.
93. `inbox_screen.dart 94–95` — `onSubmitted` setState without mounted check (harmless); `donor_search_results_screen.dart 53` `_query` falls back 'B+' → all-donors instance titled "B+ Donors".
94. `home_screen.dart 1221–1227` — "Our Contribution" tiles use `donors.length`/`requests.length` (incl unavailable/closed) inconsistent with stats row's filtered counts.
95. `blood_data_provider.dart 651–665` — `markRequestFulfilled` sends "Donation completed" to pledger even when `recordDonation` failed (only owner sees partial-failure snackbar).
96. `more_screen.dart 46–48` — `_onScroll` setState on EVERY scroll pixel → rebuilds whole CustomScrollView per frame.
97. `directory_service.dart 199–308` — governorate filter case-sensitive (`g.gov != governorate`) → lowercase 'cairo' yields empty; `isOpenNow` no overnight-window handling (22:00–06:00 always "Closed").
98. `compatibility_screen.dart 30–34` — `_canDonate` indexes `_compatibleDonors[recipientIndex]` assuming index-aligned static lists → data desync = RangeError.
99. `blood_donor.dart 187–190` — "Nearest" filter pill has NO onTap (dead control; sorting hardcoded city-first); `late _city = AppPrefs.city ?? 'Cairo'` — non-governorate legacy value → dropdown value null + silent empty filter (same pattern in ambulance/blood_banks/blood_donate_organization).
100. `health_tips_screen.dart 82–87` — `_matches` searches only CURRENT locale fields → tip with only English content unfindable in Arabic UI (and vice versa).
101. `verification_code.dart 75–93` — `_iHaveVerified` treats `verified==null` (network error) same as "not verified" → error card on transient failures; `_resend` no cooldown/rate-limit.
102. `volunteer_form_screen.dart 124–129` — mobile field no `AppValidators.mobile` → invalid numbers written to volunteers doc.
103. `select_city_screen.dart 30 + settings_screen.dart 351–356` — `initialSelection`/`_governorateLabel` prefer `AppPrefs.city` over `user.city` → stale value if profile governorate changed without updating prefs.
104. `login_screen/sign_up/forget_password/logout/change_password` — no synchronous `_busy` re-entry guard → fast double-tap fires auth call twice.
105. `forget_password.dart 36–46` — untrimmed `_emailController.text` passed to `sendPasswordReset` (validator trims internally) → spaces may produce wrong reset target.
106. `my_pledges_screen.dart 175–187` — `_statusChip` maps non-fulfilled/closed to Open → expired-but-not-closed requests shown "Open" (misleading).
107. `announcements_screen.dart 145–188 + health_tips_screen.dart 231–267` — detail dialogs no close button (barrier-tap only); `_markRead` rewrites entire read-set JSON per open → unbounded `_readKey` growth.
108. `donate_us_screen.dart 20,73` — placeholder `+2010012345678` and `info@bloodlink.app` demo data; `emergency/blood_banks` rely on exact governorate-name match → wrong-language city = "Nothing found".
109. `create_donor_blood_screen.dart 57–67,283` — `_ensureScheduleLoaded` mutates `_days`/`_from`/`_to` during `build` (side-effect); stale values if donors stream re-emits different doc.
110. `blog_screen.dart 29,94–120` — `_searchFocus` FocusNode created/disposed but never passed to BlSearchBar (dead); `searchArticles` invoked twice per build.
111. `governorate_demand_screen.dart 51–57` — `rows.isEmpty` branch unreachable (profileGovernorates non-empty const) → dead "No governorates" state.
112. `tag_detail_screen.dart 27 + donor_search_results_screen.dart 53` — default `tag:'#Oldman'`/`'B+'` demo leftovers → future callers omitting param get unrelated results.
113. `splash_screen.dart 119–145` — hardcoded 'Blood Link'/'Donate blood. Save lives.'/'CAIRO.EGYPT' bypass l10n (branding — noted).
114. `main.dart 37–53` — session-restore guard 5s timeout falls back to `currentUser` (can be null during slow restore) → legitimate session cache could be wiped edge case; `main.dart 201–203` WeeklyDigest `maybeShow` uses context above Navigator.
115. `app_strings.dart` — `'minutes':'دقيقة'` singular used for all counts ("30 دقيقة" should be دقائق); `'results for'` singular for plural; several keys bake live-looking data ('120 post', 'Join 2,480 donors', 'Nov 2026' used as article dates, 'Resend code in 04:24'); no interpolation support; near-duplicate/dead keys.
116. `bl_theme.dart 332 + bl_colors.dart 218–222` — `labelLarge` hardcodes `color: onPrimary` (white) — reused as textStyle for text/outlined buttons (foregroundColor overrides, but direct reuse on light surfaces = white-on-light); `BlColors.copyWith`/`lerp` return `this` ignoring args (ThemeExtension contract violated — no theme transitions).
117. `app_navigator.dart 47–69` — dedup only covers `push`; `pushReplacement`/`resetTo` no dedup → double-tap bottom-nav/post-login can fire twice; dedup key `identical()` misses separately-constructed identical widgets.
118. `home_tabs.dart 14–21` — tab switch uses `pushReplacement` → back-button UX lossy across 3+ tab hops (documented intended, noted).
119. `date_formatter.dart 17–20` — `formatProfileDate` English-only month names → Arabic UI shows "02 Aug 1990"; `blood_request_model.dateLabel` legacy fallback English-only.
120. `image_pipeline.dart 34,56–68` — `File(picked.path)` breaks on web/desktop picks; quality ladder hard-fails `ImageTooLargeException` if even q=20 exceeds limit (no second resize pass).
121. `server/index.js 180–183,325–327` — API-key comparisons `!==` non-constant-time (timing side-channel, minor); `/push` title not trimmed (whitespace passes); `type` not whitelist-validated.
122. `server/knowledge.js 309–317` — `replyFor` appends numbered `steps` to answers ALREADY containing inline numbered steps → duplicated step lists in instant KB replies.
123. `server/README-server.md` — stale docs: references Render, `gemini-2.5-flash`, old response shape.
124. `pubspec.yaml / android config` — `sdk: ^3.13.1`, `firebase_core ^5.2.0`, `compileSdk 37`, AGP 9.1.0, Kotlin 2.4.0, pinned NDK — bleeding-edge versions (verify clean build elsewhere); `applicationId "com.yourname.blood_link"` still Flutter placeholder → must change before store release (needs new Firebase app + google-services.json); `gradle.properties -Xmx8G` excessive for 8GB machines; `kotlin.incremental=false` slows builds; `firebase_messaging` default icon = full-color launcher icon (should be flat silhouette) + missing `default_notification_color` meta-data.
125. `assistant_config.dart 20,26` — `assistantApiKey=''` (fine if server unset); `appApiKey` real shared secret committed to repo + embedded in APK (obfuscation only — extractable; rotate if it guards anything real).
126. `AndroidManifest` — FCM default_notification_icon points at launcher icon (renders as solid square); missing default_notification_color.

## LOW (~60)

127. `auth_service.dart 255–262` — `deleteAccount()` deletes ONLY auth account, zero Firestore/Storage cleanup → orphaned data (verify unused).
128. `auth_service.dart 123` — `sendVerificationEmail` returns null (success) when no user signed in → callers can't distinguish.
129. `auth_service.dart` residue — incoming `blocks`, `reports`, `volunteers`, others' `favourites`, rater/owner names never cleaned on delete.
130. `push_service.dart` — `_saveToken` before profile exists creates ghost `users/{uid}` doc with only fcmTokens (public-readable); `PushRouter.open` id:'' → noisy caught exception.
131. `assistant_service.dart` — 45s timeout mislabeled `AssistantOfflineException`; internal `_history` vs caller `history` drift; cooldown only on success (dup of #42 detail).
132. `active_chat_tracker.dart`, `screen_reader_registry.dart`, `app_prefs.dart`, `badge_service.dart`, `debouncer.dart`, `maps_launcher.dart`, `donor_model.dart`, `directory/donor/more_menu models`, `profile_setup_copy.dart`, `app_version.dart`, `blood_groups.dart`, `donation_record.dart`, `pledge_model.dart` timestamp parsing — verified clean or latent-only (Timestamp-only parsing silently drops ISO-string legacy values).
133. `core/donor_model.dart 64–79` — `isAvailableAt` ignores `available` bool (footgun); boundary semantics inclusive both ends.
134. `auth_form_controller.dart 31–42` — stores raw English errors; no confirmPassword field.
135. `auth_session.dart 23–30` — `_ensureAuthSync` subscription never cancelled (app-lifetime, acceptable); `isLoggedIn` doesn't consult `AppPrefs.loggedIn` (dead-ish state).
136. `bl_colors.dart` — DMSans font referenced; confirm bundled in pubspec assets (placeholder risk per AGENTS).
137. `chat_message_bubble.dart 102–141,321–329` — download filename no extension; `_fetchBytes` HttpClient no timeout/redirect/size cap; `ChatVoiceBubble` caches decoded bytes in initState no didUpdateWidget → stale audio; `Image.network`/`Image.file` no cacheWidth/cacheHeight → memory pressure.
138. `bl/bl_chips.dart 182–233` — `UrgentCountdownChip` stateless computes now() once per build → countdown never ticks; past deadline shows until unrelated rebuild.
139. `bl/bl_field.dart 107–115,155` — `maxLines==null` ⇒ `expands:true` in `Expanded` requires bounded height → unbounded caller crashes; tooltips 'Hide/Show password' bypass l10n.
140. `bl/bl_directory.dart 192–210,329` — `relativeTimeLabel` returns minAgo for future dates; `'$amount units'` plural check `amount=='1'` string compare.
141. `bl/bl_top_bar.dart 75–84` — fixed `horizontal:56` title padding can overlap wide actions on small screens.
142. `paged_list_view.dart 50–80` — controller identity change leaves listener on old controller; `didUpdateWidget` resets `_visible` on ANY itemCount change → scroll jump on live updates.
143. `user_avatar.dart 44–61,146–156` — `_watch()` side-effect in build; `_networkFailed` only resets on URL change (transient error = permanent fallback); `RemoteUserAvatar` caches getUser future forever → profile updates never refresh.
144. `assistant_floating_button.dart 398–399 + assistant_commands.dart` — substring matching misfires ('help'→Emergency, '123'→ambulance, 'health'→tips shadows assistant queries, 'حساب'/'account' over-broad); `_dy` persists across screens; fresh Tts/Stt per open; 5-min snackbar relies on TTS completion.
145. `more_menu_list.dart 38–62,97–127` — navigation keyed on ENGLISH title string → localized/custom items silently no-op; 'Health Tips' uses `favorite_outline` icon (likely copy-paste).
146. `notification_widgets.dart 132` — `t(context, subtitle)` translates stored bodies by exact match; dynamic bodies show raw English.
147. `inbox_widgets.dart 90–127,169–195` — search field fixed height 48 clips on large font scales; Semantics label only `name` (preview/timestamp not announced); timestamp Text not Flexible.
148. `option_picker_screen.dart 56–64` — `_visibleOptions` relies on onChanged→setState; programmatic text changes don't refresh.
149. `volunteer_hero_card.dart 23–86` — text/image can overlap <300dp; 55%/36% caps still overflow on large fonts; no FittedBox/maxLines.
150. `bank_booking_sheet.dart 93–97,150` — `_dayCountStream` created in build (side-effect); date `d/m/yyyy` hardcoded not localized.
151. `badge_chip.dart 67–73` — `_donationCountFor` returns FIRST matching donor doc's count; multiple donor entries → undercount.
152. `user_report_dialog.dart` — `_details` no maxLength; report spam unthrottled client+rules.
153. `donation_quiz_dialog.dart` — quiz English keys through `t()`; missing translations show English; 'pregnancy:na' counts safe for all.
154. `empty_state_view.dart 19` — default `message='Sorry nothing found'` hardcoded English bypassing l10n.
155. `directory_listing_card.dart` — `Image.asset` no errorBuilder → missing asset throws instead of fallback.
156. `auth_widgets.dart` — 'Google' label hardcoded (brand, acceptable).
157. `weekly_digest_service.dart 36–38` — `_weekKey` day-of-year math produces '2027-W53' style labels at year boundaries (marker-only, harmless).
158. `health_log_service.dart 57` — `_docId` interpolates nullable `_myUid` → '_null_...' (unreachable today); no range validation on health values.
159. `booking_service.dart 162–170` — `cancel` no client-side ownership validation (relies on rules).
160. `content_service.dart 94,138,182` — hardcoded `date:'Nov 2026'` on all articles (static staleness).
161. `server/index.js 10–30` — hand-rolled .env loader also reads `KEY.env` fallback; sets ANY `KEY=` found into process.env.
162. `server/index.js` — `/health`+`/assistant/topics` unauthenticated (fine) but `/health` leaks model name; `sendVerificationEmail`-style nits.
163. `scripts/seed_health_tips.js 157–168` — `createdAt: serverTimestamp()` overwritten each re-run (idempotent but timestamps churn).
164. `scripts/cleanup-firebase.js 76` — `listUsers` pagination correct but final verify only first page.
165. `api/index.js`, root `package.json` — correct; `engines >=18` fine.
166. `firestore.rules 377–392` — message create payload caps but imageBase64 400k/audioBase64 1M chars permit ~750KB docs per message.
167. `firestore.rules 659–663` (dup detail) — 'Deleted user' rename no value constraint (counted in #23).
168. `AndroidManifest.xml` — no CAMERA permission needed (image_picker delegates — OK); iOS Info.plist usage descriptions absent (iOS not configured).
169. `MainActivity.kt` — channel created every engine start (idempotent, harmless).
170. `gradle.properties` — `-Xmx8G -XX:MaxMetaspaceSize=4G` excessive; `kotlin.incremental=false` slows builds (dup of #124 detail).
171. `emergency_screen.dart 153–158` — `bloodBanksFor(user.city)` exact-match dependency (dup of #108).
172. `in_app_banner.dart 137` — `_ctrl.reverse().then` no catchError → unhandled async error if disposed mid-reverse (log noise); `Overlay.maybeOf` picks NEAREST overlay → banners in dialogs/nested navigators position wrong.
173. `user_service.dart 347–383` — `ensureProfileForSocialSignIn` provider.updateProfile runs BEFORE doc-exists read → read failure leaves provider with Firebase name/email but no persisted profile.
174. `user_service.dart 41` — `toMap` hardcodes `'notificationsEnabled': true` → silently resets pref if createUserDoc reused on existing doc.
175. `user_model.dart 166–213` — `dateOfBirth` only parsed when cached value is String → Firestore Timestamp silently dropped (latent).

---

## Summary count

| Severity | Count |
|---|---|
| CRITICAL | 7 |
| HIGH | 22 |
| MEDIUM | ~55 (items 30–126) |
| LOW | ~50 (items 127–175) |
| **Total unique findings** | **~134** |

## Top fix priorities (recommended order)
1. **Rules security cluster** (#1–4, 21–25, 70–76): replayable stamps, missing pledge checks, self-pledge, unrestricted updates, notification spam, impersonation — rewrite affected rule branches.
2. **Account deletion** (#5, 10): reorder delete (auth first or compensate), fix collectionGroup cleanup (needs rules change or client loop).
3. **Silent notification loss** (#6) + **duplicate banners** (#7, 12).
4. **Non-atomic counter races** (#13): wrap fulfilment chain in transactions / deterministic dedup docs.
5. **Silent field erasure** (#14, 51): null-aware writes + preserve existing values.
6. **Verification bypass** (#11), **sign_up stranding** (#8), **infinite spinner** (#9).
7. **Orphaned data on delete** (#10, 20, 62).
8. **Release signing** (#26) before any distribution.
9. **Push fan-out cost** (#15, 64, 29): batch server-side, filter blocks, bound reads.
10. **l10n gaps** (#19, 115): route validators through `t()`, add missing `_ar` keys, fix 'دقيقة'→'دقائق'.

---

# Round-4 re-audit (5 fresh auditors on post-round-3 code) — ALL FIXED

Fixed in commit `64b0908` (39 files). Highlights:
- CRITICAL: `toggleFavourite` uid-shadowing tagged profile cache with the favourited user's uid → cross-account PII cache leak. Fixed to `UserService.uid`.
- HIGH: `loadCurrentUser` cache missing `ownerUid` (instant-start never hit); stale-response race after private-doc await; `persistAll` wrote rules-blocked `invitedCount`/stale `favourites` (could fail whole save / lost updates) — now excluded from Firestore payload.
- HIGH: account deletion broken — `collectionGroup` queries on `messages.senderId`/`pledges.uid` lacked indexes → added `fieldOverrides` in firestore.indexes.json (deployed). Server `/push` gained caller↔target binding via the caller-written `notifications` doc.
- MEDIUM: double-submit races (create_request, campaigns pledge, post_details donate/fulfil/watch, sign_up, login, ai_chat listen); city-alias mismatches (blood_request filter, home supply counts, notify fan-out); pledge() now returns `{success, created}` — owner notified only on genuinely new pledges; watch addWatch deterministic doc id; booking negative-count guard + per-emission `today`; pledge owed-decrement sweep at provider init; chat olderMessages error no longer hides pagination; failed pending media no longer consumed by stream matching; my_pledges/notification request resolution falls back to `fetchRequestById`.
- LOW: email trim on signUp, reports cleanup on account delete, Sinai suffix matching, unregister transaction, nav-tracker replace semantics, in-app banner timer cancel on rebind, emergency label accuracy, profile-setup completeness/skip-persist, QR share catch, donor rollback restores prior state, watchlist delete error UI.

Deployed: firestore.rules + firestore.indexes.json (collection-group single-field indexes on messages.senderId, pledges.uid).
Pending ops (not code): set `ASSISTANT_API_KEY` env on Vercel to activate the assistant key check; redeploy `server/index.js` to Vercel for the new `/push` binding + `/account/delete`.

# Round-5 re-audit — IN PROGRESS (5 auditors running on current code)
