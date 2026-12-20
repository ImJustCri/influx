import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/providers/periods/group_period_providers.dart';
import 'package:influx/widgets/full_page_loading.dart';
import 'package:intl/intl.dart';
import 'package:influx/widgets/page_padding.dart';
import '../../models/periods/base_period.dart';
import '../../providers/periods/user_period_providers.dart';
import '../../theme.dart';
import '../../widgets/periods/period_overview_card.dart';
import '../../widgets/status_container.dart';
import '../../widgets/constrained_app_bar.dart';

class PeriodsOverviewPage extends ConsumerWidget {
  final String? groupId;

  const PeriodsOverviewPage({super.key, this.groupId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isGroup = groupId != null && groupId!.isNotEmpty;

    final provider = isGroup
        ? allGroupPeriodsProvider(groupId!)
        : allUserPeriodsProvider;

    final AsyncValue<List<BasePeriod>> periodsAsync = ref.watch(provider);

    return Scaffold(
      appBar: ConstrainedAppBar(
        appBar: AppBar(
        toolbarHeight: 72,
        title: const Text("Storico dei periodi", style: AppTypography.pageTitle),
        centerTitle: true,
      ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(provider);
        },

        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: PagePadding(
            constrainWidth: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                periodsAsync.when(
                  data: (periods) {
                    final inactivePeriods = periods.where((p) => !p.isActive).toList();

                    if (inactivePeriods.isEmpty) {
                      return StatusContainer(
                        icon: LucideIcons.folder_open,
                        title: "Nessun periodo trovato",
                        description: "Non ci sono periodi passati salvati al momento.",
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: inactivePeriods.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final period = inactivePeriods[index];

                        final startDateFormatted = DateFormat('dd MMM yyyy', 'it').format(period.createdAt);
                        final endDateFormatted = DateFormat('dd MMM yyyy', 'it').format(period.endDate);

                        return PeriodOverviewCard(
                          periodStartDate: startDateFormatted,
                          periodEndDate: endDateFormatted,
                          spent: period.spent.toDouble(),
                          budget: period.budget.toDouble(),
                        );
                      },
                    );
                  },
                  loading: () => const Center(
                    child: FullPageLoading()
                  ),
                  error: (error, stackTrace) => Center(
                    child: Text(
                      "Si è verificato un errore durante il caricamento.",
                      style: AppTypography.containerBody.copyWith(color: Colors.redAccent),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}