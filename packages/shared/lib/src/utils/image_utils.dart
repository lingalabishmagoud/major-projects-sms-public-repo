class ImageUtils {
  /// Analyzes an image URL and automatically converts Google Drive share links
  /// to the lh3 CDN format which works in web browsers without CORS errors.
  static String formatImageUrl(String url) {
    if (url.trim().isEmpty) return '';
    final urlStr = url.trim();

    // Already in lh3 format — keep as-is
    if (urlStr.contains('lh3.googleusercontent.com')) {
      return urlStr;
    }

    // Google Drive share link: https://drive.google.com/file/d/FILE_ID/view
    if (urlStr.contains('drive.google.com/file/d/')) {
      try {
        final uri = Uri.parse(urlStr);
        final pathSegments = uri.pathSegments;
        final dIndex = pathSegments.indexOf('d');
        if (dIndex != -1 && pathSegments.length > dIndex + 1) {
          final fileId = pathSegments[dIndex + 1];
          return _driveToLh3(fileId);
        }
      } catch (_) {}
    }

    // Google Drive direct link: https://drive.google.com/uc?export=view&id=FILE_ID
    if (urlStr.contains('drive.google.com/uc')) {
      try {
        final uri = Uri.parse(urlStr);
        final fileId = uri.queryParameters['id'];
        if (fileId != null && fileId.isNotEmpty) {
          return _driveToLh3(fileId);
        }
      } catch (_) {}
    }

    // Google Drive open link: https://drive.google.com/open?id=FILE_ID
    if (urlStr.contains('drive.google.com/open')) {
      try {
        final uri = Uri.parse(urlStr);
        final fileId = uri.queryParameters['id'];
        if (fileId != null && fileId.isNotEmpty) {
          return _driveToLh3(fileId);
        }
      } catch (_) {}
    }

    return urlStr;
  }

  /// Converts a Google Drive file ID to Google's lh3 CDN URL.
  /// This format serves images through Google's CDN with proper CORS headers.
  static String _driveToLh3(String fileId) {
    return 'https://lh3.googleusercontent.com/d/$fileId';
  }
}
