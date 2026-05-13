import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappyfresh/app_theme.dart';
import 'package:snappyfresh/models/models.dart';
import 'package:snappyfresh/providers/filter_provider.dart';

class FilterBottomSheet extends ConsumerStatefulWidget {
  final List<Product> allProducts;
  final List<ItemGroup> categories;

  const FilterBottomSheet({
    super.key,
    required this.allProducts,
    required this.categories,
  });

  static Future<void> show(
    BuildContext context, {
    required List<Product> allProducts,
    required List<ItemGroup> categories,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UncontrolledProviderScope(
        container: ProviderScope.containerOf(context),
        child: FilterBottomSheet(
          allProducts: allProducts,
          categories: categories,
        ),
      ),
    );
  }

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  late ProductFilters _localFilters;

  @override
  void initState() {
    super.initState();
    _localFilters = ref.read(productFiltersProvider);
  }

  int get _resultCount => applyFilters(widget.allProducts, _localFilters).length;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      maxChildSize: 0.96,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              // Handle + header
              _buildHeader(),
              // Scrollable filter content
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.lg),
                  children: [
                    _buildSortSection(),
                    _buildDivider(),
                    _buildCategorySection(),
                    _buildDivider(),
                    _buildPriceSection(),
                    _buildDivider(),
                    _buildInStockSection(),
                    _buildDivider(),
                    _buildRatingSection(),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              ),
              // Sticky bottom bar
              _buildBottomBar(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 12, AppSpacing.lg, AppSpacing.md),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const Text(
                'Filter & Sort',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              if (_localFilters.hasActiveFilters)
                TextButton(
                  onPressed: () => setState(() => _localFilters = const ProductFilters()),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('Clear All', style: TextStyle(fontWeight: FontWeight.w600)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSortSection() {
    return _SectionWrapper(
      title: 'Sort By',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: SortOption.values.map((option) {
          final selected = _localFilters.sortBy == option;
          return GestureDetector(
            onTap: () => setState(() =>
                _localFilters = _localFilters.copyWith(sortBy: option)),
            child: AnimatedContainer(
              duration: AppDuration.fast,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.round),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                option.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCategorySection() {
    if (widget.categories.isEmpty) return const SizedBox.shrink();
    return _SectionWrapper(
      title: 'Category',
      child: SizedBox(
        height: 38,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: widget.categories.map((cat) {
            final selected = _localFilters.category == cat.groupCode;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () => setState(() => _localFilters = _localFilters.copyWith(
                    category: selected ? null : cat.groupCode,
                    clearCategory: selected)),
                child: AnimatedContainer(
                  duration: AppDuration.fast,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primarySoft : Colors.white,
                    borderRadius: BorderRadius.circular(AppRadius.round),
                    border: Border.all(
                      color: selected ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: Text(
                    cat.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected ? AppColors.primary : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPriceSection() {
    final min = _localFilters.minPrice ?? 0;
    final max = _localFilters.maxPrice ?? 500;
    return _SectionWrapper(
      title: 'Price Range',
      child: Column(
        children: [
          RangeSlider(
            values: RangeValues(min, max),
            min: 0,
            max: 500,
            divisions: 50,
            activeColor: AppColors.primary,
            inactiveColor: AppColors.border,
            labels: RangeLabels(
              '\$${min.toStringAsFixed(0)}',
              '\$${max.toStringAsFixed(0)}',
            ),
            onChanged: (values) => setState(() => _localFilters = _localFilters.copyWith(
                minPrice: values.start == 0 ? null : values.start,
                maxPrice: values.end == 500 ? null : values.end,
                clearMinPrice: values.start == 0,
                clearMaxPrice: values.end == 500)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('\$${min.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                Text('\$${max.toStringAsFixed(0)}',
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInStockSection() {
    return _SectionWrapper(
      title: 'Availability',
      child: SwitchListTile.adaptive(
        value: _localFilters.inStock == true,
        onChanged: (val) =>
            setState(() => _localFilters = _localFilters.copyWith(inStock: val ? true : null)),
        title: const Text(
          'In Stock Only',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        subtitle: const Text(
          'Show only products available now',
          style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
        ),
        activeThumbColor: AppColors.primary,
        activeTrackColor: AppColors.primarySoft,
        contentPadding: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildRatingSection() {
    return _SectionWrapper(
      title: 'Minimum Rating',
      child: Row(
        children: List.generate(5, (i) {
          final starNum = i + 1;
          final selected = (_localFilters.rating ?? 0) >= starNum;
          return GestureDetector(
            onTap: () => setState(() => _localFilters = _localFilters.copyWith(
                rating: _localFilters.rating == starNum ? null : starNum,
                clearRating: _localFilters.rating == starNum)),
            child: Padding(
              padding: const EdgeInsets.only(right: 4),
              child: AnimatedContainer(
                duration: AppDuration.fast,
                child: Icon(
                  selected ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: selected ? const Color(0xFFFCD34D) : AppColors.border,
                  size: 36,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildDivider() => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Divider(height: 1, color: AppColors.border.withValues(alpha: 0.5)),
      );

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.lg + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
              ),
              child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: () {
                ref.read(productFiltersProvider.notifier).setFilters(_localFilters);
                Navigator.of(context).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                elevation: 0,
              ),
              child: Text(
                'Show $_resultCount Result${_resultCount == 1 ? '' : 's'}',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionWrapper extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionWrapper({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
