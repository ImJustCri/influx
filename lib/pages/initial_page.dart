import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/pages/simple_loading_screen.dart';
import 'package:influx/providers/expenses/total_expenses_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/app_version_providers.dart';
import '../providers/package_info_provider.dart';
import 'auth/login.dart';
import 'main_shell_screen.dart';
import 'periods/create_period_page.dart';
import 'periods/period_ended_page.dart';
import '../providers/periods/user_period_providers.dart';
import 'update_app_page.dart';

class InitialPage extends ConsumerWidget {
  const InitialPage({super.key});

  Future<void> _deactivatePeriod(WidgetRef ref, int periodId, double totalSpent) async {
    try {
      await Supabase.instance.client
          .from('userPeriod')
          .update({'isActive': false, 'spent': totalSpent})
          .eq('id', periodId);

      ref.invalidate(activeUserPeriodProvider);
      ref.invalidate(allUserPeriodsProvider);
    } catch (e) {
      debugPrint('Errore durante la disattivazione del periodo: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch all independent providers upfront so they fetch in parallel.
    final packageInfoAsync = ref.watch(packageInfoProvider);
    final latestVersionAsync = ref.watch(latestAppVersionProvider);
    final activePeriodAsync = ref.watch(activeUserPeriodProvider);
    final allPeriodsAsync = ref.watch(allUserPeriodsProvider);

    // Combine loading/error states: show loader if any critical provider is loading.
    final isLoading = packageInfoAsync.isLoading ||
        latestVersionAsync.isLoading ||
        activePeriodAsync.isLoading ||
        allPeriodsAsync.isLoading;

    if (isLoading) {
      return const PulsingLogoLoadingScreen();
    }

    // Check for errors
    if (packageInfoAsync.hasError) {
      return Scaffold(
        body: Center(
          child: Text('Errore nel recupero info pacchetto: ${packageInfoAsync.error}'),
        ),
      );
    }
    if (latestVersionAsync.hasError) {
      return Scaffold(
        body: Center(
          child: Text('Errore nel controllo della versione dell\'app: ${latestVersionAsync.error}'),
        ),
      );
    }
    if (activePeriodAsync.hasError) {
      return Scaffold(
        body: Center(
          child: Text('Errore nel caricamento del periodo attivo: ${activePeriodAsync.error}'),
        ),
      );
    }
    if (allPeriodsAsync.hasError) {
      return Scaffold(
        body: Center(
          child: Text('Errore nel caricamento dei periodi: ${allPeriodsAsync.error}'),
        ),
      );
    }

    final packageInfo = packageInfoAsync.value!;
    final latestVersion = latestVersionAsync.value;
    final activePeriod = activePeriodAsync.value;
    final allPeriods = allPeriodsAsync.value!;

    final currentVersion = packageInfo.version;

    // Version check
    if (latestVersion != null && latestVersion.versionCode != currentVersion) {
      return UpdateAppPage(appVersion: latestVersion);
    }

    // Auth check
    final session = Supabase.instance.client.auth.currentSession;
    if (session == null) {
      return const LoginPage();
    }

    // Period logic
    if (activePeriod != null) {
      final now = DateTime.now();
      final isPeriodEnded = now.isAfter(activePeriod.endDate) ||
          now.isAtSameMomentAs(activePeriod.endDate);

      if (isPeriodEnded) {
        // Only watch totalExpenses when needed (period ended)
        final totalExpensesAsync = ref.watch(totalExpensesProvider);

        return totalExpensesAsync.when(
          data: (totalSpent) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _deactivatePeriod(
                ref,
                activePeriod.id,
                (totalSpent as num).toDouble(),
              );
            });

            return const PeriodEndedPage();
          },
          loading: () => const PulsingLogoLoadingScreen(),
          error: (error, stack) => Scaffold(
            body: Center(
              child: Text('Errore nel calcolo delle spese totali: $error'),
            ),
          ),
        );
      }

      return const MainShellScreen();
    }

    // No active period
    if (allPeriods.isEmpty) {
      return const CreatePeriodPage();
    }
    return const PeriodEndedPage();
  }
}
