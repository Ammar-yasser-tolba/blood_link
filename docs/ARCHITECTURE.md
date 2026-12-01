# Architecture

Feature-first clean architecture on branch `architecture`.

## Dependency rule

**presentation feeds domain, domain is fed by data, data never imports presentation.**

- `data/` = services + models + core helpers: all Firebase/Firestore access, streams,
  and API clients (e.g. `chat_service`, `auth_service`, `blood_data_service`,
  `server_api`).
- `domain/` = pure rules/logic with no UI and no I/O: e.g. `badge_service`,
  `assistant_nav_tracker`, `donation_quiz_dialog`.
- `presentation/` = screens, widgets, providers: UI and view state (e.g.
  `user_provider`, `locale_provider`, screen widgets).
- `core/` (at `lib/core/`) = shared constants, theme (`bl_colors`, `bl_theme`),
  utils (date/phone/maps/audio/image pipelines, `debouncer`), navigation
  (`app_navigator`, `home_tabs`), the `bl/` design-system widgets, shared models,
  and `firebase_options`.

Arrows point at the dependency direction: presentation may use domain and data,
domain may use data, data may use `core/`. No upward imports.

## Folder tree (lib/)

```
lib/
├── main.dart
├── l10n/
│   └── app_strings.dart
├── core/
│   ├── constants/        app_version, blood_groups, profile_options, profile_setup_copy
│   ├── firebase_options.dart
│   ├── models/           donor_info_row_model, more_menu_item_model
│   ├── navigation/       app_navigator, home_tabs
│   ├── theme/            bl_colors, bl_theme
│   ├── utils/            audio_pipeline, date_formatter, debouncer,
│   │                      image_pipeline, maps_launcher, phone_launcher, server_api
│   └── widgets/          option_picker_screen, option_tile,
│   │                      bl/ (banner, button, card, chips, dialogs, directory,
│   │                      field, nav, states, top_bar)
└── features/
    ├── account/
    │   ├── data/         (empty — .gitkeep)
    │   ├── domain/       (empty — .gitkeep)
    │   └── presentation/ providers: locale_provider, theme_provider
    │       ├── screens/  delete_account, donor_qr_card, language, logout,
    │       │              privacy_policy, profile_details, profile_setup
    │       │              (step1-3 + profile_setup_page widget),
    │       │              select_city, settings (+ confirmation_dialog,
    │       │              settings_page_content, settings_row), theme
    │       └── widgets/  avatar_photo_dialog, badge_chip, profile_widgets,
    │                      user_avatar
    ├── assistant/
    │   ├── data/core/constants/assistant_config
    │   ├── data/services/ assistant_service, screen_content_registry
    │   ├── domain/services/ assistant_nav_tracker
    │   └── presentation/ screens/ai_chat_screen,
    │                      services/screen_reader_registry,
    │                      widgets/assistant_commands, assistant_floating_button
    ├── auth/
    │   ├── data/core/    app_validators, auth_form_controller, auth_session,
    │   │                  text_controller_sync
    │   ├── data/services/ auth_service, avatar_service, user_service
    │   ├── domain/       (empty — .gitkeep)
    │   └── presentation/ models/user_model, providers/user_provider,
    │       ├── screens/  change_password, forget_password, login, sign_up,
    │       │              splash, verification_code, welcome
    │       └── widgets/  auth_widgets
    ├── chat/
    │   ├── data/services/ active_chat_tracker, chat_service, voice_player
    │   ├── domain/       (empty — .gitkeep)
    │   └── presentation/ screens/chat_screen, inbox_screen,
    │                      blocked_users_screen,
    │       ├── widgets/  chat_message_bubble, inbox_widgets
    ├── community/
    │   ├── data/services/ content_service, volunteer_service
    │   ├── domain/services/ badge_service
    │   └── presentation/ screens/ home (home_screen, home_content, widgets:
    │                      blood_group_chip, contribution_tile, home_bottom_nav,
    │                      home_header, home_promo_banner, home_section_header,
    │                      recent_post_card, recently_viewed_card), blog,
    │                      blog_article, campaigns, donate_us (+ donation_info_card,
    │                      donor_card), faq, guide, health_tips, announcements,
    │                      more, recent_posts, search, search_results, tags,
    │                      tag_detail, volunteer_form, work_as_volunteer
    │       └── widgets/  blog_cards, dashed_border_box, donation_age_notice,
    │                      empty_state_view, labeled_list_card, list_status_view,
    │                      more_menu_list, paged_list_view, volunteer_hero_card,
    │                      volunteer_tile
    ├── donors/
    │   ├── data/models/  directory_listing_model
    │   ├── data/services/ booking_service, directory_service
    │   ├── domain/       (empty — .gitkeep)
    │   └── presentation/ screens/ ambulance, blood_banks, blood_donate_organization,
    │                      blood_donor, compatibility, create_donor_blood,
    │                      donor_search_results, emergency
    │       └── widgets/  bank_booking_sheet, blood_donor_widgets, blood_drop,
    │                      directory_listing_card
    ├── notifications/
    │   ├── data/services/ app_prefs, notification_service, push_service,
    │   │                  weekly_digest_service
    │   ├── domain/       (empty — .gitkeep)
    │   └── presentation/ screens/notification_screen,
    │                      services/in_app_banner, in_app_notifier,
    │                      widgets/notification_widgets
    └── requests/
        ├── data/core/    donor_model
        ├── data/models/  blood_request_model, donation_record, pledge_model
        ├── data/services/ blood_data_provider, blood_data_service,
        │                  donation_service, health_log_service, leaderboard_service,
        │                  pledge_service, rating_service, thankyou_service,
        │                  watch_service
        ├── domain/widgets/ donation_quiz_dialog
        └── presentation/ screens/ blood_request, certificate, create_request,
                           governorate_demand, leaderboard, my_donations,
                           my_pledges, post_details, thankyou_wall, watchlist
           └── widgets/   health_log_dialog, user_report_dialog
```

## Feature → folder map

| Feature | data/ | domain/ | presentation/ |
|---|---|---|---|
| auth | auth/avatar/user services; validators, form controller, session | empty | user_model, user_provider; login, sign-up, welcome, splash, OTP, forget/change password |
| account | empty | empty | locale/theme providers; settings, profile + profile_setup steps, language/theme, logout, delete account, privacy, QR card, city picker, avatar/badge widgets |
| requests | blood request/donation/pledge models; blood_data, donation, health_log, leaderboard, pledge, rating, thankyou, watch services | donation_quiz_dialog | request, create-request, post-details, donations, pledges, watchlist, leaderboard, thankyou-wall, certificate, governorate-demand screens; health-log & report dialogs |
| chat | chat_service, active_chat_tracker, voice_player | empty | chat, inbox, blocked-users screens; message bubble, inbox widgets |
| donors | directory & booking services; directory_listing_model | empty | donor, blood-bank, emergency, ambulance, compatibility, create-donor, search-results screens; bank booking sheet, blood_drop, listing card |
| assistant | assistant_service, screen_content_registry, assistant_config | assistant_nav_tracker | ai_chat_screen, screen_reader_registry; assistant commands + floating button |
| notifications | notification/push/weekly-digest services, app_prefs | empty | notification_screen; in-app banner/notifier services; notification widgets |
| community | content_service, volunteer_service | badge_service | home + blog/campaigns/donate-us/volunteer/faq/guide/health-tips/announcements/tags/search/more screens; shared list/card widgets |
