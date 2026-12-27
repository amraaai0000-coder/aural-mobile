import '../models/role_model.dart';
import '../models/voice_model.dart';

class LanguageOption {
  const LanguageOption({
    required this.code,
    required this.name,
  });

  final String code;
  final String name;
}

class LanguagePairOption {
  const LanguagePairOption({
    required this.nativeLang,
    required this.targetLang,
  });

  final String nativeLang;
  final String targetLang;
}

class AppConstants {
  AppConstants._();

  static const int otpLength = 6;
  static const int otpResendSeconds = 40;
  static const int maxAvatarBytes = 5 * 1024 * 1024;
  static const Set<String> allowedAvatarExtensions = {
    'jpg',
    'jpeg',
    'png',
    'webp',
  };

  static const String defaultNativeLang = 'hi-IN';
  static const String defaultTargetLang = 'en-IN';
  static const String defaultPracticeVoiceId = 'shubh_hi_ads';
  static const String defaultPracticeVoiceLabel = 'Shubh';

  static const List<LanguageOption> languages = [
    LanguageOption(code: 'hi-IN', name: 'Hindi'),
    LanguageOption(code: 'en-IN', name: 'English'),
    LanguageOption(code: 'bn-IN', name: 'Bengali'),
    LanguageOption(code: 'ta-IN', name: 'Tamil'),
    LanguageOption(code: 'te-IN', name: 'Telugu'),
    LanguageOption(code: 'mr-IN', name: 'Marathi'),
    LanguageOption(code: 'gu-IN', name: 'Gujarati'),
    LanguageOption(code: 'kn-IN', name: 'Kannada'),
    LanguageOption(code: 'ml-IN', name: 'Malayalam'),
    LanguageOption(code: 'pa-IN', name: 'Punjabi'),
    LanguageOption(code: 'od-IN', name: 'Odia'),
  ];

  static const List<LanguagePairOption> languagePairs = [
    LanguagePairOption(nativeLang: 'hi-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'en-IN', targetLang: 'hi-IN'),
    LanguagePairOption(nativeLang: 'bn-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'ta-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'te-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'mr-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'gu-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'kn-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'ml-IN', targetLang: 'en-IN'),
    LanguagePairOption(nativeLang: 'pa-IN', targetLang: 'en-IN'),
  ];

  static String languageNameFor(String code) {
    for (final lang in languages) {
      if (lang.code == code) {
        return lang.name;
      }
    }
    return code;
  }

  // Fallback snapshot matching backend/app/data/roles.yaml and backend/app/config.py.
  static const List<RoleModel> fallbackRoles = [
    RoleModel(
      id: 'job_interview',
      title: 'Job Interview',
      defaultVoiceId: 'sanchita_hi_interview',
      voiceIds: [
        'sanchita_hi_interview',
        'aditya_hi_sales',
        'ratan_hi_documentary',
      ],
    ),
    RoleModel(
      id: 'teacher_tutor',
      title: 'Teacher / Tutor',
      defaultVoiceId: 'ishita_hi_edtech',
      voiceIds: [
        'ishita_hi_edtech',
        'ritu_hi_edtech',
        'shruti_hi_edtech',
      ],
    ),
    RoleModel(
      id: 'office_colleague',
      title: 'Office Colleague / Team Meeting',
      defaultVoiceId: 'mani_hi_conversational',
      voiceIds: [
        'mani_hi_conversational',
        'shreya_hi_conversational',
        'tarun_hi_conversational',
      ],
    ),
    RoleModel(
      id: 'shopkeeper_market',
      title: 'Shopkeeper / Market',
      defaultVoiceId: 'shubh_hi_ecomm',
      voiceIds: [
        'shubh_hi_ecomm',
        'roopa_hi_market',
        'sanchita_hi_market',
      ],
    ),
    RoleModel(
      id: 'auto_driver_directions',
      title: 'Auto Driver / Directions',
      defaultVoiceId: 'vipul_hi_social',
      voiceIds: [
        'vipul_hi_social',
        'rehan_hi_social',
        'chirag_hi_social',
      ],
    ),
    RoleModel(
      id: 'doctor_chemist',
      title: 'Doctor / Chemist',
      defaultVoiceId: 'ritu_hi_medical',
      voiceIds: [
        'ritu_hi_medical',
        'priya_hi_recovery',
      ],
    ),
    RoleModel(
      id: 'customer_care',
      title: 'Customer Care',
      defaultVoiceId: 'shubh_hi_customer',
      voiceIds: [
        'shubh_hi_customer',
        'ritu_hi_customer',
        'aarti_hi_customer',
        'sanchita_hi_feedback',
      ],
    ),
    RoleModel(
      id: 'new_neighbor',
      title: 'New Neighbor',
      defaultVoiceId: 'roopa_hi_conversational',
      voiceIds: [
        'roopa_hi_conversational',
        'suhani_hi_social',
        'ishita_hi_social',
      ],
    ),
    RoleModel(
      id: 'male_friend',
      title: 'Male Friend',
      defaultVoiceId: 'ratan_hi_social',
      voiceIds: [
        'ratan_hi_social',
        'vaibhav_hi_social',
        'vipul_hi_social',
      ],
    ),
    RoleModel(
      id: 'female_friend',
      title: 'Female Friend',
      defaultVoiceId: 'sanchita_hi_social',
      voiceIds: [
        'sanchita_hi_social',
        'ritu_hi_social_lively',
        'shalini_hi_social',
        'suhani_hi_social',
      ],
    ),
  ];

  // Fallback voices derived from backend/app/config.py and backend/app/data/roles.yaml.
  static const List<VoiceModel> fallbackVoices = [
    VoiceModel(
      id: 'shubh_hi_ads',
      name: 'Shubh',
      gender: 'male',
      language: 'hi-IN',
      style: 'ads',
      defaultRole: 'practice',
    ),
    VoiceModel(
      id: 'sanchita_hi_interview',
      name: 'Sanchita',
      gender: 'female',
      language: 'hi-IN',
      style: 'interview',
      defaultRole: 'job_interview',
    ),
    VoiceModel(
      id: 'aditya_hi_sales',
      name: 'Aditya',
      gender: 'male',
      language: 'hi-IN',
      style: 'sales',
      defaultRole: 'job_interview',
    ),
    VoiceModel(
      id: 'ratan_hi_documentary',
      name: 'Ratan',
      gender: 'male',
      language: 'hi-IN',
      style: 'documentary',
      defaultRole: 'job_interview',
    ),
    VoiceModel(
      id: 'ishita_hi_edtech',
      name: 'Ishita',
      gender: 'female',
      language: 'hi-IN',
      style: 'edtech',
      defaultRole: 'teacher_tutor',
    ),
    VoiceModel(
      id: 'ritu_hi_edtech',
      name: 'Ritu',
      gender: 'female',
      language: 'hi-IN',
      style: 'edtech',
      defaultRole: 'teacher_tutor',
    ),
    VoiceModel(
      id: 'shruti_hi_edtech',
      name: 'Shruti',
      gender: 'female',
      language: 'hi-IN',
      style: 'edtech',
      defaultRole: 'teacher_tutor',
    ),
    VoiceModel(
      id: 'mani_hi_conversational',
      name: 'Mani',
      gender: 'male',
      language: 'hi-IN',
      style: 'conversational',
      defaultRole: 'office_colleague',
    ),
    VoiceModel(
      id: 'shreya_hi_conversational',
      name: 'Shreya',
      gender: 'female',
      language: 'hi-IN',
      style: 'conversational',
      defaultRole: 'office_colleague',
    ),
    VoiceModel(
      id: 'tarun_hi_conversational',
      name: 'Tarun',
      gender: 'male',
      language: 'hi-IN',
      style: 'conversational',
      defaultRole: 'office_colleague',
    ),
    VoiceModel(
      id: 'shubh_hi_ecomm',
      name: 'Shubh',
      gender: 'male',
      language: 'hi-IN',
      style: 'ecomm',
      defaultRole: 'shopkeeper_market',
    ),
    VoiceModel(
      id: 'roopa_hi_market',
      name: 'Roopa',
      gender: 'female',
      language: 'hi-IN',
      style: 'market',
      defaultRole: 'shopkeeper_market',
    ),
    VoiceModel(
      id: 'sanchita_hi_market',
      name: 'Sanchita',
      gender: 'female',
      language: 'hi-IN',
      style: 'market',
      defaultRole: 'shopkeeper_market',
    ),
    VoiceModel(
      id: 'vipul_hi_social',
      name: 'Vipul',
      gender: 'male',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'auto_driver_directions',
    ),
    VoiceModel(
      id: 'rehan_hi_social',
      name: 'Rehan',
      gender: 'male',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'auto_driver_directions',
    ),
    VoiceModel(
      id: 'chirag_hi_social',
      name: 'Chirag',
      gender: 'male',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'auto_driver_directions',
    ),
    VoiceModel(
      id: 'ritu_hi_medical',
      name: 'Ritu',
      gender: 'female',
      language: 'hi-IN',
      style: 'medical',
      defaultRole: 'doctor_chemist',
    ),
    VoiceModel(
      id: 'priya_hi_recovery',
      name: 'Priya',
      gender: 'female',
      language: 'hi-IN',
      style: 'recovery',
      defaultRole: 'doctor_chemist',
    ),
    VoiceModel(
      id: 'shubh_hi_customer',
      name: 'Shubh',
      gender: 'male',
      language: 'hi-IN',
      style: 'customer',
      defaultRole: 'customer_care',
    ),
    VoiceModel(
      id: 'ritu_hi_customer',
      name: 'Ritu',
      gender: 'female',
      language: 'hi-IN',
      style: 'customer',
      defaultRole: 'customer_care',
    ),
    VoiceModel(
      id: 'aarti_hi_customer',
      name: 'Aarti',
      gender: 'female',
      language: 'hi-IN',
      style: 'customer',
      defaultRole: 'customer_care',
    ),
    VoiceModel(
      id: 'sanchita_hi_feedback',
      name: 'Sanchita',
      gender: 'female',
      language: 'hi-IN',
      style: 'feedback',
      defaultRole: 'customer_care',
    ),
    VoiceModel(
      id: 'roopa_hi_conversational',
      name: 'Roopa',
      gender: 'female',
      language: 'hi-IN',
      style: 'conversational',
      defaultRole: 'new_neighbor',
    ),
    VoiceModel(
      id: 'suhani_hi_social',
      name: 'Suhani',
      gender: 'female',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'new_neighbor',
    ),
    VoiceModel(
      id: 'ishita_hi_social',
      name: 'Ishita',
      gender: 'female',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'new_neighbor',
    ),
    VoiceModel(
      id: 'ratan_hi_social',
      name: 'Ratan',
      gender: 'male',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'male_friend',
    ),
    VoiceModel(
      id: 'vaibhav_hi_social',
      name: 'Vaibhav',
      gender: 'male',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'male_friend',
    ),
    VoiceModel(
      id: 'sanchita_hi_social',
      name: 'Sanchita',
      gender: 'female',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'female_friend',
    ),
    VoiceModel(
      id: 'ritu_hi_social_lively',
      name: 'Ritu',
      gender: 'female',
      language: 'hi-IN',
      style: 'social_lively',
      defaultRole: 'female_friend',
    ),
    VoiceModel(
      id: 'shalini_hi_social',
      name: 'Shalini',
      gender: 'female',
      language: 'hi-IN',
      style: 'social',
      defaultRole: 'female_friend',
    ),
  ];
}
