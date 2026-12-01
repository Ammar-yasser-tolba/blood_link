import 'package:flutter/material.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../features/requests/data/services/blood_data_service.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../widgets/blood_donor_widgets.dart';
import '../../../../l10n/app_strings.dart';

/// Compatibility — flow screens 43 (grid view) and 44 (table view).
///
/// Fully static content: which donor blood groups are compatible with each
/// recipient blood group. The view switcher in the top bar toggles between
/// the card grid and the matrix table.
class CompatibilityScreen extends StatefulWidget {
  const CompatibilityScreen({super.key});

  @override
  State<CompatibilityScreen> createState() => _CompatibilityScreenState();
}

class _CompatibilityScreenState extends State<CompatibilityScreen> {
  bool _tableView = false;

  /// Compatibility data comes from [BloodDataService].
  static List<List<String>> get _compatibleDonors =>
      BloodDataService.compatibleDonors;
  static List<String> get _groups => BloodDataService.compatibilityGroups;

  bool _canDonate(String donor, String recipient) {
    final int recipientIndex = _groups.indexOf(recipient);
    // Bounds-check BOTH lists — they are separate static lists and a
    // desync would otherwise throw RangeError instead of answering.
    if (recipientIndex < 0 ||
        recipientIndex >= _compatibleDonors.length) {
      return false;
    }
    return _compatibleDonors[recipientIndex].contains(donor);
  }

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BlTopBar(
              title: t(context, 'Compatibility'),
              actions: [
                IconButton(
                  tooltip: _tableView ? t(context, 'Grid view') : t(context, 'Table view'),
                  icon: Icon(
                    _tableView ? Icons.grid_view_rounded : Icons.table_chart_outlined,
                    size: 22,
                    color: c.crimson,
                  ),
                  onPressed: () => setState(() => _tableView = !_tableView),
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _tableView ? _buildTable() : _buildGrid(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Grid view (43): one card per recipient blood group listing the donor
  /// groups that can give to it.
  Widget _buildGrid() {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        Text(
          t(context, 'Recipient can receive from'),
          style: tt.bodySmall?.copyWith(color: c.inkMuted),
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < _groups.length; i++) ...[
          _RecipientCard(
            recipient: _groups[i],
            // The two static lists can desync — an unguarded index here
            // throws RangeError and blanks the whole grid.
            donors: i < _compatibleDonors.length
                ? _compatibleDonors[i]
                : const <String>[],
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: 32),
      ],
    );
  }

  /// Table view (44): donor groups down the side, recipient groups across
  /// the top; a red drop marks a compatible pair.
  Widget _buildTable() {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const SizedBox(width: 44),
                  for (final group in _groups)
                    SizedBox(
                      width: 44,
                      child: Center(
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            group,
                            style: tt.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              for (final donor in _groups)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: Center(
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              donor,
                              style: tt.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                      for (final recipient in _groups)
                        SizedBox(
                          width: 44,
                          height: 30,
                          child: Center(
                            child: _canDonate(donor, recipient)
                                ? Icon(
                                    Icons.favorite,
                                    size: 14,
                                    color: c.crimson,
                                  )
                                : Icon(
                                    Icons.remove,
                                    size: 12,
                                    color: c.hint,
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 32),
      ],
    );
  }
}

class _RecipientCard extends StatelessWidget {
  const _RecipientCard({required this.recipient, required this.donors});

  final String recipient;
  final List<String> donors;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(BlTheme.radiusCard),
        border: Border.all(color: c.fieldBorder),
      ),
      child: Row(
        children: [
          BloodGroupDrop(
            bloodGroup: recipient,
            width: 44,
            height: 44,
            filled: true,
            textColor: c.onPrimary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${t(context, 'Recipient')} $recipient',
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final donor in donors)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.primarySoft,
                          borderRadius: BorderRadius.circular(BlTheme.radiusChip),
                        ),
                        child: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            donor,
                            style: tt.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: c.crimson,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
