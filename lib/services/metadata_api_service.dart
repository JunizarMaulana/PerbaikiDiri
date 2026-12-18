import 'package:http/http.dart' as http;
import 'package:html/parser.dart' show parse;

class MetadataApiService {
  static Future<Map<String, String>> fetchUrlMetadata(String targetUrl) async {
    String? imageUrl;
    String? titleText;
    String? descriptionText;

    try {
      final response = await http.get(Uri.parse(targetUrl)).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final document = parse(response.body);
        
        // Ekstraksi Title
        titleText = document.querySelector('title')?.text;
        titleText ??= document.querySelector('meta[property="og:title"]')?.attributes['content'];
        titleText ??= document.querySelector('meta[name="twitter:title"]')?.attributes['content'];

        // Ekstraksi Description
        descriptionText = document.querySelector('meta[name="description"]')?.attributes['content'];
        descriptionText ??= document.querySelector('meta[property="og:description"]')?.attributes['content'];
        descriptionText ??= document.querySelector('meta[name="twitter:description"]')?.attributes['content'];

        // Ekstraksi Image: utamakan og:image dan twitter:image
        imageUrl = document.querySelector('meta[property="og:image"]')?.attributes['content'];
        imageUrl ??= document.querySelector('meta[name="twitter:image"]')?.attributes['content'];
        imageUrl ??= document.querySelector('link[rel="image_src"]')?.attributes['href'];
        if (imageUrl == null || imageUrl.isEmpty) {
          final firstImg = document.querySelector('img');
          if (firstImg != null) {
            imageUrl = firstImg.attributes['src'];
          }
        }

        // Konversi URL gambar relatif ke absolut (https://...)
        if (imageUrl != null && imageUrl.isNotEmpty) {
          if (imageUrl.startsWith('//')) {
            imageUrl = 'https:$imageUrl';
          } else if (imageUrl.startsWith('/')) {
            final uri = Uri.parse(targetUrl);
            imageUrl = '${uri.scheme}://${uri.host}$imageUrl';
          } else if (!imageUrl.startsWith('http://') && !imageUrl.startsWith('https://')) {
            final uri = Uri.parse(targetUrl);
            final baseUri = uri.resolve(imageUrl);
            imageUrl = baseUri.toString();
          }
          if (imageUrl.startsWith('http://')) {
            imageUrl = imageUrl.replaceFirst('http://', 'https://');
          }
        }
      }
    } catch (_) {}

    // Jika og:image / twitter:image tidak ditemukan atau gagal, otomatis isi dengan URL screenshot live halaman website
    if (imageUrl == null || imageUrl.isEmpty) {
      imageUrl = 'https://image.thum.io/get/width/800/crop/500/noanimate/$targetUrl';
    }

    return {
      'title': (titleText ?? targetUrl).trim(),
      'description': (descriptionText ?? 'Tidak ada ringkasan tersedia.').trim(),
      'image': imageUrl,
      'thumbnail': imageUrl,
    };
  }
}
