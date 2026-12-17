class OnboardingDraft {
  String firstName;
  String day;
  String month;
  String year;
  String gender;
  String preference;
  List<String?> photos; // 3 slots: [main 4:5, top-right, bottom-right]
  String city;
  String vibePrompt;
  bool selfieVerified;
  int? serverAge;

  OnboardingDraft({
    this.firstName = '',
    this.day = '',
    this.month = '',
    this.year = '',
    this.gender = '',
    this.preference = 'Everyone',
    List<String?>? photos,
    this.city = '',
    this.vibePrompt = '',
    this.selfieVerified = false,
    this.serverAge,
  }) : photos = photos ?? [null, null, null];

  int? get calculatedAge {
    final d = int.tryParse(day);
    final m = int.tryParse(month);
    final y = int.tryParse(year);
    if (d == null || m == null || y == null || year.length < 4) return serverAge;
    if (m < 1 || m > 12 || d < 1 || d > 31 || y < 1940 || y > 2010) return null;
    try {
      final dob = DateTime(y, m, d);
      if (dob.month != m || dob.day != d) return null;
      final now = DateTime.now();
      var age = now.year - dob.year;
      if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
        age--;
      }
      if (age < 18 || age > 90) return null;
      return age;
    } catch (_) {
      return null;
    }
  }
}

class VerifiedProfile {
  final String id;
  final String name;
  final int age;
  final String city;
  final String vibePrompt;
  final String sharedVibe;
  final List<String> photos;
  final String voiceTag;
  final bool vipSpotlight;

  const VerifiedProfile({
    required this.id,
    required this.name,
    required this.age,
    required this.city,
    required this.vibePrompt,
    required this.sharedVibe,
    required this.photos,
    required this.voiceTag,
    this.vipSpotlight = false,
  });

  String? get primaryPhoto => photos.isNotEmpty ? photos.first : null;
}

class VibeRoomPreview {
  final String id;
  final String title;
  final String subtitle;
  final String scheduleLabel;
  final int activeCount;
  final String matchName;
  final String matchPrompt;
  final String matchPhoto;

  const VibeRoomPreview({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.scheduleLabel,
    required this.activeCount,
    required this.matchName,
    required this.matchPrompt,
    required this.matchPhoto,
  });
}

class VivrMockData {
  static const List<String> sampleGalleryPhotos = [
    'assets/images/profile_ananya.jpg',
    'assets/images/portrait_espresso.jpg',
    'assets/images/portrait_rooftop.jpg',
    'assets/images/portrait_vinyl.jpg',
  ];

  static const List<String> vibePromptOptions = [
    'Late-night coffee & candid film photos',
    'Vinyl records, rooftop breeze & slow talks',
    'Spontaneous midnight drives & indie gigs',
    'Art galleries, matcha & honest conversations',
    'Rainy evenings, old cinema & cozy playlists',
  ];

  static const List<VerifiedProfile> discoveryFeed = [
    VerifiedProfile(
      id: 'aanya',
      name: 'Aanya',
      age: 22,
      city: 'Noida',
      vibePrompt: 'Late-night coffee & candid film photos',
      sharedVibe: 'Film & Espresso',
      photos: [
        'assets/images/profile_ananya.jpg',
        'assets/images/portrait_vinyl.jpg',
      ],
      voiceTag: '0:18 Voice Intro',
    ),
    VerifiedProfile(
      id: 'meera',
      name: 'Meera',
      age: 23,
      city: 'South Delhi',
      vibePrompt: '35mm film rolls, dark roast & quiet rooftops',
      sharedVibe: 'Analog & Art',
      photos: [
        'assets/images/portrait_espresso.jpg',
        'assets/images/profile_ananya.jpg',
      ],
      voiceTag: '0:22 Voice Intro',
    ),
    VerifiedProfile(
      id: 'kabir',
      name: 'Kabir',
      age: 24,
      city: 'Gurugram',
      vibePrompt: 'Architecture walks, jazz vinyls & midnight espresso',
      sharedVibe: 'Jazz & Rooftops',
      photos: [
        'assets/images/portrait_rooftop.jpg',
        'assets/images/portrait_vinyl.jpg',
      ],
      voiceTag: '0:15 Voice Intro',
    ),
    VerifiedProfile(
      id: 'tara',
      name: 'Tara',
      age: 21,
      city: 'Hauz Khas',
      vibePrompt: 'Vintage records, amber lights & unscripted energy',
      sharedVibe: 'Vinyl Lounge',
      photos: [
        'assets/images/portrait_vinyl.jpg',
        'assets/images/portrait_espresso.jpg',
      ],
      voiceTag: '0:19 Voice Intro',
    ),
  ];

  static const List<VibeRoomPreview> vibeRooms = [
    VibeRoomPreview(
      id: 'room-vinyl',
      title: 'Midnight Vinyl Lounge',
      subtitle: '2-min blind audio & soft-blur video sparks',
      scheduleLabel: 'Live Now',
      activeCount: 42,
      matchName: 'Aanya, 22',
      matchPrompt: 'Late-night coffee & candid film photos',
      matchPhoto: 'assets/images/profile_ananya.jpg',
    ),
    VibeRoomPreview(
      id: 'room-espresso',
      title: 'After-Hours Espresso',
      subtitle: 'Voice-first connections with mutual photo reveal',
      scheduleLabel: 'Live • 9:00 PM',
      activeCount: 28,
      matchName: 'Meera, 23',
      matchPrompt: '35mm film rolls, dark roast & quiet rooftops',
      matchPhoto: 'assets/images/portrait_espresso.jpg',
    ),
    VibeRoomPreview(
      id: 'room-city',
      title: 'Rooftop Acoustic Hour',
      subtitle: 'Warm conversations before any photos unlock',
      scheduleLabel: '10:30 PM',
      activeCount: 19,
      matchName: 'Tara, 21',
      matchPrompt: 'Vintage records, amber lights & unscripted energy',
      matchPhoto: 'assets/images/portrait_vinyl.jpg',
    ),
  ];
}
