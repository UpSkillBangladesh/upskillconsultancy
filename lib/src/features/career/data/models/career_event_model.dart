/// Career Event & Job Opening Model
/// Sourced directly from Wix Events / `Events/Events` database collection.
class CareerEventModel {
  final String id;
  final String title;
  final String slug;
  final String location;
  final String schedule;
  final String imageUrl;
  final String eventUrl;
  final String registrationUrl;
  final String status;
  final String description;

  const CareerEventModel({
    required this.id,
    required this.title,
    required this.slug,
    required this.location,
    required this.schedule,
    required this.imageUrl,
    required this.eventUrl,
    required this.registrationUrl,
    required this.status,
    this.description = '',
  });

  factory CareerEventModel.fromJson(Map<String, dynamic> json) {
    final slug = json['slug']?.toString() ?? '';
    final id = json['id']?.toString() ?? json['_id']?.toString() ?? slug;
    final title = json['title']?.toString() ?? 'Career Opportunity';

    // Location extraction
    String location = 'Open Positions: 1';
    final locObj = json['location'];
    if (locObj is Map) {
      location = locObj['name']?.toString() ?? 'Remote';
    } else if (json['locationName'] != null) {
      location = json['locationName'].toString();
    }

    // Schedule extraction
    String schedule = 'Location: Remote';
    final schedObj = json['scheduling'];
    if (schedObj is Map) {
      final config = schedObj['config'];
      if (config is Map && config['scheduleTbdMessage'] != null) {
        schedule = config['scheduleTbdMessage'].toString();
      } else if (schedObj['formatted'] != null) {
        schedule = schedObj['formatted'].toString();
      }
    } else if (json['scheduleFormatted'] != null) {
      schedule = json['scheduleFormatted'].toString();
    }

    // Image extraction
    String imageUrl = '';
    final imgObj = json['mainImage'];
    if (imgObj is Map && imgObj['url'] != null) {
      imageUrl = imgObj['url'].toString();
    } else if (imgObj is String) {
      if (imgObj.startsWith('image://v1/')) {
        final parts = imgObj.replaceFirst('image://v1/', '').split('/');
        if (parts.isNotEmpty) {
          imageUrl = 'https://static.wixstatic.com/media/${parts[0]}';
        }
      } else if (imgObj.startsWith('http')) {
        imageUrl = imgObj;
      }
    }

    final siteUrl = slug.isNotEmpty
        ? 'https://www.upskillconsultancy.com/event-details/$slug'
        : 'https://www.upskillconsultancy.com/careers';

    final regUrl = json['registrationUrl']?.toString() ??
        (slug.isNotEmpty ? '$siteUrl/form' : siteUrl);

    return CareerEventModel(
      id: id,
      title: title,
      slug: slug,
      location: location,
      schedule: schedule,
      imageUrl: imageUrl,
      eventUrl: siteUrl,
      registrationUrl: regUrl,
      status: json['status']?.toString() ?? 'SCHEDULED',
      description: json['description']?.toString() ?? '',
    );
  }

  /// Official baseline Wix Events from UpSkill Consultancy
  static List<CareerEventModel> get defaultEvents => const [
        CareerEventModel(
          id: '50dbd2fb-b947-4ea2-b721-38723c47f44d',
          title: 'Business Analyst Trainer',
          slug: 'business-analyst-trainer',
          location: 'Open Positions: 1',
          schedule: 'Location: Remote',
          imageUrl: 'https://static.wixstatic.com/media/e42409_57cca16538c146cf87bd738ec30c2bb0~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/business-analyst-trainer',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/business-analyst-trainer/form',
          status: 'SCHEDULED',
          description: 'Deliver enterprise BA training, agile workshops, and requirements analysis mentoring for corporate trainees.',
        ),
        CareerEventModel(
          id: 'data-analyst-trainer',
          title: 'Data Analyst Trainer',
          slug: 'data-analyst-trainer',
          location: 'Open Positions: 1',
          schedule: 'Location: Remote',
          imageUrl: 'https://static.wixstatic.com/media/e42409_5ffdf9daa2624570958000f9294fa3ea~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/data-analyst-trainer',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/data-analyst-trainer/form',
          status: 'SCHEDULED',
          description: 'Mentor international students in Python, SQL, Tableau, PowerBI, and data warehouse analytics.',
        ),
        CareerEventModel(
          id: 'qa-automation-trainer',
          title: 'QA Automation Trainer',
          slug: 'qa-automation-trainer',
          location: 'Open Positions: 1',
          schedule: 'Location: Remote',
          imageUrl: 'https://static.wixstatic.com/media/e42409_4fd0de7b5b294025a5d6741269a0e542~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/qa-automation-trainer',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/qa-automation-trainer/form',
          status: 'SCHEDULED',
          description: 'Lead hands-on training for Selenium, Cypress, Playwright, API testing, and CI/CD automation pipelines.',
        ),
        CareerEventModel(
          id: 'software-dev-trainer',
          title: 'Software Development Trainer',
          slug: 'software-development-trainer',
          location: 'Open Positions: 1',
          schedule: 'Location: Remote',
          imageUrl: 'https://static.wixstatic.com/media/e42409_e23ff5dee6e346adb26068b4ff8dffe6~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/software-development-trainer',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/software-development-trainer/form',
          status: 'SCHEDULED',
          description: 'Teach full-stack web and mobile development, clean architecture, and modern JavaScript/Flutter frameworks.',
        ),
        CareerEventModel(
          id: 'ai-engineering-trainer',
          title: 'AI Engineering Trainer',
          slug: 'ai-engineering-trainer',
          location: 'Open Positions: 1',
          schedule: 'Location: Remote',
          imageUrl: 'https://static.wixstatic.com/media/e42409_af12a4c48fc449fea4cc776391ce3344~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/ai-engineering-trainer',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/ai-engineering-trainer/form',
          status: 'SCHEDULED',
          description: 'Train students and corporate clients on LLMs, agentic workflows, prompt engineering, and ML model deployment.',
        ),
        CareerEventModel(
          id: 'cyber-security-engineer',
          title: 'Cyber Security Engineer',
          slug: 'cyber-security-engineer',
          location: 'Open Positions: 1',
          schedule: 'Location: Hybrid',
          imageUrl: 'https://static.wixstatic.com/media/e42409_45db33f9a787478890a5de9a55fd2f74~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/cyber-security-engineer',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/cyber-security-engineer/form',
          status: 'SCHEDULED',
          description: 'SOC defense, vulnerability management, cloud penetration testing, and federal compliance monitoring.',
        ),
        CareerEventModel(
          id: 'project-manager',
          title: 'Project Manager',
          slug: 'project-manager',
          location: 'Open Positions: 1',
          schedule: 'Location: Hybrid',
          imageUrl: 'https://static.wixstatic.com/media/e42409_a89bf3dd68ac402681107af27cbdde9b~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/project-manager',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/project-manager/form',
          status: 'SCHEDULED',
          description: 'Lead agile IT engineering delivery, client sprint planning, and cross-functional team execution.',
        ),
        CareerEventModel(
          id: 'hr-recruiter',
          title: 'HR & Technical Recruiter',
          slug: 'hr-technical-recruiter',
          location: 'Open Positions: 1',
          schedule: 'Location: Hybrid',
          imageUrl: 'https://static.wixstatic.com/media/e42409_b4a13cafa0f64e988a268b97812ad1c5~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/hr-technical-recruiter',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/hr-technical-recruiter/form',
          status: 'SCHEDULED',
          description: 'Sourcing, screening, and onboarding technical instructors and IT specialists for clients across the US and globally.',
        ),
        CareerEventModel(
          id: 'graphic-designer',
          title: 'Graphic Designer',
          slug: 'graphic-designer',
          location: 'Open Positions: 2',
          schedule: 'Location: Hybrid',
          imageUrl: 'https://static.wixstatic.com/media/e42409_b113264565ac4b34a3298adaf02de236~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/graphic-designer',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/graphic-designer/form',
          status: 'SCHEDULED',
          description: 'Design UI/UX prototypes, brand design systems, and engaging promotional media for UpSkill products.',
        ),
        CareerEventModel(
          id: 'office-admin',
          title: 'Office Admin',
          slug: 'office-admin',
          location: 'Open Positions: 1',
          schedule: 'Location: Hybrid',
          imageUrl: 'https://static.wixstatic.com/media/e42409_0e218af1d1f140378c351173924edaea~mv2.gif',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/office-admin',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/office-admin/form',
          status: 'SCHEDULED',
          description: 'Office operations, scheduling, candidate onboarding coordination, and executive support.',
        ),
        CareerEventModel(
          id: 'interview-prep-session',
          title: 'Interview Preparation Session',
          slug: 'interview-preparation-session',
          location: 'Campus & Online Zoom',
          schedule: 'Weekly Mock Interviews',
          imageUrl: 'https://static.wixstatic.com/media/11062b_d6d8302d203d42cd83a554fc3bed816e~mv2.jpg',
          eventUrl: 'https://www.upskillconsultancy.com/event-details/interview-preparation-session',
          registrationUrl: 'https://www.upskillconsultancy.com/event-details/interview-preparation-session',
          status: 'SCHEDULED',
          description: 'Live 1-on-1 and panel mock interviews with US industry hiring managers. Resume critique and salary negotiation tips.',
        ),
      ];
}
