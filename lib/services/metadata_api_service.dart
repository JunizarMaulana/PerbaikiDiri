import 'package:http/http.dart' as http;
import 'package:html/parser.dart' show parse;

class MetadataApiService {
  static Future<Map<String, String>> fetchUrlMetadata(String targetUrl) async {
    try {
      final response = await http.get(Uri.parse(targetUrl)).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final document = parse(response.body);
        
        // Ekstraksi Title
        String? title = document.querySelector('title')?.text;
        title ??= document.querySelector('meta[property="og:title"]')?.attributes['content'];
        title ??= document.querySelector('meta[name="twitter:title"]')?.attributes['content'];

        // Ekstraksi Description
        String? description = document.querySelector('meta[name="description"]')?.attributes['content'];
        description ??= document.querySelector('meta[property="og:description"]')?.attributes['content'];
        description ??= document.querySelector('meta[name="twitter:description"]')?.attributes['content'];

        // Ekstraksi Image
        String? image = document.querySelector('meta[property="og:image"]')?.attributes['content'];
        image ??= document.querySelector('meta[name="twitter:image"]')?.attributes['content'];
        if (image == null) {
          final firstImg = document.querySelector('img');
          if (firstImg != null) {
            image = firstImg.attributes['src'];
          }
        }

        return {
          'title': (title ?? targetUrl).trim(),
          'description': (description ?? 'Tidak ada ringkasan tersedia.').trim(),
          'image': image ?? '',
        };
      }
    } catch (e) {
      // Ignore network errors and fallback
    }

    return {
      'title': targetUrl,
      'description': 'Gagal mengambil metadata otomatis.',
      'image': '',
    };
  }
}
