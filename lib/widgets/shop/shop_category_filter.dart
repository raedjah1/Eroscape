import 'package:flutter/material.dart';
import 'package:pov/models/shop_item.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/themes/constants.dart';

class ShopCategoryFilter extends StatelessWidget {
  final ItemType selectedCategory;
  final Function(ItemType) onCategorySelected;

  const ShopCategoryFilter({
    super.key,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            'Categories',
            style: TextStyle(
              fontFamily: AppFonts.gilroyBold,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              for (final category in ItemType.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => onCategorySelected(category),
                        borderRadius: BorderRadius.circular(20),
                        splashColor: theme.colorScheme.primary.withOpacity(0.1),
                        highlightColor: Colors.transparent,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: selectedCategory == category
                                ? LinearGradient(
                                    colors: [
                                      primaryColorDark.withOpacity(0.8),
                                      primaryColorLight,
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: selectedCategory == category 
                                ? null 
                                : theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selectedCategory == category
                                  ? Colors.transparent
                                  : theme.colorScheme.outline.withOpacity(0.3),
                              width: 1,
                            ),
                            boxShadow: selectedCategory == category
                                ? [
                                    BoxShadow(
                                      color: theme.colorScheme.primary.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    )
                                  ]
                                : null,
                          ),
                          child: Text(
                            _getFormattedCategoryName(category),
                            style: TextStyle(
                              color: selectedCategory == category
                                  ? Colors.white
                                  : theme.colorScheme.onSurface.withOpacity(0.8),
                              fontWeight: selectedCategory == category
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontFamily: AppFonts.gilroyMedium,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
  
  String _getFormattedCategoryName(ItemType category) {
    final name = category.toString().split('.').last;
    
    // Special case for 'all'
    if (name == 'all') return 'All Items';
    
    // Capitalize first letter
    return name.substring(0, 1).toUpperCase() + name.substring(1);
  }
} 