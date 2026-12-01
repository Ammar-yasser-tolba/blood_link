import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/profile_options.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/maps_launcher.dart';
import '../../../../core/utils/phone_launcher.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/directory_listing_model.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../../../features/notifications/data/services/app_prefs.dart';
import '../../data/services/booking_service.dart';
import '../../data/services/directory_service.dart';
import '../widgets/bank_booking_sheet.dart';
import '../../../../core/widgets/bl/bl_button.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_field.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../../features/community/presentation/widgets/empty_state_view.dart';

/// Blood Banks directory (F10): real per-governorate MoH + hospital
/// blood banks with published working hours and a live "Open now"
/// indicator computed from those hours.
class BloodBanksScreen extends StatefulWidget {
  const BloodBanksScreen({super.key});

  @override
  State<BloodBanksScreen> createState() => _BloodBanksScreenState();
}

class _BloodBanksScreenState extends State<BloodBanksScreen> {
  late String _city;

  @override
  void initState() {
    super.initState();
    // Profile governorate first (Firestore-synced), AppPrefs fallback —
    // same precedence as the donor/request lists.
    final String profile =
        context.read<UserProvider>().user.city?.trim() ?? '';
    final String pref = AppPrefs.city ?? '';
    _city = profile.isNotEmpty && profileGovernorates.contains(profile)
        ? profile
        : (pref.isNotEmpty && profileGovernorates.contains(pref)
            ? pref
            : 'Cairo');
  }

  List<DirectoryListingModel> get _banks =>
      DirectoryService.bloodBanksFor(_city.isEmpty ? null : _city);

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final List<DirectoryListingModel> banks = _banks;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: <Widget>[
            BlTopBar(title: t(context, 'Blood Banks')),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: <Widget>[
                  BlDropdownField<String>(
                    label: t(context, 'Governorate'),
                    hint: t(context, 'Select governorate'),
                    items: profileGovernorates,
                    value: profileGovernorates.contains(_city)
                        ? _city
                        : null,
                    onChanged: (String? value) {
                      if (value != null) setState(() => _city = value);
                    },
                  ),
                  const SizedBox(height: 20),
                  if (banks.isEmpty)
                    EmptyStateView(message: t(context, 'Nothing found'))
                  else
                    for (int i = 0; i < banks.length; i++) ...<Widget>[
                      // Keyed by bank id: without it the State is reused
                      // for a DIFFERENT bank when the governorate filter
                      // changes, and the late-final booking stream would
                      // keep listening to the old bank.
                      _BankCard(
                        key: ValueKey<String>(
                            BookingService.bankIdFor(banks[i])),
                        item: banks[i],
                      ),
                      if (i < banks.length - 1)
                        const SizedBox(height: 14),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BankCard extends StatefulWidget {
  const _BankCard({super.key, required this.item});

  final DirectoryListingModel item;

  @override
  State<_BankCard> createState() => _BankCardState();
}

class _BankCardState extends State<_BankCard> {
  /// Stable stream (perf round): the card rebuilds with the list, so a
  /// per-build stream used to resubscribe on every parent emission.
  late final _bookingStream =
      BookingService.myBookingStream(BookingService.bankIdFor(widget.item));

  DirectoryListingModel get item => widget.item;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool open = DirectoryService.isOpenNow(item);
    return BlCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.title,
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (item.hasHours)
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: open ? c.badgeOpenBg : c.badgeExpiredBg,
                    borderRadius:
                        BorderRadius.circular(BlTheme.radiusBadge),
                  ),
                  child: Text(
                    open
                        ? t(context, 'Open now')
                        : t(context, 'Closed now'),
                    style: tt.labelSmall?.copyWith(
                      color: open ? c.badgeOpenFg : c.badgeExpiredFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          _row(context, Icons.location_on_outlined,
              item.secondRowText),
          if (item.hasHours)
            _row(context, Icons.schedule_outlined, item.hoursLabel),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              if ((item.phone ?? '').isNotEmpty) ...<Widget>[
                Expanded(
                  child: BlButton(
                    label: t(context, 'Call Now'),
                    height: 38,
                    onPressed: () =>
                        launchPhoneDialer(context, item.phone!),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: BlButton(
                  label: t(context, 'Open in Maps'),
                  height: 38,
                  variant: BlButtonVariant.secondary,
                  onPressed: () => launchDirectoryMaps(context, item),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // T4: appointment booking — "Your booking" with cancel, or the
          // booking action opening the date/slot sheet.
          StreamBuilder<BankBooking?>(
            stream: _bookingStream,
            builder: (context, snap) {
              final BankBooking? booking = snap.data;
              if (booking != null) {
                return Row(
                  children: <Widget>[
                    Icon(Icons.event_available_outlined,
                        size: 16, color: c.badgeOpenFg),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${t(context, 'Your booking')}: ${booking.date} · ${booking.slot}',
                        style: tt.bodySmall?.copyWith(
                          color: c.badgeOpenFg,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () => BookingService.cancel(booking.id),
                      child: Text(
                        t(context, 'Cancel'),
                        style: tt.labelSmall?.copyWith(color: c.crimson),
                      ),
                    ),
                  ],
                );
              }
              return BlButton(
                label: t(context, 'Book an appointment'),
                height: 38,
                variant: BlButtonVariant.secondary,
                icon: Icons.event_outlined,
                onPressed: () =>
                    BankBookingSheet.show(context, item),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String text) {
    final BlColors c = context.bl;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 15, color: c.crimson),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: c.inkMuted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
