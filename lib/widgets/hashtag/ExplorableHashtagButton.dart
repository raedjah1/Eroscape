import 'package:flutter/material.dart';

class ExplorableHashtagButton extends StatefulWidget {
  final String hashtag;
  final VoidCallback onExplore;
  final Function(String)? onAdd;
  final bool isAdded;
  final double paddingVertical;
  final double paddingHorizontal;
  final double borderRadius;

  const ExplorableHashtagButton({
    super.key,
    required this.hashtag,
    required this.onExplore,
    this.onAdd,
    this.isAdded = false,
    this.paddingVertical = 6.0,
    this.paddingHorizontal = 12.0,
    this.borderRadius = 20.0,
  });

  @override
  State<ExplorableHashtagButton> createState() => _ExplorableHashtagButtonState();
}

class _ExplorableHashtagButtonState extends State<ExplorableHashtagButton> with TickerProviderStateMixin {
  bool _showAddButton = false;
  bool _isAdding = false;
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    
    // Scale animation for adding effect
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(
      CurvedAnimation(
        parent: _scaleController,
        curve: Curves.easeInOut,
      ),
    );

    // Bounce animation for success
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.2),
        weight: 25.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.2, end: 0.9),
        weight: 25.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.9, end: 1.0),
        weight: 50.0,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _bounceController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _toggleAddMode() {
    if (widget.onAdd == null || widget.isAdded) return;
    
    setState(() {
      _showAddButton = !_showAddButton;
      if (_showAddButton) {
        _scaleController.forward();
      } else {
        _scaleController.reverse();
      }
    });
  }

  void _handleAdd() async {
    if (_isAdding || widget.onAdd == null || widget.isAdded) return;

    setState(() {
      _isAdding = true;
    });

    // Play add animation
    await _bounceController.forward();
    
    // Call add callback
    widget.onAdd?.call(widget.hashtag);

    if (mounted) {
      setState(() {
        _showAddButton = false;
        _isAdding = false;
      });
      _scaleController.reverse();
      _bounceController.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor = widget.isAdded 
        ? theme.colorScheme.primary.withOpacity(0.1)
        : theme.colorScheme.surface;

    Widget content = Stack(
      clipBehavior: Clip.none,
      children: [
        // The main hashtag button
        GestureDetector(
          onTap: widget.onExplore,
          onLongPress: _toggleAddMode,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: widget.paddingHorizontal,
              vertical: widget.paddingVertical,
            ),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              border: Border.all(
                color: theme.colorScheme.primary.withOpacity(0.2),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  blurRadius: 2,
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '#${widget.hashtag}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (widget.isAdded) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.check_circle,
                    size: 16,
                    color: theme.colorScheme.primary,
                  ),
                ],
              ],
            ),
          ),
        ),
        
        // Add button that appears when long-pressed
        if (_showAddButton && !widget.isAdded)
          Positioned(
            top: -10,
            right: -10,
            child: GestureDetector(
              onTap: _handleAdd,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: theme.colorScheme.surface,
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 2,
                      spreadRadius: 0,
                    ),
                  ],
                ),
                child: Center(
                  child: Icon(
                    Icons.add,
                    size: 14,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Material(
      color: Colors.transparent,
      child: AnimatedBuilder(
        animation: Listenable.merge([_scaleAnimation, _bounceAnimation]),
        builder: (context, child) {
          return Transform.scale(
            scale: _showAddButton 
                ? _scaleAnimation.value 
                : _isAdding 
                    ? _bounceAnimation.value 
                    : 1.0,
            child: content,
          );
        },
      ),
    );
  }
} 