import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/providers/tenant_provider.dart';
import '../../../../core/widgets/frosted_panel.dart';
import '../../../preferences/domain/models/user_preferences_model.dart';
import '../../../../core/widgets/web_image.dart';

/// Widget to display favorite tenant (center) card in home screen
class FavoriteTenantCard extends ConsumerStatefulWidget {
  final FavoriteTenant tenant;

  const FavoriteTenantCard({super.key, required this.tenant});

  @override
  ConsumerState<FavoriteTenantCard> createState() => _FavoriteTenantCardState();
}

class _FavoriteTenantCardState extends ConsumerState<FavoriteTenantCard> {
  bool _switching = false;

  FavoriteTenant get tenant => widget.tenant;

  Future<void> _bookCourt() async {
    setState(() => _switching = true);
    final switched = await ref
        .read(tenantNotifierProvider.notifier)
        .switchTenant(tenant.id);
    if (!mounted) return;
    setState(() => _switching = false);

    if (!switched) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pudimos cambiar de centro. Inténtalo de nuevo.'),
        ),
      );
      return;
    }
    context.push('/book-court');
  }

  @override
  Widget build(BuildContext context) {
    final largeText = MediaQuery.textScalerOf(context).scale(10) > 13;

    return InkWell(
      onTap: () {
        // Navigate to tenant selection screen
        context.push('/select-tenant');
      },
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!largeText) ...[
                  if (tenant.logo != null && tenant.logo!.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: WebImage(
                        imageUrl: tenant.logo!,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _buildDefaultIcon(context);
                        },
                      ),
                    )
                  else
                    _buildDefaultIcon(context),
                  const Gap(16),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.favorite,
                            color: FrostedInk.of(context).danger,
                            size: 18,
                          ),
                          const Gap(4),
                          Flexible(
                            child: Text(
                              'Centro Favorito',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: FrostedInk.of(context).ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Gap(4),
                      Text(
                        tenant.name,
                        style: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: FrostedInk.of(context).ink,
                        ),
                      ),
                      Text(
                        tenant.slug,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: FrostedInk.of(context).ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Gap(16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _switching ? null : _bookCourt,
                icon: const Icon(Icons.sports_tennis, size: 18),
                label: Text(
                  'Reservar cancha',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                ),
                style: FrostedPanel.buttonStyle(context, emphasized: true),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultIcon(BuildContext context) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: FrostedInk.of(context).accent.withValues(alpha: 0.1),
      ),
      child: Icon(
        Icons.business,
        color: FrostedInk.of(context).accent,
        size: 32,
      ),
    );
  }
}
