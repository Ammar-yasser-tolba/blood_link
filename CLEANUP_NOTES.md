# Cleanup notes

## 1. Flow

Source files (in `flow screen/`):
- `Blood Link - Flow Map (names only).pdf` — text/source-of-truth file (names + arrows). A plain `.txt` was not provided; this PDF is the names-only version.
- `Blood Link - Application Flow Diagram.pdf` — the "images" file (53 embedded screenshots + same labels/arrows).

NOTE: this model cannot view images, so the diagram PDF could not be opened visually. Its full text layer was extracted instead (every card label, arrow label and note). Both PDFs agree on the flow; no disagreement found. If a visual double-check is needed later, a vision-capable session can re-open the diagram once.

### Screens in the flow (by file number / name)

Section 1 — Launch & onboarding:
- 00 Splash — auto-advance on first launch; returning user -> 05 Sign In; already logged in -> 14.2 Home; onboarding done -> 05.
- 02 Onboarding 1/3 "Donate Blood" — Next -> 03; Skip available.
- 03 Onboarding 2/3 "Save Lives" — Next -> 04; Skip available.
- 04 Onboarding 3/3 "Get Connect Community" — Get Started -> 05 Sign In; Skip available.

Section 2 — Sign in / sign up / OTP / profile setup:
- 05 Sign In (mobile + password) — Login -> 14.2 Home; Signup -> 06; Facebook/Google login -> 14.2; Forgot Password? -> 08.
- 06 Sign Up (name, mobile, password) — Sign Up -> 07 Verification Code; Facebook/Google sign-up -> 09 Profile step 1.
- 07 Verification Code (OTP) — Verify -> 09 Profile step 1; also used after password reset -> back to 05.
- 08 Forget Password (enter mobile to get reset OTP) — Send -> 07 Verification Code (verify after password reset) -> 05.
- 09/10 Profile step 1/3 Personal info — fill fields, Next enabled -> 11.
- 11/12 Profile step 2/3 Basic info (date of birth + gender) — Next -> 13.
- 13 Profile step 3/3 upload photo — then Home or Skip -> 14.2 Home (Profile Setup complete -> Home).

Section 4 — Search tab (bottom nav; bottom nav goes to 14.2 Home and 29 More):
- 24 Search tab (blood groups, best tags, recent items) — "B+ Blood"/"Donor" chip opens filter sheet (stays); Recent Blood Request card -> 16 Post Details; Recent Blood Donor card -> 17 User Profile; Best Tag (#Oldman) -> 26/39 Tag results.
- 27 Search (Typing "B+ Blood", results found) — Request card -> 16; Donor card -> 17.
- 28 Search (no result "B++ Blood") — dead end / stays.
- 25 Blood Search for "B+" (donor results) — Donor card -> 17.
- 26 Search / Tag results #Oldman (opened from Search tab) — Request card -> 16; tag chips -> tag results.

Section 3 — Home tab (14.2/14.1, main screen after sign in):
- 14.2 Home top of feed (banner) / 14.1 Home scrolled (Recently Viewed, Recent Post).
  - "Search Blood" bar -> 24 Search.
  - edit (pencil) icon -> 09-13 Profile Setup.
  - avatar -> 29 More (own profile).
  - Blood Recepent card (blood-group chip) -> 15 Blood Request (filter); city name (Dhaka) -> 47 Country / 48 Select City.
  - Blood Donor card -> 19 Blood Donar; city -> 47/48.
  - mail icon -> 22 Inbox; bell icon -> 21 Notification (or 20 empty).
  - Create Post card -> 23 Create Request.
  - Recently Viewed card -> 16 Post Details; Recent Post card -> 41 Blog.
  - "Blood Given" card -> 31 Create Donot Blood (opt-in toggle, stays on screen).
  - Bottom nav -> 24 Search, 29 More.
- 15 Blood Request (request list, filter by city/group) — request card -> 16 Post Details; city -> 47/48.
- 19 Blood Donar (donor list, filter by city/group) — donor card -> 17 User Profile; city -> 47/48.
- 22/34/35 Inbox (conversations / empty state; opened from Home mail icon or More) — conversation -> 36 Chat.
- 23/30 Create Request form (via Home > Create Post, or More menu) — Get Started (submit) -> 14.2 Home / 15 Blood Request.
- 21 Notification (with items) — Blood Request/Camp item -> 16 Post Details; message request item -> 22 Inbox / 36 Chat.
- 20 Notification empty state.
- 31 Create Donot Blood — opt-in toggle, stays on screen.
- 32 Blood Donat Organization — list + chat; Chat Now -> 36 Chat; Country/City dropdowns -> 47/48.
- 33 Ambulance — list + call; Country/City dropdowns -> 47/48; Call Now -> phone dialer (outside app).
- 37 Work as volunteer — Join Now -> volunteer form (screen NOT captured).

Section 5 — More tab (29.1/29.2, features & settings; bottom nav -> 14.2 Home, 24 Search):
- 29 More (profile header + menu, header collapses on scroll) — menu rows -> 15/19/22/30/31/32/33/35/37/38/40/41/42/43/44/45/46...; edit pencil -> 09-13 Profile Setup.
- 16 Post Details (single blood request) — #tag chips (#Baby, #Oldman, #Urgents) -> 26/39 Tag results; mobile number -> phone dialer.
- 17/18 User Profile (About tab / Create Ads tab) — View Profile; Call -> phone dialer.
- 36 Chat (1-to-1 conversation).
- 38 Tags (list of request tags) — tap a tag -> 39 Tag results.
- 39 Tag results #Oldman — request card -> 16 Post Details.
- 40 FAQ; 41 Blog (article card -> blog article page, NOT captured); 42 Settings.
- 43/44 Compatibility (grid view / table view — switch view).
- 45 Donate Us (info + supporters).
- 46 Language (pick one, then Save); 47 Country (pick a country -> Next); 48 Select City (pick city, then Save); 49 Privacy Policy (text); 50 Delete Account (confirm; Yes -> 05 Sign In); 51 Logout (confirm; -> 05 Sign In).

Not captured in screenshots: reset-password screen (after 08/07), blog article page, volunteer form, dark theme (Mood toggle in 42).

### Mapping table (flow screen -> code)

Pending — filled in after reading all of lib/ (step 1).

## 2. Progress

- Session 1 started. Safe points created: `before-pull` (641d8ba, pre-pull local main), `after-pull` (8b2ff7e, pulled main). Working branch: `cleanup`.
- Note: `flow screen/` was untracked before pull; it was left untracked through the pull and will be committed on `cleanup`.
- Done: TASK_INSTRUCTIONS.md written; flow notes extracted (see above).
- Next: step 1 — read every Dart file under lib/, produce the mapping table, send to user, WAIT for confirmation before changing code.
- Questions for user: none yet.
