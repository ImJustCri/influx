import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:influx/widgets/status_container.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/switch/grocery_model.dart';
import '../../services/groceries_service.dart';
import '../../theme.dart';
import '../../widgets/app_container.dart';
import '../../widgets/page_padding.dart';
import '../../widgets/constrained_app_bar.dart';

class GroceriesPage extends StatefulWidget {
  const GroceriesPage({super.key});

  @override
  State<GroceriesPage> createState() => _GroceriesPageState();
}

class _GroceriesPageState extends State<GroceriesPage> {
  final TextEditingController _searchController = TextEditingController();

  List<GroceryProduct> _searchResults = [];
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _launchOpenFoodFactsUrl() async {
    final uri = Uri.parse('https://world.openfoodfacts.org');

    if (!await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    )) {
      debugPrint('Could not launch $uri');
    }
  }

  Future<void> _searchProduct(String query) async {
    final cleanQuery = query.trim();

    if (cleanQuery.isEmpty) {
      if (mounted) {
        setState(() {
          _searchResults = [];
          _errorMessage = null;
          _isLoading = false;
        });
      }
      return;
    }

    setState(() {
      _searchResults = [];
      _errorMessage = null;
      _isLoading = true;
    });

    try {
      final product = GroceriesService.looksLikeBarcode(cleanQuery)
          ? await GroceriesService.searchByBarcode(cleanQuery)
          : null;

      if (product != null) {
        if (!mounted) return;

        setState(() {
          _isLoading = false;
        });

        _selectProduct(product);
        return;
      }

      final results =
      await GroceriesService.searchByKeyword(cleanQuery);

      if (!mounted) return;

      setState(() {
        _searchResults = results;
        _isLoading = false;

        if (results.isEmpty) {
          _errorMessage = 'Nessun prodotto trovato';
        }
      });
    } on OpenFoodFactsRateLimitException {
      if (!mounted) return;

      setState(() {
        _errorMessage =
        'Troppe richieste a Open Food Facts. '
            'Riprova tra un minuto.';
        _isLoading = false;
      });
    } on OpenFoodFactsServiceException {
      if (!mounted) return;

      setState(() {
        _errorMessage =
        'Open Food Facts non risponde al momento. '
            'Riprova tra poco.';
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Errore nella ricerca: $error';
        _isLoading = false;
      });
    }
  }

  void _scanBarcode() {
    final controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );

    var isProcessing = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (modalContext) {
        return FractionallySizedBox(
          heightFactor: 0.8,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20),
            ),
            child: MobileScanner(
              controller: controller,
              onDetect: (capture) {
                if (isProcessing) return;

                for (final barcode in capture.barcodes) {
                  final rawValue = barcode.rawValue;

                  if (rawValue != null && rawValue.isNotEmpty) {
                    isProcessing = true;

                    Navigator.pop(modalContext);

                    _searchController.text = rawValue;
                    _searchProduct(rawValue);
                    break;
                  }
                }
              },
            ),
          ),
        );
      },
    ).whenComplete(controller.dispose);
  }

  void _selectProduct(GroceryProduct product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      builder: (modalContext) {
        GroceryProduct currentProduct = product;
        var isModalLoading = true;
        var ecoAlternatives = <GroceryProduct>[];
        String? ecoErrorMessage;
        var hasFetched = false;

        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> loadAlternatives(
                GroceryProduct target,
                ) async {
              setModalState(() {
                currentProduct = target;
                isModalLoading = true;
                ecoErrorMessage = null;
                ecoAlternatives = [];
              });

              try {
                final alternatives =
                await GroceriesService.getEcoFriendlyAlternatives(
                  target,
                );

                if (!modalContext.mounted) return;

                setModalState(() {
                  ecoAlternatives = alternatives;
                  isModalLoading = false;
                });
              } on OpenFoodFactsRateLimitException {
                if (!modalContext.mounted) return;

                setModalState(() {
                  ecoErrorMessage =
                  'Troppe richieste a Open Food Facts. '
                      'Riprova tra un minuto.';
                  isModalLoading = false;
                });
              } on OpenFoodFactsServiceException {
                if (!modalContext.mounted) return;

                setModalState(() {
                  ecoErrorMessage =
                  'Open Food Facts non risponde al momento. '
                      'Riprova tra poco.';
                  isModalLoading = false;
                });
              } catch (error) {
                if (!modalContext.mounted) return;

                setModalState(() {
                  ecoErrorMessage =
                  'Errore nel caricamento delle alternative';
                  isModalLoading = false;
                });
              }
            }

            if (!hasFetched) {
              hasFetched = true;

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (modalContext.mounted) {
                  loadAlternatives(currentProduct);
                }
              });
            }

            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.85,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (context, scrollController) {
                return _buildProductModalContent(
                  scrollController: scrollController,
                  product: currentProduct,
                  ecoAlternatives: ecoAlternatives,
                  isLoading: isModalLoading,
                  errorMessage: ecoErrorMessage,
                  onAlternativeSelected: (alternative) async {
                    if (scrollController.hasClients) {
                      scrollController.jumpTo(0);
                    }

                    await loadAlternatives(alternative);
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: ConstrainedAppBar(
        appBar: AppBar(
          toolbarHeight: 72,
          title: const Text(
            'Alimentari',
            style: AppTypography.pageTitle,
          ),
          centerTitle: true,
          elevation: 0,
          foregroundColor: Colors.white,
        ),
      ),
      body: PagePadding(
        constrainWidth: true,
        child: _buildSearchView(),
      ),
    );
  }

  Widget _buildSearchView() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (value) {
                        if (value.isEmpty &&
                            (_searchResults.isNotEmpty ||
                                _errorMessage != null)) {
                          setState(() {
                            _searchResults = [];
                            _errorMessage = null;
                          });
                        }
                      },
                      onSubmitted: _searchProduct,
                      style: AppTypography.containerBody,
                      decoration: InputDecoration(
                        hintText: 'Barcode o nome prodotto...',
                        hintStyle:
                        AppTypography.containerBody.copyWith(
                          color:
                          AppColors.white.withValues(alpha: 0.5),
                        ),
                        border: InputBorder.none,
                        prefixIcon: Icon(
                          LucideIcons.search,
                          color:
                          AppColors.white.withValues(alpha: 0.5),
                          size: 20,
                        ),
                        suffixIcon:
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _searchController,
                          builder: (context, value, child) {
                            if (value.text.isEmpty) {
                              return const SizedBox.shrink();
                            }

                            return IconButton(
                              icon: Icon(
                                LucideIcons.x,
                                color: AppColors.white
                                    .withValues(alpha: 0.5),
                                size: 20,
                              ),
                              onPressed: () {
                                _searchController.clear();

                                setState(() {
                                  _searchResults = [];
                                  _errorMessage = null;
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  AppContainer(
                    padding: const EdgeInsets.all(4),
                    child: IconButton(
                      icon: const Icon(LucideIcons.barcode),
                      onPressed: _scanBarcode,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AppContainer(
                width: double.infinity,
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: AppTypography.containerBody.copyWith(
                      color: AppColors.white.withValues(alpha: 0.7),
                      fontSize: 12,
                    ),
                    children: [
                      const TextSpan(text: 'Dati forniti da  '),
                      TextSpan(
                        text: 'Open Food Facts',
                        style: TextStyle(
                          color: AppColors.btnBackground,
                          decoration: TextDecoration.underline,
                          fontWeight: FontWeight.w600,
                        ),
                        recognizer: TapGestureRecognizer()
                          ..onTap = _launchOpenFoodFactsUrl,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (_errorMessage != null)
            StatusContainer(
              title: _errorMessage!,
              description: "Prova a cercare qualcos'altro",
              icon: LucideIcons.search_x,
            ),
          if (_isLoading)
            const StatusContainer()
          else if (_searchResults.isNotEmpty)
            ...List.generate(_searchResults.length, (index) {
              final product = _searchResults[index];

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _buildProductCard(
                  product: product,
                  onTap: () => _selectProduct(product),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildProductCard({
    required GroceryProduct product,
    required VoidCallback onTap,
  }) {
    final grade = _normalizedGrade(product.ecoscore);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AppContainer(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildProductImage(product, size: 68),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.name,
                      style: AppTypography.containerTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (product.brand.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.brand,
                        style:
                        AppTypography.containerBody.copyWith(
                          color:
                          AppColors.white.withValues(alpha: 0.55),
                          fontSize: 13,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    if (grade != null) ...[
                      const SizedBox(height: 8),
                      _buildEcoscoreBadge(grade),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                LucideIcons.chevron_right,
                size: 18,
                color: AppColors.white.withValues(alpha: 0.25),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProductImage(
      GroceryProduct product, {
        required double size,
      }) {
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.containerBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.containerBorder,
          width: 1,
        ),
      ),
      child: Icon(
        LucideIcons.package,
        color: AppColors.white.withValues(alpha: 0.25),
        size: size * 0.4,
      ),
    );

    if (product.imageUrl.isEmpty) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppColors.containerBackground,
          border: Border.all(
            color: AppColors.containerBorder,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Image.network(
          product.imageUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;

            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return placeholder;
          },
        ),
      ),
    );
  }

  Widget _buildEcoscoreBadge(String grade) {
    final color = _getEcoscoreColor(grade);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            LucideIcons.leaf,
            color: color,
            size: 12,
          ),
          const SizedBox(width: 4),
          Text(
            'Green-Score ${grade.toUpperCase()}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductModalContent({
    required ScrollController scrollController,
    required GroceryProduct product,
    required List<GroceryProduct> ecoAlternatives,
    required bool isLoading,
    required Future<void> Function(GroceryProduct)
    onAlternativeSelected,
    String? errorMessage,
  }) {
    final grade = _normalizedGrade(product.ecoscore);

    return PagePadding(
      child: SingleChildScrollView(
        controller: scrollController,
        physics: const BouncingScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildModalHeroImage(product),
            const SizedBox(height: 24),
            Text(
              product.name,
              style: AppTypography.pageTitle,
            ),
            if (product.brand.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                product.brand,
                style: AppTypography.pageSubtitle,
              ),
            ],
            if (grade != null) ...[
              const SizedBox(height: 12),
              _buildEcoscoreBadge(grade),
            ],
            const SizedBox(height: 16),
            const Divider(
              color: AppColors.containerBorder,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  LucideIcons.leaf,
                  size: 16,
                  color: AppColors.white.withValues(alpha: 0.6),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Alternative più ecologiche',
                  style: AppTypography.containerTitle,
                ),
                if (!isLoading &&
                    errorMessage == null &&
                    ecoAlternatives.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.containerBackground,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${ecoAlternatives.length}',
                      style:
                      AppTypography.containerBody.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.white
                            .withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            if (isLoading)
              const StatusContainer()
            else if (errorMessage != null)
              _buildModalStatus(
                icon: LucideIcons.wifi_off,
                message: 'Errore!',
                description: errorMessage,
                iconColor: Colors.redAccent,
              )
            else if (ecoAlternatives.isEmpty)
                _buildModalStatus(
                  icon: LucideIcons.sprout,
                  message: 'Scelta perfetta!',
                  description:
                  "Hai già scelto l'opzione migliore "
                      'per il pianeta. Continua così!',
                  iconColor: Colors.greenAccent,
                )
              else
                ...List.generate(ecoAlternatives.length, (index) {
                  final alternative = ecoAlternatives[index];

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildProductCard(
                      product: alternative,
                      onTap: () =>
                          onAlternativeSelected(alternative),
                    ),
                  );
                }),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildModalHeroImage(GroceryProduct product) {
    const height = 300.0;

    final placeholder = Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.containerBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.containerBorder,
          width: 1,
        ),
      ),
      child: Center(
        child: Icon(
          LucideIcons.package,
          color: AppColors.white.withValues(alpha: 0.25),
          size: 44,
        ),
      ),
    );

    if (product.imageUrl.isEmpty) return placeholder;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Container(
        height: height,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.containerBackground,
          border: Border.all(
            color: AppColors.containerBorder,
            width: 1,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Image.network(
          product.imageUrl,
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;

            return const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return placeholder;
          },
        ),
      ),
    );
  }

  Widget _buildModalStatus({
    required IconData icon,
    required String message,
    required String description,
    required Color iconColor,
  }) {
    return StatusContainer(
      icon: icon,
      title: message,
      description: description,
      iconColor: iconColor,
    );
  }

  String? _normalizedGrade(String? grade) {
    if (grade == null) return null;

    var value = grade.trim().toLowerCase();

    if (value.isEmpty) return null;

    value = value.replaceFirst(
      RegExp(r'^[a-z]{2}:'),
      '',
    );

    const validGrades = {
      'a+',
      'a',
      'b',
      'c',
      'd',
      'e',
      'f',
    };

    return validGrades.contains(value) ? value : null;
  }

  Color _getEcoscoreColor(String grade) {
    switch (grade.toLowerCase()) {
      case 'a+':
      case 'a':
        return Colors.green.shade700;
      case 'b':
        return Colors.lightGreen;
      case 'c':
        return Colors.amber;
      case 'd':
        return Colors.orange;
      case 'e':
        return Colors.red;
      case 'f':
        return Colors.red.shade900;
      default:
        return Colors.grey;
    }
  }
}