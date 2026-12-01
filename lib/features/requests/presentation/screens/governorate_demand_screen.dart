import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/profile_options.dart';
import '../../data/core/donor_model.dart';
import '../../../../core/theme/bl_colors.dart';
import '../../../../core/theme/bl_theme.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/models/blood_request_model.dart';
import '../../../../core/navigation/app_navigator.dart';
import '../../data/services/blood_data_provider.dart';
import '../../data/services/blood_data_service.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import 'blood_request_screen.dart';

/// F18: Governorate demand ranking — orders Egyptian governorates by
/// live open-request count and by blood groups whose local donor supply
/// is low, so donors can see where help is needed most. Tapping a row
/// opens that governorate's open request list.
class GovernorateDemandScreen extends StatelessWidget {
  const GovernorateDemandScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final BloodDataProvider data = context.watch<BloodDataProvider>();

    final List<BloodRequestModel> open = data.visibleRequests
        .where((BloodRequestModel r) => r.isOpen && !r.isExpired)
        .toList();

    final List<_GovDemand> rows = <_GovDemand>[
      for (final String gov in profileGovernorates)
        _GovDemand.compute(gov, open, data.donors),
    ]..sort((a, b) {
        // Needed-most first: low-supply groups, then raw open volume.
        final int cmp = b.neededGroups.length
            .compareTo(a.neededGroups.length);
        if (cmp != 0) return cmp;
        return b.openRequests.compareTo(a.openRequests);
      });

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Where blood is needed')),
            Expanded(
              child: rows.isEmpty
                  ? Center(
                      child: Text(
                        t(context, 'No governorates found.'),
                        style: tt.bodyMedium?.copyWith(color: c.hint),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: rows.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 10),
                      itemBuilder: (BuildContext context, int i) =>
                          _DemandRow(
                        rank: i + 1,
                        demand: rows[i],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GovDemand {
  _GovDemand({
    required this.governorate,
    required this.openRequests,
    required this.neededGroups,
  });

  final String governorate;
  final int openRequests;

  /// Blood groups requested in this governorate with fewer than 2
  /// available local donors — the "needed most" signal.
  final List<String> neededGroups;

  factory _GovDemand.compute(
    String gov,
    List<BloodRequestModel> open,
    List<DonorModel> donors,
  ) {
    // cityKey resolves Arabic/legacy spellings to the canonical
    // governorate key — raw lowercase compare silently undercounted
    // requests and donors stored under a different spelling.
    bool sameGov(String? city) =>
        BloodDataService.cityKey(city) == BloodDataService.cityKey(gov);
    final List<BloodRequestModel> local = open.where((r) => sameGov(r.city)).toList();
    final Set<String> groups = <String>{
      for (final r in local)
        if ((r.bloodType).isNotEmpty) r.bloodType,
    };
    final List<String> needed = <String>[
      for (final String g in groups)
        if (donors
                .where((d) =>
                    sameGov(d.city) &&
                    d.available &&
                    d.bloodGroup == g)
                .length <
            2)
          g,
    ]..sort();
    return _GovDemand(
      governorate: gov,
      openRequests: local.length,
      neededGroups: needed,
    );
  }
}

class _DemandRow extends StatelessWidget {
  const _DemandRow({required this.rank, required this.demand});

  final int rank;
  final _GovDemand demand;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final bool hot = demand.neededGroups.isNotEmpty;
    return BlCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () => AppNavigator.push(
        context,
        BloodRequestScreen(
          initialGovernorate: demand.governorate,
          allGroups: true,
        ),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hot ? c.badgeUrgentBg : c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$rank',
              style: tt.labelMedium?.copyWith(
                color: hot ? c.badgeUrgentFg : c.primarySoftFg,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  demand.governorate,
                  style: tt.titleSmall?.copyWith(
                    color: c.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '${demand.openRequests} ${t(context, 'open requests')}',
                  style: tt.bodySmall?.copyWith(color: c.hint),
                ),
                if (demand.neededGroups.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: <Widget>[
                      for (final String g in demand.neededGroups)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.badgeUrgentBg,
                            borderRadius:
                                BorderRadius.circular(BlTheme.radiusBadge),
                          ),
                          child: Text(
                            '${t(context, 'Needs')} $g',
                            style: tt.labelSmall?.copyWith(
                              color: c.badgeUrgentFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: c.hint,
          ),
        ],
      ),
    );
  }
}
