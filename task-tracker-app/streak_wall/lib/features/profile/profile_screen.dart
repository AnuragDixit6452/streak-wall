import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import '../../app/app_theme.dart';
import '../../core/graphql/graphql_service.dart';
import '../../core/graphql/graphql_operations.dart';
import '../auth/auth_provider.dart';
import '../auth/auth_state.dart';
import 'widgets/change_password_sheet.dart';

// Fetches the user's perfect-days count. autoDispose so it refreshes each
// time the tab is re-visited after the provider has been dropped.
final _perfectDaysProvider = FutureProvider.autoDispose<int>((ref) async {
  final client = ref.read(graphqlClientProvider);
  final result = await client.query(
    QueryOptions(
      document: gql(kPerfectDaysCount),
      fetchPolicy: FetchPolicy.networkOnly,
    ),
  );
  if (result.hasException) return 0;
  return result.data?['perfectDaysCount'] as int? ?? 0;
});

// ── Screen ────────────────────────────────────────────────────────────────────

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  void _openChangePassword(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangePasswordSheet(messenger: messenger),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final email = authState is AuthAuthenticated ? authState.email : '';
    final initials = email.isNotEmpty ? email[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Account',
          style: GoogleFonts.urbanist(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.md),
        children: [
          const SizedBox(height: Spacing.md),

          // ── Profile header ─────────────────────────────────────────────
          _ProfileHeader(initials: initials, email: email),
          const SizedBox(height: Spacing.md),

          // ── Consistency score ──────────────────────────────────────────
          _ConsistencyCard(perfectDays: ref.watch(_perfectDaysProvider)),
          const SizedBox(height: Spacing.lg),

          // ── Section label ──────────────────────────────────────────────
          const _SectionLabel('SECURITY'),
          const SizedBox(height: Spacing.xs),

          // ── Settings tiles ─────────────────────────────────────────────
          _AccountTile(
            icon: Icons.lock_outline_rounded,
            title: 'Change Password',
            onTap: () => _openChangePassword(context),
          ),
          const SizedBox(height: Spacing.xl),

          // ── Logout button ──────────────────────────────────────────────
          _LogoutButton(
            onTap: () => ref.read(authProvider.notifier).logout(),
          ),
          const SizedBox(height: Spacing.xl),
        ],
      ),
    );
  }
}

// ── Profile header ────────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  final String initials;
  final String email;

  const _ProfileHeader({required this.initials, required this.email});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
          vertical: Spacing.xl, horizontal: Spacing.lg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.neonGreen.withValues(alpha: 0.12),
              border: Border.all(
                color: AppColors.neonGreen.withValues(alpha: 0.4),
                width: 2,
              ),
            ),
            child: Center(
              child: Text(
                initials,
                style: GoogleFonts.urbanist(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: AppColors.neonGreen,
                ),
              ),
            ),
          ),
          const SizedBox(height: Spacing.md),
          Text(
            email,
            style: GoogleFonts.urbanist(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: Spacing.xs),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.electricBlue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: AppColors.electricBlue.withValues(alpha: 0.3),
                  width: 1),
            ),
            child: Text(
              'STREAKWALL PRO',
              style: GoogleFonts.urbanist(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.electricBlue,
                letterSpacing: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Consistency card ──────────────────────────────────────────────────────────

class _ConsistencyCard extends StatelessWidget {
  final AsyncValue<int> perfectDays;

  const _ConsistencyCard({required this.perfectDays});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Spacing.md),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.neonYellow.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: AppColors.neonYellow.withValues(alpha: 0.3), width: 1),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: AppColors.neonYellow,
              size: 24,
            ),
          ),
          const SizedBox(width: Spacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PERFECT DAYS',
                  style: GoogleFonts.urbanist(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 2),
                perfectDays.when(
                  data: (count) => Text(
                    '$count',
                    style: GoogleFonts.urbanist(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.neonYellow,
                      height: 1,
                      letterSpacing: -1,
                    ),
                  ),
                  loading: () => const SizedBox(
                    height: 32,
                    width: 32,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, __) => Text(
                    '—',
                    style: GoogleFonts.urbanist(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Days where all tasks were completed',
                  style: GoogleFonts.urbanist(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Settings tile ─────────────────────────────────────────────────────────────

class _AccountTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _AccountTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 0.5),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.electricBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: AppColors.electricBlue, size: 20),
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.urbanist(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.urbanist(
        color: AppColors.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    );
  }
}

// ── Logout button ─────────────────────────────────────────────────────────────

class _LogoutButton extends StatelessWidget {
  final VoidCallback onTap;
  const _LogoutButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.hotRed.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: AppColors.hotRed.withValues(alpha: 0.1),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md, vertical: Spacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: AppColors.hotRed.withValues(alpha: 0.25), width: 1),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.logout_rounded,
                color: AppColors.hotRed,
                size: 20,
              ),
              const SizedBox(width: Spacing.sm),
              Text(
                'Sign Out',
                style: GoogleFonts.urbanist(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.hotRed,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
