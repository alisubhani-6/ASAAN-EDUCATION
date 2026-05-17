class AppStrings {
  static bool isUrdu = false;

  // Home Screen
  static String get appName => isUrdu ? 'آسان تعلیم' : 'Asaan Education';
  static String get welcomeBack => isUrdu ? 'خوش آمدید' : 'Welcome back';
  static String get quoteOfDay => isUrdu ? 'آج کا قول' : 'Quote of the day';
  static String get myCourses => isUrdu ? 'میرے کورسز' : 'My Courses';
  static String get searchCourses =>
      isUrdu ? 'کورسز تلاش کریں...' : 'Search your courses...';
  static String get enrolled => isUrdu ? 'داخل' : 'Enrolled';
  static String get completed => isUrdu ? 'مکمل' : 'Completed';
  static String get offline => isUrdu ? 'آف لائن' : 'Offline';
  static String get noCoursesYet =>
      isUrdu ? 'ابھی کوئی کورس نہیں!' : 'No courses yet!';
  static String get goToExplore =>
      isUrdu ? 'تلاش کریں' : 'Go to Explore';
  static String get offlineBanner =>
      isUrdu ? 'آف لائن — ڈاؤن لوڈ مواد دکھایا جا رہا ہے' : 'You are offline — showing downloaded content';

  // Explore Screen
  static String get exploreCourses =>
      isUrdu ? 'کورسز دریافت کریں' : 'Explore Courses';
  static String get findPerfectCourse =>
      isUrdu ? 'اپنے لیے بہترین کورس تلاش کریں' : 'Find the perfect course for you';
  static String get enrollNow => isUrdu ? 'ابھی داخل ہوں' : 'Enroll Now';
  static String get enrolledLabel => isUrdu ? '✓ داخل' : '✓ Enrolled';

  // Course Detail
  static String get aboutCourse =>
      isUrdu ? 'اس کورس کے بارے میں' : 'About this course';
  static String get yourProgress =>
      isUrdu ? 'آپ کی پیشرفت' : 'Your Progress';
  static String get downloadOptions =>
      isUrdu ? 'ڈاؤن لوڈ اختیارات' : 'Download options';
  static String get shareViaBluetooth =>
      isUrdu ? 'بلوٹوتھ سے شیئر کریں' : 'Share via Bluetooth';
  static String get courseContent =>
      isUrdu ? 'کورس مواد' : 'Course Content';
  static String get weeks => isUrdu ? 'ہفتے' : 'Weeks';
  static String get offlineReady =>
      isUrdu ? 'آف لائن تیار' : 'Offline Ready';

  // Week Screen
  static String get tapToView =>
      isUrdu ? 'مواد دیکھنے کے لیے ٹیپ کریں' : 'Tap to view content';
  static String get markCompleted =>
      isUrdu ? 'مکمل نشان لگائیں' : 'Mark as completed';
  static String get video => isUrdu ? 'ویڈیو' : 'Video';
  static String get document => isUrdu ? 'دستاویز' : 'Document';
  static String get quiz => isUrdu ? 'کوئز' : 'Quiz';

  // Profile Screen
  static String get profile => isUrdu ? 'پروفائل' : 'Profile';
  static String get myLearningProgress =>
      isUrdu ? 'میری تعلیمی پیشرفت' : 'My Learning Progress';
  static String get syncProgress =>
      isUrdu ? 'پیشرفت ہم آہنگ کریں' : 'Sync Progress';
  static String get logout => isUrdu ? 'لاگ آؤٹ' : 'Logout';
  static String get lessonsCompleted =>
      isUrdu ? 'سبق مکمل' : 'Lessons Done';
  static String get sdgBadge =>
      isUrdu ? 'ایس ڈی جی 4 — معیاری تعلیم' : 'SDG 4 — Quality Education';

  // Auth Screen
  static String get signIn => isUrdu ? 'سائن ان' : 'Sign In';
  static String get signUp => isUrdu ? 'سائن اپ' : 'Sign Up';
  static String get email => isUrdu ? 'ای میل' : 'Email';
  static String get password => isUrdu ? 'پاس ورڈ' : 'Password';
  static String get fullName => isUrdu ? 'پورا نام' : 'Full Name';
  static String get learnAnywhere =>
      isUrdu ? 'کہیں بھی سیکھیں، کبھی بھی' : 'Learn anywhere, anytime';
  static String get welcomeBackTitle =>
      isUrdu ? 'خوش آمدید' : 'Welcome back';
  static String get continuelearning =>
      isUrdu ? 'سیکھنا جاری رکھیں' : 'Sign in to continue learning';
  static String get createAccount =>
      isUrdu ? 'اکاؤنٹ بنائیں' : 'Create account';
  static String get startJourney =>
      isUrdu ? 'آج اپنا سفر شروع کریں' : 'Start your learning journey today';
  static String get noAccount =>
      isUrdu ? 'اکاؤنٹ نہیں ہے؟ ' : "Don't have an account? ";
  static String get alreadyAccount =>
      isUrdu ? 'پہلے سے اکاؤنٹ ہے؟ ' : 'Already have an account? ';

  // Certificate
  static String get certificate =>
      isUrdu ? 'سند' : 'Certificate';
  static String get certificateOf =>
      isUrdu ? 'سند مکملیت' : 'Certificate of Completion';
  static String get thisIsToCertify =>
      isUrdu ? 'یہ تصدیق کی جاتی ہے کہ' : 'This is to certify that';
  static String get hasSuccessfully =>
      isUrdu ? 'نے کامیابی سے مکمل کیا' : 'has successfully completed';
  static String get completionDate =>
      isUrdu ? 'تاریخ مکملیت' : 'Completion Date';
  static String get shareCertificate =>
      isUrdu ? 'سند شیئر کریں' : 'Share Certificate';
  static String get downloadCertificate =>
      isUrdu ? 'سند ڈاؤن لوڈ کریں' : 'Download Certificate';
  static String get congratulations =>
      isUrdu ? 'مبارک ہو! 🎉' : 'Congratulations! 🎉';

  // Quotes in Urdu
  static List<String> get quotes => isUrdu
      ? [
          '"تعلیم سب سے طاقتور ہتھیار ہے۔" — نیلسن منڈیلا',
          '"علم میں سرمایہ کاری بہترین منافع دیتی ہے۔" — بینجمن فرینکلن',
          '"جتنا پڑھو گے، اتنا سیکھو گے۔" — ڈاکٹر سیوس',
          '"علم حاصل کرو، گہوارے سے قبر تک۔" — حضرت محمد ﷺ',
          '"علم ہی طاقت ہے۔" — فرانسس بیکن',
        ]
      : [
          '"Education is the most powerful weapon." — Nelson Mandela',
          '"An investment in knowledge pays the best interest." — Benjamin Franklin',
          '"The more that you read, the more things you will know." — Dr. Seuss',
          '"Live as if you were to die tomorrow. Learn as if you were to live forever." — Gandhi',
          '"Knowledge is power." — Francis Bacon',
        ];
}