/// Helper utility to convert Wix native media URLs (`wix:image://...`, `~mv2`, `.gif`, `.jpg`) into public static CDN URLs,
/// and provide high-resolution tech visuals when a course/service has no image uploaded on Wix.
class WixMediaHelper {
  WixMediaHelper._();

  static const String wixStaticBase = 'https://static.wixstatic.com/media/';

  /// Recursively extracts the best available media image URL (including animated GIFs) from a raw Wix JSON object/map.
  static String? extractMediaUrl(dynamic raw, {String? category, String? title}) {
    if (raw == null) return getRelevantFallback(category: category, title: title);

    final url = _deepFindMediaUrl(raw);
    if (url != null && url.isNotEmpty) {
      return url;
    }

    return getRelevantFallback(category: category, title: title);
  }

  static String? _deepFindMediaUrl(dynamic value) {
    if (value == null) return null;

    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;

      // Extract <MEDIA>...</MEDIA>
      final mediaMatch = RegExp(r'<MEDIA[^>]*>(https?://[^<]+)</MEDIA>', caseSensitive: false).firstMatch(trimmed);
      if (mediaMatch != null && mediaMatch.group(1) != null) {
        return mediaMatch.group(1)!.trim();
      }

      // Convert wix:image://v1/{mediaId}/{filename}#...
      if (trimmed.startsWith('wix:image://v1/')) {
        final clean = trimmed.replaceFirst('wix:image://v1/', '');
        final parts = clean.split('/');
        final mediaId = parts.first.split('#').first;
        return '$wixStaticBase$mediaId';
      }

      // Contains ~mv2 (Wix media identifier e.g. e42409_...~mv2.gif or ~mv2.png)
      if (trimmed.contains('~mv2')) {
        final clean = trimmed.split('/').last.split('#').first;
        return '$wixStaticBase$clean';
      }

      // Check if direct HTTP/HTTPS image URL
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        final lower = trimmed.toLowerCase();
        final isKnownImageDomain = lower.contains('images.unsplash.com') ||
            lower.contains('static.wixstatic.com') ||
            lower.contains('cloudinary.com') ||
            lower.contains('giphy.com') ||
            lower.contains('media.tenor.com') ||
            lower.contains('cdn.');
        final hasImageExtension = lower.contains('.jpg') ||
            lower.contains('.jpeg') ||
            lower.contains('.png') ||
            lower.contains('.gif') ||
            lower.contains('.webp') ||
            lower.contains('.svg') ||
            lower.contains('.bmp') ||
            lower.contains('format=');

        if (isKnownImageDomain || hasImageExtension) {
          final urlMatch = RegExp(r'https?://[^\s"<>]+').firstMatch(trimmed);
          if (urlMatch != null) return urlMatch.group(0)!;
        }
      }

      return null;
    }

    if (value is List) {
      for (final item in value) {
        final found = _deepFindMediaUrl(item);
        if (found != null) return found;
      }
      return null;
    }

    if (value is Map) {
      // Prioritize explicit image keys only (NEVER 'url', 'badge', 'icon', 'info')
      final priorityKeys = [
        'coverImage',
        'imageURL',
        'imageUrl',
        'image',
        'thumbnailUrl',
        'thumbnail',
        'mainMedia',
        'coverMedia',
        'images',
        'media',
        'cover',
        'src',
        'fileUrl',
      ];

      for (final key in priorityKeys) {
        if (value.containsKey(key)) {
          final found = _deepFindMediaUrl(value[key]);
          if (found != null) return found;
        }
      }

      // Fallback: check other keys (strictly excluding long texts, metadata & page links)
      for (final entry in value.entries) {
        final k = entry.key.toString().toLowerCase();
        if (k == 'description' ||
            k == 'richcontent' ||
            k == 'body' ||
            k == 'url' ||
            k == 'previewurl' ||
            k == 'badge' ||
            k == 'icon' ||
            k == 'info') {
          continue;
        }
        final found = _deepFindMediaUrl(entry.value);
        if (found != null) return found;
      }
    }

    return null;
  }

  /// Formats any Wix image URI or object into an HTTP/HTTPS URL.
  static String formatImageUrl(dynamic rawUrl, {String? category, String? title}) {
    return extractMediaUrl(rawUrl, category: category, title: title) ??
        getRelevantFallback(category: category, title: title);
  }

  /// Curated authentic Wix animated GIF badges matching UpSkill Consultancy disciplines
  static String getRelevantFallback({String? category, String? title}) {
    final search = '${category ?? ''} ${title ?? ''}'.toLowerCase();

    // QA Automation & Software Testing
    if (search.contains('qa') || search.contains('test') || search.contains('selenium') || search.contains('sdet') || search.contains('cucumber')) {
      return 'https://static.wixstatic.com/media/e42409_4fd0de7b5b294025a5d6741269a0e542~mv2.gif';
    }

    // Cyber Security
    if (search.contains('cyber') || search.contains('security') || search.contains('soc') || search.contains('penetration') || search.contains('defense')) {
      return 'https://static.wixstatic.com/media/e42409_cd007b12554e4e7db515335374520a7a~mv2.gif';
    }

    // AI Engineering & Prompt Engineering
    if (search.contains('prompt') || search.contains('gpt') || search.contains('chatgpt')) {
      return 'https://static.wixstatic.com/media/e42409_3402768a892c46b0b3174fb968731756~mv2.gif';
    }
    if (search.contains('ai') || search.contains('artificial') || search.contains('machine learning') || search.contains('deep learning')) {
      return 'https://static.wixstatic.com/media/e42409_fe68ee4c632646ff8fdeb3c015cf04a6~mv2.gif';
    }

    // Java Full Stack
    if (search.contains('java') || search.contains('spring') || search.contains('hibernate')) {
      return 'https://static.wixstatic.com/media/e42409_260f43896f854f4498698a0fa7993636~mv2.gif';
    }

    // Python / Django / Data
    if (search.contains('python') || search.contains('django') || search.contains('flask') || search.contains('fastapi')) {
      return 'https://static.wixstatic.com/media/e42409_aada3ac9be1e48c984a203b853272f89~mv2.gif';
    }

    // Flutter / Mobile App Development
    if (search.contains('flutter') || search.contains('mobile') || search.contains('android') || search.contains('ios') || search.contains('dart')) {
      return 'https://static.wixstatic.com/media/e42409_a84c7df713fe4c4a97a675e337e33ac2~mv2.gif';
    }

    // PHP / Laravel
    if (search.contains('php') || search.contains('laravel')) {
      return 'https://static.wixstatic.com/media/e42409_f7ea329f97f741ff9111ab7f692d9212~mv2.gif';
    }

    // Digital Marketing
    if (search.contains('market') || search.contains('seo') || search.contains('social media') || search.contains('ads')) {
      return 'https://static.wixstatic.com/media/e42409_c1a0e05b45734a89b7280d4030fc06c8~mv2.gif';
    }

    // UI/UX Design & Graphics
    if (search.contains('ui') || search.contains('ux') || search.contains('figma') || search.contains('graphic') || search.contains('design')) {
      return 'https://static.wixstatic.com/media/e42409_4d4c975ff1774b3c9b8a5a31f4fa2d62~mv2.gif';
    }

    // Data & Business Analytics
    if (search.contains('data') || search.contains('analytic') || search.contains('business intelligence') || search.contains('power bi') || search.contains('sql')) {
      return 'https://static.wixstatic.com/media/e42409_15ce3402a5b84fd984e555e6a6ecd20b~mv2.gif';
    }

    // UpBiz Quantix / FinTech
    if (search.contains('fintech') || search.contains('quantix') || search.contains('bank') || search.contains('wealth') || search.contains('invest')) {
      return 'https://static.wixstatic.com/media/e42409_d99bbd789063462886fdb469e388c3a9~mv2.gif';
    }

    // UpShield Insurix / Insurance
    if (search.contains('insur') || search.contains('shield') || search.contains('risk') || search.contains('policy')) {
      return 'https://static.wixstatic.com/media/e42409_b17d5985836b4129b0f779774619da03~mv2.gif';
    }

    // EdTech, LMS, Academic Training default (UpLearn EduTech animated GIF)
    return 'https://static.wixstatic.com/media/e42409_47de62ab53c049b0b6dabedb846eaf85~mv2.gif';
  }

  /// Clean title resolution across all Wix schemas
  static String resolveTitle(dynamic rawTitle, String? description) {
    final titleStr = rawTitle?.toString().trim() ?? '';
    if (titleStr.isNotEmpty && titleStr != 'Training Program' && titleStr != 'Consultancy Service') {
      return titleStr;
    }

    if (description != null && description.isNotEmpty) {
      final descLower = description.toLowerCase();
      if (descLower.contains('software testing') || descLower.contains('qa manual') || descLower.contains('automation testing')) {
        return 'QA Automation & Software Testing Specialization';
      }
      if (descLower.contains('cyber security') || descLower.contains('application security')) {
        return 'Cyber Security & SOC Defense Specialization';
      }
      if (descLower.contains('java full stack') || descLower.contains('oop')) {
        return 'Java Full Stack Development Bootcamp';
      }
      if (descLower.contains('cloud') || descLower.contains('devops')) {
        return 'DevOps & Enterprise Cloud Engineering';
      }
      if (descLower.contains('data') || descLower.contains('ai')) {
        return 'Data Engineering & Applied AI Solutions';
      }

      // First line if concise
      final firstLine = description.split('\n').first.replaceAll(RegExp(r'[:\-#]'), '').trim();
      if (firstLine.isNotEmpty && firstLine.length < 60) {
        return firstLine;
      }
    }

    return titleStr.isNotEmpty ? titleStr : 'Professional Training Program';
  }

  /// All 20 local ITES/AI/Enterprise product cover assets
  static const Set<String> _localProductAssetIds = {
    'upcare-mediconnect',
    'uplearn-edutech',
    'upsales-bizhub',
    'upshield-insurix',
    'upscale-realestate',
    'uplegal-jurysync',
    'upskill-board-meet',
    'upinvest-wealthguard',
    'teethtech',
    'omnismartlms',
    'buildnyctech',
    'everestcrm',
    'lobbyinglaw',
    'trustagrochemscm',
    'bimcoagromedscrm',
    'sarkarhrms',
    'upskillscholarly',
    'upskill-accountix',
    'upskill-erp',
    'eurobangla-ems',
  };

  /// Returns the local asset path (e.g. `assets/images/products/{id}.png`) if available, or null.
  static String? getLocalProductAssetPath(String id, {String? title}) {
    final cleanId = id.trim().toLowerCase();
    if (_localProductAssetIds.contains(cleanId)) {
      return 'assets/images/products/$cleanId.png';
    }

    if (title != null && title.trim().isNotEmpty) {
      final t = title.toLowerCase();
      if (t.contains('mediconnect')) return 'assets/images/products/upcare-mediconnect.png';
      if (t.contains('edutech')) return 'assets/images/products/uplearn-edutech.png';
      if (t.contains('bizhub')) return 'assets/images/products/upsales-bizhub.png';
      if (t.contains('insurix')) return 'assets/images/products/upshield-insurix.png';
      if (t.contains('realestate') || t.contains('real estate')) return 'assets/images/products/upscale-realestate.png';
      if (t.contains('jurysync')) return 'assets/images/products/uplegal-jurysync.png';
      if (t.contains('board meet') || t.contains('board-meet')) return 'assets/images/products/upskill-board-meet.png';
      if (t.contains('wealthguard')) return 'assets/images/products/upinvest-wealthguard.png';
      if (t.contains('teeth')) return 'assets/images/products/teethtech.png';
      if (t.contains('omni smart') || t.contains('omnismart')) return 'assets/images/products/omnismartlms.png';
      if (t.contains('build nyc') || t.contains('buildnyc')) return 'assets/images/products/buildnyctech.png';
      if (t.contains('everest')) return 'assets/images/products/everestcrm.png';
      if (t.contains('lobbying')) return 'assets/images/products/lobbyinglaw.png';
      if (t.contains('agrochem')) return 'assets/images/products/trustagrochemscm.png';
      if (t.contains('agromeds') || t.contains('bimco')) return 'assets/images/products/bimcoagromedscrm.png';
      if (t.contains('hrms') || t.contains('sarkar')) return 'assets/images/products/sarkarhrms.png';
      if (t.contains('scholarly')) return 'assets/images/products/upskillscholarly.png';
      if (t.contains('accountix')) return 'assets/images/products/upskill-accountix.png';
      if (t.contains('erp')) return 'assets/images/products/upskill-erp.png';
      if (t.contains('euro bangla') || t.contains('eurobangla')) return 'assets/images/products/eurobangla-ems.png';
    }
    return null;
  }
}
