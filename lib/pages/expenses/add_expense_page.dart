import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:influx/models/category.dart';
import 'package:influx/providers/expenses/expenses_provider.dart';
import 'package:influx/providers/expenses/total_expenses_provider.dart';
import 'package:influx/services/ocr_service.dart';
import 'package:influx/widgets/app_container.dart';
import 'package:influx/widgets/settings_tile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../theme.dart';
import '../../widgets/category_picker_modal.dart';
import '../../widgets/expenses/add/group_selection_section.dart';
import '../../widgets/expenses/add/scan_instructions_modal.dart';
import '../../widgets/expenses/expense_type_helpers.dart';
import '../../widgets/page_padding.dart';
import '../../widgets/constrained_app_bar.dart';

class AddExpensePage extends ConsumerStatefulWidget {
  final bool initialIsGroup;
  final String? expenseId;

  const AddExpensePage({
    super.key,
    this.initialIsGroup = false,
    this.expenseId,
  });

  @override
  ConsumerState<AddExpensePage> createState() => _AddExpensePageState();
}

class _AddExpensePageState extends ConsumerState<AddExpensePage> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final OcrService _ocrService = OcrService();

  late bool isGroup;
  late DateTime selectedDateTime;
  bool isRecurring = false;
  String? selectedGroupId;
  bool _isLoading = false;
  bool _isInitializing = false;

  bool get _isEditing => widget.expenseId != null;

  List<CategoryModel> categories = [];
  CategoryModel? selectedCategory;

  @override
  void initState() {
    super.initState();

    isGroup = widget.initialIsGroup;
    selectedDateTime = DateTime.now();

    if (_isEditing) {
      _isInitializing = true;
      _loadExpense();
    }

    loadCategory();
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    amountController.dispose();
    super.dispose();
  }

  Future<void> loadCategory() async {
    final result = await Supabase.instance.client.from('category').select();

    if (!mounted) return;

    setState(() {
      categories =
          result.map((item) => CategoryModel.fromJson(item)).toList();
    });
  }

  Future<void> _loadExpense() async {
    try {
      final response = await Supabase.instance.client
          .from('expense')
          .select('*, category(*)')
          .eq('id', widget.expenseId!)
          .single();

      final categoryData = response['category'];
      final category =
      categoryData is List ? categoryData.firstOrNull : categoryData;

      if (!mounted) return;

      setState(() {
        nameController.text = response['name'] as String? ?? '';
        descriptionController.text =
            response['description'] as String? ?? '';
        amountController.text =
            (response['amount'] as num?)?.toString() ?? '';

        selectedCategory = category == null
            ? null
            : CategoryModel.fromJson(
          Map<String, dynamic>.from(category as Map),
        );

        isGroup = response['group_id'] != null;
        selectedGroupId = response['group_id'] as String?;
        isRecurring = response['isRecurring'] as bool? ?? false;
        selectedDateTime =
            DateTime.parse(response['created_at'] as String).toLocal();
        _isInitializing = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _isInitializing = false);
      _showSnackBar('Errore durante il caricamento: $error');
      Navigator.of(context).pop();
    }
  }

  Widget _pickerBuilder(BuildContext context, Widget? child) {
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: const ColorScheme.dark(
          primary: AppColors.btnBackground,
          onPrimary: AppColors.white,
          surface: AppColors.inputBackground,
          onSurface: AppColors.white,
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: AppColors.inputBackground,
        ),
      ),
      child: child!,
    );
  }

  Future<void> _selectDateTime() async {
    final now = DateTime.now();
    final firstDate = DateTime(2000);
    var initialDate = selectedDateTime;

    if (initialDate.isBefore(firstDate)) initialDate = firstDate;
    if (initialDate.isAfter(now)) initialDate = now;

    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: now,
      builder: _pickerBuilder,
    );

    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selectedDateTime),
      builder: _pickerBuilder,
    );

    if (pickedTime == null || !mounted) return;

    final newDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    if (newDateTime.isAfter(DateTime.now())) {
      _showSnackBar('Non puoi inserire una spesa nel futuro');
      return;
    }

    setState(() => selectedDateTime = newDateTime);
  }

  void _showScanInstructions() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const ScanInstructionsModal(),
    );
  }

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      elevation: 0,
      builder: (context) {
        return CategoryPickerModal(
          categories: categories,
          selectedCategory: selectedCategory,
          onCategorySelected: (category) {
            setState(() {
              selectedCategory = category;
            });

            Navigator.pop(context);
          },
        );
      },
    );
  }

  Future<void> _handleOcrScan() async {
    final result = await _ocrService.extractTotalFromReceipt();

    if (!mounted) return;

    if (result == null || (result.total == null && result.title == null)) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (BuildContext context) {
          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Risultato OCR",
                  style: AppTypography.containerBody,
                ),
                const SizedBox(height: 16),
                Flexible(
                  child: SingleChildScrollView(
                    child: Text(
                      "Impossibile leggere lo scontrino. Riprova.",
                      style: AppTypography.budgetIndicator.copyWith(
                        fontSize: 18,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text("Chiudi"),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      );
    } else {
      if (result.total != null) {
        amountController.text = result.total!;
      }

      if (result.title != null) {
        nameController.text = result.title!;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dati estratti con successo dallo scontrino!'),
        ),
      );
    }
  }

  Future<void> _saveExpense() async {
    final name = nameController.text.trim();
    final cleanAmountText = amountController.text.replaceAll(',', '.');
    final amount = double.tryParse(cleanAmountText);

    if (name.isEmpty) {
      _showSnackBar('Inserisci un nome per la spesa');
      return;
    }

    if (amount == null || amount <= 0) {
      _showSnackBar('Inserisci un importo valido');
      return;
    }

    if (selectedCategory == null) {
      _showSnackBar('Seleziona una categoria');
      return;
    }

    if (isGroup && selectedGroupId == null) {
      _showSnackBar('Seleziona un gruppo per la spesa');
      return;
    }

    if (selectedDateTime.isAfter(DateTime.now())) {
      _showSnackBar('Non puoi inserire una spesa nel futuro');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;

      if (user == null) throw Exception('Utente non autenticato');

      final expenseData = <String, dynamic>{
        'name': name,
        'description': descriptionController.text.trim(),
        'category_id': selectedCategory!.id,
        'group_id': isGroup ? selectedGroupId : null,
        'amount': amount,
        'isRecurring': isRecurring,
        'created_at': selectedDateTime.toUtc().toIso8601String(),
      };

      if (_isEditing) {
        final updatedRows = await client
            .from('expense')
            .update(expenseData)
            .eq('id', widget.expenseId!)
            .select('id');

        if (updatedRows.isEmpty) {
          throw Exception('Spesa non trovata o modifica non consentita');
        }
      } else {
        expenseData['profile_id'] = user.id;
        await client.from('expense').insert(expenseData);
      }

      ref.invalidate(activePeriodExpensesProvider);
      ref.invalidate(totalExpensesProvider);
      ref.invalidate(fetchExpensesByGroupProvider);
      ref.invalidate(fetchExpensesByCategoryGroupProvider);
      ref.invalidate(fetchExpensesByUserAndGroupProvider);
      ref.invalidate(fetchLatestInactivePeriodExpenses);
      ref.invalidate(fetchInactivePeriodExpensesByCategory);
      ref.invalidate(totalGroupExpensesProvider);

      if (!mounted) return;

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Errore durante il salvataggio: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSnackBar(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sectionBorderSide = BorderSide(
      color: AppColors.containerBorder,
      width: 1,
    );

    return Scaffold(
      appBar: ConstrainedAppBar(
        appBar: AppBar(
          title: Text(_isEditing ? 'Modifica spesa' : 'Aggiungi Spesa'),
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(LucideIcons.x),
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ),
      body: PagePadding(
        constrainWidth: true,
        child: _isInitializing
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      spacing: 0,
                      children: [
                        AppContainer(
                          width: double.infinity,
                          customBorderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(32),
                            topRight: Radius.circular(32),
                          ),
                          border: Border(
                            top: sectionBorderSide,
                            left: sectionBorderSide,
                            right: sectionBorderSide,
                            bottom: BorderSide.none,
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            spacing: 12,
                            children: [
                              Text(
                                'Importo spesa',
                                style: AppTypography.containerBody,
                              ),
                              Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: amountController,
                                      keyboardType:
                                      const TextInputType
                                          .numberWithOptions(
                                        decimal: true,
                                      ),
                                      style:
                                      AppTypography.budgetIndicator,
                                      decoration: InputDecoration(
                                        hintText: '0,00',
                                        hintStyle: AppTypography
                                            .budgetIndicator
                                            .copyWith(
                                          color: AppColors.white
                                              .withValues(alpha: 0.3),
                                        ),
                                        fillColor: Colors.transparent,
                                        border: InputBorder.none,
                                        enabledBorder: InputBorder.none,
                                        focusedBorder: InputBorder.none,
                                        contentPadding: EdgeInsets.zero,
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '€ ',
                                    style: AppTypography.budgetIndicator
                                        .copyWith(
                                      color: AppColors.white.withValues(
                                        alpha: 0.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        AppContainer(
                          width: double.infinity,
                          customBorderRadius: BorderRadius.zero,
                          border: Border(
                            top: sectionBorderSide,
                            left: sectionBorderSide,
                            right: sectionBorderSide,
                            bottom: BorderSide.none,
                          ),
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                spacing: 8,
                                children: [
                                  Text(
                                    'Nome',
                                    style:
                                    AppTypography.containerBody,
                                  ),
                                  TextField(
                                    controller: nameController,
                                    style:
                                    AppTypography.containerTitle,
                                    decoration: InputDecoration(
                                      hintText:
                                      'Es. Pranzo, Benzina...',
                                      hintStyle: AppTypography
                                          .containerBody
                                          .copyWith(
                                        color: AppColors.white
                                            .withValues(alpha: 0.3),
                                      ),
                                      fillColor: Colors.transparent,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      isDense: true,
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding:
                                const EdgeInsets.symmetric(
                                  vertical: 12.0,
                                ),
                                child: Divider(
                                  height: 1,
                                  thickness: 1,
                                  color: AppColors.white
                                      .withValues(alpha: 0.1),
                                ),
                              ),
                              Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                spacing: 8,
                                children: [
                                  Text(
                                    'Descrizione',
                                    style:
                                    AppTypography.containerBody,
                                  ),
                                  TextField(
                                    controller: descriptionController,
                                    style:
                                    AppTypography.containerTitle,
                                    maxLines: 2,
                                    decoration: InputDecoration(
                                      hintText: 'Aggiungi note...',
                                      hintStyle: AppTypography
                                          .containerBody
                                          .copyWith(
                                        color: AppColors.white
                                            .withValues(alpha: 0.3),
                                      ),
                                      fillColor: Colors.transparent,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                      isDense: true,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        InkWell(
                          onTap: _selectDateTime,
                          borderRadius: BorderRadius.zero,
                          child: AppContainer(
                            width: double.infinity,
                            customBorderRadius: BorderRadius.zero,
                            border: Border(
                              top: sectionBorderSide,
                              left: sectionBorderSide,
                              right: sectionBorderSide,
                              bottom: BorderSide.none,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppColors.btnBackground
                                        .withValues(alpha: 0.15),
                                    borderRadius:
                                    BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    LucideIcons.calendar,
                                    size: 20,
                                    color: AppColors.btnBackground,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    spacing: 2,
                                    children: [
                                      Text(
                                        DateFormat(
                                          'd MMMM yyyy • HH:mm',
                                          'it_IT',
                                        ).format(selectedDateTime),
                                        style: AppTypography
                                            .containerTitle,
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  LucideIcons.chevron_right,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: _showCategoryPicker,
                          child: AppContainer(
                            width: double.infinity,
                            customBorderRadius:
                            const BorderRadius.only(
                              bottomLeft: Radius.circular(32),
                              bottomRight: Radius.circular(32),
                            ),
                            border: Border(
                              top: sectionBorderSide,
                              left: sectionBorderSide,
                              right: sectionBorderSide,
                              bottom: sectionBorderSide,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: selectedCategory != null
                                        ? Color(
                                      int.parse(
                                        selectedCategory!.color,
                                        radix: 16,
                                      ),
                                    ).withValues(alpha: 0.15)
                                        : AppColors.btnBackground
                                        .withValues(alpha: 0.15),
                                    borderRadius:
                                    BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    selectedCategory != null
                                        ? getIconFromName(
                                      selectedCategory!.icon,
                                    )
                                        : LucideIcons.tag,
                                    size: 20,
                                    color: selectedCategory != null
                                        ? Color(
                                      int.parse(
                                        selectedCategory!.color,
                                        radix: 16,
                                      ),
                                    )
                                        : AppColors.btnBackground,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    selectedCategory?.name ??
                                        'Seleziona Categoria',
                                    style: AppTypography.containerTitle
                                        .copyWith(
                                      color: selectedCategory != null
                                          ? AppColors.white
                                          : AppColors.white.withValues(
                                        alpha: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                                const Icon(
                                  LucideIcons.chevron_down,
                                  color: Colors.white54,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    AppContainer(
                      width: double.infinity,
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.btnBackground
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(
                              LucideIcons.calendar_range,
                              size: 20,
                              color: AppColors.btnBackground,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              'Spesa Ricorrente',
                              style: AppTypography.containerTitle,
                            ),
                          ),
                          Switch(
                            value: isRecurring,
                            onChanged: (value) {
                              setState(() {
                                isRecurring = value;
                              });
                            },
                          ),
                        ],
                      ),
                    ),

                    GroupSelectionSection(
                      isGroup: isGroup,
                      selectedGroupId: selectedGroupId,
                      onToggleChanged: (value) {
                        setState(() {
                          isGroup = value;

                          if (!isGroup) {
                            selectedGroupId = null;
                          }
                        });
                      },
                      onGroupSelected: (groupId) {
                        setState(() {
                          selectedGroupId = groupId;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            if (!_isEditing) ...[
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: SettingsTile(
                      icon: LucideIcons.qr_code,
                      title: 'Scansiona scontrino',
                      onTap: _handleOcrScan,
                    ),
                  ),
                  AppContainer(
                    padding: const EdgeInsets.all(4),
                    child: IconButton(
                      icon: const Icon(LucideIcons.info),
                      onPressed: _showScanInstructions,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveExpense,
                child: _isLoading
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
                    : Text(
                  _isEditing
                      ? 'Salva modifiche'
                      : 'Aggiungi spesa',
                  style:
                  AppTypography.containerTitle.copyWith(
                    color: AppColors.white,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}