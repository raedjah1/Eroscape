import 'package:flutter/material.dart';
import 'dart:async';

class HomeHashtagButton extends StatefulWidget {
  final String hashtag;
  final VoidCallback onPressed;
  final Function(String)? onDelete;
  final bool isSelected;
  final double paddingVertical;
  final double paddingHorizontal;
  final double borderRadius;
  final double shadowBlurRadius;
  final double shadowSpreadRadius;
  final Offset shadowOffset;
  final bool enableDelete;
  final bool forceDisableDelete;

  const HomeHashtagButton({
    super.key,
    required this.hashtag,
    required this.onPressed,
    this.onDelete,
    this.isSelected = false,
    this.paddingVertical = 6.0,
    this.paddingHorizontal = 12.0,
    this.borderRadius = 20.0,
    this.shadowBlurRadius = 0.2,
    this.shadowSpreadRadius = 0.2,
    this.shadowOffset = const Offset(0, 0),
    this.enableDelete = true,
    this.forceDisableDelete = false,
  });

  @override
  State<HomeHashtagButton> createState() => _HomeHashtagButtonState();
}

class _HomeHashtagButtonState extends State<HomeHashtagButton> with TickerProviderStateMixin {
  bool _showDeleteButton = false;
  bool _isDeleting = false;
  late AnimationController _wiggleController;
  late Animation<double> _wiggleAnimation;
  AnimationController? _deleteController;
  Animation<double>? _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _wiggleController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _wiggleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 0.06),
        weight: 25.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.06, end: -0.06),
        weight: 50.0,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -0.06, end: 0.0),
        weight: 25.0,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _wiggleController,
        curve: Curves.easeInOut,
      ),
    );
  }

  void _initDeleteAnimation() {
    if (_deleteController != null) return;

    _deleteController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(
      CurvedAnimation(
        parent: _deleteController!,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _wiggleController.dispose();
    _deleteController?.dispose();
    super.dispose();
  }

  bool get _canDelete {
    return widget.enableDelete && 
           widget.onDelete != null && 
           !widget.forceDisableDelete;
  }

  void _toggleDeleteMode() {
    if (!_canDelete) return;
    
    setState(() {
      _showDeleteButton = !_showDeleteButton;
      if (_showDeleteButton) {
        _wiggleController.repeat();
      } else {
        _wiggleController.stop();
        _wiggleController.reset();
      }
    });
  }

  void _handleDelete() async {
    if (_isDeleting || !_canDelete) return;

    _initDeleteAnimation();

    setState(() {
      _isDeleting = true;
    });

    await _deleteController?.forward();
    widget.onDelete?.call(widget.hashtag);

    if (mounted) {
      setState(() {
        _showDeleteButton = false;
        _isDeleting = false;
      });
      _wiggleController.stop();
      _wiggleController.reset();
      _deleteController?.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backgroundColor =
        widget.isSelected ? theme.colorScheme.primary : theme.colorScheme.surface;
    final textColor =
        widget.isSelected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;

    Widget content = Stack(
      clipBehavior: Clip.none,
      children: [
        // The main hashtag button with wiggle animation
        GestureDetector(
          onTap: _showDeleteButton ? null : widget.onPressed,
          onLongPress: _canDelete ? _toggleDeleteMode : null,
          child: AnimatedBuilder(
            animation: _wiggleAnimation,
            builder: (context, child) {
              return Transform.rotate(
                angle: _showDeleteButton ? _wiggleAnimation.value : 0,
                child: child,
              );
            },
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
                    color: theme.colorScheme.primary.withOpacity(0.2),
                    spreadRadius: widget.shadowSpreadRadius,
                    blurRadius: widget.shadowBlurRadius,
                    offset: widget.shadowOffset,
                  ),
                ],
              ),
              child: Text(
                '#${widget.hashtag}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        
        // Delete button that appears when long-pressed
        if (_showDeleteButton && _canDelete)
          Positioned(
            top: -10,
            right: -10,
            child: GestureDetector(
              onTap: _handleDelete,
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: theme.colorScheme.error,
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
                    Icons.close,
                    size: 14,
                    color: theme.colorScheme.onError,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Material(
      color: Colors.transparent,
      child: _scaleAnimation != null
          ? ScaleTransition(
              scale: _scaleAnimation!,
              child: content,
            )
          : content,
    );
  }
}

