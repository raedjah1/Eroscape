import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:pov/utils/input_sanitizer.dart';

class SearchBarWidget extends StatefulWidget {
  final TextEditingController controller;
  final Function(String) onChanged;
  final VoidCallback onBackPressed;
  final bool showBackButton;
  final String hintText;
  final FocusNode? focusNode;
  final bool autofocus;

  const SearchBarWidget({
    Key? key,
    required this.controller,
    required this.onChanged,
    required this.onBackPressed,
    this.showBackButton = true,
    required this.hintText,
    this.focusNode,
    this.autofocus = false,
  }) : super(key: key);

  @override
  _SearchBarWidgetState createState() => _SearchBarWidgetState();
}

class _SearchBarWidgetState extends State<SearchBarWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  Timer? _debounceTimer;
  bool _isFocused = false;
  late KeyboardVisibilityController _keyboardVisibilityController;
  bool _isKeyboardVisible = false;
  late FocusNode _focusNode;
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
    _animationController.forward();
    
    // Initialize keyboard visibility controller
    _keyboardVisibilityController = KeyboardVisibilityController();
    _keyboardVisibilityController.onChange.listen((bool visible) {
      if (mounted) {
        setState(() {
          _isKeyboardVisible = visible;
        });
      }
    });
    
    // Use provided focusNode or create a new one
    _focusNode = widget.focusNode ?? FocusNode();
    
    // Add listener to focus node
    _focusNode.addListener(() {
      setState(() {});
    });
    
    // Set up controller listener for typing state
    widget.controller.addListener(() {
      final isCurrentlyTyping = widget.controller.text.isNotEmpty;
      if (_isTyping != isCurrentlyTyping) {
        setState(() {
          _isTyping = isCurrentlyTyping;
        });
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _debounceTimer?.cancel();
    // Only dispose if we created it
    if (widget.focusNode == null) {
      _focusNode.dispose();
    }
    super.dispose();
  }

  void _onSearchTextChanged(String text) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer?.cancel();
    
    setState(() {
      _isTyping = true;
    });
    
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() {
          _isTyping = false;
        });
        
        // Clean the search query by removing extra spaces
        final cleanedText = text.trim();
        widget.onChanged(cleanedText);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: () {
        // This allows tapping on the parent widget without dismissing keyboard
      },
      behavior: HitTestBehavior.translucent,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            children: [
              if (widget.showBackButton)
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: theme.colorScheme.onSurface.withOpacity(0.8),
                    size: 22.sp,
                  ),
                  onPressed: () {
                    // Hide keyboard when pressing back
                    if (_isKeyboardVisible) {
                      FocusScope.of(context).unfocus();
                    }
                    widget.onBackPressed();
                  },
                  tooltip: 'Back',
                  padding: EdgeInsets.zero,
                  constraints: BoxConstraints(
                    minWidth: 40.w,
                    minHeight: 40.h,
                  ),
                ),
              SizedBox(width: 8.w),
              Expanded(
                child: Container(
                  height: 48.h,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(12.r),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.onSurface.withOpacity(0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12.r),
                    child: Material(
                      color: Colors.transparent,
                      child: Focus(
                        focusNode: _focusNode,
                        onFocusChange: (focused) {
                          setState(() => _isFocused = focused);
                        },
                        child: TextField(
                          autofocus: widget.autofocus,
                          controller: widget.controller,
                          onChanged: _onSearchTextChanged,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: theme.colorScheme.onSurface.withOpacity(0.8),
                            fontFamily: 'GilroyRegular',
                            height: 1.3,
                            fontFamilyFallback: [
                              'Apple Color Emoji', 
                              'Segoe UI Emoji', 
                              'Noto Color Emoji', 
                              'Android Emoji', 
                              'EmojiSymbols'
                            ],
                          ),
                          keyboardType: TextInputType.text,
                          cursorColor: theme.colorScheme.primary,
                          decoration: InputDecoration(
                            hintText: widget.hintText,
                            hintStyle: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface.withOpacity(0.5),
                              fontFamily: 'GilroyRegular',
                              fontFamilyFallback: [
                                'Apple Color Emoji', 
                                'Segoe UI Emoji', 
                                'Noto Color Emoji', 
                                'Android Emoji', 
                                'EmojiSymbols'
                              ],
                            ),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 12.h,
                            ),
                            prefixIcon: Padding(
                              padding: EdgeInsets.only(left: 8.w, right: 4.w),
                              child: Icon(
                                Icons.search_rounded,
                                color: _isFocused ||
                                        widget.controller.text.isNotEmpty
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurface
                                        .withOpacity(0.5),
                                size: 20.sp,
                              ),
                            ),
                            prefixIconConstraints: BoxConstraints(
                              minWidth: 40.w,
                              minHeight: 40.h,
                            ),
                            suffixIcon: _buildSuffixIcon(theme),
                          ),
                          onTap: () {
                            // Keep focus on search field when tapped
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuffixIcon(ThemeData theme) {
    if (_isTyping) {
      if (_debounceTimer?.isActive ?? false) {
        return Padding(
          padding: EdgeInsets.all(10.w),
          child: Text(
            'Typing...',
            style: TextStyle(
              color: theme.colorScheme.onSurface.withOpacity(0.5),
              fontSize: 12.sp,
            ),
          ),
        );
      } else if (widget.controller.text.isNotEmpty) {
        return IconButton(
          icon: Icon(
            Icons.clear_rounded,
            size: 18.sp,
            color: theme.colorScheme.primary,
          ),
          onPressed: () {
            widget.controller.clear();
            widget.onChanged('');
            // Keep focus after clearing
            _focusNode.requestFocus();
          },
          tooltip: 'Clear',
          constraints: BoxConstraints(
            minWidth: 40.w,
            minHeight: 40.h,
          ),
        );
      }
    }
    // Return an empty container instead of null
    return const SizedBox.shrink();
  }
}
