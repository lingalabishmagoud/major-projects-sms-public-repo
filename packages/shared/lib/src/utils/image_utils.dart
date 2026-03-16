class ImageUtils {
  /// Analyzes an image URL and automatically converts Google Drive share links
  /// to direct downloadable links so they can be rendered by the Image widget.
  static String formatImageUrl(String url) {
    if (url.trim().isEmpty) return '';
    final urlStr = url.trim();

    // Check if it's a Google Drive share link like:
    // https://drive.google.com/file/d/1N7RS_QJJd_aRcVkNS_aaTz6HFenKvzwl/view...
    if (urlStr.contains('drive.google.com/file/d/')) {
      try {
        final uri = Uri.parse(urlStr);
        final pathSegments = uri.pathSegments;
        final dIndex = pathSegments.indexOf('d');
        if (dIndex != -1 && pathSegments.length > dIndex + 1) {
          final fileId = pathSegments[dIndex + 1];
          return 'https://drive.google.com/uc?export=view&id=$fileId';
        }
      } catch (_) {
        // Fallback if parsing fails
      }
    }

    return urlStr;
  }
}
