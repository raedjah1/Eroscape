class InputSanitizer {
  // Username validation and sanitization
  static String? sanitizeUsername(String? username) {
    if (username == null || username.isEmpty) {
      return null;
    }

    // Remove whitespace and convert to lowercase
    final sanitized = username.trim().toLowerCase();

    // Check length (typically 3-30 characters)
    if (sanitized.length < 3 || sanitized.length > 30) {
      return null;
    }

    // Only allow alphanumeric characters and underscores
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(sanitized)) {
      return null;
    }

    return sanitized;
  }

  // Email validation and sanitization
  static String? sanitizeEmail(String? email) {
    if (email == null || email.isEmpty) {
      return null;
    }

    // Trim whitespace and convert to lowercase
    final sanitized = email.trim().toLowerCase();

    // Basic email format validation
    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(sanitized)) {
      return null;
    }

    return sanitized;
  }

  // General text input sanitization
  static String? sanitizeText(String? text, {int maxLength = 1000}) {
    if (text == null || text.isEmpty) {
      return null;
    }

    // Trim whitespace but preserve emojis and special characters
    String sanitized = text.trim();
    
    // Only normalize multiple consecutive spaces (not all whitespace)
    // This preserves newlines, tabs, and other whitespace that might be important
    sanitized = sanitized.replaceAll(RegExp(r' {2,}'), ' ');

    // Check length
    if (sanitized.length > maxLength) {
      // Be careful with substring as it might cut an emoji in half
      // Count code units to ensure we don't break emoji characters
      int endIndex = 0;
      int codeUnitCount = 0;
      
      for (int i = 0; i < sanitized.length; i++) {
        final char = sanitized[i];
        // Count code units (emoji characters can be multiple code units)
        codeUnitCount += char.codeUnits.length;
        
        if (codeUnitCount > maxLength) {
          break;
        }
        
        endIndex = i + 1;
      }
      
      sanitized = sanitized.substring(0, endIndex);
    }

    return sanitized;
  }

  // Hashtag sanitization
  static String? sanitizeHashtag(String? hashtag) {
    if (hashtag == null || hashtag.isEmpty) {
      return null;
    }

    // Remove # if present and trim whitespace
    String sanitized = hashtag.trim();
    if (sanitized.startsWith('#')) {
      sanitized = sanitized.substring(1);
    }

    // Convert to lowercase and remove spaces
    sanitized = sanitized.toLowerCase().replaceAll(' ', '');

    // Only allow alphanumeric characters
    if (!RegExp(r'^[a-z0-9]+$').hasMatch(sanitized)) {
      return null;
    }

    // Check length (typically 1-30 characters)
    if (sanitized.length < 1 || sanitized.length > 30) {
      return null;
    }

    return sanitized;
  }

  // URL sanitization
  static String? sanitizeUrl(String? url) {
    if (url == null || url.isEmpty) {
      return null;
    }

    // Trim whitespace
    String sanitized = url.trim();

    // Basic URL format validation
    if (!RegExp(
            r'^(https?:\/\/)?([\da-z\.-]+)\.([a-z\.]{2,6})([\/\w \.-]*)*\/?$')
        .hasMatch(sanitized)) {
      return null;
    }

    // Ensure URL starts with http:// or https://
    if (!sanitized.startsWith('http://') && !sanitized.startsWith('https://')) {
      sanitized = 'https://$sanitized';
    }

    return sanitized;
  }

  // Phone number sanitization
  static String? sanitizePhoneNumber(String? phone) {
    if (phone == null || phone.isEmpty) {
      return null;
    }

    // Remove all non-digit characters
    String sanitized = phone.replaceAll(RegExp(r'[^\d]'), '');

    // Check if the resulting number has a valid length
    if (sanitized.length < 10 || sanitized.length > 15) {
      return null;
    }

    return sanitized;
  }
}
