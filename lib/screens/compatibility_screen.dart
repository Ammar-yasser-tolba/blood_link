import 'package:flutter/material.dart';

import '../core/app_colors.dart';
import '../core/app_dimens.dart';
import '../core/app_text_styles.dart';
import '../widgets/blood_donor_widgets.dart';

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

  /// Donor groups compatible with each recipient group (index = recipient,
  /// order matches [_groups]).
  static const List<List<String>> _compatibleDonors = <List<String>>[
    <String>['O-'], // O-
    <String>['O-', 'O+'], // O+
    <String>['O-', 'A-'], // A-
    <String>['O-', 'O+', 'A-', 'A+'], // A+
    <String>['O-', 'B-'], // B-
    <String>['O-', 'O+', 'B-', 'B+'], // B+
    <String>['O-', 'A-', 'B-', 'AB-'], // AB-
    <String>['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'], // AB+
  ];

  static const List<String> _groups = <String>[
    'O-',
    'O+',
    'A-',
    'A+',
    'B-',
    'B+',
    'AB-',
    'AB+',
  ];

  bool _canDonate(String donor, String recipient) {
    final int recipientIndex = _groups.indexOf(recipient);
    if (recipientIndex < 0) return false;
    return _compatibleDonors[recipientIndex].contains(donor);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.screenPadding,
                ),
                child: _tableView ? _buildTable() : _buildGrid(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return SizedBox(
      height: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 8,
            child: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new,
                size: 20,
                color: AppColors.text,
              ),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const Center(
            child: Text(
              'Compatibility',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.text,
                letterSpacing: -0.3,
              ),
            ),
          ),
          Positioned(
            right: 8,
            child: IconButton(
              tooltip: _tableView ? 'Grid view' : 'Table view',
              icon: Icon(
                _tableView ? Icons.grid_view_rounded : Icons.table_chart_outlined,
                size: 22,
                color: AppColors.primary,
              ),
              onPressed: () => setState(() => _tableView = !_tableView),
            ),
          ),
        ],
      ),
    );
  }

  /// Grid view (43): one card per recipient blood group listing the donor
  /// groups that can give to it.
  Widget _buildGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Text(
          'Recipient can receive from',
          style: AppTextStyles.bodyMuted,
        ),
        const SizedBox(height: 14),
        for (int i = 0; i < _groups.length; i++) ...[
          _RecipientCard(
            recipient: _groups[i],
            donors: _compatibleDonors[i],
          ),
          const SizedBox(height: 12),
        ],
        const SizedBox(height: AppDimens.xl),
      ],
    );
  }

  /// Table view (44): donor groups down the side, recipient groups across
  /// the top; a red drop marks a compatible pair.
  Widget _buildTable() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
                        child: Text(
                          group,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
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
                          child: Text(
                            donor,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.text,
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
                                ? const Icon(
                                    Icons.favorite,
                                    size: 14,
                                    color: AppColors.primary,
                                  )
                                : const Icon(
                                    Icons.remove,
                                    size: 12,
                                    color: AppColors.hint,
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.xl),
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
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.formBorder),
      ),
      child: Row(
        children: [
          BloodGroupDrop(
            bloodGroup: recipient,
            width: 44,
            height: 44,
            filled: true,
            textColor: Colors.white,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recipient $recipient',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.text,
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
                          color: AppColors.primaryWash,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          donor,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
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
