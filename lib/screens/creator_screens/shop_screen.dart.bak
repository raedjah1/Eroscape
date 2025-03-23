import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:pov/models/shop_item.dart';
import 'package:pov/themes/app_fonts.dart';
import 'package:pov/providers/ProfileProvider.dart';
import 'package:pov/widgets/shop/shop_widgets.dart';
import 'package:pov/themes/constants.dart';

class ShopScreen extends StatefulWidget {
  final int? creatorId;
  
  const ShopScreen({
    super.key,
    this.creatorId,
  });

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late List<ShopItem> _items;
  ItemType _selectedCategory = ItemType.all;
  String _searchQuery = '';
  int _cartItemCount = 0;
  bool _isLoading = true;
  bool _isOwnProfile = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    // Check if this is the user's own profile
    _checkIfOwnProfile();
    
    // Simulate network loading
    _loadItems();
  }

  void _checkIfOwnProfile() {
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final userCreator = profileProvider.creator;
    
    if (userCreator != null && widget.creatorId != null) {
      // Compare the creator IDs
      _isOwnProfile = userCreator.pk == widget.creatorId;
    } else if (userCreator != null && widget.creatorId == null) {
      // If no creator ID is provided, assume it's the user's own shop
      _isOwnProfile = true;
    }
  }

  Future<void> _loadItems() async {
    // In a real app, you would fetch data from an API here
    await Future.delayed(const Duration(milliseconds: 1500));
    
    // Initialize with dummy data
    _items = [
      ShopItem(
        id: '1',
        name: 'Premium Content Package',
        description: 'Exclusive content bundle with behind-the-scenes footage',
        price: 29.99,
        type: ItemType.digital,
        creatorId: widget.creatorId?.toString() ?? 'creator1',
        imageUrl: 'https://images.unsplash.com/photo-1611162617213-7d7a39e9b1d7',
        metadata: {
          'isNew': true,
          'discountPercentage': 20,
        },
      ),
      ShopItem(
        id: '2',
        name: 'Limited Edition Merch',
        description: 'Signature collection merchandise',
        price: 49.99,
        type: ItemType.physical,
        creatorId: widget.creatorId?.toString() ?? 'creator1',
        imageUrl: 'https://images.unsplash.com/photo-1556905055-8f358a7a47b2',
        metadata: {
          'isFeatured': true,
          'statusLabel': 'Limited Stock',
        },
      ),
      ShopItem(
        id: '3',
        name: 'One-on-One Coaching',
        description: '30-minute personal coaching session',
        price: 99.99,
        type: ItemType.service,
        creatorId: widget.creatorId?.toString() ?? 'creator1',
        metadata: {
          'statusLabel': 'Book Now',
        },
      ),
      ShopItem(
        id: '4',
        name: 'Exclusive eBook',
        description: 'Digital guide with tips and techniques',
        price: 19.99,
        type: ItemType.digital,
        creatorId: widget.creatorId?.toString() ?? 'creator1',
        imageUrl: 'https://images.unsplash.com/photo-1544947950-fa07a98d237f',
        metadata: {
          'discountPercentage': 15,
        },
      ),
    ];

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  List<ShopItem> get filteredItems {
    if (_isLoading) return [];
    
    return _items.where((item) {
      final matchesCategory = _selectedCategory == ItemType.all || item.type == _selectedCategory;
      final matchesSearch = _searchQuery.isEmpty ||
          item.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.description.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  void _handleCategorySelected(ItemType category) {
    setState(() {
      _selectedCategory = category;
    });
    _animationController
      ..reset()
      ..forward();
  }

  void _handleSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void _handleClearSearch() {
    setState(() {
      _searchQuery = '';
    });
  }

  void _navigateToItemDetails(ShopItem item) {
    // TODO: Implement item details view
  }

  void _navigateToCart() {
    // TODO: Implement cart screen navigation
  }

  void _addNewItem() {
    // Show a bottom sheet with a form to add a new item
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _buildAddItemBottomSheet(),
    );
  }

  Widget _buildAddItemBottomSheet() {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 360;
    
    // Form state variables
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    final priceController = TextEditingController();
    final imageUrlController = TextEditingController();
    final discountController = TextEditingController();
    
    // Metadata state variables
    bool isNewItem = false;
    bool isFeaturedItem = false;
    ItemType selectedType = ItemType.digital;
    
    void handleCreateItem() {
      // Validate form
      if (nameController.text.isEmpty || 
          descriptionController.text.isEmpty || 
          priceController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please fill out all required fields',
              style: TextStyle(fontFamily: AppFonts.gilroyMedium),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(8),
          ),
        );
        return;
      }
      
      // Parse price
      double price;
      try {
        price = double.parse(priceController.text);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Please enter a valid price',
              style: TextStyle(fontFamily: AppFonts.gilroyMedium),
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(8),
          ),
        );
        return;
      }
      
      // Build metadata
      final metadata = <String, dynamic>{};
      
      if (isNewItem) {
        metadata['isNew'] = true;
      }
      
      if (isFeaturedItem) {
        metadata['isFeatured'] = true;
      }
      
      if (discountController.text.isNotEmpty) {
        try {
          final discountPercentage = int.parse(discountController.text);
          if (discountPercentage > 0) {
            metadata['discountPercentage'] = discountPercentage;
          }
        } catch (e) {
          // Ignore invalid discount
        }
      }
      
      // Create the item
      _createShopItem(
        name: nameController.text,
        description: descriptionController.text,
        price: price,
        type: selectedType,
        imageUrl: imageUrlController.text.isEmpty ? null : imageUrlController.text,
        metadata: metadata.isEmpty ? null : metadata,
      );
      
      Navigator.pop(context);
    }
    
    return StatefulBuilder(
      builder: (BuildContext context, StateSetter setState) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.9,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, -5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header section with gradient
              Container(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      primaryColorDark.withOpacity(0.8),
                      primaryColorLight,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Add New Item',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: AppFonts.gilroyBold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                          splashRadius: 20,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create a new item to sell in your shop',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                        fontFamily: AppFonts.gilroyRegular,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Form content
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Item type selector
                      Text(
                        'Item Type',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: AppFonts.gilroyBold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            _buildTypeSelector(
                              Icons.file_copy, 
                              'Digital', 
                              ItemType.digital,
                              selectedType, 
                              (type) => setState(() => selectedType = type)
                            ),
                            const SizedBox(width: 12),
                            _buildTypeSelector(
                              Icons.shopping_bag, 
                              'Physical', 
                              ItemType.physical,
                              selectedType, 
                              (type) => setState(() => selectedType = type)
                            ),
                            const SizedBox(width: 12),
                            _buildTypeSelector(
                              Icons.miscellaneous_services, 
                              'Service', 
                              ItemType.service,
                              selectedType, 
                              (type) => setState(() => selectedType = type)
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Item name field
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Item Name',
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppFonts.gilroyBold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.colorScheme.outline.withOpacity(0.3),
                              ),
                            ),
                            child: TextField(
                              controller: nameController,
                              style: TextStyle(
                                fontFamily: AppFonts.gilroyMedium,
                                color: theme.colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Enter a descriptive name',
                                hintStyle: TextStyle(
                                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                                  fontFamily: AppFonts.gilroyMedium,
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Item description field
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Description',
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppFonts.gilroyBold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.colorScheme.outline.withOpacity(0.3),
                              ),
                            ),
                            child: TextField(
                              controller: descriptionController,
                              maxLines: 3,
                              style: TextStyle(
                                fontFamily: AppFonts.gilroyMedium,
                                color: theme.colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Describe your item in detail',
                                hintStyle: TextStyle(
                                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                                  fontFamily: AppFonts.gilroyMedium,
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Price field
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Price (USD)',
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppFonts.gilroyBold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.colorScheme.outline.withOpacity(0.3),
                              ),
                            ),
                            child: TextField(
                              controller: priceController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              style: TextStyle(
                                fontFamily: AppFonts.gilroyMedium,
                                color: theme.colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: '0.00',
                                prefixText: '\$ ',
                                hintStyle: TextStyle(
                                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                                  fontFamily: AppFonts.gilroyMedium,
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Image URL field
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Image URL (Optional)',
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppFonts.gilroyBold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.colorScheme.outline.withOpacity(0.3),
                              ),
                            ),
                            child: TextField(
                              controller: imageUrlController,
                              style: TextStyle(
                                fontFamily: AppFonts.gilroyMedium,
                                color: theme.colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: 'Enter a URL for your item image',
                                hintStyle: TextStyle(
                                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                                  fontFamily: AppFonts.gilroyMedium,
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Metadata section
                      Text(
                        'Additional Options',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: AppFonts.gilroyBold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      
                      // New item toggle
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mark as New',
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurface,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: AppFonts.gilroyBold,
                                    ),
                                  ),
                                  Text(
                                    'Highlight this as a new item',
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                                      fontSize: 12,
                                      fontFamily: AppFonts.gilroyRegular,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: isNewItem,
                              onChanged: (value) => setState(() => isNewItem = value),
                              activeColor: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                      
                      // Featured item toggle
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Feature this Item',
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurface,
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: AppFonts.gilroyBold,
                                    ),
                                  ),
                                  Text(
                                    'Give this item more visibility',
                                    style: TextStyle(
                                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                                      fontSize: 12,
                                      fontFamily: AppFonts.gilroyRegular,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: isFeaturedItem,
                              onChanged: (value) => setState(() => isFeaturedItem = value),
                              activeColor: theme.colorScheme.primary,
                            ),
                          ],
                        ),
                      ),
                      
                      // Discount section
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Discount % (Optional)',
                            style: TextStyle(
                              color: theme.colorScheme.onSurface,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppFonts.gilroyBold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: theme.colorScheme.outline.withOpacity(0.3),
                              ),
                            ),
                            child: TextField(
                              controller: discountController,
                              keyboardType: TextInputType.number,
                              style: TextStyle(
                                fontFamily: AppFonts.gilroyMedium,
                                color: theme.colorScheme.onSurface,
                              ),
                              decoration: InputDecoration(
                                hintText: '0',
                                suffixText: '%',
                                hintStyle: TextStyle(
                                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                                  fontFamily: AppFonts.gilroyMedium,
                                ),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              
              // Bottom action buttons
              Container(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.of(context).padding.bottom),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 5,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                            color: theme.colorScheme.primary.withOpacity(0.5),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontFamily: AppFonts.gilroyBold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: handleCreateItem,
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: theme.colorScheme.primary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'Create Item',
                          style: TextStyle(
                            fontFamily: AppFonts.gilroyBold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
  
  Widget _buildTypeSelector(
    IconData icon, 
    String label, 
    ItemType type,
    ItemType selectedType,
    Function(ItemType) onTap,
  ) {
    final theme = Theme.of(context);
    final isSelected = type == selectedType;
    
    return InkWell(
      onTap: () => onTap(type),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary.withOpacity(0.1) : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.colorScheme.primary : theme.colorScheme.outline.withOpacity(0.3),
            width: 1.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface.withOpacity(0.7),
              size: 20,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? theme.colorScheme.primary : theme.colorScheme.onSurface,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontFamily: isSelected ? AppFonts.gilroyBold : AppFonts.gilroyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _createShopItem({
    required String name,
    required String description,
    required double price,
    required ItemType type,
    String? imageUrl,
    Map<String, dynamic>? metadata,
  }) {
    // Generate a unique ID (in a real app, this would be handled by the backend)
    final String id = DateTime.now().millisecondsSinceEpoch.toString();
    
    // Get creator ID from profile provider
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
    final creatorId = profileProvider.creator?.pk.toString() ?? '1'; // Default to '1' if not available
    
    // Create a new ShopItem
    final newItem = ShopItem(
      id: id,
      name: name,
      description: description,
      price: price,
      type: type,
      creatorId: creatorId,
      imageUrl: imageUrl,
      isAvailable: true,
      metadata: metadata,
    );
    
    // In a real app, you would send this to a backend service
    // For now, we'll just add it to our local list
    setState(() {
      _isLoading = true; // Show loading state briefly
    });
    
    // Simulate network delay
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) {
        setState(() {
          _items.add(newItem);
          _isLoading = false;
        });
        
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Item "$name" has been created successfully',
              style: TextStyle(fontFamily: AppFonts.gilroyMedium),
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            margin: const EdgeInsets.all(8),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenSize = MediaQuery.of(context).size;
    final isSmallScreen = screenSize.width < 360;
    
    // Adjust grid based on screen size
    final crossAxisCount = screenSize.width < 600 ? 2 : 3;
    // Adjust aspect ratio based on screen size to prevent overflow
    final childAspectRatio = isSmallScreen ? 0.60 : 0.70;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Creator Shop',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
            fontFamily: AppFonts.gilroyBold,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          CartIconBadge(
            itemCount: _cartItemCount,
            onPressed: _navigateToCart,
          ),
          const SizedBox(width: 8),
        ],
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.surface,
                theme.colorScheme.surface.withOpacity(0.9),
              ],
            ),
          ),
        ),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              theme.colorScheme.background,
              theme.colorScheme.background.withOpacity(0.95),
            ],
          ),
        ),
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: ShopSearchBar(
                  searchQuery: _searchQuery,
                  onSearchChanged: _handleSearchChanged,
                  onClearSearch: _handleClearSearch,
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: ShopCategoryFilter(
                  selectedCategory: _selectedCategory,
                  onCategorySelected: _handleCategorySelected,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              sliver: _isLoading
                  ? SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: childAspectRatio,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => const ShimmerShopItemCard(),
                        childCount: 4,
                      ),
                    )
                  : filteredItems.isEmpty 
                      ? SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 64,
                                  color: theme.colorScheme.onSurface.withOpacity(0.4),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No items found',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    fontFamily: AppFonts.gilroyBold,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Try adjusting your search or category filter',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                                    fontFamily: AppFonts.gilroyRegular,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                if (_isOwnProfile) ...[
                                  const SizedBox(height: 32),
                                  ElevatedButton.icon(
                                    onPressed: _addNewItem,
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add Your First Item'),
                                    style: ElevatedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      backgroundColor: theme.colorScheme.primary,
                                      elevation: 4,
                                      shadowColor: theme.colorScheme.primary.withOpacity(0.4),
                                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(30),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : SliverGrid(
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: crossAxisCount,
                            mainAxisSpacing: 16,
                            crossAxisSpacing: 16,
                            childAspectRatio: childAspectRatio,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final item = filteredItems[index];
                              return AnimatedBuilder(
                                animation: _animationController,
                                builder: (context, child) {
                                  final delay = index * 0.1;
                                  final slideAnimation = Tween<Offset>(
                                    begin: const Offset(0, 0.2),
                                    end: Offset.zero,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: _animationController,
                                      curve: Interval(
                                        delay.clamp(0.0, 1.0),
                                        (delay + 0.4).clamp(0.0, 1.0),
                                        curve: Curves.easeOutCubic,
                                      ),
                                    ),
                                  );
                                  final fadeAnimation = Tween<double>(
                                    begin: 0.0,
                                    end: 1.0,
                                  ).animate(
                                    CurvedAnimation(
                                      parent: _animationController,
                                      curve: Interval(
                                        delay.clamp(0.0, 1.0),
                                        (delay + 0.4).clamp(0.0, 1.0),
                                        curve: Curves.easeOut,
                                      ),
                                    ),
                                  );
                                  return FadeTransition(
                                    opacity: fadeAnimation,
                                    child: SlideTransition(
                                      position: slideAnimation,
                                      child: child,
                                    ),
                                  );
                                },
                                child: ShopItemCard(
                                  item: item,
                                  onTap: () => _navigateToItemDetails(item),
                                ),
                              );
                            },
                            childCount: filteredItems.length,
                          ),
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: _isOwnProfile ? FloatingActionButton.extended(
        onPressed: _addNewItem,
        backgroundColor: primaryColorLight,
        elevation: 4,
        highlightElevation: 8,
        isExtended: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
        ),
        icon: Icon(
          Icons.add,
          color: theme.colorScheme.onPrimary,
        ),
        label: Text(
          'Add Item',
          style: TextStyle(
            color: theme.colorScheme.onPrimary,
            fontFamily: AppFonts.gilroyBold,
            fontWeight: FontWeight.bold,
          ),
        ),
      ) : null,
    );
  }
} 