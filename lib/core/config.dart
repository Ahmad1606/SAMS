/// Global configuration for SAMS (SRS_SAMS 1.1.26).
class AppConfig {
  static const appName = 'SAMS';
  static const brand = 'PUPUK Connect';
  static const fullName = 'SA Management System';
  static const owner = 'Pusat Pembangunan Usahawan Kreatif (PUPUK), UMPSA';
  static const version = '1.1.26';

  /// Personal KPI goal for the academic year (My KPI ring).
  static const personalGoal = 50;

  /// A competition closing within this many days is "Closing soon" (REQ-209).
  static const closingSoonDays = 7;

  /// Minimum match % shown in recommendations (REQ-207).
  static const recommendMinMatch = 30;

  /// Matches at or above this % trigger a "recommended" notification.
  static const notifyMatch = 60;

  static const ssmNumberLength = 12;

  static const businessTypes = ['Sole proprietorship', 'Partnership', 'Sdn. Bhd.'];

  static const businessCategories = [
    'Food & Beverage', 'Retail', 'Technology', 'Services',
    'Agriculture', 'Creative', 'Education', 'Manufacturing',
  ];

  /// Shared vocabulary for user interests, project categories and competition tags.
  static const tags = [
    'FinTech', 'Mobile App', 'AI', 'Education', 'Food', 'Retail',
    'Social Enterprise', 'Agriculture', 'Green Tech', 'Manufacturing',
    'Creative', 'Tourism', 'Health',
  ];
}
