import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum Language { english, amharic, afanOromo }

class LanguageProvider extends ChangeNotifier {
  Language _currentLanguage;

  LanguageProvider(this._currentLanguage);

  Language get currentLanguage => _currentLanguage;

  Future<void> setLanguage(Language language) async {
    _currentLanguage = language;

    // Save to SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    String languageCode;
    switch (language) {
      case Language.amharic:
        languageCode = 'am';
        break;
      case Language.afanOromo:
        languageCode = 'om';
        break;
      default:
        languageCode = 'en';
    }
    await prefs.setString('language', languageCode);

    notifyListeners();
  }

  static Future<Language> loadSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString('language') ?? 'en';

    switch (languageCode) {
      case 'am':
        return Language.amharic;
      case 'om':
        return Language.afanOromo;
      default:
        return Language.english;
    }
  }

  String getLocalizedString(String key) {
    final Map<String, Map<String, String>> translations = {
      // Navigation & General
      'home': {'english': 'Home', 'amharic': 'መነሻ', 'afanOromo': 'Mana'},
      'weather': {
        'english': 'Weather',
        'amharic': 'አየር',
        'afanOromo': 'Qilleensa',
      },
      'disease': {
        'english': 'Disease',
        'amharic': 'ነቀርሳ',
        'afanOromo': 'Dhukkuba',
      },
      'market': {'english': 'Market', 'amharic': 'ገበያ', 'afanOromo': 'Gabaa'},
      'saved_info': {
        'english': 'Saved Information',
        'amharic': 'የተቀመጠ መረጃ',
        'afanOromo': 'Odeeffannoo Qabatte',
      },
      'settings': {
        'english': 'Settings',
        'amharic': 'ቅንብሮች',
        'afanOromo': 'Sirreeffama',
      },
      'help_support': {
        'english': 'Help & Support',
        'amharic': 'እገዛ እና ድጋፍ',
        'afanOromo': 'Gargaarsa & Deeggarsa',
      },
      'feedback': {
        'english': 'Feedback',
        'amharic': 'ግብረመልስ',
        'afanOromo': 'Yaada Deebii',
      },
      'about_app': {
        'english': 'About App',
        'amharic': 'ስለ መተግበሪያው',
        'afanOromo': 'App ilaalchisee',
      },
      'language': {
        'english': 'Language',
        'amharic': 'ቋንቋ',
        'afanOromo': 'Afaan',
      },
      'dark_mode': {
        'english': 'Dark Mode',
        'amharic': 'ጨለማ ሞድ',
        'afanOromo': 'Moodii Garaacha',
      },
      'select_language': {
        'english': 'Select Language',
        'amharic': 'ቋንቋ ይምረጡ',
        'afanOromo': 'Afaan Filadhu',
      },
      'chatbot': {
        'english': 'Chat Assistant',
        'amharic': 'የውይይት ረዳት',
        'afanOromo': 'Gargaaraa Haasa\'aa',
      },

      // Welcome & Auth
      'welcome': {
        'english': 'Welcome',
        'amharic': 'እንኳን ደህና መጡ',
        'afanOromo': 'Baga nagaan dhuftan',
      },
      'welcome_to': {
        'english': 'Welcome to',
        'amharic': 'እንኳን ደህና መጡ ወደ',
        'afanOromo': 'Baga nagaan dhuftan gara',
      },
      'app_name': {
        'english': 'DA Mobile',
        'amharic': 'ዲኤ ሞባይል',
        'afanOromo': 'DA Mobile',
      },
      'welcome_description': {
        'english':
            'Your smart farming companion for better harvests and sustainable agriculture in Ethiopia',
        'amharic': 'በኢትዮጵያ ውስጥ የተሻለ ምርት እና ዘላቂ ግብርና ለማግኘት የእርስዎ ብልህ የግብርና ተጋሩ',
        'afanOromo':
            'Gargaarsi keessan qonna abbaa gammachuu irratti hojjechuufi dhaabbata qonna Itoophiyaa keessatti',
      },
      'reset_password_instruction': {
        'english': 'Enter the OTP sent to {0} and choose a new password.',
        'amharic': 'ወደ {0} የተላከውን ኦቲፒ ያስገቡ እና አዲስ ይለፍ ቃል ይምረጡ።',
        'afanOromo':
            'OTP gara {0} ergame galchiifi jecha darbuu haaraa filadhu.',
      },
      'get_started': {
        'english': 'Get Started',
        'amharic': 'ጀምር',
        'afanOromo': 'Jalqabi',
      },
      'already_have_account': {
        'english': 'Already have an account? Log in',
        'amharic': 'አካውንት አለህ? ግባ',
        'afanOromo': 'Akkaawuntii qabdaa? Seeni',
      },
      'done': {'english': 'Done', 'amharic': 'ተጠናቅቋል', 'afanOromo': 'Xumura'},

      // Login
      'login': {'english': 'Login', 'amharic': 'ግባ', 'afanOromo': 'Seeni'},
      'sign_in': {'english': 'Sign In', 'amharic': 'ግባ', 'afanOromo': 'Seeni'},
      'sign_up': {
        'english': 'Sign Up',
        'amharic': 'ተመዝገብ',
        'afanOromo': 'Galmeessi',
      },
      'welcome_back': {
        'english': 'Welcome Back',
        'amharic': 'እንኳን ደህና መጡ',
        'afanOromo': 'Baga nagaan dhuftan',
      },
      'sign_in_to_access': {
        'english': 'Sign in to access your farming assistant',
        'amharic': 'የገበሬ ረዳትዎን ለመድረስ ይግቡ',
        'afanOromo': 'Gargaarsa qonna keessan ittiin dhaqamuuuf seeni',
      },
      'email': {'english': 'Email', 'amharic': 'ኢሜይል', 'afanOromo': 'Imeelii'},
      'password': {
        'english': 'Password',
        'amharic': 'የይለፍ ቃል',
        'afanOromo': 'Jecha Iccitii',
      },
      'forgot_password': {
        'english': 'Forgot Password?',
        'amharic': 'የይለፍ ቃል ረሳህ?',
        'afanOromo': 'Jecha Iccitii Irrattaa?',
      },
      'phone_number': {
        'english': 'Phone Number',
        'amharic': 'ስልክ ቁጥር',
        'afanOromo': 'Lakkoofsa Bilbila',
      },
      'phone_hint': {
        'english': '09XXXXXXXX',
        'amharic': '09XXXXXXXX',
        'afanOromo': '09XXXXXXXX',
      },
      'phone_required': {
        'english': 'Please enter your phone number',
        'amharic': 'እባክዎ ስልክ ቁጥርዎን ያስገቡ',
        'afanOromo': 'Maaloo lakkoofsa bilbila keessan galchaa',
      },
      'phone_invalid': {
        'english': 'Please enter a valid 10-digit number',
        'amharic': 'እባክዎ ትክክለኛ 10-አሃዝ ቁጥር ያስገቡ',
        'afanOromo': 'Maaloo lakkoofsa 10-qacceedhaan galchaa',
      },
      'password_required': {
        'english': 'Please enter your password',
        'amharic': 'እባክዎ የይለፍ ቃልዎን ያስገቡ',
        'afanOromo': 'Maaloo jecha icciitii keessan galchaa',
      },
      'password_length': {
        'english': 'Password must be at least 6 characters',
        'amharic': 'የይለፍ ቃሉ ቢያንስ 6 ቁምፊዎች ሊኖሩት ይገባል',
        'afanOromo': 'Jecha icciitii hojiin 6 qabuu qaba',
      },
      'logging_in': {
        'english': 'Logging in...',
        'amharic': 'በመግባት ላይ...',
        'afanOromo': 'Seenun...',
      },
      'or_continue_with': {
        'english': 'Or continue with',
        'amharic': 'ወይም በኩል ቀጥል',
        'afanOromo': 'Yookiin itti fufi',
      },
      'sms': {'english': 'SMS', 'amharic': 'ኤስ.ኤም.ኤስ', 'afanOromo': 'SMS'},
      'biometric': {
        'english': 'Biometric',
        'amharic': 'ባዮሜትሪክ',
        'afanOromo': 'Biometric',
      },
      'no_account': {
        'english': "Don't have an account?",
        'amharic': 'አካውንት የለህም?',
        'afanOromo': 'Akkaawuntii hin qabduu?',
      },
      'back': {'english': 'Back', 'amharic': 'ተመለስ', 'afanOromo': 'Deebi\'i'},
      'reset_password': {
        'english': 'Reset Password',
        'amharic': 'የይለፍ ቃል ዳግም አስጀምር',
        'afanOromo': 'Jecha Iccitii Sirreessi',
      },
      "enter_phone_instructions": {
        "english":
            "Enter your phone number and we will send you an OTP to reset your password.",
        "amharic": "ስልክ ቁጥርዎን ያስገቡ እና የይለፍ ቃልዎን እንደገና ለማስጀመር ኦቲፒ እንልክልዎታለን።",
        "afanOromo":
            "Lakkoofsa bilbilaa keessan galchaa, OTP (koodaa yeroo muraasaaf ta’uu) jecha icciitii keessan haaraa gochuuf isinitti ergina.",
      },
      "send_reset_link": {
        "english": "Send OTP",
        "amharic": "ኦቲፒ ላክ",
        "afanOromo": "OTP Ergi",
      },

      // Register
      'create_account': {
        'english': 'Create Account',
        'amharic': 'አካውንት ፍጠር',
        'afanOromo': 'Akkaawuntii Uumi',
      },
      'join_us': {
        'english': 'Register 👨‍🌾',
        'amharic': 'ይመዝገቡ 👨‍🌾',
        'afanOromo': 'Galma\'aa 👨‍🌾',
      },
      'create_account_description': {
        'english': 'Create your account to start smart farming',
        'amharic': 'ብልህ ግብርና ለመጀመር አካውንትዎን ይፍጠሩ',
        'afanOromo': 'Qonna ogummaa jalqabuuf akkaawuntii keessan uumaa',
      },
      'full_name': {
        'english': 'Full Name',
        'amharic': 'ሙሉ ስም',
        'afanOromo': 'Maqaa Guutuu',
      },
      'name_required': {
        'english': 'Please enter your name',
        'amharic': 'እባክዎ ስምዎን ያስገቡ',
        'afanOromo': 'Maaloo maqaa keessan galchaa',
      },
      'email_optional': {
        'english': 'Email (Optional)',
        'amharic': 'ኢሜይል (አማራጭ)',
        'afanOromo': 'Imeelii (Filannoo)',
      },
      'region': {'english': 'Region', 'amharic': 'ክልል', 'afanOromo': 'Naannoo'},
      'region_required': {
        'english': 'Please select your region',
        'amharic': 'እባክዎ ክልልዎን ይምረጡ',
        'afanOromo': 'Maaloo naannoo keessan filadhu',
      },
      'preferred_language': {
        'english': 'Preferred Language',
        'amharic': 'የተመረጠ ቋንቋ',
        'afanOromo': 'Afaan Filatamuu',
      },
      'english': {
        'english': 'English',
        'amharic': 'እንግሊዝኛ',
        'afanOromo': 'Ingliffa',
      },
      'amharic': {
        'english': 'Amharic',
        'amharic': 'አማርኛ',
        'afanOromo': 'Amariffa',
      },
      'afanOromo': {
        'english': 'Afan Oromo',
        'amharic': 'አፋን ኦሮሞ',
        'afanOromo': 'Afaan Oromoo',
      },
      'confirm_password': {
        'english': 'Confirm Password',
        'amharic': 'የይለፍ ቃል አረጋግጥ',
        'afanOromo': 'Jecha Iccitii Mirkaneessi',
      },
      'confirm_password_required': {
        'english': 'Please confirm your password',
        'amharic': 'እባክዎ የይለፍ ቃልዎን ያረጋግጡ',
        'afanOromo': 'Maaloo jecha icciitii keessan mirkaneessaa',
      },
      'passwords_not_match': {
        'english': 'Passwords do not match',
        'amharic': 'የይለፍ ቃላት አይመሳሰሉም',
        'afanOromo': 'Jechoota icciitii hin wal qabne',
      },
      'i_agree_to': {
        'english': 'I agree to the ',
        'amharic': 'እስማማለሁ ',
        'afanOromo': 'Waliin walii gala ',
      },
      'terms_and_conditions': {
        'english': 'Terms & Conditions',
        'amharic': 'ውሎች እና ሁኔታዎች',
        'afanOromo': 'Haalaafi Shartoota',
      },
      'and': {'english': 'and', 'amharic': 'እና', 'afanOromo': 'fi'},
      'privacy_policy': {
        'english': 'Privacy Policy',
        'amharic': 'የግላዊነት ፖሊሲ',
        'afanOromo': 'Sajoo Dhugaatii',
      },
      'agree_terms': {
        'english': 'Please agree to the terms and conditions',
        'amharic': 'እባክዎ ውሎችን እና ሁኔታዎችን ይስማሙ',
        'afanOromo': 'Maaloo haalaafi shartoota waliin walii galaa',
      },
      'creating_account': {
        'english': 'Creating Account...',
        'amharic': 'አካውንት በመፍጠር ላይ...',
        'afanOromo': 'Akkaawuntii Uumun...',
      },

      // Dashboard
      'dashboard': {
        'english': 'Dashboard',
        'amharic': 'ዳሽቦርድ',
        'afanOromo': 'Daashboordii',
      },
      'farm_insights_ready': {
        'english': 'Your farm insights are ready',
        'amharic': 'የግብርና ግኝቶችዎ ዝግጁ ናቸው',
        'afanOromo': 'Qonna keessan Ammayyeessuuf',
      },
      'feedback_description': {
        'english': 'We value your opinion. Please tell us how we can improve.',
        'amharic': 'አስተያየትዎን እንመኛለን። እባክዎ እንዴት ማሻሻል እንደምንችል ይንገሩን።',
        'afanOromo':
            'Yaada keessan ni jaalanna. Maaloo akkamiin fooyyessuu dandeenyu nuu himaa.',
      },
      'full_name': {
        'english': 'Full Name',
        'amharic': 'ሙሉ ስም',
        'afanOromo': 'Maqaa Guutuu',
      },
      'email_optional': {
        'english': 'Email (Optional)',
        'amharic': 'ኢሜይል (አማራጭ)',
        'afanOromo': 'Imeelii (Filannoo)',
      },
      'recent_detections': {
        'english': 'Recent Detections',
        'amharic': 'የቅርብ ጊዜ ምርመራዎች',
        'afanOromo': 'Sakatta’iinsa Dhiyoo',
      },
      'clear_all': {
        'english': 'Clear All',
        'amharic': 'ሁሉንም አጽዳ',
        'afanOromo': 'Hunda Balleessi',
      },
      'prevention_tips': {
        'english': 'Prevention Tips',
        'amharic': 'የመከላከያ ምክሮች',
        'afanOromo': 'Gorsa Ittisa',
      },
      'recommended_treatment': {
        'english': 'Recommended Treatment',
        'amharic': 'የሚመከር ህክምና',
        'afanOromo': 'Yaala Gorfamu',
      },
      'description': {
        'english': 'Description',
        'amharic': 'መግለጫ',
        'afanOromo': 'Ibsa',
      },
      'another_detection': {
        'english': 'Another Detection',
        'amharic': 'ሌላ ምርመራ',
        'afanOromo': 'Sakatta’iinsa Biroo',
      },
      'ask_chatbot': {
        'english': 'Ask Chatbot',
        'amharic': 'ቻትቦትን ጠይቅ',
        'afanOromo': 'Chatbot Gaafadhu',
      },
      'low_confidence': {
        'english': 'Low Confidence',
        'amharic': 'ዝቅተኛ እምነት',
        'afanOromo': 'Amantaa Gadii',
      },
      'not_applicable': {
        'english': 'Not Applicable',
        'amharic': 'ተፈጻሚ አይደለም',
        'afanOromo': 'Hin Fayyammu',
      },
      'email_invalid': {
        'english': 'Please enter a valid email address',
        'amharic': 'እባክዎ ትክክለኛ የኢሜይል አድራሻ ያስገቡ',
        'afanOromo': 'Maaloo teessoo imeelii sirrii ta\'e galchaa',
      },
      'rate_experience': {
        'english': 'Rate your experience',
        'amharic': 'ልምድዎን ይገምግሙ',
        'afanOromo': 'Muuxannoo keessan madaalaa',
      },
      'your_feedback': {
        'english': 'Your Feedback',
        'amharic': 'አስተያየትዎ',
        'afanOromo': 'Yaada Keessan',
      },
      'feedback_hint': {
        'english': 'What would you like to tell us?',
        'amharic': 'ምን ማሳወቅ ይፈልጋሉ?',
        'afanOromo': 'Waan nuu himuu barbaaddan maali?',
      },
      'feedback_required': {
        'english': 'Please enter your feedback',
        'amharic': 'እባክዎ አስተያየትዎን ያስገቡ',
        'afanOromo': 'Maaloo yaada keessan galchaa',
      },
      'feedback_too_short': {
        'english': 'Please provide more details (at least 10 characters)',
        'amharic': 'እባክዎ ተጨማሪ ዝርዝር ይስጡ (ቢያንስ 10 ቁምፊዎች)',
        'afanOromo': 'Maaloo odeeffannoo dabalataa kenni (guutumaan 10 qaccee)',
      },
      'submit_feedback': {
        'english': 'Submit Feedback',
        'amharic': 'አስተያየት አስገባ',
        'afanOromo': 'Yaada Galchi',
      },
      'please_select_rating': {
        'english': 'Please select a rating',
        'amharic': 'እባክዎ ደረጃ ይምረጡ',
        'afanOromo': 'Maaloo madaala filadhu',
      },
      'feedback_thank_you': {
        'english': 'Thank you for your feedback!',
        'amharic': 'ለአስተያየትዎ እናመሰግናለን!',
        'afanOromo': 'Yaada keessaniif galatoomaa!',
      },
      'about_description_title': {
        'english': 'About DA Mobile App',
        'amharic': 'ስለ DA ሞባይል መተግበሪያ',
        'afanOromo': 'Waa’ee App Mobayilaa DA',
      },
      'create_post': {
        'english': 'Create Post',
        'amharic': 'ልጥፍ ፍጠር',
        'afanOromo': 'Maxxansa Uumi',
      },
      'edit_post': {
        'english': 'Edit Post',
        'amharic': 'ልጥፍ አርትዕ',
        'afanOromo': 'Maxxansa Gulaali',
      },
      'whats_on_your_mind': {
        'english': 'What\'s on your mind?',
        'amharic': 'አእምሮዎ ላይ ምን አለ?',
        'afanOromo': 'Manni keessan maal jira?',
      },
      'choose_from_gallery': {
        'english': 'Choose from Gallery',
        'amharic': 'ከጋለሪ ይምረጡ',
        'afanOromo': 'Galeerii irraa filadhu',
      },
      'take_a_photo': {
        'english': 'Take a Photo',
        'amharic': 'ፎቶ ያንሱ',
        'afanOromo': 'Suuraa Kaasi',
      },
      'add_image': {
        'english': 'Add Image',
        'amharic': 'ምስል ያክሉ',
        'afanOromo': 'Suuraa Dabalii',
      },
      'publish': {
        'english': 'Publish',
        'amharic': 'አሳትም',
        'afanOromo': 'Maxxansii',
      },
      'update_post': {
        'english': 'Update Post',
        'amharic': 'ልጥፍ አዘምን',
        'afanOromo': 'Maxxansa Haaromsaa',
      },
      'post_needs_content': {
        'english': 'Please add a description or an image',
        'amharic': 'እባክዎ መግለጫ ወይም ምስል ያክሉ',
        'afanOromo': 'Maaloo ibsa ykn suuraa dabali',
      },
      'description_too_long': {
        'english': 'Description must be 500 characters or less',
        'amharic': 'መግለጫው ከ500 ቁምፊ መብለጥ የለበትም',
        'afanOromo': 'Ibsaan qubeelota 500 ykn gadi ta\'uu qaba',
      },
      'not_authenticated': {
        'english': 'Not authenticated. Please log in again.',
        'amharic': 'አልተረጋገጠም። እባክዎ እንደገና ይግቡ።',
        'afanOromo': 'Mirkanaa’aa hin taane. Maaloo irra deebi’ee galmaa’aa.',
      },
      'post_updated': {
        'english': 'Post updated',
        'amharic': 'ልጥፍ ተሻሽሏል',
        'afanOromo': 'Maxxansi haaromfame',
      },
      'post_created': {
        'english': 'Post created',
        'amharic': 'ልጥፍ ተፈጥሯል',
        'afanOromo': 'Maxxansi uumame',
      },
      'unexpected_error': {
        'english': 'An unexpected error occurred. Please try again.',
        'amharic': 'ያልተጠበቀ ስህተት ተከስቷል። እባክዎ እንደገና ይሞክሩ።',
        'afanOromo': 'Dogoggorri hin eeggamne uumame. Maaloo irra deebi’aa.',
      },
      'no_internet_connection': {
        'english':
            'No internet connection. Please check your network and try again.',
        'amharic': 'የበይነመረብ ግንኙነት የለም። እባክዎ አውታረመረብዎን ያረጋግጡ እና እንደገና ይሞክሩ።',
        'afanOromo':
            'Wal qabsiisi interneedii hin jiru. Maaloo network keessan mirkaneeffadhaa irra deebi’aa.',
      },
      'connection_timeout': {
        'english': 'Connection timeout. Please try again.',
        'amharic': 'የግንኙነት ጊዜ አልፏል። እባክዎ እንደገና ይሞክሩ።',
        'afanOromo': 'Yeroo walqabsiisaa darbe. Maaloo irra deebi’aa.',
      },
      'secure_connection_failed': {
        'english': 'Secure connection failed. Please check your internet.',
        'amharic': 'ደህንነቱ የተጠበቀ ግንኙነት አልተሳካም። እባክዎ በይነመረብዎን ያረጋግጡ።',
        'afanOromo':
            'Wal qabsiisi miilkaa’aa hin milkoofne. Maaloo interneedii keessan mirkaneeffadhaa.',
      },
      'my_posts': {
        'english': 'My Posts',
        'amharic': 'የኔ ልጥፎች',
        'afanOromo': 'Maxxansotaa Koo',
      },
      'offline_mode_cached_posts': {
        'english': 'Offline Mode – Showing cached posts',
        'amharic': 'ከመስመር ውጭ ሁነታ – የተቀመጡ ልጥፎች እየታዩ ነው',
        'afanOromo': 'Haala offline – maxxansotaa kuusame agarsiisaa jira',
      },
      'using_cached_posts': {
        'english':
            'Using cached posts. Connect to internet for latest updates.',
        'amharic': 'የተቀመጡ ልጥፎች በመጠቀም ላይ። አዳዲስ ለማግኘት ከኢንተርኔት ጋር ይገናኙ።',
        'afanOromo':
            'Maxxansotaa kuusame fayyadamaa jira. Odeeffannoo haaraa argachuuf interneedii wal qabsiisi.',
      },
      'unable_to_load_posts': {
        'english':
            'Unable to load your posts. Please check your internet connection.',
        'amharic': 'ልጥፎችዎን መጫን አልተቻለም። እባክዎ የበይነመረብ ግንኙነትዎን ያረጋግጡ።',
        'afanOromo':
            'Maxxansotaa keessan fe’achuun hin danda’amne. Maaloo wal qabsiisa interneedii keessan mirkaneeffadhaa.',
      },
      'not_authenticated': {
        'english': 'Not authenticated. Please log in again.',
        'amharic': 'አልተረጋገጠም። እባክዎ እንደገና ይግቡ።',
        'afanOromo': 'Mirkanaa’aa hin taane. Maaloo irra deebi’ee galmaa’aa.',
      },
      'delete_post': {
        'english': 'Delete Post',
        'amharic': 'ልጥፍ ሰርዝ',
        'afanOromo': 'Maxxansa Haqu',
      },
      'delete_post_confirm': {
        'english': 'Are you sure you want to delete this post?',
        'amharic': 'ይህን ልጥፍ መሰረዝ እንደሚፈልጉ እርግጠኛ ነዎት?',
        'afanOromo': 'Maxxansa kana haquu akka barbaaddu mirkaneeffatte?',
      },
      'post_deleted': {
        'english': 'Post deleted',
        'amharic': 'ልጥፍ ተሰርዟል',
        'afanOromo': 'Maxxansi haqame',
      },
      'edit_post': {
        'english': 'Edit Post',
        'amharic': 'ልጥፍ አርትዕ',
        'afanOromo': 'Maxxansa Gulaali',
      },
      'no_posts_yet': {
        'english': 'No posts yet',
        'amharic': 'እስካሁን ልጥፍ የለም',
        'afanOromo': 'Maxxansi amma miti',
      },
      'create_first_post_hint': {
        'english': 'Create your first post from the Community tab',
        'amharic': 'የመጀመሪያ ልጥፍዎን ከማህበረሰብ ትር ይፍጠሩ',
        'afanOromo': 'Maxxansa keessan jalqabaa tab Hawaasummaa irraa uumaa',
      },
      'retry': {
        'english': 'Retry',
        'amharic': 'እንደገና ሞክር',
        'afanOromo': 'Irra deebi\'i',
      },
      'edit': {'english': 'Edit', 'amharic': 'አርትዕ', 'afanOromo': 'Gulaali'},
      'delete': {'english': 'Delete', 'amharic': 'ሰርዝ', 'afanOromo': 'Haqi'},
      'cancel': {'english': 'Cancel', 'amharic': 'ሰርዝ', 'afanOromo': 'Haqi'},
      'days_ago': {
        'english': 'days ago',
        'amharic': 'ቀናት በፊት',
        'afanOromo': 'guyyoota dura',
      },
      'yesterday': {
        'english': 'Yesterday',
        'amharic': 'ትናንት',
        'afanOromo': 'Kaleessa',
      },
      'hours_ago': {
        'english': 'hours ago',
        'amharic': 'ሰዓታት በፊት',
        'afanOromo': 'sa\'aatii dura',
      },
      'minutes_ago': {
        'english': 'minutes ago',
        'amharic': 'ደቂቃዎች በፊት',
        'afanOromo': 'daqiiqaa dura',
      },
      'just_now': {
        'english': 'Just now',
        'amharic': 'አሁን',
        'afanOromo': 'Yeroma ammaa',
      },
      'error': {
        'english': 'Error',
        'amharic': 'ስህተት',
        'afanOromo': 'Dogoggora',
      },
      'about_description': {
        'english':
            'DA Mobile App is your smart farming companion, designed to empower small holder farmers with real-time weather forecasts, AI-powered disease detection, up-to-date market prices, and a helpful chatbot. Our mission is to increase agricultural productivity and sustainability through accessible digital tools.',
        'amharic':
            'ዲኤ ሞባይል መተግበሪያ ገበሬዎችን በቅጽበታዊ የአየር ትንበያ፣ በአርቲፊሻል ኢንተሊጀንስ በሽታን መለየት፣ ወቅታዊ የገበያ ዋጋዎች እና ጠቃሚ የውይይት ረዳት በማቅረብ የሚደግፍ የእርስዎ ብልህ የግብርና ጓደኛ ነው። ተልእኳችን በተደራሽ ዲጂታል መሳሪያዎች የግብርና ምርታማነትን እና ዘላቂነትን ማሳደግ ነው።',
        'afanOromo':
            'App Mobayilaa DA hiriyyaa qonnaa keessan kan raajiwwan haala qilleensaa yeroo ammaa, hubannoo dhukkubaa AI, gatiwwan gabaa haaraa, fi gargaarsa haasa’aa keessan fayyadamuun qonnaan bultoota humneessuuf uumame. Dhimma keenya meeshaaleen dijitaalaa namni fayyadamuun oomisha qonnaa ol kaasuu dha.',
      },
      'key_features': {
        'english': 'Key Features',
        'amharic': 'ቁልፍ ባህሪያት',
        'afanOromo': 'Fayyadamaa Ijoo',
      },
      'feature_weather': {
        'english': 'Smart Weather Forecasts',
        'amharic': 'ብልህ የአየር ትንበያ',
        'afanOromo': 'Raajiwwan Haala Qilleensaa',
      },
      'feature_weather_desc': {
        'english':
            'Get accurate, location-based forecasts to plan your farming activities.',
        'amharic': 'የእርሻ እንቅስቃሴዎችዎን ለማቀድ ትክክለኛ እና በአካባቢ ላይ የተመሰረተ ትንበያ ያግኙ።',
        'afanOromo':
            'Hojiwwan qonnaa keessan karoorfachuuf raajiwwan iddoo keessan irratti hundaa’an sirrii ta’an argadhu.',
      },
      'feature_disease': {
        'english': 'AI Disease Detection',
        'amharic': 'አርቲፊሻል ኢንተሊጀንስ በሽታን መለየት',
        'afanOromo': 'Hubannoo Dhukkubaa AI',
      },
      'feature_disease_desc': {
        'english':
            'Take a photo of your crops and instantly identify diseases with treatment suggestions.',
        'amharic': 'የሰብልዎን ፎቶ ያንሱ እና በሽታዎችን ወዲያውኑ ከህክምና ምክሮች ጋር ይለዩ።',
        'afanOromo':
            'Fakkii midhaan keessanii kaasiifi dhukkuba adda baasaa fi gorsa qorichaa yeroo tokkoo argadhu.',
      },
      'feature_market': {
        'english': 'Live Market Prices',
        'amharic': 'የቀጥታ የገበያ ዋጋዎች',
        'afanOromo': 'Gatiwwan Gabaa Yeroo Ammaa',
      },
      'feature_market_desc': {
        'english':
            'Stay updated with current prices for crops across different regions.',
        'amharic': 'በተለያዩ ክልሎች ውስጥ ላሉ ሰብሎች ወቅታዊ ዋጋዎችን ይከታተሉ።',
        'afanOromo':
            'Gatiwwan ammayyaa midhaanii naannoo adda addaa keessattii argachuuf barabara hojiirra ooli.',
      },
      'feature_chat': {
        'english': 'AI Farming Assistant',
        'amharic': 'አርቲፊሻል ኢንተሊጀንስ የግብርና ረዳት',
        'afanOromo': 'Gargaarsa Qonnaa AI',
      },
      'feature_chat_desc': {
        'english':
            'Ask questions, get advice, and receive personalized recommendations 24/7.',
        'amharic': 'ጥያቄዎችን ይጠይቁ፣ ምክር ያግኙ እና በማንኛውም ሰዓት ለእርስዎ የተበጁ ምክሮችን ይቀበሉ።',
        'afanOromo':
            'Gaaffii gaafadhu, gorsa argadhu, fi yaada dhimma keessan 24/7 argadhu.',
      },
      'contact_support': {
        'english': 'Contact & Support',
        'amharic': 'አግኙን እና ድጋፍ',
        'afanOromo': 'Bilbilaa fi Deeggarsa',
      },
      'change_password': {
        'english': 'Change Password',
        'amharic': 'የይለፍ ቃል መቀየር',
        'afanOromo': 'Jecha Iccitii Jijjiiri',
      },
      'current_password': {
        'english': 'Current Password',
        'amharic': 'አሁን ያለው የይለፍ ቃል',
        'afanOromo': 'Jecha Iccitii Ammaa',
      },
      'new_password': {
        'english': 'New Password',
        'amharic': 'አዲስ የይለፍ ቃል',
        'afanOromo': 'Jecha Iccitii Haaraa',
      },
      'confirm_new_password': {
        'english': 'Confirm New Password',
        'amharic': 'አዲስ የይለፍ ቃል አረጋግጥ',
        'afanOromo': 'Jecha Iccitii Haaraa Mirkaneessi',
      },
      'update_password': {
        'english': 'Update Password',
        'amharic': 'የይለፍ ቃል አዘምን',
        'afanOromo': 'Jecha Iccitii Haaraa',
      },
      'current_password_required': {
        'english': 'Please enter your current password',
        'amharic': 'እባክዎ አሁን ያለውን የይለፍ ቃል ያስገቡ',
        'afanOromo': 'Maaloo jecha icciitii ammaatti galchaa',
      },
      'new_password_required': {
        'english': 'Please enter a new password',
        'amharic': 'እባክዎ አዲስ የይለፍ ቃል ያስገቡ',
        'afanOromo': 'Maaloo jecha icciitii haaraa galchaa',
      },
      'password_changed_success': {
        'english': 'Password changed successfully',
        'amharic': 'የይለፍ ቃል በተሳካ ሁኔታ ተቀይሯል',
        'afanOromo': 'Jecha icciitii sirriitti jijjiirame',
      },
      'password_change_failed': {
        'english': 'Failed to change password',
        'amharic': 'የይለፍ ቃል መቀየር አልተሳካም',
        'afanOromo': 'Jecha icciitii jijjiiruu hin dandeenye',
      },
      'other_settings': {
        'english': 'Other Settings',
        'amharic': 'ሌሎች ቅንብሮች',
        'afanOromo': 'Sirreeffama Biroo',
      },
      'push_notifications': {
        'english': 'Push Notifications',
        'amharic': 'ግፋ ማስታወቂያዎች',
        'afanOromo': 'Beeksisa Dhiha',
      },
      'privacy_settings': {
        'english': 'Privacy Settings',
        'amharic': 'የግላዊነት ቅንብሮች',
        'afanOromo': 'Sirreeffama Dhugaatii',
      },
      'this_week': {
        'english': 'This Week',
        'amharic': 'በዚህ ሳምንት',
        'afanOromo': 'Torban Kana',
      },
      'time': {'english': 'Time', 'amharic': 'ሰዓት', 'afanOromo': 'Yeroo'},
      'type': {'english': 'Type', 'amharic': 'አይነት', 'afanOromo': 'Gosa'},
      'message': {
        'english': 'Message',
        'amharic': 'መልዕክት',
        'afanOromo': 'Ergaa',
      },
      'mark_read': {
        'english': 'Mark as Read',
        'amharic': 'እንደተነበበ ምልክት አድርግ',
        'afanOromo': 'Akka dubbatamee galfi',
      },
      'quick_actions': {
        'english': 'Quick Actions',
        'amharic': 'ፈጣን ተግባራት',
        'afanOromo': 'Hojiwwan Dafan',
      },
      'assistant': {
        'english': 'Assistant',
        'amharic': 'ረዳት',
        'afanOromo': 'Gargaarsa',
      },
      'weather_forecast': {
        'english': 'Weather Forecast',
        'amharic': 'የአየር ተንታኝ',
        'afanOromo': 'Qilleensa Dubbachuu',
      },
      'view_all': {
        'english': 'View All',
        'amharic': 'ሁሉንም ይመልከቱ',
        'afanOromo': 'Hunda Ilalla',
      },
      'today': {'english': 'Today', 'amharic': 'ዛሬ', 'afanOromo': 'Har\'a'},
      'market_prices': {
        'english': 'Market Prices',
        'amharic': 'የገበያ ዋጋዎች',
        'afanOromo': 'Gatiin Gabaa',
      },
      'recent_activities': {
        'english': 'Recent Activities',
        'amharic': 'ቅርብ ተግባራት',
        'afanOromo': 'Hojiwwan Dhihoo',
      },
      'disease_detection': {
        'english': 'Disease Detection',
        'amharic': 'የነቀርሳ አለማ',
        'afanOromo': 'Dhukkuba Adda Baasuu',
      },
      'disease_detected_maize': {
        'english': 'Maize Leaf Blight detected',
        'amharic': 'የገብስ ቅጠል ችግር ተገኘ',
        'afanOromo': 'Booqqee dhukkuba baalaa addeesse',
      },
      'price_alert': {
        'english': 'Price Alert',
        'amharic': 'የዋጋ ማስጠንቀቂያ',
        'afanOromo': 'Beeksisa Gatiin',
      },
      'maize_price_increased': {
        'english': 'Maize prices increased by 2.5%',
        'amharic': 'የበቆሎ ዋጋ 2.5% ጨምሯል', // corrected from ገብስ to በቆሎ
        'afanOromo':
            'Gatiin Boqolloo 2.5% dabalate', // corrected from Garbuu to Boqolloo
      },
      'weather_update': {
        'english': 'Weather Update',
        'amharic': 'የአየር ማዘመኛ',
        'afanOromo': 'Haala Qilleensa',
      },
      'rain_expected_tomorrow': {
        'english': 'Rain expected tomorrow',
        'amharic': 'ነገ ዝናብ ይጠበቃል',
        'afanOromo': 'Boruu roobni eegama',
      },
      '2_hours_ago': {
        'english': '2 hours ago',
        'amharic': 'ከ2 ሰዓት በፊት',
        'afanOromo': 'Sa\'aatii 2 dura',
      },
      '5_hours_ago': {
        'english': '5 hours ago',
        'amharic': 'ከ5 ሰዓት በፊት',
        'afanOromo': 'Sa\'aatii 5 dura',
      },
      '1_day_ago': {
        'english': '1 day ago',
        'amharic': 'ከ1 ቀን በፊት',
        'afanOromo': 'Guyyaa 1 dura',
      },
      'price_up': {
        'english': '↑ Increased',
        'amharic': '↑ ጨምሯል',
        'afanOromo': '↑ Dabalate',
      },
      'price_down': {
        'english': '↓ Decreased',
        'amharic': '↓ ቀንሷል',
        'afanOromo': '↓ Hir\'ate',
      },
      'unit': {'english': 'ETB/kg', 'amharic': 'ብር/ኪ.ግ', 'afanOromo': 'ETB/kg'},

      // Disease Detection
      'ai_powered_diagnosis': {
        'english': 'AI-powered crop diagnosis',
        'amharic': 'AI-የተጎላበተ የዕፅ ምርመራ',
        'afanOromo': 'AI waliin qorannoo qonna',
      },
      'capture': {
        'english': 'Capture',
        'amharic': 'አስገባ',
        'afanOromo': 'Kaayi',
      },
      'analyze': {
        'english': 'Analyze',
        'amharic': 'ተንትን',
        'afanOromo': 'Qorannoo godhu',
      },
      'result': {'english': 'Result', 'amharic': 'ውጤት', 'afanOromo': 'Bu\'aa'},
      'how_to_capture': {
        'english': 'How to capture the perfect image',
        'amharic': 'ተስማሚ ምስል እንዴት እንደሚወሰድ',
        'afanOromo': 'Suuraa gaarii akkamitti kaasuu danda\'u',
      },
      'clear_close_up': {
        'english': 'Clear Close-up Image',
        'amharic': 'ግልጽ አቅራቢያ ምስል',
        'afanOromo': 'Suuraa ifaa fi dhihoo',
      },
      'capture_instruction': {
        'english':
            'Capture a clear, close-up image of the affected leaf area for accurate diagnosis',
        'amharic': 'ትክክለኛ ምርመራ ለማድረግ የተጎዳውን የቅጠል አካባቢ ግልጽ አቅራቢያ ምስል ይውሰዱ',
        'afanOromo':
            'Qorannoo sirrii ta\'eef baala dhukkubaa irratti suuraa ifaa fi dhihoo kaasi',
      },
      'tap_to_capture': {
        'english': 'Tap to capture or select image',
        'amharic': 'ለመውሰድ ወይም ምስል ለመምረጥ ይንኩ',
        'afanOromo': 'Kaasuuf yookaan suuraa filachuuf tuqi',
      },
      'gallery': {
        'english': 'Gallery',
        'amharic': 'ጋሌሪ',
        'afanOromo': 'Galarii',
      },
      'verified_agricultural_expert': {
        'english': 'Verified Agricultural Expert',
        'amharic': 'የተረጋገጠ የግብርና ባለሙያ',
        'afanOromo': 'Ogeessa Qonnaa Mirkanaa’e',
      },
      'verified_expert': {
        'english': 'Verified Agricultural Expert',
        'amharic': 'የተረጋገጠ የግብርና ባለሙያ',
        'afanOromo': 'Ogeessa Qonnaa Mirkanaa’e',
      },
      'offline_mode_cached_posts': {
        'english': 'Offline mode - showing cached posts',
        'amharic': 'ከመስመር ውጭ ሁነታ - የተቀመጡ ልጥፎችን በማሳየት ላይ',
        'afanOromo': 'Haala offline - barruufii kuusaa agarsiisaa',
      },
      'using_cached_posts': {
        'english':
            'Using cached posts. Connect to internet for latest updates.',
        'amharic': 'የተቀመጡ ልጥፎችን በመጠቀም ላይ። ለአዳዲስ ዝመናዎች ከኢንተርኔት ጋር ይገናኙ።',
        'afanOromo':
            'Barruufii kuusaa fayyadamuu. Odeeffannoo haaraa argachuuf intarneetii hidhaa.',
      },
      'failed_to_load_posts': {
        'english':
            'Unable to load posts. Please check your internet connection.',
        'amharic': 'ልጥፎችን መጫን አልተቻለም። እባክዎ የበይነመረብ ግንኙነትዎን ያረጋግጡ።',
        'afanOromo':
            'Barruufii fe’uun hin danda’amne. Mee qunnamtii interneetii keessan mirkaneeffadhaa.',
      },
      'cleared_all': {
        'english': 'Clear all',
        'amharic': 'ሁሉንም አጽዳ',
        'afanOromo': 'Hunda Balleessi',
      },
      'camera': {
        'english': 'Camera',
        'amharic': 'ካሜራ',
        'afanOromo': 'Kaameeraa',
      },
      'diredawa_market': {
        'english': 'Dire Dawa Market',
        'amharic': 'ድሬዳዋ ገበያ',
        'afanOromo': 'Gabaa Dirre Dhawaa',
      },
      'jimma_market': {
        'english': 'Jimma Market',
        'amharic': 'ጅማ ገበያ',
        'afanOromo': 'Gabaa Jimmaa',
      },
      'merkato_central': {
        'english': 'Merkato Central',
        'amharic': 'መርካቶ ማዕከል',
        'afanOromo': 'Merkato Central',
      },
      'analyzing_image': {
        'english': 'Analyzing Image...',
        'amharic': 'ምስሉ በመተንተን ላይ...',
        'afanOromo': 'Sawwan qorannoo godhamaa...',
      },
      'analysis_complete': {
        'english': 'Analysis Complete!',
        'amharic': 'መተንተን ተጠናቋል!',
        'afanOromo': 'Qorannoo xumuraa!',
      },
      'examining_leaf': {
        'english': 'Examining leaf image for disease symptoms',
        'amharic': 'የነቀርሳ ምልክቶች ለማግኘት የቅጠል ምስል በመመርመር ላይ',
        'afanOromo':
            'Mallattoolee dhukkubaa barbaachuuf sawwan baalaa qorannoo godhamaa',
      },
      'disease_detected': {
        'english': 'Disease detected successfully',
        'amharic': 'ነቀርሳ በሚገባ ተገኝቷል',
        'afanOromo': 'Dhukkuba sirriitti adda baafame',
      },
      'view_results': {
        'english': 'View Results',
        'amharic': 'ውጤቶችን ይመልከቱ',
        'afanOromo': 'Bu\'aa ilaali',
      },
      'please_wait': {
        'english': 'Please wait...',
        'amharic': 'እባክዎ ይጠብቁ...',
        'afanOromo': 'Maaloo eegaa...',
      },
      'description': {
        'english': 'Description',
        'amharic': 'መግለጫ',
        'afanOromo': 'Ibsa',
      },
      'blight_description': {
        'english': 'Brown elongated lesions with yellow halos on leaves',
        'amharic': 'በቅጠሎች ላይ ቢጫ ክበቦች ያላቸው ቡኒማ ረጅም ቦታዎች',
        'afanOromo':
            'Mallattoolee diimaa fi geelloo kan baalota irratti agarsiisan',
      },
      'blight_treatment': {
        'english':
            '1. Apply Copper-based fungicide\n2. Remove infected leaves\n3. Ensure proper spacing\n4. Rotate crops',
        'amharic':
            '1. የመዳብ መሰረት ያለው መድሃኒት ይተግብሩ\n2. የተጎዱ ቅጠሎችን ያስወግዱ\n3. ተገቢ ርቀት ያረጋግጡ\n4. አዝርቶችን ይተካ',
        'afanOromo':
            '1. Fungisayidii Copper irratti hundaa\'e fayyadamii\n2. Baalota dhukkubaa kaasii\n3. Fageenya sirrii mirkaneeffadhu\n4. Qonna jijjiiri',
      },
      'high_risk': {
        'english': 'High Risk',
        'amharic': 'ከፍተኛ አደጋ',
        'afanOromo': 'Hamtuu Guddaa',
      },
      'recommended_treatment': {
        'english': 'Recommended Treatment',
        'amharic': 'የሚመከር ህክምና',
        'afanOromo': 'Qoricha Yaadamu',
      },
      'prevention_tips': {
        'english': 'Prevention Tips',
        'amharic': 'የመከላከያ ምክሮች',
        'afanOromo': 'Gorsa Dhukkuba Dhorguu',
      },
      'plant_resistant_varieties': {
        'english': 'Plant disease-resistant varieties',
        'amharic': 'ወደ ነቀርሳ የሚቋቋሙ ዝርያዎችን ይተክሉ',
        'afanOromo': 'Gosa dhukkubaa irratti of qabuu dhuunfaa raawwadhu',
      },
      'maintain_proper_spacing': {
        'english': 'Maintain proper plant spacing',
        'amharic': 'ተገቢ የአዝርት ርቀት ይጠብቁ',
        'afanOromo': 'Fageenya qonna sirrii tursiisi',
      },
      'rotate_crops_regularly': {
        'english': 'Rotate crops regularly',
        'amharic': 'አዝርቶችን በየጊዜው ይተካ',
        'afanOromo': 'Qonna yeroo yeroo jijjiiri',
      },
      'save': {
        'english': 'Save',
        'amharic': 'አስቀምጥ',
        'afanOromo': 'Qabachiisi',
      },
      'admin': {
        'english': 'Admin',
        'amharic': 'አስተዳዳሪ',
        'afanOromo': 'To\'ataaa',
      },
      'expert_help': {
        'english': 'Expert Help',
        'amharic': 'የባለሙያ እርዳታ',
        'afanOromo': 'Gargaarsa Ogessa',
      },
      'expert': {
        'english': 'Expert',
        'amharic': 'ባለሙያ',
        'afanOromo': 'Ogeessa',
      },
      'detection_history': {
        'english': 'Detection History',
        'amharic': 'የነቀርሳ አለማ ታሪክ',
        'afanOromo': 'Seenaa Adda Baasuu',
      },
      'confidence': {
        'english': 'confidence',
        'amharic': 'ትክክለኛነት',
        'afanOromo': 'amanoo',
      },
      'days_ago': {
        'english': '{days} days ago',
        'amharic': 'ከ{days} ቀን በፊት',
        'afanOromo': 'Guyyaa {days} dura',
      },
      'hours_ago': {
        'english': '{hours} hours ago',
        'amharic': 'ከ{hours} ሰዓት በፊት',
        'afanOromo': 'Sa\'aatii {hours} dura',
      },
      'weeks_ago': {
        'english': '{weeks} weeks ago',
        'amharic': 'ከ{weeks} ሳምንት በፊት',
        'afanOromo': 'Torban {weeks} dura',
      },
      // --- Privacy & Terms Screen ---
      "privacy_and_terms": {
        "english": "Privacy & Terms",
        "amharic": "ግላዊነት እና ውሎች",
        "afanOromo": "Iccitii fi Seerota",
      },
      "privacy_policy": {
        "english": "Privacy Policy",
        "amharic": "የግላዊነት ፖሊሲ",
        "afanOromo": "Seera Iccitii",
      },
      "terms_of_service": {
        "english": "Terms of Service",
        "amharic": "የአገልግሎት ውሎች",
        "afanOromo": "Seerota Tajaajilaa",
      },
      "step_take_picture": {
        "english": "Take Picture",
        "amharic": "ፎቶ ያንሱ",
        "afanOromo": "Fakkii Kaasaa",
      },
      "step_analyze": {
        "english": "Analyze",
        "amharic": "ትንተና",
        "afanOromo": "Xiinxali",
      },
      "step_result": {
        "english": "Result",
        "amharic": "ውጤት",
        "afanOromo": "Bu’aa",
      },
      "tip_1": {
        "english": "Use good lighting",
        "amharic": "ጥሩ ብርሃን ይጠቀሙ",
        "afanOromo": "Ifa gaarii fayyadamaa",
      },
      "tip_2": {
        "english": "Hold the camera steady",
        "amharic": "ካሜራውን አረጋግጠው ይያዙ",
        "afanOromo": "Kaameeraa tasgabbaa’aa qabadhaa",
      },
      "tip_3": {
        "english": "Fill the frame with the leaf",
        "amharic": "ቅጠሉን ሙሉ በሙሉ በማያ ገጹ ላይ ያስገቡ",
        "afanOromo": "Baala guutuu firame keessatti guutaa",
      },
      "privacy_content": {
        "english":
            "Last updated: April 2026\n\n1. Information We Collect\n- Personal information (name, phone number, email, region, language)\n- Device camera (for disease detection)\n- Location (for weather forecasts)\n- Community posts (text and images you share)\n- Chatbot interactions (stored locally on your device)\n\n2. How We Use Your Information\n- To provide disease detection, weather forecasts, market prices, and AI farming advice.\n- To enable community features (posts, comments, likes).\n- To improve our services and personalise your experience.\n\n3. Data Storage\n- Your data is stored on our secure servers and on your device (cached posts, chat history).\n- We do not sell your personal data to third parties.\n\n4. Third‑Party Services\nWe use:\n- Google Gemini API for AI farming advice.\n- Firebase Cloud Messaging for notifications.\n- Render.com for hosting.\n- ML Kit for on‑device disease detection.\n\n5. Your Rights\nYou can request deletion of your account and associated data at any time by contacting us.\n\n6. Children’s Privacy\nOur app is not intended for children under 13. We do not knowingly collect data from children.\n\n7. Changes to This Policy\nWe may update this policy occasionally. Continued use of the app means you accept the changes.\n\nIf you have questions, contact us at support@farmerassistant.com.",
        "amharic":
            "መጨረሻ የዘመነው: ኤፕሪል 2026\n\n1. የምንሰበስበው መረጃ\n- የግል መረጃ (ሙሉ ስም፣ ስልክ ቁጥር፣ ኢሜይል፣ ክልል፣ ቋንቋ)\n- የመሳሪያ ካሜራ (ለበሽታ መለየት)\n- አካባቢ (ለአየር ሁኔታ ትንበያ)\n- የማህበረሰብ ልጥፎች (ጽሁፍ እና ምስሎች)\n- የቻትቦት ውይይቶች (በመሳሪያዎ ላይ ብቻ ይቀመጣሉ)\n\n2. መረጃዎን እንዴት እንጠቀማለን\n- ለበሽታ መለየት፣ ለአየር ሁኔታ ትንበያ፣ ለገበያ ዋጋዎች እና ለአርሶ አደር ምክር መስጠት።\n- የማህበረሰብ ባህሪያትን (ልጥፎች፣ አስተያየቶች፣ ላይኮች) ለማስገኘት።\n- አገልግሎቶቻችንን ለማሻሻል እና ተሞክሮዎን ግላዊ ለማድረግ።\n\n3. የውሂብ ማከማቻ\n- ውሂብዎ በአስተማማኝ አገልጋዮቻችን እና በመሳሪያዎ ላይ (የተቀመጡ ልጥፎች፣ የውይይት ታሪክ) ይቀመጣል።\n- የግል መረጃዎን ለሶስተኛ ወገኖች አንሸጥም።\n\n4. የሶስተኛ ወገን አገልግሎቶች\nእንጠቀማለን:\n- ጉግል ጀሚኒ ኤፒአይ (ለኤአይ የእርሻ ምክር)\n- ፋየርቤዝ ክላውድ መልዕክት ማስተላለፊያ (ለማሳወቂያዎች)\n- ሬንደር.ኮም (ለሆስቲንግ)\n- ኤምኤል ኪት (ለበሽታ መለየት በመሳሪያ ላይ)\n\n5. መብቶችዎ\nበማንኛውም ጊዜ እኛን በማነጋገር አካውንትዎን እንዲሁም ተያያዥ ውሂብ እንዲሰረዝ መጠየቅ ይችላሉ።\n\n6. የህጻናት ግላዊነት\nመተግበሪያችን ከ13 አመት በታች ለሆኑ ህጻናት የታሰበ አይደለም። ሆን ብለን ከህጻናት መረጃ አንሰበስብም።\n\n7. የዚህ ፖሊሲ ለውጦች\nይህን ፖሊሲ አልፎ አልፎ ማዘመን እንችላለን። መተግበሪያውን መጠቀምዎን መቀጠል ለውጦቹን መቀበል ያሳያል።\n\nጥያቄ ካለዎት፣ በ support@farmerassistant.com ያግኙን።",
        "afanOromo":
            "Yeroo dhufaa: Muddee 2026\n\n1. Odeeffannoo Walitti Qabnu\n- Odeeffannoo dhuunfaa (maqaa guutuu, lakkoofsa bilbilaa, imeelii, naannoo, afaan)\n- Kaameeraa meeshaa (dhukkuboota adda baasuuf)\n- Bakka (qilleensa ragaaf)\n- Barruulee hawaasa (barruu fi suurawwan isin qooddan)\n- Waliin (chat) walitti hidhata botii (meeshaa keessan qofa irratti kuusama)\n\n2. Akka Odeeffannoo Keessan Fayyadamnu\n- Dhukkuboota adda baasuuf, qilleensa ragaaf, gatii gabaa, fi gorsa qonnaa AI gochuuf.\n- Tajaajiloota hawaasa (barruulee, yaadee, jaallatummaa) dandeessisuuf.\n- Tajaajila keenya fooyyessuuf fi taayitaa keessan dhuunfaa gochuuf.\n\n3. Kuusa Odeeffannoo\n- Odeeffannoon keessan sirveroota of eeggannoo qabnu irratti fi meeshaa keessan irratti (barruulee kuusaa, seenaa waliin) kuusama.\n- Odeeffannoo dhuunfaa keessan dhaabbata sadaffaatti hin gurgurnu.\n\n4. Tajaajiloota Dhaabbata Sadaffaa\nNu fayyadamna:\n- API Google Gemini (gorsa qonnaa AI)\n- Ergaa Firebase Cloud (beekkachiisaaf)\n- Render.com (hosting)\n- ML Kit (dhukkuba adda baasuf meeshaa irratti)\n\n5. Mirga Keessan\nYeroo barbaaddan akkaawuntii keessanii fi odeeffannoo waliin wal qabatu haqamutti nu bilbiluun gaafachuu dandeesu.\n\n6. Iccitii Da’imman\nApp keenya waggaa 13 gadii da’immaniif hin taane. Da’imman irraa odeeffannoo beekumsaan walitti hin qabnu.\n\n7. Seera Kana Jijjiiruu\nDursi seera kana yeroo yeroo fooyyessuu dandeenya. App fayyadamuu itti fufuun jijjiirrama sana fudhachuu keessan agarsiisa.\n\nGaaffii yoo qabaattan, support@farmerassistant.com tiin nu quunnamaa.",
      },
      "terms_content": {
        "english":
            "Last updated: April 2026\n\n1. Acceptance of Terms\nBy using Farmer Assistant, you agree to be bound by these Terms of Service.\n\n2. User Accounts\n- You must provide accurate information when registering.\n- You are responsible for maintaining the confidentiality of your account.\n- You must be at least 13 years old to use the app.\n\n3. User Conduct\nYou agree not to:\n- Post illegal, harmful, or offensive content.\n- Upload images that contain nudity, violence, or copyright material.\n- Use the chatbot to generate harmful or misleading information.\n- Attempt to hack or disrupt the service.\n\n4. Content Ownership\n- You retain ownership of the content you post (text, images).\n- By posting, you grant us a license to display and share it within the app.\n- The app's AI responses are generated by Google Gemini and are for informational purposes only.\n\n5. Service Availability\nWe strive to keep the app available 24/7, but we may temporarily suspend access for maintenance or updates.\n\n6. Disclaimer of Warranties\nThe app is provided 'as is'. We do not guarantee that disease detection, weather forecasts, market prices, or AI advice will be 100% accurate.\n\n7. Limitation of Liability\nTo the maximum extent permitted by law, we are not liable for any crop loss, financial damage, or decisions made based on app content.\n\n8. Termination\nWe may suspend or terminate your account if you violate these terms.\n\n9. Governing Law\nThese terms are governed by the laws of Ethiopia.\n\n10. Contact Us\nFor any questions, email support@farmerassistant.com.",
        "amharic":
            "መጨረሻ የዘመነው: ኤፕሪል 2026\n\n1. ውሎችን መቀበል\nFarmer Assistantን በመጠቀም እነዚህን የአገልግሎት ውሎች እንደተቀበሉ ይቆጠራል።\n\n2. የተጠቃሚ መለያዎች\n- ሲመዘገቡ ትክክለኛ መረጃ ማቅረብ ይጠበቅብዎታል።\n- የመለያዎን ሚስጥራዊነት የመጠበቅ ሃላፊነት አለብዎት።\n- መተግበሪያውን ለመጠቀም ቢያንስ 13 ዓመት ሙላት አለብዎት።\n\n3. የተጠቃሚ ባህሪ\nየሚከተሉትን ላለማድረግ ተስማምተዋል፦\n- ህጋዊ ያልሆነ፣ ጎጂ ወይም አሳሳፊ ይዘት መለጠፍ።\n- እርቃን፣ ጥቃት ወይም የቅጂ መብት ያለባቸው ምስሎችን መስቀል።\n- ቻትቦቱን በመጠቀም ጎጂ ወይም አሳሳች መረጃ ማመንጨት።\n- አገልግሎቱን ለመጥለፍ ወይም ለማወክ መሞከር።\n\n4. የይዘት ባለቤትነት\n- የለጠፉትን ይዘት (ጽሁፍ፣ ምስሎች) የባለቤትነት መብት ይይዛሉ።\n- በመለጠፍ ይዘቱን በመተግበሪያው ውስጥ ለማሳየት እና ለማጋራት ፈቃድ ሰጥተዋል።\n- የመተግበሪያው ኤአይ ምላሾች በጉግል ጀሚኒ ይመነጫሉ እና ለመረጃ ብቻ ናቸው።\n\n5. የአገልግሎት ተገኝነት\nመተግበሪያውን በቀን 24 ሰአት ለማቅረብ እንጥራለን፣ ነገር ግን ለጥገና ወይም ዝመና ቅድሚያ ሳናሳውቅ መዳረሻን ማገድ እንችላለን።\n\n6. የዋስትና ተቀባይነት ማጣት\nመተግበሪያው “እንዳለ” ቀርቧል። የበሽታ መለየት፣ የአየር ሁኔታ ትንበያ፣ የገበያ ዋጋዎች ወይም የኤአይ ምክር 100% ትክክል መሆኑን አንረጋገጥም።\n\n7. የኃላፊነት ውስንነት\nበህግ በሚፈቀደው ከፍተኛ ደረጃ፣ በመተግበሪያው ይዘት ላይ ተመስርቶ ለሚደረግ የሰብል ኪሳራ፣ የገንዘብ ጉዳት ወይም ውሳኔ ተጠያቂ አይደለንም።\n\n8. ማቋረጥ\nእነዚህን ውሎች ከጣሱ መለያዎን ልናገድ ወይም ልናቋርጥ እንችላለን።\n\n9. የሚመራ ህግ\nእነዚህ ውሎች በኢትዮጵያ ህግ ይመራሉ።\n\n10. እኛን ያግኙ\nለማንኛውም ጥያቄ፣ support@farmerassistant.com ይላኩልን።",
        "afanOromo":
            "Yeroo dhufaa: Muddee 2026\n\n1. Seerota fudhachuu\nFarmer Assistant Fayyadamuun keessan seerota tajaajilaa kanatti fudhachuu keessan agarsiisa.\n\n2. Akkaawuntii Fayyadamaa\n- Yeroo galmaan galtan odeeffannoo sirrii kennuu qabdu.\n- Iccitii akkaawuntii keessaniif of eeggannoo gochuun dirqama keessani.\n- Appicha fayyadamuu keessaniif waggaa 13 guutuu qabdu.\n\n3. Amala Fayyadamaa\nWaan armaan gadii hin goonu fudhataniiru:\n- Barruu seeraan alaa, miidhaa qabu ykn foolii baasu dhaabu.\n- Suurawwan qaalaa, jibbaa ykn mirgaa qabeenyaa ta’an baasuu.\n- Chatbot fayyadamuun odeeffannoo miidhaa ykn soba uumu.\n- Tajaajila cabsuuf ykn harkisaan itti seenuu yaaluu.\n\n4. Qabeenya Barruu\n- Barruu keessan (barruu fi suurawwan) isin qabattu.\n- Barruu dhaabuun keessan akka isaan app keessatti mul’atanii fi qoodamaniif fayyadamuu nuuf hayyama kennuu keessan.\n- Deebiin AI appicha kan maddisiifame Google Gemini yoo ta’u, odeeffannoo qofaaf.\n\n5. Argamuu Tajaajilaa\nAppicha guyyaa fi halkan 24 sa’aatti argamsiisuuf yaalna, garuu tajaajila qindeessuuf ykn fooyyessuuf yeroo murtaa’u argamsiisuu dhaabuu dandeenya.\n\n6. Waadaa Hin jiru\nAppichi 'akkuma jirutti' kenname. Dhukkuba adda baasuun, qilleensa ragaan, gatii gabaa ykn gorsi AI 100% sirrii ta’uu waadaa hin galnu.\n\n7. Daangaa Ittigaafatamaa\nHanga seerri hayyamutti, nu oomisha sayyuu, hoongoo faayinaansii ykn murteewwan appicha irratti hundaa’an irratti ittigaafatamummaa hin qabnu.\n\n8. Cufamuu\nYoo seerota kana cabsitan, akkaawuntii keessan cufuu ykn dhou dandeenya.\n\n9. Seera Bulchaa\nSeerotni kun seera Itiyoophiyaatiin bulaman.\n\n10. Nu Quunnamaa\nGaaffii yoo qabaattan, support@farmerassistant.com nuuf barreessaa.",
      },
      // Chatbot
      'farm_assistants': {
        'english': 'DA Chatbot',
        'amharic': 'DA Chatbot',
        'afanOromo': 'DA Chatbot',
      },
      'farm_assistant': {
        'english': 'DA Mobile',
        'amharic': 'DA Mobile',
        'afanOromo': 'DA Mobile',
      },
      'online_real_time': {
        'english': 'Online • Real-time advice',
        'amharic': 'በመስመር ላይ • ቅጽበታዊ ምክር',
        'afanOromo': 'Online • Gorsa yeroo ammaa',
      },
      'quick_questions': {
        'english': 'Quick Questions',
        'amharic': 'ፈጣን ጥያቄዎች',
        'afanOromo': 'Gaaffilee Dafan',
      },
      'ask_about_farming': {
        'english': 'Ask about farming...',
        'amharic': 'ስለ ግብርና ይጠይቁ...',
        'afanOromo': 'Qonna ilaalchisee gaafadhu...',
      },
      'sidama_market': {
        'english': 'Sidama Market',
        'amharic': 'ሲዳማ ገበያ',
        'afanOromo': 'Gabaa Sidaamaa',
      },
      'hawasa_market': {
        'english': 'Hawasa Market',
        'amharic': 'ሀዋሳ ገበያ',
        'afanOromo': 'Gabaa Hawaasaa',
      },
      'adama_market': {
        'english': 'Adama Market',
        'amharic': 'አዳማ ገበያ',
        'afanOromo': 'Gabaa Adamaa',
      },
      'mekelle_market': {
        'english': 'Mekelle Market',
        'amharic': 'መቀሌ ገበያ',
        'afanOromo': 'Gabaa Maqalee',
      },
      'harari_market': {
        'english': 'Harari Market',
        'amharic': 'ሐረሪ ገበያ',
        'afanOromo': 'Gabaa Hararii',
      },
      'quick_plant_season': {
        'english': 'Plant season',
        'amharic': 'የአዝርት ወቅት',
        'afanOromo': 'Yeroo Dhiigaa',
      },
      'quick_pest_control': {
        'english': 'Pest control',
        'amharic': 'ጎጆ መቆጣጠር',
        'afanOromo': 'Toosiftuu To\'achuu',
      },
      'quick_soil_care': {
        'english': 'Soil care',
        'amharic': 'የአፈር እንክብካቤ',
        'afanOromo': 'Dhagaatti Eeggannoo',
      },
      'quick_irrigation': {
        'english': 'Irrigation',
        'amharic': 'ማጠጣት',
        'afanOromo': 'Bishaan Kenuu',
      },
      'quick_fertilizers': {
        'english': 'Fertilizers',
        'amharic': 'ማዳበሪያዎች',
        'afanOromo': 'Fertilizer',
      },
      'quick_harvest': {
        'english': 'Harvest',
        'amharic': 'ምርት',
        'afanOromo': 'Qarshii',
      },
      'quick_weather': {
        'english': 'Weather',
        'amharic': 'አየር',
        'afanOromo': 'Qilleensa',
      },
      'quick_crop_rotation': {
        'english': 'Crop rotation',
        'amharic': 'አዝርት መተካት',
        'afanOromo': 'Qonna Jijjiiruu',
      },
      'chat_welcome': {
        'english':
            'Hello! I\'m your AI Farming Assistant. How can I help you today?',
        'amharic': 'ሰላም! እኔ የእርስዎ የAI ገበሬ ረዳት ነኝ። ዛሬ እንዴት ልረዳዎት ይቻላል?',
        'afanOromo':
            'Akkam! Ani gargaarsa qonna keessan AI dha. Har\'a akkamitti si gargaaru danda\'a?',
      },
      'chat_question_maize': {
        'english': 'What\'s the best time to plant maize in Ethiopia?',
        'amharic':
            'በኢትዮጵያ በቆሎ ለመትከል ምርጡ ጊዜ ምንድን ነው?', // corrected from ገብስ to በቆሎ
        'afanOromo':
            'Itoophiyaa keessatti Boqolloo dhiiguuf yeroo gaariin yoomi?', // corrected from Garbuu to Boqolloo
      },
      'chat_response_maize': {
        'english':
            'The best time to plant maize in Ethiopia is during the main rainy season from June to July. Make sure soil temperature is above 15°C.',
        'amharic':
            'በኢትዮጵያ በቆሎ ለመትከል ምርጡ ጊዜ ዋናው የዝናብ ወቅት ከጁን እስከ ጁላይ ነው። የአፈር ሙቀት ከ15°ሴ በላይ መሆኑን ያረጋግጡ።', // corrected
        'afanOromo':
            'Itoophiyaa keessatti Boqolloo dhiiguuf yeroo gaarii yeroo roobaa guddaa June irraa Julytti. Ho\'insa dhoqqee 15°C ol ta\'uu mirkaneeffadhu.', // corrected
      },
      'chat_question_pest': {
        'english': 'Thanks! What about pest control?',
        'amharic': 'አመሰግናለሁ! ጎጆ መቆጣጠር ስለሆነ?',
        'afanOromo': 'Galatoomaa! Toosiftuu to\'achuu ilaalchisee?',
      },
      'ai_response_maize': {
        'english':
            'The best time to plant maize in Ethiopia is during the main rainy season (June-July). Soil temp should be above 15°C. Need region-specific advice?',
        'amharic':
            'በኢትዮጵያ በቆሎ ለመትከል ምርጡ ጊዜ ዋናው የዝናብ ወቅት (ጁን-ጁላይ) ነው። የአፈር ሙቀት ከ15°ሴ በላይ መሆን አለበት። የተወሰነ ክልል ምክር ይፈልጋሉ?', // corrected
        'afanOromo':
            'Itoophiyaa keessatti Boqolloo dhiiguuf yeroo gaarii yeroo roobaa guddaa (June-July) dha. Ho\'insa dhoqqee 15°C ol ta\'uu qaba. Gorsa naannoo adda addaa barbaadduu?', // corrected
      },
      'ai_response_pest': {
        'english':
            'Pest control recommendations:\n• Use neem-based organic pesticides\n• Introduce natural predators\n• Practice crop rotation\n• Remove infected plants\n• Companion planting',
        'amharic':
            'የጎጆ መቆጣጠር ምክሮች:\n• ኒም-በተሰራ ኦርጋኒክ መድሃኒት ይጠቀሙ\n• ተፈጥሯዊ ተንኮለኞችን ያስተዋውቁ\n• አዝርት መተካትን ይለማመዱ\n• የተበከሉ አዝርቶችን ያስወግዱ\n• ተጓዳኝ አዝርት',
        'afanOromo':
            'Gorsa toosiftuu to\'achuu:\n• Pesticide organikii neem irratti hundaa\'e fayyadamii\n• Toosiftuu uumamaan dhaaluun seensi\n• Qonna jijjiiruu raawwadhu\n• Qonna dhukkubaan jiran kaasii\n• Qonna waliin dhiigaa',
      },
      'ai_response_irrigation': {
        'english':
            'Optimal watering schedule:\n• Morning watering (6-8 AM)\n• Deep watering 2-3x weekly\n• Monitor soil moisture\n• Use drip irrigation for efficiency',
        'amharic':
            'ምርጡ የማጠጣት መርሐ-ግብር:\n• ጠዋት ማጠጣት (6-8 ጥዋት)\n• ጥልቅ ማጠጣት ሳምንት 2-3 ጊዜ\n• የአፈር እርጥበት ይከታተሉ\n• ለብቃት የጠብታ ማጠጣት ይጠቀሙ',
        'afanOromo':
            'Kalaqaa bishaan kenuu gaarii:\n• Bishaan ganamaa kenuu (6-8 AM)\n• Bishaan gadi fagoo torban 2-3 kennuu\n• Dhagaatti qorraa monitor godhu\n• Effishansiif drip irrigation fayyadamii',
      },
      'ai_response_soil': {
        'english':
            'Soil treatment:\n1. Test soil pH (ideal: 6.0-7.0)\n2. Add organic compost\n3. Use balanced NPK fertilizer\n4. Practice crop rotation',
        'amharic':
            'የአፈር ህክምና:\n1. የአፈር pH ይሞክሩ (ጥሩ: 6.0-7.0)\n2. ኦርጋኒክ ኮምፖስት ይጨምሩ\n3. ሚዛናዊ NPK ማዳበሪያ ይጠቀሙ\n4. አዝርት መተካትን ይለማመዱ',
        'afanOromo':
            'Qoricha dhoqqee:\n1. pH dhoqqee test godhu (gaarii: 6.0-7.0)\n2. Compost organicii dabali\n3. Fertilizer NPK balansii ta\'e fayyadamii\n4. Qonna jijjiiruu raawwadhu',
      },
      'ai_response_weather': {
        'english':
            'Weather-based farming:\n• Check local forecasts regularly\n• Plant drought-resistant varieties\n• Use mulch to retain moisture\n• Adjust planting dates',
        'amharic':
            'በአየር ላይ የተመሰረተ ግብርና:\n• የአካባቢ ትንበያዎችን በየጊዜው ይፈትሹ\n• ለድርቅ የሚቋቋሙ ዝርያዎችን ይተክሉ\n• እርጥበት ለመጠበቅ ሙልች ይጠቀሙ\n• የመትከል ቀኖችን ያስገጥሙ',
        'afanOromo':
            'Qonna qilleensa irratti hundaa\'e:\n• Beeksisa naannoo yeroo yeroo ilaali\n• Gosa dargaggummaa irratti of qabuun dhiigii\n• Qorraa tursiisuf mulch fayyadamii\n• Guyyaa dhiigaa sirreessi',
      },
      'ai_response_harvest': {
        'english':
            'Maximize harvest:\n• Time harvest correctly\n• Use proper tools\n• Handle gently\n• Store in cool, dry conditions\n• Consider staggered planting',
        'amharic':
            'ምርትን ከፍ ማድረግ:\n• ምርትን በትክክለኛ ጊዜ ያግኙ\n• ተገቢውን መሣሪያ ይጠቀሙ\n• በጥንቃቄ ያስተናግዱ\n• በቀዝቃዛ እና ደረቅ ሁኔታ ያከማቹ\n• በተለያየ ጊዜ መትከልን ተመልከቱ',
        'afanOromo':
            'Qarshii maksimize godhu:\n• Qarshii yeroo sirriitti qara\'i\n• Meeshaalee sirrii fayyadamii\n• Akkaan laafinaan hojjedhu\n• Qabsiisi ho\'insa qorraafi qorraa maleessaatti\n• Dhiiga staggered ilaali',
      },
      'ai_response_general': {
        'english':
            'I can help with:\n• Weather-based planting\n• Disease diagnosis\n• Pest control\n• Market prices\n• Irrigation\n• Soil management\n\nPlease be more specific about your needs.',
        'amharic':
            'በሚከተሉት ልረዳዎት እችላለሁ:\n• በአየር ላይ የተመሰረተ መትከል\n• የነቀርሳ ምርመራ\n• ጎጆ መቆጣጠር\n• የገበያ ዋጋዎች\n• ማጠጣት\n• የአፈር አስተዳደር\n\nእባክዎ ስለ ፍላጎቶችዎ የበለጠ ዝርዝር ይሁኑ።',
        'afanOromo':
            'Waliin si gargaaru danda\'a:\n• Qonna qilleensa irratti hundaa\'e\n• Qoricha dhukkubaa\n• Toosiftuu to\'achuu\n• Gatiin gabaa\n• Bishaan kenuu\n• Dhoqqee bulchinsa\n\nMaaloo barbaachisaa keessan irratti dhihoo ta\'i.',
      },
      'chat_history': {
        'english': 'Chat History',
        'amharic': 'የውይይት ታሪክ',
        'afanOromo': 'Seenaa Haasawa',
      },
      'clear_chat': {
        'english': 'Clear Chat',
        'amharic': 'ውይይት አጽዳ',
        'afanOromo': 'Haasawa Sirreessi',
      },
      'clear_chat_confirmation': {
        'english': 'Clear all messages? This cannot be undone.',
        'amharic': 'ሁሉንም መልዕክቶች ላጽዳ? ይህ ሊመለስ አይችልም።',
        'afanOromo': 'Ergaa hunda sirreessuu? Kun deebi\'uun hin danda\'amu.',
      },
      'share_chat': {
        'english': 'Share Chat',
        'amharic': 'ውይይት አጋራ',
        'afanOromo': 'Haasawa Qoodi',
      },
      'cancel': {'english': 'Cancel', 'amharic': 'ሰርዝ', 'afanOromo': 'Dhiisi'},
      'clear': {'english': 'Clear', 'amharic': 'አጽዳ', 'afanOromo': 'Sirreessi'},
      'attachment_coming_soon': {
        'english': 'Attachment feature coming soon',
        'amharic': 'መያዣ ባህሪ በቅርብ ጊዜ ይመጣል',
        'afanOromo': 'Fayyadamaa attachment baay\'ee dhihoo kanatti dhufa',
      },
      'voice_input_coming_soon': {
        'english': 'Voice input coming soon',
        'amharic': 'የድምፅ ግብዓት በቅርብ ጊዜ ይመጣል',
        'afanOromo': 'Galchaa sagalee baay\'ee dhihoo kanatti dhufa',
      },

      // Market
      'market_insights': {
        'english': 'Market Insights',
        'amharic': 'የገበያ ግኝቶች',
        'afanOromo': 'Hubannoo Gabaa',
      },
      'market_insights_subtitle': {
        'english': 'Live agricultural prices across markets',
        'amharic': 'በሁሉም ገበያዎች ላይ የግብርና ዋጋዎች',
        'afanOromo': 'Gatiin qonna gabaa hunda keessatti',
      },
      'search_crops_markets': {
        'english': 'Search crops or markets...',
        'amharic': 'አዝርቶችን ወይም ገበያዎችን ይፈልጉ...',
        'afanOromo': 'Qonna yookiin gabaa barbaadi...',
      },
      'all_crops': {
        'english': 'All Crops',
        'amharic': 'ሁሉም አዝርቶች',
        'afanOromo': 'Qonna Hunda',
      },
      'maize': {
        'english': 'Maize',
        'amharic': 'በቆሎ',
        'afanOromo': 'Boqolloo',
      }, // CORRECTED
      'all_markets': {
        'english': 'All Markets',
        'amharic': 'ሁሉም ገበያዎች',
        'afanOromo': 'Gabaa Hunda',
      },
      'wheat': {'english': 'Wheat', 'amharic': 'ስንዴ', 'afanOromo': 'Qamadiin'},
      'teff': {'english': 'Teff', 'amharic': 'ጤፍ', 'afanOromo': 'Xaafii'},
      'barley': {'english': 'Barley', 'amharic': 'ገብስ', 'afanOromo': 'Garbuu'},
      'coffee': {'english': 'Coffee', 'amharic': 'ቡና', 'afanOromo': 'Buna'},
      'sorghum': {
        'english': 'Sorghum',
        'amharic': 'ሽሮ',
        'afanOromo': 'Shumburaa',
      },
      'chickpea': {
        'english': 'Chickpea',
        'amharic': 'ሻምባ',
        'afanOromo': 'Shambaa',
      },
      'lentil': {'english': 'Lentil', 'amharic': 'ምስር', 'afanOromo': 'Misiraa'},
      'sesame': {'english': 'Sesame', 'amharic': 'ሰሊጥ', 'afanOromo': 'Selixii'},
      'millet': {'english': 'Millet', 'amharic': 'ባግራ', 'afanOromo': 'Bagraa'},
      'rice': {'english': 'Rice', 'amharic': 'ሩዝ', 'afanOromo': 'Ruzii'},
      'price_high_to_low': {
        'english': 'Price (High to Low)',
        'amharic': 'ዋጋ (ከፍተኛ ወደ ዝቅተኛ)',
        'afanOromo': 'Gatiin (Ol irraa gadi)',
      },
      'price_low_to_high': {
        'english': 'Price (Low to High)',
        'amharic': 'ዋጋ (ዝቅተኛ ወደ ከፍተኛ)',
        'afanOromo': 'Gatiin (Gadi irraa ol)',
      },
      'name_a_to_z': {
        'english': 'Name (A-Z)',
        'amharic': 'ስም (አ-ሀ)',
        'afanOromo': 'Maqaa (A-Z)',
      },
      'name_z_to_a': {
        'english': 'Name (Z-A)',
        'amharic': 'ስም (ሀ-አ)',
        'afanOromo': 'Maqaa (Z-A)',
      },
      'recently_updated': {
        'english': 'Recently Updated',
        'amharic': 'በቅርብ የተዘመነ',
        'afanOromo': 'Dhihoo kan Jijjiiramte',
      },
      'trending_today': {
        'english': '🔥 Trending Today',
        'amharic': '🔥 ዛሬ ታዳሚ',
        'afanOromo': '🔥 Har\'a Trending',
      },
      'items': {
        'english': 'items',
        'amharic': 'ንጥሎች',
        'afanOromo': 'meeshaalee',
      },
      'addis_mercato': {
        'english': 'Addis Mercato',
        'amharic': 'አዲስ መርካቶ',
        'afanOromo': 'Mercato Finfinnee',
      },
      'shashemene_market': {
        'english': 'Shashemene Market',
        'amharic': 'ሻሸመኔ ገበያ',
        'afanOromo': 'Gabaa Shashamannee',
      },
      'bahir_dar_market': {
        'english': 'Bahir Dar Market',
        'amharic': 'ባሕር ዳር ገበያ',
        'afanOromo': 'Gabaa Bahir Daar',
      },
      'yirgacheffe_market': {
        'english': 'Yirgacheffe Market',
        'amharic': 'ይርጋጨፍ ገበያ',
        'afanOromo': 'Gabaa Yirgacheffee',
      },
      'humera_market': {
        'english': 'Humera Market',
        'amharic': 'ሑመራ ገበያ',
        'afanOromo': 'Gabaa Humera',
      },
      'gonder_market': {
        'english': 'Gonder Market',
        'amharic': 'ጎንደር ገበያ',
        'afanOromo': 'Gabaa Gondar',
      },
      'mercato': {
        'english': 'Mercato',
        'amharic': 'መርካቶ',
        'afanOromo': 'Mercato',
      },
      'trend_up': {
        'english': '↑ Increased',
        'amharic': '↑ ጨምሯል',
        'afanOromo': '↑ Dabalate',
      },
      'trend_down': {
        'english': '↓ Decreased',
        'amharic': '↓ ቀንሷል',
        'afanOromo': '↓ Hir\'ate',
      },
      'ETB/kg': {
        'english': 'ETB/kg',
        'amharic': 'ብር/ኪ.ግ',
        'afanOromo': 'ETB/kg',
      },
      'loading_market_data': {
        'english': 'Loading market data...',
        'amharic': 'የገበያ ውሂብ በመጫን ላይ...',
        'afanOromo': 'Daataa gabaa kan buufamaa...',
      },
      'just_now': {
        'english': 'Just now',
        'amharic': 'አሁን በትክክል',
        'afanOromo': 'Amma amma',
      },
      'minutes_ago': {
        'english': 'minutes ago',
        'amharic': 'ደቂቃ በፊት',
        'afanOromo': 'daqiiqaa dura',
      },
      'hours_ago': {
        'english': 'hours ago',
        'amharic': 'ሰዓት በፊት',
        'afanOromo': 'sa\'aatii dura',
      },
      'days_ago': {
        'english': 'days ago',
        'amharic': 'ቀን በፊት',
        'afanOromo': 'guyyaa dura',
      },

      // Notifications
      'notifications': {
        'english': 'Notifications',
        'amharic': 'ማስታወቂያዎች',
        'afanOromo': 'Beeksisa',
      },
      'all_notifications_marked_read': {
        'english': 'All notifications marked as read',
        'amharic': 'ሁሉም ማስታወቂያዎች እንደተነበቡ ምልክት ተደርጓል',
        'afanOromo': 'Beeksisa hundi akka dubbatamee galmeeessa',
      },
      'clear_all_notifications': {
        'english': 'Clear all notifications?',
        'amharic': 'ሁሉንም ማስታወቂያዎች አጽዳ?',
        'afanOromo': 'Beeksisa hundi sirreessuu?',
      },
      'clear_all_notifications_warning': {
        'english': 'This action cannot be undone.',
        'amharic': 'ይህ ተግባር መመለስ አይችልም።',
        'afanOromo': 'Dalagaan kun deebi\'uun hin danda\'amu.',
      },
      'mark_all_as_read': {
        'english': 'Mark all as read',
        'amharic': 'ሁሉንም እንደተነበቡ ምልክት ያድርጉ',
        'afanOromo': 'Hunda akka dubbatamee galmeeessi',
      },
      'show_unread_only': {
        'english': 'Show unread only',
        'amharic': 'ያልተነበቡትን ብቻ አሳይ',
        'afanOromo': 'Kan hin dubbatamin qofa agarsiisi',
      },
      'show_all': {
        'english': 'Show all',
        'amharic': 'ሁሉንም አሳይ',
        'afanOromo': 'Hunda agarsiisi',
      },
      'showing_unread_only': {
        'english': 'Showing unread only',
        'amharic': 'ያልተነበቡትን ብቻ እያሳየ ነው',
        'afanOromo': 'Kan hin dubbatamin qofa agarsiisaa jira',
      },
      'clear_filter': {
        'english': 'Clear filter',
        'amharic': 'ማጣሪያ አጽዳ',
        'afanOromo': 'Filter sirreessi',
      },
      'no_notifications': {
        'english': 'No Notifications',
        'amharic': 'ምንም ማስታወቂያዎች የሉም',
        'afanOromo': 'Beeksisa hin jiru',
      },
      'all_notifications_read': {
        'english': 'All notifications have been read',
        'amharic': 'ሁሉም ማስታወቂያዎች ተነብተዋል',
        'afanOromo': 'Beeksisa hundi dubbatameera',
      },
      'all_caught_up': {
        'english': 'You\'re all caught up!',
        'amharic': 'ሁሉም ነገር ተከትዎታል!',
        'afanOromo': 'Hunda waliin qabatte!',
      },
      'show_all_notifications': {
        'english': 'Show All Notifications',
        'amharic': 'ሁሉንም ማስታወቂያዎች አሳይ',
        'afanOromo': 'Beeksisa Hunda Agarsiisi',
      },
      'clear_all': {
        'english': 'Clear All',
        'amharic': 'ሁሉንም አጽዳ',
        'afanOromo': 'Hunda Sirreessi',
      },
      'yesterday': {
        'english': 'Yesterday',
        'amharic': 'ትላንት',
        'afanOromo': 'Kaleessa',
      },
      'alert': {
        'english': 'Alert',
        'amharic': 'ማስጠንቀቂያ',
        'afanOromo': 'Daqiiqaa',
      },
      'reminder': {
        'english': 'Reminder',
        'amharic': 'አስታዋሽ',
        'afanOromo': 'Yaadachiisaa',
      },
      'info': {'english': 'Info', 'amharic': 'መረጃ', 'afanOromo': 'Odeeffannoo'},
      'success': {
        'english': 'Success',
        'amharic': 'ስኬት',
        'afanOromo': 'Milkaa\'ina',
      },
      'warning': {
        'english': 'Warning',
        'amharic': 'ማስጠንቀቂያ',
        'afanOromo': 'Daqiiqaa',
      },
      'update': {
        'english': 'Update',
        'amharic': 'ማዘመኛ',
        'afanOromo': 'Haala jijjiirama',
      },
      'disease_detected_title': {
        'english': 'Disease Detected',
        'amharic': 'ነቀርሳ ተገኝቷል',
        'afanOromo': 'Dhukkuba Adda Baha\'e',
      },
      'weather_alert_title': {
        'english': 'Weather Alert',
        'amharic': 'የአየር ማስጠንቀቂያ',
        'afanOromo': 'Daqiiqaa Qilleensa',
      },
      'price_update_title': {
        'english': 'Price Update',
        'amharic': 'የዋጋ ማዘመኛ',
        'afanOromo': 'Haala Gatiin Jijjiirama',
      },
      'irrigation_reminder_title': {
        'english': 'Irrigation Reminder',
        'amharic': 'የማጠጣት አስታዋሽ',
        'afanOromo': 'Yaadachiisaa Bishaan Kenuu',
      },
      'market_trend_title': {
        'english': 'Market Trend',
        'amharic': 'የገበያ አዝማሚያ',
        'afanOromo': 'Gabatee Gabaa',
      },
      'harvest_time_title': {
        'english': 'Harvest Time',
        'amharic': 'የምርት ጊዜ',
        'afanOromo': 'Yeroo Qarshii',
      },
      'crop_rotation_title': {
        'english': 'Crop Rotation',
        'amharic': 'አዝርት መተካት',
        'afanOromo': 'Qonna Jijjiiruu',
      },
      'fertilizer_schedule_title': {
        'english': 'Fertilizer Schedule',
        'amharic': 'የማዳበሪያ መርሐ-ግብር',
        'afanOromo': 'Kalaqaa Fertilizer',
      },
      'pest_warning_title': {
        'english': 'Pest Warning',
        'amharic': 'የጎጆ ማስጠንቀቂያ',
        'afanOromo': 'Daqiiqaa Toosiftuu',
      },
      'soil_test_ready_title': {
        'english': 'Soil Test Ready',
        'amharic': 'የአፈር ፈተና ዝግጁ ነው',
        'afanOromo': 'Qorannoo Dhoqqee Qophaa\'e',
      },
      'disease_detected_message': {
        'english':
            'Maize leaf blight detected in your field. Take immediate action.',
        'amharic': 'በእርሻዎ ውስጥ የበቆሎ ቅጠል ችግር ተገኝቷል። ፈጣን እርምጃ ይውሰዱ።', // corrected
        'afanOromo':
            'Boqolloo keessan keessatti dhukkuba baalaa adda baha. Hojii dafan taasisi.', // corrected
      },
      'weather_alert_message': {
        'english':
            'Heavy rain expected tomorrow. Prepare your drainage systems.',
        'amharic': 'ነገ ከባድ ዝናብ ይጠበቃል። የውኃ መፍሰሻ ስርዓቶችዎን ያዘጋጁ።',
        'afanOromo':
            'Boruu roobni guddaa eegama. Siistemi bishaan baasuu keessan qopheessaa.',
      },
      'price_update_message': {
        'english': 'Wheat prices have increased by 15% in your local market.',
        'amharic': 'በአካባቢዎ ገበያ የስንዴ ዋጋ 15% ጨምሯል።',
        'afanOromo':
            'Gatiin qamadii gabaa naannoo keessan keessatti 15% dabalate.',
      },
      'irrigation_reminder_message': {
        'english': 'Time to irrigate your maize field. Soil moisture is low.',
        'amharic':
            'የበቆሎ እርሻዎን ለማጠጣት ጊዜው አድርሷል። የአፈር እርጥበት ዝቅተኛ ነው።', // corrected
        'afanOromo':
            'Yeroo boqolloo keessan bishaan kennuuf. Qorraa dhoqqee xiqqaa dha.', // corrected
      },
      'market_trend_message': {
        'english': 'Teff demand is rising. Consider planting more this season.',
        'amharic': 'የጤፍ ፍላጎት እየጨመረ ነው። በዚህ ወቅት ተጨማሪ መትከልን አስቡ።',
        'afanOromo':
            'Fe\'iinsa xaafii ol ka\'aa jira. Yeroo kana dhiigaa baay\'ee yaali.',
      },
      'harvest_time_message': {
        'english':
            'Your barley is ready for harvest. Best time is early morning.',
        'amharic': 'የእርስዎ ገብስ ለምርት ዝግጁ ነው። ምርጡ ጊዜ ጠዋት ማለዳ ነው።',
        'afanOromo':
            'Garbuu keessan qarshiif qophaa\'e. Yeroo gaarii ganama olaanaa.',
      },
      'crop_rotation_message': {
        'english':
            'It\'s time to rotate your crops to maintain soil fertility.',
        'amharic': 'የአፈር ሃይለኛነትን ለመጠበቅ አዝርቶችዎን ለማሽከርከር ጊዜው አድርሷል።',
        'afanOromo':
            'Yeroo qonna keessan jijjiiruuf. Humna dhoqqee tursiisuuf.',
      },
      'fertilizer_schedule_message': {
        'english': 'Apply NPK fertilizer to your coffee plants this week.',
        'amharic': 'በዚህ ሳምንት ለቡና ተክሎችዎ NPK ማዳበሪያ ይተግብሩ።',
        'afanOromo':
            'Torban kana buna qonna keessan irratti fertilizer NPK kennaa.',
      },
      'pest_warning_message': {
        'english': 'Locust swarm detected in neighboring region. Stay alert.',
        'amharic': 'በማጎሪያ ክልል የአንበጣ ክፍል ተገኝቷል። በማስጠንቀቂያ ላይ ይቆዩ።',
        'afanOromo':
            'Naannoo waliin jiraniitti gareen saree adda baha. Daqiiqaa jiraadhu.',
      },
      'soil_test_ready_message': {
        'english':
            'Your soil test results are ready. pH level needs adjustment.',
        'amharic': 'የአፈር ፈተና ውጤቶችዎ ዝግጁ ናቸው። የpH መጠን ማስተካከል ያስፈልገዋል።',
        'afanOromo':
            'Bu\'aa qorannoo dhoqqee keessan qophaa\'e. Sadarkaa pH sirreeffama barbaacha.',
      },
      'notification_message_default': {
        'english': 'New notification',
        'amharic': 'አዲስ ማስታወቂያ',
        'afanOromo': 'Beeksisa haaraa',
      },

      // Profile
      'profile': {
        'english': 'Profile',
        'amharic': 'መገለጫ',
        'afanOromo': 'Seenaa',
      },
      'edit_profile': {
        'english': 'Edit Profile',
        'amharic': 'መገለጫ አርትዕ',
        'afanOromo': 'Seenaa Sirreessi',
      },
      'verified_farmer': {
        'english': 'Verified Farmer',
        'amharic': 'የተረጋገጠ ገበሬ',
        'afanOromo': 'Qonna Mirkanaa\'e',
      },
      'farmer': {'english': 'Farmer', 'amharic': 'ገበሬ', 'afanOromo': 'Qonna'},
      'detections': {
        'english': 'Detections',
        'amharic': 'የተገኙ ነቀርሳዎች',
        'afanOromo': 'Adda Baasawwan',
      },
      'questions': {
        'english': 'Questions',
        'amharic': 'ጥያቄዎች',
        'afanOromo': 'Gaaffilee',
      },
      'accuracy': {
        'english': 'Accuracy',
        'amharic': 'ትክክለኛነት',
        'afanOromo': 'Sirna',
      },
      'profile_information': {
        'english': 'Profile Information',
        'amharic': 'የመገለጫ መረጃ',
        'afanOromo': 'Odeeffannoo Seenaa',
      },
      'not_set': {
        'english': 'Not set',
        'amharic': 'አልተጠቀሰም',
        'afanOromo': 'Kan hin sirreessin',
      },
      'member_since': {
        'english': 'Member Since',
        'amharic': 'ከዚህ ጊዜ ወዲህ አባል',
        'afanOromo': 'Miseensa Eegaluu',
      },
      'favorite_crops': {
        'english': 'Favorite Crops',
        'amharic': 'የሚወዱት አዝርቶች',
        'afanOromo': 'Qonna Jaallatamoo',
      },
      'no_favorite_crops': {
        'english': 'No favorite crops added',
        'amharic': 'ምንም የሚወዱት አዝርት አልተጨመረም',
        'afanOromo': 'Qonna jaallatamoo hin dabalamne',
      },
      'privacy_security': {
        'english': 'Privacy & Security',
        'amharic': 'ግላዊነት እና ደህንነት',
        'afanOromo': 'Dhugaatii fi Safetii',
      },
      'logout_confirmation': {
        'english': 'Are you sure you want to logout?',
        'amharic': 'መውጣትዎን እርግጠኛ ነዎት?',
        'afanOromo': 'Ani ba\'uu keessan mirkanaa\'aa?',
      },
      'save_changes': {
        'english': 'Save Changes',
        'amharic': 'ለውጦችን አስቀምጥ',
        'afanOromo': 'Jijjiirama Qabachiisi',
      },
      'logout': {'english': 'Logout', 'amharic': 'ውጣ', 'afanOromo': 'Ba\'i'},

      // Weather
      '7_day_forecast': {
        'english': '7-Day Forecast',
        'amharic': '7 ቀን የአየር ትንበያ',
        'afanOromo': 'Fakkii Guyyaa 7',
      },
      'plan_farming_activities': {
        'english': 'Plan your farming activities',
        'amharic': 'የግብርና እንቅስቃሴዎችዎን ያቅዱ',
        'afanOromo': 'Hojiwwan qonna keessan qophaa\'i',
      },
      'farm_weather_details': {
        'english': 'Farm Weather Details',
        'amharic': 'የግብርና አየር ዝርዝሮች',
        'afanOromo': 'Qajeelfama Qilleensa Qonna',
      },
      'essential_farming_info': {
        'english': 'Essential information for farming',
        'amharic': 'ለግብርና አስፈላጊ መረጃ',
        'afanOromo': 'Odeeffannoo barbaachisaa qonnaf',
      },
      'humidity': {
        'english': 'Humidity',
        'amharic': 'እርጥበት',
        'afanOromo': 'Qorraa',
      },
      'wind': {'english': 'Wind', 'amharic': 'ንፋስ', 'afanOromo': 'Qilleensa'},
      'pressure': {
        'english': 'Pressure',
        'amharic': 'ግፊት',
        'afanOromo': 'Dhiibbaa',
      },
      'rainfall': {
        'english': 'Rainfall',
        'amharic': 'ዝናብ',
        'afanOromo': 'Rooba',
      },
      'chance_tomorrow': {
        'english': 'Chance tomorrow',
        'amharic': 'ነገ የሚዘነጋ',
        'afanOromo': 'Dandeettii Boruu',
      },
      'growing_degree': {
        'english': 'Growing Degree',
        'amharic': 'የእድገት ዲግሪ',
        'afanOromo': 'Sadarkaa Guddina',
      },
      'accumulated_heat': {
        'english': 'Accumulated heat',
        'amharic': 'የተሰበሰበ ሙቀት',
        'afanOromo': 'Ho\'a walitti qabate',
      },
      'wind_speed': {
        'english': 'Wind Speed',
        'amharic': 'የንፋስ ፍጥነት',
        'afanOromo': 'Saffisa Qilleensa',
      },
      'safe_for_spraying': {
        'english': 'Safe for spraying',
        'amharic': 'ለስፕሬይ ደህንነቱ የተጠበቀ',
        'afanOromo': 'Dorgommii ta\'ee, naannawaa sirrii ta\'e',
      },
      'sunlight_hours': {
        'english': 'Sunlight Hours',
        'amharic': 'የፀሐይ ብርሃን ሰዓታት',
        'afanOromo': 'Sa\'aatii Ifaa Aduu',
      },
      'today_duration': {
        'english': 'Today\'s duration',
        'amharic': 'የዛሬ ቆይታ',
        'afanOromo': 'Yeroo Har\'aa',
      },
      'farming_alert': {
        'english': 'Farming Alert',
        'amharic': 'የግብርና ማስጠንቀቂያ',
        'afanOromo': 'Daqiiqaa Qonna',
      },
      'important': {
        'english': 'Important',
        'amharic': 'አስፈላጊ',
        'afanOromo': 'Barbaachisaa',
      },
      'optimal_planting_window': {
        'english':
            'Optimal planting window: Next 3 days have ideal conditions.',
        'amharic': 'ምርጥ የመትከል ዝግጅት: ቀጣዩ 3 ቀናት ተስማሚ ሁኔታዎች አሏቸው።',
        'afanOromo':
            'Daandii dhiigaa gaarii: Guyyaa 3 itti aanu haala gaarii qaba.',
      },
      'select_location': {
        'english': 'Select Location',
        'amharic': 'አካባቢ ይምረጡ',
        'afanOromo': 'Bakka Filadhu',
      },
      'choose_farming_region': {
        'english': 'Choose your farming region',
        'amharic': 'የግብርና ክልልዎን ይምረጡ',
        'afanOromo': 'Naannoo qonna keessan filadhu',
      },
      'detect_my_location': {
        'english': 'Detect My Location',
        'amharic': 'አካባቤን ይፈልጉ',
        'afanOromo': 'Bakka Koo Barbaadi',
      },
      'addis_ababa': {
        'english': 'Addis Ababa',
        'amharic': 'አዲስ አበባ',
        'afanOromo': 'Finfinnee',
      },
      'oromia': {
        'english': 'Oromia',
        'amharic': 'ኦሮሚያ',
        'afanOromo': 'Oromiyaa',
      },
      'amhara': {'english': 'Amhara', 'amharic': 'አማራ', 'afanOromo': 'Amarra'},
      'tigray': {
        'english': 'Tigray',
        'amharic': 'ትግራይ',
        'afanOromo': 'Tigraay',
      },
      'snnpr': {'english': 'SNNPR', 'amharic': 'ደቡብ', 'afanOromo': 'SNNPR'},
      'sunny': {'english': 'Sunny', 'amharic': 'ፀሃያም', 'afanOromo': 'Ifa Aduu'},
      'partly_cloudy': {
        'english': 'Partly Cloudy',
        'amharic': 'ከፊል ደበቃማ',
        'afanOromo': 'Garii Duumessa',
      },
      'rainy': {'english': 'Rainy', 'amharic': 'ዝናባማ', 'afanOromo': 'Rooba'},
      'mostly_sunny': {
        'english': 'Mostly Sunny',
        'amharic': 'በከፊል ፀሃያም',
        'afanOromo': 'Irra hedduu Ifa Aduu',
      },
      'light_rain': {
        'english': 'Light Rain',
        'amharic': 'ቀላል ዝናብ',
        'afanOromo': 'Rooba Salphaa',
      },
      'storm': {
        'english': 'Storm',
        'amharic': 'ዝናብ ነፋስ',
        'afanOromo': 'Boba\'a',
      },
      'foggy': {'english': 'Foggy', 'amharic': 'ጭጋግ', 'afanOromo': 'Duumeessa'},
      'todays_weather_description': {
        'english': "Today's Weather Guide",
        'amharic': "የዛሬ የአየር ሁኔታ መመሪያ",
        'afanOromo': "Qajeelfama haala qilleensa har'aa",
      },
      'farmers_guide_today': {
        'english': "Plain language guide for farmers",
        'amharic': "ለአርሶ አደሮች ቀላል መመሪያ",
        'afanOromo': "Qajeelfama saala qotee bulaa",
      },
      'weather_summary': {
        'english': "Weather Summary",
        'amharic': "የአየር ሁኔታ ማጠቃለያ",
        'afanOromo': "Xumura haala qilleensa",
      },
      'perfect_farming_day': {
        'english': "Perfect Day for Farming Activities",
        'amharic': "ለግብርና እንቅስቃሴዎች ፍጹም ቀን",
        'afanOromo': "Guyyaa gaarii hojii qonnaa",
      },
      'fetching_weather': {
        'english': 'Fetching weather data...',
        'amharic': 'የአየር ሁኔታ መረጃ በማምጣት ላይ...',
        'afanOromo': 'Odeeffannoo haala qilleensaa fudhachaa...',
      },
      'location_services_disabled': {
        'english': 'Location services are disabled',
        'amharic': 'የአካባቢ አገልግሎቶች ጠፍተዋል',
        'afanOromo': 'Tajaajilli iddoo akka hin hojjanne godhameera',
      },
      'location_permission_denied': {
        'english': 'Location permission denied',
        'amharic': 'የአካባቢ ፈቃድ አልተሰጠም',
        'afanOromo': 'Hayyama iddoo hin kennamne',
      },
      'location_permission_permanent': {
        'english': 'Location permission permanently denied',
        'amharic': 'የአካባቢ ፈቃድ በቋሚነት አልተሰጠም',
        'afanOromo': 'Hayyamni iddoo adda durummaan hin kennamne',
      },
      'location_error': {
        'english': 'Unable to get your location',
        'amharic': 'የእርስዎን አካባቢ ማግኘት አልተቻለም',
        'afanOromo': 'Iddoo kee argachuu hin dandeenye',
      },
      'weather_fetch_error': {
        'english': 'Unable to fetch weather data',
        'amharic': 'የአየር ሁኔታ መረጃ ማምጣት አልተቻለም',
        'afanOromo': 'Odeeffannoo haala qilleensaa fudhachuu hin dandeenye',
      },
      'unknown_error': {
        'english': 'An unknown error occurred',
        'amharic': 'ያልታወቀ ስህተት ተከስቷል',
        'afanOromo': 'Dogoggora hin beekkamne ummameera',
      },
      'please_try_again': {
        'english': 'Please try again',
        'amharic': 'እባክዎ እንደገና ይሞክሩ',
        'afanOromo': 'Maaloo irra deebii yaali',
      },
      'retry': {
        'english': 'Retry',
        'amharic': 'እንደገና ሞክር',
        'afanOromo': 'Irra deebii yaali',
      },
      'open_settings': {
        'english': 'Open Settings',
        'amharic': 'ሴቲንግስ ክፈት',
        'afanOromo': 'Sajoo banii',
      },
      'unknown_location': {
        'english': 'Unknown Location',
        'amharic': 'ያልታወቀ አካባቢ',
        'afanOromo': 'Iddoo hin beekkamne',
      },
      'add_location': {
        'english': 'Add Location',
        'amharic': 'አካባቢ ጨምር',
        'afanOromo': 'Iddoo dabali',
      },
      'hot_day': {
        'english': 'Hot Day - Take Precautions',
        'amharic': 'ሞቃታማ ቀን - ጥንቃቄ ያድርጉ',
        'afanOromo': 'Guyyaa hoʼaa - Of eeggannaa godhaa',
      },
      'rainy_day': {
        'english': 'Rainy Day - Plan Indoor Activities',
        'amharic': 'ዝናባማ ቀን - የቤት ውስጥ እንቅስቃሴዎችን ያቅዱ',
        'afanOromo': 'Guyyaa roobaa - Sochii keessaa karoorfadhaa',
      },
      'delay_planting_advice': {
        'english': 'Delay planting until temperatures cool down',
        'amharic': 'ሙቀቱ እስኪቀንስ ድረስ መትከልን ዘግይቱ',
        'afanOromo': 'Hanga hoʼi qabanaatti facaafuu tursiisaa',
      },
      'reduce_watering_advice': {
        'english': 'Reduce watering due to high humidity',
        'amharic': 'ከፍተኛ እርጥበት ስላለ ውሃ ማጠጣትን ይቀንሱ',
        'afanOromo': 'Jiidhinni olʼaanaa waan jiruuf bishaan obaasuu hirʼisaa',
      },
      'delay_harvest_advice': {
        'english': 'Delay harvest until after rain',
        'amharic': 'ዝናብ እስኪያልፍ ድረስ መከርን ዘግይቱ',
        'afanOromo': 'Hanga bokkaan boodaatti haama tursiisaa',
      },
      'heat_warning': {
        'english': 'Extreme heat expected. Protect young plants.',
        'amharic': 'ከፍተኛ ሙቀት ይጠበቃል። ወጣት ተክሎችን ይጠብቁ።',
        'afanOromo': 'Hoʼi baayʼee eegama. Biqiltuu xixiqqoo eegaa.',
      },
      'wind_warning': {
        'english': 'Strong winds expected. Secure structures.',
        'amharic': 'ኃይለኛ ንፋስ ይጠበቃል። መዋቅሮችን ያጠናክሩ።',
        'afanOromo': 'Bubbeen cimaa eegama. Ijaarsa jabeessaa.',
      },
      'storm_warning': {
        'english': 'Storm approaching. Take cover and protect livestock.',
        'amharic': 'ማዕበል እየተቃረበ ነው። ተጠለሉ እና እንስሳትን ይጠብቁ።',
        'afanOromo': 'Bubbeen dhihaachaa jira. Eegamaa fi horii eegaa.',
      },
      'not_safe_for_spraying': {
        'english': 'Not safe for spraying',
        'amharic': 'ለመርጨት ደህንነቱ ያልተጠበቀ',
        'afanOromo': 'Foofaa bishaan feesisuuf nageenya hin qabu',
      },
      'safe_for_spraying': {
        'english': 'Safe for spraying',
        'amharic': 'ለመርጨት ደህንነቱ የተጠበቀ',
        'afanOromo': 'Foofaa bishaan feesisuuf nageenya qaba',
      },
      'soil_moisture_high': {
        'english': 'Soil moisture is high',
        'amharic': 'የአፈር እርጥበት ከፍተኛ ነው',
        'afanOromo': 'Jiidhinni lafa olʼaanaa dha',
      },
      'soil_moisture_low': {
        'english': 'Soil moisture is low',
        'amharic': 'የአፈር እርᥦበት ዝቅተኛ ነው',
        'afanOromo': 'Jiidhinni lafa gadi aanaa dha',
      },
      'ai_weather_advice': {
        'english': 'AI Weather Advice',
        'amharic': 'አይ የአየር ምክር',
        'afanOromo': 'Gorsa Qilleensa AI',
      },
      'expert_badge': {
        'english': 'Verified Agricultural Expert',
        'amharic': 'የተረጋገጠ የግብርና ባለሙያ',
        'afanOromo': 'Ogeessa Qonnaa Mirkanaa’e',
      },
      'community': {
        'english': 'Community',
        'amharic': 'ማህበረሰብ',
        'afanOromo': 'Hawaasummaa',
      },
      'create_post': {
        'english': 'Create Post',
        'amharic': 'ልጥፍ ፍጠር',
        'afanOromo': 'Maxxansa Uumi',
      },
      'delete_post': {
        'english': 'Delete Post',
        'amharic': 'ልጥፍ ሰርዝ',
        'afanOromo': 'Maxxansa Haqu',
      },
      'delete_post_confirm': {
        'english': 'Are you sure you want to delete this post?',
        'amharic': 'ይህን ልጥፍ መሰረዝ እንደሚፈልጉ እርግጠኛ ነዎት?',
        'afanOromo': 'Maxxansa kana haquu akka barbaaddu mirkaneeffatte?',
      },
      'edit': {'english': 'Edit', 'amharic': 'አርትዕ', 'afanOromo': 'Gulaali'},
      'delete': {'english': 'Delete', 'amharic': 'ሰርዝ', 'afanOromo': 'Haqi'},
      'report': {
        'english': 'Report',
        'amharic': 'ሪፖርት አድርግ',
        'afanOromo': 'Gabaasi',
      },
      'report_post': {
        'english': 'Report Post',
        'amharic': 'ልጥፍ ሪፖርት አድርግ',
        'afanOromo': 'Maxxansa Gabaasi',
      },
      'reason_for_reporting': {
        'english': 'Reason for reporting',
        'amharic': 'ሪፖርት ለማድረግ ምክንያት',
        'afanOromo': 'Sababa gabaasaa',
      },
      'cancel': {'english': 'Cancel', 'amharic': 'ሰርዝ', 'afanOromo': 'Haqi'},
      'retry': {
        'english': 'Retry',
        'amharic': 'እንደገና ሞክር',
        'afanOromo': 'Irra deebi\'i',
      },
      'offline_mode_cached': {
        'english': 'Offline mode – showing cached posts',
        'amharic': 'ከመስመር ውጭ ሁነታ – የተቀመጡ ልጥፎች እየታዩ ነው',
        'afanOromo': 'Haala offline – maxxansotaa kuusame agarsiisaa jira',
      },
      'using_cached_posts': {
        'english':
            'Using cached posts. Connect to internet for latest updates.',
        'amharic': 'የተቀመጡ ልጥፎች በመጠቀም ላይ። አዳዲስ መረጃዎችን ለማግኘት ከኢንተርኔት ጋር ይገናኙ።',
        'afanOromo':
            'Maxxansotaa kuusame fayyadamaa jira. Odeeffannoo haaraa argachuuf interneedii wal qabsiisi.',
      },
      'post_deleted': {
        'english': 'Post deleted',
        'amharic': 'ልጥፍ ተሰርዟል',
        'afanOromo': 'Maxxansi haqame',
      },
      'post_reported': {
        'english': 'Post reported. Thank you.',
        'amharic': 'ልጥፍ ሪፖርት ተደርጓል። እናመሰግናለን።',
        'afanOromo': 'Maxxansi gabaasame. Galatoomi.',
      },
      'failed_to_update_like': {
        'english': 'Failed to update like',
        'amharic': 'ላይክ ማዘመን አልተቻለም',
        'afanOromo': 'Like yomaasaamuu hin dandeenye',
      },
      'unable_to_load_posts': {
        'english':
            'Unable to load posts. Please check your internet connection.',
        'amharic': 'ልጥፎችን መጫን አልተቻለም። እባክዎ የበይነመረብ ግንኙነትዎን ያረጋግጡ።',
        'afanOromo':
            'Maxxansotaa fe’achuun hin danda’amne. Maaloo wal qabsiisa interneedii keessan mirkaneeffadhaa.',
      },
      'not_authenticated': {
        'english': 'Not authenticated. Please log in again.',
        'amharic': 'አልተረጋገጠም። እባክዎ እንደገና ይግቡ።',
        'afanOromo': 'Mirkanaa’aa hin taane. Maaloo irra deebi’ee galmaa’aa.',
      },
      'error': {
        'english': 'Error',
        'amharic': 'ስህተት',
        'afanOromo': 'Dogoggora',
      },
      'days_ago': {
        'english': 'days ago',
        'amharic': 'ቀናት በፊት',
        'afanOromo': 'guyyoota dura',
      },
      'yesterday': {
        'english': 'Yesterday',
        'amharic': 'ትናንት',
        'afanOromo': 'Kaleessa',
      },
      'comments': {
        'english': 'Comments',
        'amharic': 'አስተያየቶች',
        'afanOromo': 'Yaadannoolee',
      },
      'not_authenticated': {
        'english': 'Not authenticated. Please log in again.',
        'amharic': 'አልተረጋገጠም። እባክዎ እንደገና ይግቡ።',
        'afanOromo': 'Mirkanaa’aa hin taane. Maaloo irra deebi’ee galmaa’aa.',
      },
      'unable_to_load_comments': {
        'english':
            'Unable to load comments. Please check your internet connection.',
        'amharic': 'አስተያየቶችን መጫን አልተቻለም። እባክዎ የበይነመረብ ግንኙነትዎን ያረጋግጡ።',
        'afanOromo':
            'Yaadannoo fe’achuun hin danda’amne. Maaloo wal qabsiisa interneedii keessan mirkaneeffadhaa.',
      },
      'using_cached_comments': {
        'english':
            'Using cached comments. Connect to internet for latest updates.',
        'amharic': 'የተቀመጡ አስተያየቶች በመጠቀም ላይ። አዳዲስ ለማግኘት ከኢንተርኔት ጋር ይገናኙ።',
        'afanOromo':
            'Yaadannoo kuusame fayyadamaa jira. Odeeffannoo haaraa argachuuf interneedii wal qabsiisi.',
      },
      'comment_empty': {
        'english': 'Comment cannot be empty',
        'amharic': 'አስተያየት ባዶ መሆን አይችልም',
        'afanOromo': 'Yaadannoon duwwaa ta’uu hin danda’u',
      },
      'comment_too_long': {
        'english': 'Comment must be 300 characters or less',
        'amharic': 'አስተያየት ከ300 ቁምፊ መብለጥ የለበትም',
        'afanOromo': 'Yaadannoon qubeelota 300 ykn gadi ta’uu qaba',
      },
      'write_a_comment': {
        'english': 'Write a comment...',
        'amharic': 'አስተያየት ይጻፉ...',
        'afanOromo': 'Yaadannoo barreessi...',
      },
      'edit_comment': {
        'english': 'Edit Comment',
        'amharic': 'አስተያየት አርትዕ',
        'afanOromo': 'Yaadannoo Gulaali',
      },
      'edit_your_comment': {
        'english': 'Edit your comment',
        'amharic': 'አስተያየትዎን ያርትዑ',
        'afanOromo': 'Yaadannoo keessan gulaalaa',
      },
      'save': {'english': 'Save', 'amharic': 'አስቀምጥ', 'afanOromo': 'Olkaayi'},
      'comment_updated': {
        'english': 'Comment updated',
        'amharic': 'አስተያየት ተሻሽሏል',
        'afanOromo': 'Yaadannon haaromfame',
      },
      'delete_comment': {
        'english': 'Delete Comment',
        'amharic': 'አስተያየት ሰርዝ',
        'afanOromo': 'Yaadannoo Haqu',
      },
      'delete_comment_confirm': {
        'english': 'Are you sure?',
        'amharic': 'እርግጠኛ ነዎት?',
        'afanOromo': 'Mirkaneeffatte?',
      },
      'comment_deleted': {
        'english': 'Comment deleted',
        'amharic': 'አስተያየት ተሰርዟል',
        'afanOromo': 'Yaadannon haqame',
      },
      'no_comments_yet': {
        'english': 'No comments yet. Be the first!',
        'amharic': 'እስካሁን አስተያየት የለም። የመጀመሪያ ይሁኑ!',
        'afanOromo': 'Yaadannoon amma miti. Isuma jalqabaa ta’aa!',
      },
      'offline_mode_cached_comments': {
        'english': 'Offline mode – showing cached comments',
        'amharic': 'ከመስመር ውጭ ሁነታ – የተቀመጡ አስተያየቶች እየታዩ ነው',
        'afanOromo': 'Haala offline – yaadannoo kuusame agarsiisaa jira',
      },
      'no_internet_connection': {
        'english': 'No internet connection. Please try again later.',
        'amharic': 'የበይነመረብ ግንኙነት የለም። እባክዎ ቆይተው እንደገና ይሞክሩ።',
        'afanOromo':
            'Wal qabsiisi interneedii hin jiru. Maaloo booda irra deebi’aa.',
      },
      'error': {
        'english': 'Error',
        'amharic': 'ስህተት',
        'afanOromo': 'Dogoggora',
      },
      'retry': {
        'english': 'Retry',
        'amharic': 'እንደገና ሞክር',
        'afanOromo': 'Irra deebi\'i',
      },
      'cancel': {'english': 'Cancel', 'amharic': 'ሰርዝ', 'afanOromo': 'Haqi'},
      'delete': {'english': 'Delete', 'amharic': 'ሰርዝ', 'afanOromo': 'Haqi'},
      'edit': {'english': 'Edit', 'amharic': 'አርትዕ', 'afanOromo': 'Gulaali'},
      'hours_ago': {
        'english': 'hours ago',
        'amharic': 'ሰዓታት በፊት',
        'afanOromo': 'sa\'aatii dura',
      },
      'minutes_ago': {
        'english': 'minutes ago',
        'amharic': 'ደቂቃዎች በፊት',
        'afanOromo': 'daqiiqaa dura',
      },
      'just_now': {
        'english': 'Just now',
        'amharic': 'አሁን',
        'afanOromo': 'Yeroma ammaa',
      },
      'admin_badge': {
        'english': 'Admin',
        'amharic': 'አስተዳዳሪ',
        'afanOromo': 'Admeenistireetarii',
      },
      'expert_badge': {
        'english': 'Verified Agricultural Expert',
        'amharic': 'የተረጋገጠ የግብርና ባለሙያ',
        'afanOromo': 'Ogeessa Qonnaa Mirkanaa’e',
      },
      'new_chat': {
        'english': 'New Chat',
        'amharic': 'አዲስ ውይይት',
        'afanOromo': 'Mariin Haaraa',
      },
      // In your language provider (JSON or Dart map)
      'expert_badge': {
        'english': 'Verified Agricultural Expert',
        'amharic': 'የተረጋገጠ የግብርና ባለሙያ',
        'afanOromo': 'Ogeessa Qonnaa Mirkanaa’e',
      },
      'confidence': {
        'english': 'confidence',
        'amharic': 'እምነት',
        'afanOromo': 'amantaa',
      },
      'high_temp_advice': {
        'english':
            'High temperature today. Water crops in the evening and provide shade for sensitive plants.',
        'amharic': 'ዛሬ ከፍተኛ ሙቀት። ሰብሎችን ማታ ያጠጡ እና ለስላሳ ተክሎች ጥላ ይስጡ።',
        'afanOromo':
            'Harʼa hoʼi olʼaanaa. Midhaan galgala obaasaa fi biqiltuu laafaniif gaaddisa kennaa.',
      },
      'low_temp_advice': {
        'english':
            'Cold weather expected. Protect sensitive crops with covers.',
        'amharic': 'ቀዝቃዛ የአየር ሁኔታ ይጠበቃል። ስሱ ሰብሎችን በሽፋን ይከላከሉ።',
        'afanOromo':
            'Haalli qilleensaa qabbanaaʼaa eegama. Midhaan laafaniin haguuggii eegaa.',
      },
      'rain_advice': {
        'english':
            'Rain expected. Good for planting, avoid spraying pesticides.',
        'amharic': 'ዝናብ ይጠበቃል። ለመትከል ጥሩ ነው፣ ፀረ ተባይ መርጨትን ያስወግዱ።',
        'afanOromo':
            'Bokkaan eegama. Facaafuuf gaarii, feesisa farra-alfaawwii ittisaa.',
      },
      'high_humidity_advice': {
        'english': 'High humidity today. Watch for fungal diseases.',
        'amharic': 'ዛሬ ከፍተኛ እርጥበት። ለፈንገስ በሽታዎች ይጠንቀቁ።',
        'afanOromo': 'Harʼa jiidhinni olʼaanaa. Dhukkuba fangasii eeggadhaa.',
      },
      'skip': {'english': 'Skip', 'amharic': 'ዝለል', 'afanOromo': 'Darbi'},
      'next': {'english': 'Next', 'amharic': 'ቀጣይ', 'afanOromo': 'Itti aanee'},
      'get_started': {
        'english': 'Get Started',
        'amharic': 'ጀምር',
        'afanOromo': 'Jalqabi',
      },
      'welcome_to_farmer_assistant': {
        'english': 'Welcome to DA Mobile!',
        'amharic': 'እንኳን ወደ DA ሞባይል በደህና መጡ!',
        'afanOromo': 'Baga nagaa dhufte!',
      },
      'welcome_description': {
        'english':
            'Your smart farming companion that helps you make better decisions with real-time data and AI assistance.',
        'amharic':
            'በእውነተኛ ጊዜ መረጃ እና አርቲፊሻል ኢንተሊጀንስ አጋዥነት የተሻሉ ውሳኔዎችን እንዲወስኑ የሚረዳዎ የእርስዎ ብልህ የግብርና ጓደኛ።',
        'afanOromo':
            'Hiriyyaa qonnaa kee kan odeeffannoo yeroo dhugaa fi gargaarsa AI fayyadamuun murtoo gaarii akka gootu si gargaaru.',
      },
      'smart_weather_forecasts': {
        'english': 'Smart Weather Forecasts',
        'amharic': 'ብልህ የአየር ሁኔታ ትንበያ',
        'afanOromo': 'Raajiwwan Haala Qilleensaa',
      },
      'weather_description': {
        'english':
            'Get accurate, location-based weather forecasts to plan your farming activities effectively.',
        'amharic':
            'የእርስዎን የግብርና እንቅስቃሴዎች በብቃት ለማቀድ ትክክለኛ በአካባቢ ላይ የተመሰረተ የአየር ሁኔታ ትንበያ ያግኙ።',
        'afanOromo':
            'Hojiilee qonnaa kee sirriitti karoorfachuuf raajiwwan haala qilleensaa iddoo kee irratti hundaaʼan sirrii taʼan argadhu.',
      },
      'disease_detection': {
        'english': 'Disease Detection',
        'amharic': 'በሽታን መለየት',
        'afanOromo': 'Hubannoo Dhukkubaa',
      },
      'disease_description': {
        'english':
            'Take a photo of your crops and our AI will instantly detect diseases and suggest treatments.',
        'amharic':
            'የሰብልዎን ፎቶ ያንሱ እና አርቲፊሻል ኢንተሊጀንስ ወዲያውኑ በሽታዎችን ይለያል እና ህክምናዎችን ይጠቁማል።',
        'afanOromo':
            'Fakkii midhaan keetii kaasiifi AI keenya dhukkuba yerootti argatee fala dhimma kemma.',
      },
      'market_prices': {
        'english': 'Market Prices',
        'amharic': 'የገበያ ዋጋዎች',
        'afanOromo': 'Gatiwwan Gabaa',
      },
      'market_description': {
        'english':
            'Stay updated with current market prices for crops in different regions to get the best value.',
        'amharic':
            'ከፍተኛ ዋጋ ለማግኘት በተለያዩ ክልሎች ውስጥ ላሉ ሰብሎች ወቅታዊ የገበያ ዋጋዎችን ይከታተሉ።',
        'afanOromo':
            'Gatiwwan gabaa ammayyaa midhaanii naannoo adda addaa keessatti argachuuf gatii isa gaarii argadhu.',
      },
      'ai_chat_assistant': {
        'english': 'AI Chat Assistant',
        'amharic': 'አርቲፊሻል ኢንተሊጀንስ የውይይት ረዳት',
        'afanOromo': 'Gargaaraa Haasaawaa AI',
      },
      'chat_description': {
        'english':
            'Ask questions about farming, get advice, and receive personalized recommendations 24/7.',
        'amharic': 'ስለ እርሻ ጥያቄዎችን ይጠይቁ፣ ምክር ያግኙ እና ሁልጊዜ ለእርስዎ የተበጁ ምክሮችን ይቀበሉ።',
        'afanOromo':
            'Waaʼee qonnaa gaaffii gaafadhu, gorsa argadhu, fi yaada dhimma kee 24/7 argadhu.',
      },
      'typing': {
        'english': 'typing...',
        'amharic': 'በመተየብ ላይ...',
        'afanOromo': 'barreessaa jira...',
      },
      'ai_error': {
        'english': 'Sorry, I encountered an error. Please try again.',
        'amharic': 'ይቅርታ፣ ስህተት አጋጥሟል። እባክዎ እንደገና ይሞክሩ።',
        'afanOromo': 'Dhiifama, dogoggorri uummame. Maaloo irra deebii yaali.',
      },
      'welcome_tagline': {
        'english': 'Your Smart Farming Companion',
        'amharic': 'የእርስዎ ብልህ የግብርና ጓደኛ',
        'afanOromo': 'Hiriyyaa Qonnaa Keessan',
      },
      'high_wind_advice': {
        'english':
            'Strong winds today. Avoid spraying and support tall plants.',
        'amharic': 'ዛሬ ኃይለኛ ንፋስ። መርጨትን ያስወግዱ እና ረዥም ተክሎችን ይደግፉ።',
        'afanOromo':
            'Harʼa bubbeen cimaa. Feesisaa ittisaa fi biqiltuu dheeraa deeggaraa.',
      },
      'optimal_conditions_advice': {
        'english': 'Perfect weather for farming activities!',
        'amharic': 'ለግብርና እንቅስቃሴዎች ፍጹም የአየር ሁኔታ!',
        'afanOromo': 'Haalli qilleensaa hojii qonnaaf mijataa dha!',
      },
      'today_is_sunny': {
        'english':
            "Today's sunny weather with mild temperatures is excellent for most farming activities. The soil moisture is optimal for planting, and there's enough sunlight for healthy crop growth.",
        'amharic':
            "የዛሬው ፀሃያማ አየር ሁኔታ ከሚጣጣሙ ሙቀቶች ጋር ለአብዛኛዎቹ የግብርና እንቅስቃሴዎች ጥሩ ነው። የአፈር እርጥበት ለመትከል ተስማሚ ሲሆን ለጤናማ የአትክልት እድገት በቂ ፀሃይ አለ።",
        'afanOromo':
            "Haala qilleensa aduu har'aa hojiin qonnaa baay'eenif bareedaa dha. Qilleensa dhoqqee bu'uuraan bareechuuf bareedaa dha, aduunis guddina muka bareedaa kan qabuudha.",
      },
      'planting_advice': {
        'english':
            "Ideal day for planting corn and vegetables. Soil temperature is optimal for seed germination.",
        'amharic': "በቀለም እና አትክልቶች ለመትከል ተስማሚ ቀን። የአፈር ሙቀት ለመርፌ እንድንቅ ተስማሚ ነው።",
        'afanOromo':
            "Guyyaa bareedaa baalaafi qonnaan bareechuuf. Qilleensa dhoqqeen lafa bu'uuraan guddifamuuf bareedaa dha.",
      },
      'watering_advice': {
        'english':
            "No watering needed today. Natural moisture levels are sufficient for most crops.",
        'amharic': "ዛሬ መልበስ አያስፈልግም። የተፈጥሮ እርጥበት ለአብዛኛዎቹ አትክልቶች በቂ ነው።",
        'afanOromo':
            "Har'a dhiibuu hin barbaachisu. Qilleensa uumamaa muka baay'eenif ga'aadha.",
      },
      'harvest_advice': {
        'english':
            "Good day for harvesting leafy vegetables. Morning hours are best to preserve freshness.",
        'amharic':
            "አበባማ አትክልቶችን ለመሰብሰብ ጥሩ ቀን። ቀኑን ለማስቀመጥ እረፍት ሰዓቶች በጣም ጥሩ ናቸው።",
        'afanOromo':
            "Guyyaa gaarii muka baalaa fuutee irraa fudhachuuf. Sa'aawwan ganamaa bishaan qabuun bareechuuf bareedaa dha.",
      },
      'soil_condition': {
        'english': "Soil Condition",
        'amharic': "የአፈር ሁኔታ",
        'afanOromo': "Haala dhoqqee",
      },
      'another_detection': {
        'english': 'Another Detection',
        'amharic': 'ሌላ መለየት',
        'afanOromo': 'Adda Baasuu Biroo',
      },
      'welcome_short_description': {
        'english':
            'Your smart farming companion for better harvests and sustainable crop growth.',
        'amharic': 'ለተሻለ ምርት ብልህ የግብርና ጓደኛዎ፣ ዘላቂ እና ተሻለ እድገት።',
        'afanOromo':
            'Gargaarsa qonnaa oomisha guddisuuf, guddina fi hojii gaarii keessatti.',
      },
      'ask_chatbot': {
        'english': 'Ask Chatbot',
        'amharic': 'ቻትቦትን ጠይቅ',
        'afanOromo': 'Chatbot Gaafadhu',
      },
      'soil_moisture_optimal': {
        'english': "Moisture levels are optimal - perfect for planting",
        'amharic': "የእርጥበት መጠን ተስማሚ ነው - ለመትከል ፍጹም",
        'afanOromo':
            "Sadarkaan qilleensaa bareedaa dha - bu'uuraan bareechuuf bareedaa",
      },
    };

    if (!translations.containsKey(key)) {
      return key;
    }

    switch (_currentLanguage) {
      case Language.english:
        return translations[key]!['english'] ?? key;
      case Language.amharic:
        return translations[key]!['amharic'] ??
            translations[key]!['english'] ??
            key;
      case Language.afanOromo:
        return translations[key]!['afanOromo'] ??
            translations[key]!['english'] ??
            key;
    }
  }

  String getCurrentLanguageName() {
    switch (_currentLanguage) {
      case Language.english:
        return 'English';
      case Language.amharic:
        return 'አማርኛ';
      case Language.afanOromo:
        return 'Afaan Oromoo';
    }
  }

  /// Convert a language name (as stored in the app or from user selection) to Language enum.
  Language fromString(String languageName) {
    switch (languageName) {
      case 'English':
        return Language.english;
      case 'አማርኛ':
        return Language.amharic;
      case 'Afaan Oromoo':
        return Language.afanOromo;
      default:
        return Language.english;
    }
  }

  Locale getLocale() {
    switch (_currentLanguage) {
      case Language.english:
        return const Locale('en', 'US');
      case Language.amharic:
        return const Locale('am', 'ET');
      case Language.afanOromo:
        return const Locale('om', 'ET');
    }
  }
}
