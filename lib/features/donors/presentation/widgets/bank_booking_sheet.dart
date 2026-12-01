import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/directory_listing_model.dart';
import '../../../../features/auth/presentation/providers/user_provider.dart';
import '../../data/services/booking_service.dart';
import '../../../../core/widgets/bl/bl_button.dart';

/// Blood-bank appointment booking sheet (evolution T4).
/// Pick a date + hourly slot inside the bank's published hours; the
/// user's name and blood group are prefilled from their profile. The
/// chosen day's live booking count is shown before confirming.
class BankBookingSheet extends StatefulWidget {
  const BankBookingSheet({super.key, required this.item});

  final DirectoryListingModel item;

  static Future<void> show(BuildContext context,
      DirectoryListingModel item) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BankBookingSheet(item: item),
    );
  }

  @override
  State<BankBookingSheet> createState() => _BankBookingSheetState();
}

class _BankBookingSheetState extends State<BankBookingSheet> {
  late DateTime _date = DateTime.now().add(const Duration(days: 1));
  String? _slot;
  bool _booking = false;

  /// Stable per-day stream (perf round): rebuilt only when the picked
  /// date actually changes, not on every sheet rebuild.
  Stream<int>? _dayCountStream;
  String? _dayCountKey;

  List<String> get _slots => BookingService.slotsFor(widget.item);

  /// (Re)creates the per-day count stream OUTSIDE build — build must
  /// stay side-effect free; called from initState/didUpdateWidget and
  /// after a date pick.
  void _syncDayCountStream() {
    final String key =
        '${BookingService.bankIdFor(widget.item)}|${BookingService.dateKey(_date)}';
    if (_dayCountKey == key) return;
    _dayCountKey = key;
    _dayCountStream = BookingService.dayCountStream(
        BookingService.bankIdFor(widget.item), BookingService.dateKey(_date));
  }

  @override
  void initState() {
    super.initState();
    _syncDayCountStream();
  }

  @override
  void didUpdateWidget(BankBookingSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncDayCountStream();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year, now.month, now.day)
          .add(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      setState(() {
        _date = picked;
        _slot = null; // picked day may not offer the old slot
        _syncDayCountStream();
      });
    }
  }

  Future<void> _book() async {
    final String? slot = _slot;
    if (slot == null || _booking) return;
    setState(() => _booking = true);
    final user = context.read<UserProvider>().user;
    final BookResult result = await BookingService.book(
      item: widget.item,
      userName: user.name,
      bloodGroup: user.bloodGroup,
      date: _date,
      slot: slot,
    );
    if (!mounted) return;
    setState(() => _booking = false);
    // Capture messenger AND labels BEFORE pop — the sheet's context is
    // dead afterwards (same deactivated-ancestor bug as delete-account).
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final String message = switch (result) {
      BookResult.booked => t(context, 'Appointment booked'),
      BookResult.duplicate => t(context,
          'You already have an appointment at this bank on this day.'),
      BookResult.failed => t(context, 'Could not book. Try again.'),
    };
    if (result == BookResult.booked) Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final user = context.watch<UserProvider>().user;
    // Stream identity is synced in initState/didUpdateWidget/_pickDate —
    // build only reads it.

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(BlTheme.radiusCard)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              widget.item.title,
              style: tt.titleMedium?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              '${user.name} · ${user.bloodGroup ?? ''}',
              style: tt.bodySmall?.copyWith(color: c.hint),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 16),
            // Date row.
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    t(context, 'Date'),
                    style: tt.labelMedium?.copyWith(
                      color: c.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: _pickDate,
                  icon: Icon(Icons.calendar_today_outlined,
                      size: 16, color: c.crimson),
                  label: Text(
                    formatDateLocalized(
                        _date, Localizations.localeOf(context).languageCode),
                    style: tt.labelMedium?.copyWith(color: c.crimson),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Live bookings count for the chosen day.
            StreamBuilder<int>(
              stream: _dayCountStream,
              builder: (context, snap) => Text(
                '${t(context, 'Bookings this day')}: ${snap.data ?? 0}',
                style: tt.bodySmall?.copyWith(color: c.hint),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t(context, 'Time slot'),
              style: tt.labelMedium?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final String slot in _slots)
                  _SlotChip(
                    label: slot,
                    selected: _slot == slot,
                    onTap: () => setState(() => _slot = slot),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            BlButton(
              label: _booking
                  ? t(context, 'Booking…')
                  : t(context, 'Book appointment'),
              expanded: true,
              height: 48,
              onPressed: _slot == null || _booking ? null : _book,
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(t(context, 'Cancel')),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? c.primarySoft : c.field,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? c.crimson : c.fieldBorder,
            ),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              label,
              style: tt.labelMedium?.copyWith(
                color: selected ? c.crimson : c.inkMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
