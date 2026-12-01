import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/bl_colors.dart';
import '../../../../l10n/app_strings.dart';
import '../../data/services/leaderboard_service.dart';
import '../../../../core/widgets/bl/bl_card.dart';
import '../../../../core/widgets/bl/bl_top_bar.dart';
import '../../../community/presentation/widgets/empty_state_view.dart';
import '../../../community/presentation/widgets/list_status_view.dart';
import '../../../account/presentation/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/user_provider.dart';

/// Monthly leaderboard: top donors of the current month by completed
/// donations. Only donors who kept "Show me on the leaderboard" enabled
/// appear in the public list; every donor still sees their own rank in
/// the highlighted footer card.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  /// Recreated on retry — a fresh stream makes the StreamBuilder
  /// resubscribe to Firestore (a key bump alone reused the dead stream).
  late Stream<List<LeaderboardEntry>> _leaderboardStream =
      LeaderboardService.monthlyStream();

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final String? myUid = context.read<UserProvider>().uid;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            BlTopBar(title: t(context, 'Monthly Leaderboard')),
            Expanded(
              child: StreamBuilder<List<LeaderboardEntry>>(
                stream: _leaderboardStream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return ListStatusView(
                      error: true,
                      onRetry: () => setState(() =>
                          _leaderboardStream =
                              LeaderboardService.monthlyStream()),
                      child: const SizedBox(height: 120),
                    );
                  }
                  if (!snap.hasData) {
                    return const ListStatusView(
                      loading: true,
                      child: SizedBox(height: 120),
                    );
                  }
                  final List<LeaderboardEntry> all = snap.data!;
                  // Public board = opted-in donors only; rank numbers
                  // still reflect the full list so positions stay real.
                  final List<LeaderboardEntry> board = all
                      .where((e) => e.showOnLeaderboard)
                      .toList(growable: false);
                  final LeaderboardEntry? mine = myUid == null
                      ? null
                      : all.where((e) => e.uid == myUid).firstOrNull;

                  if (board.isEmpty && mine == null) {
                    return EmptyStateView(
                      message: t(context,
                          'No donations this month yet. Be the first on the board!'),
                    );
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: <Widget>[
                      Text(
                        t(context, 'Top donors this month').toUpperCase(),
                        style: tt.labelMedium?.copyWith(
                          color: c.hint,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (board.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Center(
                            child: Text(
                              t(context,
                                  'Leaderboard is hidden — donors who opted out are not shown.'),
                              style: tt.bodyMedium
                                  ?.copyWith(color: c.inkMuted),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      else
                        for (int i = 0; i < board.length; i++) ...<Widget>[
                          if (i > 0) const SizedBox(height: 8),
                          _RankRow(
                            // Rank reflects the FULL list (opted-out
                            // donors still occupy positions), not the
                            // filtered public board.
                            rank: all.indexOf(board[i]) + 1,
                            entry: board[i],
                            highlighted: board[i].uid == myUid,
                          ),
                        ],
                      if (mine != null) ...<Widget>[
                        const SizedBox(height: 16),
                        _MyRankCard(entry: mine, rank: all.indexOf(mine) + 1),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RankRow extends StatelessWidget {
  const _RankRow({
    required this.rank,
    required this.entry,
    required this.highlighted,
  });

  final int rank;
  final LeaderboardEntry entry;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    final Color medal = switch (rank) {
      1 => c.amber,
      2 => c.hint,
      3 => c.oxblood,
      _ => c.hint,
    };
    return BlCard(
      color: highlighted ? c.primarySoft : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 28,
            child: Text(
              '$rank',
              style: tt.titleMedium?.copyWith(
                color: rank <= 3 ? medal : c.hint,
                fontWeight: FontWeight.w800,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(width: 10),
          // RemoteUserAvatar resolves the donor's real photo by uid —
          // plain UserAvatar always showed the generic fallback.
          entry.uid.isEmpty
              ? const UserAvatar(size: 40)
              : RemoteUserAvatar(userId: entry.uid, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              entry.name.isEmpty
                  ? t(context, 'Deleted user')
                  : entry.name,
              style: tt.bodyLarge?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            '${entry.count} ${t(context, 'donations')}',
            style: tt.labelLarge?.copyWith(
              color: c.crimson,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// The signed-in user's own rank — always visible, even when they
/// opted out of the public board or have no entry yet.
class _MyRankCard extends StatelessWidget {
  const _MyRankCard({required this.entry, required this.rank});

  final LeaderboardEntry entry;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final BlColors c = context.bl;
    final TextTheme tt = Theme.of(context).textTheme;
    return BlCard(
      color: c.primarySoft,
      child: Row(
        children: <Widget>[
          Icon(Icons.emoji_events_outlined, color: c.crimson, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${t(context, 'Your rank')}: #$rank — ${entry.count} ${t(context, 'donations')}',
              style: tt.bodyLarge?.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
