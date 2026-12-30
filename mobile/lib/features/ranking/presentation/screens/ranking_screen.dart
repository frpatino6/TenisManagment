import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../providers/ranking_providers.dart';
import '../widgets/pending_matches_panel.dart';
import '../widgets/report_match_launcher.dart';
import '../providers/ranking_user_provider.dart';
import '../widgets/ranking_podium.dart';
import '../widgets/ranking_tile.dart';
import '../widgets/my_position_bar.dart';
import '../../domain/models/user_ranking.dart';
import '../../../../core/widgets/empty_state_widget.dart';
import '../../../../core/widgets/frosted_scaffold.dart';
import '../../../../core/widgets/glass_list.dart';
import '../../../matches/domain/models/club_player.dart';

class RankingScreen extends ConsumerStatefulWidget {
  const RankingScreen({super.key});

  @override
  ConsumerState<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends ConsumerState<RankingScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(rankingUserProvider);
    final isStudent = user?.isStudent ?? false;
    final isStaff = user != null && !user.isStudent;

    return FrostedScaffold(
      title: const Text('Rankings CourtHub'),
      bottom: TabBar(
        controller: _tabController,
        tabs: const [
          Tab(text: 'Nivel (ELO)'),
          Tab(text: 'La Raza (Mensual)'),
        ],
      ),
      body: Column(
        children: [
          if (isStudent) const PendingMatchesPanel(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _RankingList(type: RankingType.elo, isStaff: isStaff),
                _RankingList(type: RankingType.race, isStaff: isStaff),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: user == null
          ? null
          : Builder(
              builder: (context) => FloatingActionButton.extended(
                onPressed: () => startMatchReport(context, isStaff: isStaff),
                icon: const Icon(Icons.add),
                label: const Text('Registrar partido'),
              ),
            ),
      bottomNavigationBar: ListenableBuilder(
        listenable: _tabController,
        builder: (context, child) {
          final type = _tabController.index == 0
              ? RankingType.elo
              : RankingType.race;
          final userRanking = ref.watch(currentUserRankingProvider(type));
          return MyPositionBar(userRanking: userRanking);
        },
      ),
    );
  }
}

class _RankingList extends ConsumerWidget {
  final RankingType type;
  final bool isStaff;

  const _RankingList({required this.type, required this.isStaff});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rankingAsync = type == RankingType.elo
        ? ref.watch(eloRankingProvider)
        : ref.watch(raceRankingProvider);

    return rankingAsync.when(
      data: (players) {
        if (players.isEmpty) {
          return const FrostedSurface(
            margin: EdgeInsets.all(16),
            child: EmptyStateWidget(
              message: 'No hay datos de ranking disponibles.',
              icon: Icons.emoji_events_outlined,
            ),
          );
        }

        final top3 = players.where((p) => p.position <= 3).toList();
        final others = players.where((p) => p.position > 3).toList();

        void report(UserRanking player) => openMatchReport(
          context,
          opponent: ClubPlayer(userId: player.userId, name: player.name),
          isStaff: isStaff,
        );

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: RankingPodium(topPlayers: top3, onPlayerTap: report),
            ),
            if (others.isNotEmpty)
              GlassSliverList(
                itemCount: others.length,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemBuilder: (context, index) {
                  final player = others[index];
                  return RankingTile(
                    player: player,
                    onTap: () => report(player),
                  );
                },
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 88)),
          ],
        );
      },
      loading: () => const _RankingLoadingShimmer(),
      error: (error, _) => Center(
        child: FrostedSurface(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(24),
          child: Text(
            'Error: $error',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ),
    );
  }
}

class _RankingLoadingShimmer extends StatelessWidget {
  const _RankingLoadingShimmer();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Color tone(double alpha) => Color.alphaBlend(
      scheme.onSurface.withValues(alpha: alpha),
      scheme.surface,
    );

    return Shimmer.fromColors(
      baseColor: tone(0.14),
      highlightColor: tone(0.04),
      child: ListView.builder(
        itemCount: 8,
        physics: const NeverScrollableScrollPhysics(),
        itemBuilder: (context, index) {
          if (index == 0) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _PodiumShimmer(height: 100, size: 50),
                  _PodiumShimmer(height: 130, size: 70),
                  _PodiumShimmer(height: 80, size: 40),
                ],
              ),
            );
          }
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Container(
              height: 70,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PodiumShimmer extends StatelessWidget {
  final double height;
  final double size;

  const _PodiumShimmer({required this.height, required this.size});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(height: 8),
        Container(width: 40, height: 10, color: Colors.white),
        const SizedBox(height: 4),
        Container(width: 30, height: 10, color: Colors.white),
      ],
    );
  }
}
