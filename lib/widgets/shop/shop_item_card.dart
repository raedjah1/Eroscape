import 'package:flutter/material.dart';
import 'package:pov/models/shop_item.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/themes/constants.dart';

class ShopItemCard extends StatefulWidget {
  final ShopItem item;
  final VoidCallback onTap;

  const ShopItemCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  State<ShopItemCard> createState() => _ShopItemCardState();
}

class _ShopItemCardState extends State<ShopItemCard> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.04).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _getTypeColor(BuildContext context, ItemType type) {
    final theme = Theme.of(context);
    
    switch (type) {
      case ItemType.digital:
        return Colors.blue;
      case ItemType.physical:
        return Colors.amber[700]!;
      case ItemType.service:
        return Colors.purple;
      default:
        return theme.colorScheme.primary;
    }
  }

  IconData _getTypeIcon(ItemType type) {
    switch (type) {
      case ItemType.digital:
        return Icons.file_copy;
      case ItemType.physical:
        return Icons.shopping_bag;
      case ItemType.service:
        return Icons.miscellaneous_services;
      default:
        return Icons.category;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final typeColor = _getTypeColor(context, widget.item.type);
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 360;
    
    // Extract metadata values if they exist
    final bool isNew = widget.item.metadata?['isNew'] == true;
    final bool isFeatured = widget.item.metadata?['isFeatured'] == true;
    final int? discountPercentage = widget.item.metadata?['discountPercentage'] as int?;
    final String? statusLabel = widget.item.metadata?['statusLabel'] as String?;
    final String status = statusLabel ?? (widget.item.isAvailable ? 'In Stock' : 'Out of Stock');
    
    return MouseRegion(
      onEnter: (_) {
        _controller.forward();
        if (mounted) setState(() => _isHovered = true);
      },
      onExit: (_) {
        _controller.reverse();
        if (mounted) setState(() => _isHovered = false);
      },
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            decoration: BoxDecoration(
              color: isDark 
                ? theme.colorScheme.surface 
                : Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _isHovered 
                      ? theme.colorScheme.primary.withOpacity(0.2)
                      : theme.colorScheme.shadow.withOpacity(0.1),
                  blurRadius: _isHovered ? 15 : 10,
                  offset: _isHovered ? const Offset(0, 5) : const Offset(0, 3),
                  spreadRadius: _isHovered ? 1 : 0,
                ),
              ],
              border: Border.all(
                color: _isHovered 
                    ? typeColor.withOpacity(0.3) 
                    : theme.colorScheme.outline.withOpacity(0.1),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    // Image Container
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: SizedBox(
                        height: isSmallScreen ? 100 : 120, // Reduced height to match shimmer
                        width: double.infinity,
                        child: widget.item.imageUrl != null
                            ? Image.network(
                                widget.item.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return _buildTypePlaceholder(typeColor);
                                },
                                loadingBuilder: (context, child, loadingProgress) {
                                  if (loadingProgress == null) return child;
                                  
                                  return _buildTypePlaceholder(typeColor);
                                },
                              )
                            : _buildTypePlaceholder(typeColor),
                      ),
                    ),
                    
                    // Type Tag
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              typeColor.withOpacity(0.9),
                              typeColor.withOpacity(0.7),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: typeColor.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _getTypeIcon(widget.item.type),
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              widget.item.type.toString().split('.').last,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                fontFamily: AppFonts.gilroyBold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    // Discount badge if available
                    if (discountPercentage != null && discountPercentage > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.red.shade700,
                                Colors.red.shade500,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.red.shade700.withOpacity(0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            '$discountPercentage% OFF',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppFonts.gilroyBold,
                            ),
                          ),
                        ),
                      ),
                      
                    // Featured or New badge if applicable
                    if (isNew || isFeatured)
                      Positioned(
                        bottom: isSmallScreen ? 30 : 40,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isNew
                                  ? [
                                      Colors.green.shade700,
                                      Colors.green.shade500,
                                    ]
                                  : [
                                      Colors.purple.shade700,
                                      Colors.purple.shade500,
                                    ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              bottomLeft: Radius.circular(16),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (isNew ? Colors.green : Colors.purple).withOpacity(0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            isNew ? 'NEW' : 'FEATURED',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppFonts.gilroyBold,
                            ),
                          ),
                        ),
                      ),
                    
                    // Price Tag
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              primaryColorDark,
                              primaryColorLight,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: theme.colorScheme.primary.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, -1),
                            ),
                          ],
                        ),
                        child: Text(
                          '\$${widget.item.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            fontFamily: AppFonts.gilroyBold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Content with fixed height to prevent layout issues
                SizedBox(
                  height: isSmallScreen ? 120 : 125, // Reduced height to match shimmer
                  child: Padding(
                    padding: const EdgeInsets.all(10), // Reduced padding
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min, // Prevent expansion
                      children: [
                        // Title with constrained height
                        SizedBox(
                          height: isSmallScreen ? 34 : 40, // Reduced height
                          child: Text(
                            widget.item.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: theme.colorScheme.onSurface,
                              fontFamily: AppFonts.gilroyBold,
                              height: 1.1, // Tighter line height
                              fontSize: isSmallScreen ? 12 : 13,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        
                        SizedBox(height: isSmallScreen ? 2 : 3), // Reduced spacing
                        
                        // Description with constrained height
                        Expanded(
                          child: Text(
                            widget.item.description,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.7),
                              fontFamily: AppFonts.gilroyRegular,
                              height: 1.2, // Tighter line height
                              fontSize: isSmallScreen ? 10 : 11,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        
                        SizedBox(height: isSmallScreen ? 6 : 8), // Reduced spacing
                        
                        // Status indicator with dynamic status from metadata
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8, 
                                vertical: isSmallScreen ? 3 : 4, // Reduced vertical padding
                              ),
                              decoration: BoxDecoration(
                                color: widget.item.isAvailable
                                    ? theme.colorScheme.primary.withOpacity(0.1)
                                    : Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  color: widget.item.isAvailable
                                      ? primaryColorLight
                                      : Colors.red,
                                  fontSize: isSmallScreen ? 8 : 9, // Reduced font size
                                  fontWeight: FontWeight.bold,
                                  fontFamily: AppFonts.gilroyBold,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward,
                              color: theme.colorScheme.primary,
                              size: isSmallScreen ? 12 : 14, // Reduced icon size
                            ),
                          ],
                        ),
                      ],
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
  
  Widget _buildTypePlaceholder(Color typeColor) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            typeColor.withOpacity(0.1),
            typeColor.withOpacity(0.3),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          _getTypeIcon(widget.item.type),
          size: 40,
          color: typeColor.withOpacity(0.5),
        ),
      ),
    );
  }
} 