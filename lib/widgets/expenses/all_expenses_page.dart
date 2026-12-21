import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:influx/widgets/app_container.dart';
import 'package:intl/intl.dart';
import 'package:influx/theme.dart';
import 'package:influx/widgets/page_padding.dart';
import '../../models/expense_data.dart';
import '../../models/group_member.dart';
import '../../providers/expenses/expenses_provider.dart';
import '../../widgets/expenses/expense_item.dart';
import '../status_container.dart';
import 'package:influx/widgets/constrained_app_bar.dart';

enum _SortOption { dateDesc, dateAsc, amountDesc, amountAsc }

enum _RecurringFilter { all, onlyRecurring, onlyOneOff }

class AllExpensesPage extends ConsumerStatefulWidget {
  final List<GroupMember>? members;
  final String? groupId;
  final bool? isCurrentUserGroupAdmin;
  final bool isGroupView;

  const AllExpensesPage({
    super.key,
    this.members,
    this.groupId,
    this.isCurrentUserGroupAdmin,
    required this.isGroupView,
  });

  @override
  ConsumerState<AllExpensesPage> createState() => _AllExpensesPageState();
}

class _AllExpensesPageState extends ConsumerState<AllExpensesPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  Timer? _debounceTimer;

  // Filters
  final Set<String> _selectedCategoryIds = {};
  _SortOption _sort = _SortOption.dateDesc;
  _RecurringFilter _recurringFilter = _RecurringFilter.all;
  DateTimeRange? _dateRange;
  String? _memberId;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _searchQuery = value;
        });
      }
    });
  }

  int get _activeFiltersCount {
    int count = 0;
    if (_selectedCategoryIds.isNotEmpty) count++;
    if (_sort != _SortOption.dateDesc) count++;
    if (_recurringFilter != _RecurringFilter.all) count++;
    if (_dateRange != null) count++;
    if (_memberId != null) count++;
    return count;
  }

  void _resetFilters() {
    setState(() {
      _selectedCategoryIds.clear();
      _sort = _SortOption.dateDesc;
      _recurringFilter = _RecurringFilter.all;
      _dateRange = null;
      _memberId = null;
    });
  }

  /// Helper function to group expenses by formatted date string
  Map<String, List<ExpenseData>> _groupExpensesByDate(List<ExpenseData> expenses) {
    final Map<String, List<ExpenseData>> grouped = {};

    for (final expense in expenses) {
      final DateTime date = expense.purchaseDate;
      final String dateHeader = DateFormat('dd MMMM yyyy', 'it_IT').format(date);

      grouped.putIfAbsent(dateHeader, () => []).add(expense);
    }

    return grouped;
  }

  /// Helper function to find a member by profileId
  GroupMember? _findMember(String? profileId) {
    if (widget.members == null || profileId == null) return null;

    for (final member in widget.members!) {
      if (member.id == profileId) {
        return member;
      }
    }
    return null;
  }

  /// Applies search, category, recurring, date range and member filters, then sorts
  List<ExpenseData> _applyFilters(List<ExpenseData> expenses) {
    final query = _searchQuery.trim().toLowerCase();

    final result = expenses.where((expense) {
      if (query.isNotEmpty) {
        final titleMatch = expense.title.toLowerCase().contains(query);
        final categoryMatch = expense.categoryName.toLowerCase().contains(query);
        if (!titleMatch && !categoryMatch) return false;
      }

      if (_selectedCategoryIds.isNotEmpty &&
          !_selectedCategoryIds.contains(expense.categoryId.toString())) {
        return false;
      }

      if (_recurringFilter == _RecurringFilter.onlyRecurring && !expense.isRecurring) {
        return false;
      }
      if (_recurringFilter == _RecurringFilter.onlyOneOff && expense.isRecurring) {
        return false;
      }

      if (_memberId != null && expense.profileId != _memberId) return false;

      if (_dateRange != null) {
        final d = DateTime(
          expense.purchaseDate.year,
          expense.purchaseDate.month,
          expense.purchaseDate.day,
        );
        final start = DateTime(
          _dateRange!.start.year,
          _dateRange!.start.month,
          _dateRange!.start.day,
        );
        final end = DateTime(
          _dateRange!.end.year,
          _dateRange!.end.month,
          _dateRange!.end.day,
        );
        if (d.isBefore(start) || d.isAfter(end)) return false;
      }

      return true;
    }).toList();

    switch (_sort) {
      case _SortOption.dateDesc:
        result.sort((a, b) => b.purchaseDate.compareTo(a.purchaseDate));
        break;
      case _SortOption.dateAsc:
        result.sort((a, b) => a.purchaseDate.compareTo(b.purchaseDate));
        break;
      case _SortOption.amountDesc:
        result.sort((a, b) => b.amount.compareTo(a.amount));
        break;
      case _SortOption.amountAsc:
        result.sort((a, b) => a.amount.compareTo(b.amount));
        break;
    }

    return result;
  }

  /// Unique categories present in the fetched expenses
  List<ExpenseData> _uniqueCategories(List<ExpenseData> expenses) {
    final Map<String, ExpenseData> seen = {};
    for (final e in expenses) {
      seen.putIfAbsent(e.categoryId.toString(), () => e);
    }
    final list = seen.values.toList();
    list.sort((a, b) => a.categoryName.toLowerCase().compareTo(b.categoryName.toLowerCase()));
    return list;
  }

  String _sortLabel(_SortOption option) {
    switch (option) {
      case _SortOption.dateDesc:
        return 'Più recenti';
      case _SortOption.dateAsc:
        return 'Più vecchie';
      case _SortOption.amountDesc:
        return 'Importo più alto';
      case _SortOption.amountAsc:
        return 'Importo più basso';
    }
  }

  String _recurringLabel(_RecurringFilter option) {
    switch (option) {
      case _RecurringFilter.all:
        return 'Tutte';
      case _RecurringFilter.onlyRecurring:
        return 'Solo ricorrenti';
      case _RecurringFilter.onlyOneOff:
        return 'Solo singole';
    }
  }

  String _formatRange(DateTimeRange range) {
    final f = DateFormat('dd/MM/yy', 'it_IT');
    return '${f.format(range.start)} - ${f.format(range.end)}';
  }

  Widget _sheetSectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(text, style: AppTypography.containerTitle),
    );
  }

  Future<void> _openFilterSheet() async {
    var sort = _sort;
    var recurring = _recurringFilter;
    var range = _dateRange;
    var memberId = _memberId;

    final members = widget.members ?? const <GroupMember>[];
    final showMembers = widget.isGroupView && members.isNotEmpty;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Filtri', style: AppTypography.pageTitle),

                    _sheetSectionTitle('Ordina per'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _SortOption.values.map((option) {
                        return ChoiceChip(
                          label: Text(_sortLabel(option), style: AppTypography.containerBody),
                          selected: sort == option,
                          onSelected: (_) => setSheetState(() => sort = option),
                        );
                      }).toList(),
                    ),

                    _sheetSectionTitle('Tipo di spesa'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _RecurringFilter.values.map((option) {
                        return ChoiceChip(
                          label: Text(_recurringLabel(option), style: AppTypography.containerBody),
                          selected: recurring == option,
                          onSelected: (_) => setSheetState(() => recurring = option),
                        );
                      }).toList(),
                    ),

                    _sheetSectionTitle('Periodo'),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton.icon(
                            style: TextButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: AppColors.inputBorder),
                              ),
                            ),
                            icon: const Icon(LucideIcons.calendar, size: 18),
                            label: Text(
                              range == null ? 'Seleziona intervallo' : _formatRange(range!),
                            ),
                            onPressed: () async {
                              final now = DateTime.now();
                              final picked = await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(now.year - 10),
                                lastDate: DateTime(now.year + 10),
                                initialDateRange: range,
                                locale: const Locale('it', 'IT'),
                              );
                              if (picked != null) {
                                setSheetState(() => range = picked);
                              }
                            },
                          ),
                        ),
                        if (range != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(LucideIcons.x),
                            onPressed: () => setSheetState(() => range = null),
                          ),
                        ],
                      ],
                    ),

                    if (showMembers) ...[
                      _sheetSectionTitle('Membro'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text('Tutti', style: AppTypography.containerBody),
                            selected: memberId == null,
                            onSelected: (_) => setSheetState(() => memberId = null),
                          ),
                          ...members.map((member) {
                            return ChoiceChip(
                              label: Text(member.name, style: AppTypography.containerBody),
                              selected: memberId == member.id,
                              onSelected: (_) => setSheetState(() => memberId = member.id),
                            );
                          }),
                        ],
                      ),
                    ],

                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(32),
                              ),
                            ),
                            onPressed: () {
                              _resetFilters();
                              Navigator.pop(sheetContext);
                            },
                            child: const Text('Reimposta'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _sort = sort;
                                _recurringFilter = recurring;
                                _dateRange = range;
                                _memberId = memberId;
                              });
                              Navigator.pop(sheetContext);
                            },
                            child: const Text('Applica', style: TextStyle(color: AppColors.white)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildExpenseItem(ExpenseData expense) {
    final matchingMember = _findMember(expense.profileId);

    return ExpenseItem(
      categoryColor: expense.categoryColor,
      categoryIcon: expense.categoryIcon,
      categoryName: expense.categoryName,
      title: expense.title,
      amount: expense.amount,
      purchaseDate: expense.purchaseDate,
      description: expense.description,
      groupName: expense.groupName,
      expenseId: expense.id,
      categoryId: expense.categoryId,
      profileId: expense.profileId,
      isCurrentUserGroupAdmin: widget.isCurrentUserGroupAdmin,
      userName: matchingMember?.name,
      userPfp: matchingMember?.avatarImageUrl,
      isGroupView: widget.isGroupView,
      isRecurring: expense.isRecurring,
    );
  }

  Widget _buildFilterButton() {
    final count = _activeFiltersCount;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.inputBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AppColors.inputBorder, width: 1),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: _openFilterSheet,
            child: const SizedBox(
              width: 52,
              height: 52,
              child: Icon(LucideIcons.sliders_horizontal, color: AppColors.white),
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            top: -6,
            right: -6,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppColors.btnBackground,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCategoryChips(List<ExpenseData> expenses) {
    final categories = _uniqueCategories(expenses);
    if (categories.length < 2) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        height: 40,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, index) {
            final category = categories[index];
            final id = category.categoryId.toString();
            final selected = _selectedCategoryIds.contains(id);

            return FilterChip(
              label: Text(category.categoryName, style: AppTypography.containerBody),
              selected: selected,
              onSelected: (value) {
                setState(() {
                  if (value) {
                    _selectedCategoryIds.add(id);
                  } else {
                    _selectedCategoryIds.remove(id);
                  }
                });
              },
            );
          },
        ),
      ),
    );
  }

  /// Small removable chips summarising the active non-category filters
  Widget _buildActiveFiltersRow() {
    final chips = <Widget>[];

    if (_sort != _SortOption.dateDesc) {
      chips.add(_activeChip(_sortLabel(_sort), () => setState(() => _sort = _SortOption.dateDesc)));
    }
    if (_recurringFilter != _RecurringFilter.all) {
      chips.add(_activeChip(
        _recurringLabel(_recurringFilter),
        () => setState(() => _recurringFilter = _RecurringFilter.all),
      ));
    }
    if (_dateRange != null) {
      chips.add(_activeChip(_formatRange(_dateRange!), () => setState(() => _dateRange = null)));
    }
    if (_memberId != null) {
      final member = _findMember(_memberId);
      chips.add(_activeChip(member?.name ?? 'Membro', () => setState(() => _memberId = null)));
    }

    if (chips.isEmpty && _selectedCategoryIds.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ...chips,
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
            ),
            onPressed: _resetFilters,
            child: const Text('Rimuovi filtri', style: TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }

  Widget _activeChip(String label, VoidCallback onDeleted) {
    return InputChip(
      label: Text(label, style: AppTypography.containerBody),
      deleteIcon: const Icon(LucideIcons.x, size: 14),
      deleteIconColor: AppColors.whiteDim,
      onDeleted: onDeleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final expensesAsync = widget.groupId != null
        ? ref.watch(fetchExpensesByGroupProvider(widget.groupId!))
        : ref.watch(fetchExpenses);

    Future<void> refreshExpenses() async {
      if (widget.groupId != null) {
        ref.invalidate(fetchExpensesByGroupProvider(widget.groupId!));
      } else {
        ref.invalidate(activePeriodExpensesProvider);
      }
    }

    return Scaffold(
      appBar: ConstrainedAppBar(
        appBar: AppBar(
        toolbarHeight: 72,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      ),
      body: RefreshIndicator(
        onRefresh: refreshExpenses,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: PagePadding(
            constrainWidth: true,
            child: expensesAsync.when(
              data: (expenses) {
                if (expenses.isEmpty) {
                  return StatusContainer(
                    icon: LucideIcons.book_search,
                    title: "Niente da vedere qui",
                    description: "Che ne dici di aggiungere una nuova spesa?",
                  );
                }

                // Apply all filters + sorting before splitting
                final filteredExpenses = _applyFilters(expenses);

                // Separate recurring and non-recurring expenses
                final recurringExpenses = filteredExpenses.where((e) => e.isRecurring).toList();
                final nonRecurringExpenses = filteredExpenses.where((e) => !e.isRecurring).toList();

                final sortByDate =
                    _sort == _SortOption.dateDesc || _sort == _SortOption.dateAsc;
                final groupedExpenses =
                sortByDate ? _groupExpensesByDate(nonRecurringExpenses) : <String, List<ExpenseData>>{};

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tutte le spese', style: AppTypography.pageTitle),
                    Text('Aggiunte in questo periodo', style: AppTypography.pageSubtitle),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            onChanged: _onSearchChanged,
                            decoration: InputDecoration(
                              hintText: 'Cerca per titolo o categoria',
                              prefixIcon: const Icon(LucideIcons.search),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                icon: const Icon(LucideIcons.x),
                                onPressed: () {
                                  _debounceTimer?.cancel();
                                  setState(() {
                                    _searchController.clear();
                                    _searchQuery = '';
                                  });
                                },
                              )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        _buildFilterButton(),
                      ],
                    ),
                    _buildCategoryChips(expenses),
                    _buildActiveFiltersRow(),
                    const SizedBox(height: 24),

                    if (filteredExpenses.isEmpty)
                      StatusContainer(
                        icon: LucideIcons.book_search,
                        title: "Nessun risultato",
                        description: "Nessuna spesa corrisponde alla ricerca o ai filtri.",
                      ),

                    if (recurringExpenses.isNotEmpty) ...[
                      AppContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Text(
                                "Spese ricorrenti",
                                style: AppTypography.containerTitle,
                              ),
                            ),
                            ...recurringExpenses.map(_buildExpenseItem),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: AppColors.containerBorder),
                      const SizedBox(height: 16),
                    ],

                    // Sorted by amount: single flat list
                    if (!sortByDate && nonRecurringExpenses.isNotEmpty)
                      AppContainer(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0),
                              child: Text(
                                _sortLabel(_sort),
                                style: AppTypography.containerTitle,
                              ),
                            ),
                            ...nonRecurringExpenses.map(_buildExpenseItem),
                          ],
                        ),
                      ),

                    // Sorted by date: grouped by day
                    ...groupedExpenses.entries.map((entry) {
                      final dateLabel = entry.key;
                      final dayExpenses = entry.value;

                      return Column(
                        children: [
                          AppContainer(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                                  child: Text(
                                    dateLabel,
                                    style: AppTypography.containerTitle,
                                  ),
                                ),
                                ...dayExpenses.map(_buildExpenseItem),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      );
                    }),
                  ],
                );
              },
              loading: () => const Center(
                child: CircularProgressIndicator(),
              ),
              error: (error, stackTrace) => Center(
                child: Text('Error: $error'),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
