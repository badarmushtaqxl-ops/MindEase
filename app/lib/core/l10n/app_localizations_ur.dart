// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Urdu (`ur`).
class AppLocalizationsUr extends AppLocalizations {
  AppLocalizationsUr([String locale = 'ur']) : super(locale);

  @override
  String get notDiagnosis =>
      'مائنڈ ایز عمومی مدد فراہم کرتا ہے اور یہ کوئی طبی تشخیص نہیں ہے۔';

  @override
  String get commonRetry => 'دوبارہ کوشش کریں';

  @override
  String get commonLoading => 'لوڈ ہو رہا ہے…';

  @override
  String get checkinTitle => 'آج کا چیک اِن';

  @override
  String get checkinIntro => '10 مختصر سوالات، تقریباً 2 منٹ';

  @override
  String get checkinStart => 'شروع کریں';

  @override
  String get checkinContinue => 'جاری رکھیں';

  @override
  String checkinProgressSoFar(int answered, int total) {
    return '$total میں سے $answered کے جواب دیے';
  }

  @override
  String get checkinDoneTitle => 'آج کے لیے مکمل';

  @override
  String get checkinDoneBody =>
      'آپ نے آج کے سوالات مکمل کر لیے۔ آپ نئے سوالات کے ساتھ دوبارہ دے سکتے ہیں؛ آج کے لیے آخری کوشش گنی جائے گی۔';

  @override
  String get checkinSeeResult => 'میرا نتیجہ دیکھیں';

  @override
  String checkinProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get checkinInstruction =>
      'سوچیں کہ حال ہی میں آپ نے کیسا محسوس کیا ہے۔';

  @override
  String get checkinLanguageLabel => 'سوال کی زبان';

  @override
  String get checkinLangEn => 'EN';

  @override
  String get checkinLangUr => 'اردو';

  @override
  String get checkinLangRoman => 'Roman';

  @override
  String get checkinShowAllThree => 'تینوں زبانیں دکھائیں';

  @override
  String get checkinBack => 'پیچھے';

  @override
  String get checkinNext => 'آگے';

  @override
  String get checkinReviewAction => 'جوابات دیکھیں';

  @override
  String get checkinSaving => 'محفوظ ہو رہا ہے…';

  @override
  String get checkinSaveFailed =>
      'آپ کا جواب محفوظ نہیں ہوا۔ براہِ کرم اپنا انٹرنیٹ دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get checkinReviewTitle => 'اپنے جوابات دیکھیں';

  @override
  String get checkinReviewHint => 'جواب بدلنے کے لیے اس پر ٹیپ کریں۔';

  @override
  String get checkinNotAnswered => 'جواب نہیں دیا';

  @override
  String get checkinSubmit => 'جمع کریں';

  @override
  String checkinSubmitBlocked(int total) {
    return 'پہلے تمام $total سوالات کے جواب دیں۔';
  }

  @override
  String get checkinResultTitle => 'آپ کے سوالنامے کا نتیجہ';

  @override
  String get checkinResultScore => 'سوالنامے کا اسکور';

  @override
  String get checkinResultOutOf => '100 میں سے';

  @override
  String get checkinResultLevel => 'ذہنی دباؤ کی اندازاً سطح';

  @override
  String get checkinResultOnlyQuestions =>
      'یہ صرف آپ کے 10 جوابات پر مبنی ہے۔ ڈائری اور عادات کے ساتھ مکمل نتیجہ اگلے مرحلے میں آئے گا۔';

  @override
  String get checkinFinish => 'ٹھیک ہے';

  @override
  String get levelLow => 'کم';

  @override
  String get levelModerate => 'درمیانی';

  @override
  String get levelHigh => 'زیادہ';

  @override
  String get diaryTitle => 'آج کی ڈائری';

  @override
  String get diaryIntro =>
      'اپنے دن کے بارے میں چند سطریں لکھیں، انگریزی، اردو یا رومن اردو میں۔ یہ اختیاری ہے۔';

  @override
  String get diaryHint => 'آپ کا دن کیسا گزرا؟ آپ کے ذہن میں کیا ہے؟';

  @override
  String get diaryLanguage => 'زبان';

  @override
  String get diarySave => 'ڈائری محفوظ کریں';

  @override
  String get diaryUpdate => 'تبدیلیاں محفوظ کریں';

  @override
  String get diaryTooShort =>
      'آپ کی ڈائری اسکور میں شامل کرنے کے لیے بہت مختصر تھی۔ یہ محفوظ ہے، اور آپ کا نتیجہ آپ کے جوابات اور عادات سے بنتا ہے۔';

  @override
  String get checkinTooShort =>
      'تجویز کے لیے آپ کے الفاظ بہت کم تھے۔ براہ کرم خود ایک جواب چنیں۔';

  @override
  String get diarySaved => 'ڈائری محفوظ ہو گئی';

  @override
  String get diaryTopics => 'جن موضوعات کا ذکر ہوا';

  @override
  String get diaryContinue => 'آگے';

  @override
  String get diarySkip => 'ڈائری چھوڑ دیں';

  @override
  String get diaryPrivate =>
      'آپ کی ڈائری نجی ہے۔ اسے صرف آپ پڑھ سکتے ہیں، جب تک آپ خود کسی کاؤنسلر کے ساتھ شیئر نہ کریں۔';

  @override
  String get helpTitle => 'آپ اہم ہیں، اور آپ کو یہ اکیلے برداشت نہیں کرنا۔';

  @override
  String get helpTrusted =>
      'ابھی کسی ایسے شخص سے بات کریں جس پر آپ بھروسہ کرتے ہیں، کوئی دوست یا گھر کا فرد۔';

  @override
  String get helpCounselor => 'اپنی یونیورسٹی کے کاؤنسلر سے بات کریں۔';

  @override
  String get helpHelpline =>
      'ذہنی صحت کی ہیلپ لائن پر کال کریں۔ (نمبر جانچنے کے بعد شامل کیے جائیں گے۔)';

  @override
  String get helpEmergency =>
      'اگر آپ فوری خطرے میں ہیں تو ایمرجنسی سروس کو کال کریں۔';

  @override
  String get helpNotEmergency => 'مائنڈ ایز ایمرجنسی سروس نہیں ہے۔';

  @override
  String get helpClose => 'بند کریں';

  @override
  String get reviewDiaryTitle => 'آج کی ڈائری';

  @override
  String get reviewDiaryEmpty =>
      'ابھی کوئی ڈائری نہیں۔ آپ جمع کرنے کے بعد یا ابھی لکھ سکتے ہیں۔';

  @override
  String get reviewDiaryWrite => 'ڈائری لکھیں';

  @override
  String get topic_studies => 'پڑھائی / امتحان';

  @override
  String get topic_exams => 'امتحان';

  @override
  String get topic_sleep => 'نیند';

  @override
  String get topic_family => 'گھر والے';

  @override
  String get topic_friends => 'دوست';

  @override
  String get topic_money => 'پیسے';

  @override
  String get topic_health => 'صحت / جسم';

  @override
  String get topic_assignments => 'اسائنمنٹس / ڈیڈ لائن';

  @override
  String get topic_work => 'کام / نوکری';

  @override
  String get topic_caregiving => 'بچوں یا رشتہ داروں کی دیکھ بھال';

  @override
  String get topic_relationships => 'رشتے / دوست';

  @override
  String get topic_future => 'مستقبل / کیریئر';

  @override
  String get topic_loneliness => 'تنہائی';

  @override
  String get topic_good_mood => 'اچھا موڈ';

  @override
  String get topic_rest => 'آرام / سکون';

  @override
  String get topic_social => 'دوستوں / گھر والوں کے ساتھ وقت';

  @override
  String get topic_exercise => 'ورزش / باہر وقت';

  @override
  String get topic_faith => 'عبادت / دعا';

  @override
  String get moodCalm => 'کوئی دباؤ نظر نہیں آیا — ایک پرسکون دن لگتا ہے';

  @override
  String get moodOrdinary => 'ایک عام دن — کوئی پریشان کن بات نظر نہیں آئی';

  @override
  String get topic_other => 'عمومی دباؤ';

  @override
  String get explainTitle => 'یہ نتیجہ کیوں؟';

  @override
  String get explainDiaryTitle => 'ڈائری کا یہ اسکور کیوں؟';

  @override
  String get explainChartHint =>
      'اوپر جانے والی پٹیوں نے دباؤ بڑھایا۔ نیچے جانے والی پٹیوں نے اسے کم کرنے میں مدد کی۔';

  @override
  String get explainRaised => 'اضافہ';

  @override
  String get explainLowered => 'مدد';

  @override
  String get explainNoWords => 'آپ کی ڈائری میں کوئی خاص لفظ نمایاں نہیں تھا۔';

  @override
  String get explainPreviewTitle => 'آج کا آپ کا نتیجہ';

  @override
  String get explainPreviewNote =>
      'سوالنامہ، ڈائری اور عادات مل کر۔ چھوڑے گئے حصے شامل نہیں کیے جاتے۔';

  @override
  String get checkinWriteInstead => 'خود لکھیں';

  @override
  String get checkinWriteHint =>
      'اپنے الفاظ میں جواب دیں (انگریزی، اردو یا رومن اردو)';

  @override
  String get checkinGetSuggestion => 'جواب تجویز کریں';

  @override
  String checkinSuggested(String option) {
    return 'تجویز: $option';
  }

  @override
  String get checkinSuggestionNote =>
      'یہ ہمارے ٹیکسٹ ماڈل کی صرف ایک تجویز ہے۔ فیصلہ آپ کا ہے۔';

  @override
  String get checkinConfirm => 'تصدیق کریں';

  @override
  String get checkinChange => 'بدلیں';

  @override
  String get checkinPickOption => 'براہِ کرم وہ جواب چنیں جو سب سے موزوں ہو۔';

  @override
  String get checkinWrittenSaved => 'آپ کے الفاظ کے ساتھ محفوظ ہو گیا۔';

  @override
  String get diaryRecord => 'آواز ریکارڈ کریں';

  @override
  String get diaryStop => 'روکیں';

  @override
  String diaryRecording(String time) {
    return 'ریکارڈنگ… $time / 2:00';
  }

  @override
  String get diaryConverting => 'متن میں بدل رہے ہیں…';

  @override
  String get diaryVoiceCheck =>
      'محفوظ کرنے سے پہلے متن دیکھیں اور غلط الفاظ درست کر لیں۔';

  @override
  String get diaryMicDenied =>
      'آواز کے لیے مائنڈ ایز کو مائیکروفون کی اجازت چاہیے۔ آپ پھر بھی ڈائری لکھ سکتے ہیں۔';

  @override
  String get diaryOpenSettings => 'سیٹنگز';

  @override
  String get diaryVoiceDown =>
      'آواز ابھی دستیاب نہیں۔ براہ کرم اپنی ڈائری لکھ دیں۔';

  @override
  String get chatTitle => 'بات کریں';

  @override
  String get chatNew => 'نئی بات چیت';

  @override
  String get chatHint => 'کچھ بھی پوچھیں یا لکھیں آپ کیسا محسوس کر رہے ہیں…';

  @override
  String get chatSend => 'بھیجیں';

  @override
  String get chatAiLabel => 'اے آئی کا لکھا ہوا';

  @override
  String get chatEmpty =>
      'السلام علیکم! میں مائنڈ ایز کا مددگار ہوں۔ پڑھائی، امتحان، وقت کی منصوبہ بندی، صحت مند عادات، رشتوں یا کیریئر کے بارے میں پوچھیں — یا بس بتائیں آپ کا دن کیسا گزرا۔';

  @override
  String get chatUseResult => 'میرا تازہ نتیجہ استعمال کریں';

  @override
  String get chatUseResultHelp =>
      'مددگار کو صرف آپ کی سٹریس لیول اور اہم وجوہات بتائی جاتی ہیں، ڈائری کبھی نہیں۔';

  @override
  String get chatTalkCounselor => 'کاؤنسلر سے بات کریں';

  @override
  String get chatSuggestCounselor =>
      'یونیورسٹی کا کاؤنسلر اس میں مدد کر سکتا ہے۔';

  @override
  String get chatTyping => 'مددگار لکھ رہا ہے…';

  @override
  String get chatBusy =>
      'مددگار مصروف ہے، براہ کرم ایک منٹ بعد دوبارہ کوشش کریں۔';

  @override
  String get chatLimit =>
      'آج کی بات چیت کی حد پوری ہو گئی۔ کل دوبارہ آئیں یا کاؤنسلر سے بات کریں۔';

  @override
  String get chatCounselorSoon => 'کاؤنسلر کی بکنگ جلد آ رہی ہے۔';

  @override
  String get communityTitle => 'کمیونٹی';

  @override
  String get communityNewPost => 'نئی پوسٹ';

  @override
  String get communityMyPosts => 'میری پوسٹس';

  @override
  String get communityEmpty => 'ابھی کوئی پوسٹ نہیں۔ سب سے پہلے آپ لکھیں۔';

  @override
  String get communityMyEmpty => 'آپ نے ابھی کوئی پوسٹ نہیں کی۔';

  @override
  String communityPostAs(String alias) {
    return 'آپ $alias کے نام سے لکھیں گے۔ آپ کا اصل نام کبھی نہیں دکھایا جاتا۔';
  }

  @override
  String get communityRules =>
      'مہربانی سے بات کریں۔ نام، فون نمبر یا ذاتی معلومات نہ لکھیں۔ نامناسب پوسٹ رپورٹ کی جا سکتی ہے۔';

  @override
  String get communityHint => 'جو دل میں ہے وہ لکھیں…';

  @override
  String get communityPublish => 'پوسٹ کریں';

  @override
  String get communitySave => 'محفوظ کریں';

  @override
  String get communityEdit => 'تبدیل کریں';

  @override
  String get communityDelete => 'حذف کریں';

  @override
  String get communityDeleteConfirm => 'یہ پوسٹ حذف کریں؟';

  @override
  String get communityCancel => 'منسوخ';

  @override
  String get communityNotPublished => 'آپ کی پوسٹ شائع نہیں ہوئی۔';

  @override
  String get communityEditNotSaved => 'آپ کی تبدیلی محفوظ نہیں ہوئی۔';

  @override
  String get communityPosted => 'پوسٹ ہو گئی۔';

  @override
  String get communityReport => 'رپورٹ کریں';

  @override
  String get communityReportTitle => 'آپ اسے کیوں رپورٹ کر رہے ہیں؟';

  @override
  String get communityReportSent => 'شکریہ۔ جائزے تک یہ چھپا دیا گیا ہے۔';

  @override
  String get communityReasonUnkind => 'بدتمیزی یا تنگ کرنا';

  @override
  String get communityReasonHarmful => 'نقصان دہ یا خطرناک';

  @override
  String get communityReasonSpam => 'اسپام یا اشتہار';

  @override
  String get communityReasonPrivate => 'ذاتی معلومات';

  @override
  String get communityReasonOther => 'کچھ اور';

  @override
  String get communityReplies => 'جوابات';

  @override
  String get communityReplyHint => 'مہربان جواب لکھیں…';

  @override
  String get communityReplySend => 'جواب دیں';

  @override
  String get communitySupport => 'حمایت';

  @override
  String get communityCounselor => 'کاؤنسلر';

  @override
  String get communityStatusHeld => 'شائع نہیں ہوئی';

  @override
  String get communityStatusReview => 'جائزے میں';

  @override
  String get communityStatusRemoved => 'ہٹا دی گئی';

  @override
  String get checkinAgain => 'دوبارہ دیں';

  @override
  String checkinAttemptsToday(int count) {
    return 'آج مکمل: $count';
  }

  @override
  String get checkinHistory => 'میرے پچھلے چیک اِن';

  @override
  String get checkinHistoryEmpty => 'ابھی کوئی مکمل چیک اِن نہیں۔';

  @override
  String checkinAttempt(int n) {
    return 'کوشش $n';
  }

  @override
  String get checkinCountsForDay => 'اس دن کے لیے گنا گیا';

  @override
  String get chatMyChats => 'میری بات چیت';

  @override
  String get chatNoChats => 'ابھی کوئی بات چیت نہیں۔ نئی شروع کریں۔';

  @override
  String get chatUntitled => 'نئی بات چیت';

  @override
  String get chatDelete => 'بات چیت حذف کریں';

  @override
  String get chatDeleteConfirm =>
      'یہ بات چیت حذف کریں؟ اس کے پیغامات ہمیشہ کے لیے مٹ جائیں گے۔';

  @override
  String get chatDeleteYes => 'حذف کریں';

  @override
  String get chatCancel => 'منسوخ';

  @override
  String get chatRecord => 'بول کر پیغام لکھیں';

  @override
  String get chatStopRecording => 'روکیں اور متن بنائیں';

  @override
  String chatRecording(String time) {
    return 'ریکارڈنگ… $time / 2:00';
  }

  @override
  String get chatConverting => 'متن میں بدل رہے ہیں…';

  @override
  String get chatVoiceCheck =>
      'بھیجنے سے پہلے متن دیکھیں اور غلط الفاظ درست کر لیں۔';

  @override
  String get chatMicDenied =>
      'آواز کے پیغام کے لیے مائنڈ ایز کو مائیکروفون کی اجازت چاہیے۔ آپ پھر بھی لکھ سکتے ہیں۔';

  @override
  String get chatVoiceDown =>
      'آواز ابھی دستیاب نہیں۔ براہ کرم اپنا پیغام لکھ دیں۔';

  @override
  String get chatListen => 'پڑھ کر سنائیں';

  @override
  String get chatStopListening => 'سنانا روکیں';

  @override
  String get chatNoVoice =>
      'اس فون میں اس زبان کی آواز نہیں ہے۔ فون کی ٹیکسٹ ٹو اسپیچ سیٹنگز میں انسٹال کریں۔';

  @override
  String get commonError => 'کچھ غلط ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get chatDeleted => 'بات چیت حذف ہو گئی';

  @override
  String get checkinHistoryStart => 'چیک اِن شروع کریں';

  @override
  String get brandBreathe => 'سانس لیں';

  @override
  String get brandReflect => 'سوچیں';

  @override
  String get brandHeal => 'سکون پائیں';

  @override
  String get splashCompanion => 'ذہنی سکون میں آپ کا ساتھی ♡';

  @override
  String get introTitle => 'اچھی چیزیں وقت لیتی ہیں…';

  @override
  String get introBody =>
      'ایک نرم اور نجی جگہ: اپنے دباؤ کا جائزہ لیں، روزانہ کی اچھی عادتیں بنائیں اور یونیورسٹی میں مدد پائیں۔';

  @override
  String get introStart => 'چلیں شروع کریں';

  @override
  String get authWelcome => 'آپ کی پُرسکون جگہ میں خوش آمدید';

  @override
  String get authChooseRole => 'بتائیں آپ کیسے آگے بڑھنا چاہتے ہیں۔';

  @override
  String get authRoleStudent => 'طالب علم';

  @override
  String get authRoleStudentHelp => 'جائزہ لیں، عادتیں بنائیں اور مدد پائیں۔';

  @override
  String get authRoleCounselor => 'کاؤنسلر';

  @override
  String get authRoleCounselorHelp => 'سیشن سنبھالیں اور طلبہ کی مدد کریں۔';

  @override
  String get authStudentTitle => 'طالب علم لاگ اِن';

  @override
  String get authStudentSubtitle =>
      'اپنے ذہن کے لیے ایک پُرسکون لمحہ لیں اور آج کا جائزہ لیں۔';

  @override
  String get authCounselorTitle => 'کاؤنسلر لاگ اِن';

  @override
  String get authCounselorQualification => 'قابلیت / عہدہ';

  @override
  String get authCounselorSubtitle =>
      'سیشن سنبھالیں اور اُن طلبہ کی مدد کریں جنہوں نے آپ سے وقت لیا۔';

  @override
  String get authCounselorNote =>
      'کاؤنسلر بھی اکاؤنٹ بنا سکتے ہیں۔ MindEase ایڈمن ہر کاؤنسلر اکاؤنٹ کو استعمال سے پہلے چیک کرتا ہے۔';

  @override
  String get authEmail => 'ای میل';

  @override
  String get authPassword => 'پاس ورڈ';

  @override
  String get authShowPassword => 'پاس ورڈ دکھائیں';

  @override
  String get authHidePassword => 'پاس ورڈ چھپائیں';

  @override
  String get authEmailInvalid =>
      'براہِ کرم درست ای میل لکھیں، جیسے name@example.com';

  @override
  String get authPasswordMissing => 'براہِ کرم پاس ورڈ لکھیں۔';

  @override
  String get authSignIn => 'لاگ اِن کریں';

  @override
  String get authForgot => 'پاس ورڈ بھول گئے؟';

  @override
  String get authNewStudent => 'نئے طالب علم؟ اکاؤنٹ بنائیں';

  @override
  String get authWrongPassword => 'ای میل یا پاس ورڈ درست نہیں۔';

  @override
  String get authEmailNotConfirmed =>
      'آپ کی ای میل ابھی کنفرم نہیں ہوئی۔ ہمارا بھیجا ہوا لنک کھولیں، یا اسے دوبارہ بھیجیں۔';

  @override
  String get authEmailTaken =>
      'اس ای میل سے اکاؤنٹ پہلے سے موجود ہے۔ لاگ اِن کریں۔';

  @override
  String get authFailed =>
      'لاگ اِن نہیں ہو سکا۔ انٹرنیٹ دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get authNotStudent => 'یہ طالب علم کا اکاؤنٹ نہیں۔ ”کاؤنسلر“ چنیں۔';

  @override
  String get authNotCounselor => 'یہ کاؤنسلر کا اکاؤنٹ نہیں۔ ”طالب علم“ چنیں۔';

  @override
  String get authAdminUseWeb =>
      'ایڈمن اکاؤنٹ اس ایپ کے بجائے MindEase ایڈمن ویب سائٹ استعمال کرتے ہیں۔';

  @override
  String get authProfileMissing =>
      'آپ کا اکاؤنٹ ابھی تیار نہیں۔ بعد میں کوشش کریں یا MindEase ٹیم سے رابطہ کریں۔';

  @override
  String get authSuspended => 'یہ اکاؤنٹ معطل ہے۔ MindEase ٹیم سے رابطہ کریں۔';

  @override
  String get authSignUpTitle => 'طالب علم کا اکاؤنٹ بنائیں';

  @override
  String get authSignUpSubtitle =>
      'دباؤ کے جائزے اور مدد کے لیے آپ کی نجی جگہ۔';

  @override
  String get authFullName => 'پورا نام';

  @override
  String get authNameMissing => 'براہِ کرم اپنا نام لکھیں۔';

  @override
  String authPasswordRule(int count) {
    return 'کم از کم $count حروف';
  }

  @override
  String get authAgree =>
      'میں سمجھتا/سمجھتی ہوں کہ MindEase عمومی مدد دیتا ہے اور یہ طبی تشخیص نہیں۔';

  @override
  String get authAgreeMissing => 'آگے بڑھنے کے لیے خانے پر نشان لگائیں۔';

  @override
  String get authCreateAccount => 'اکاؤنٹ بنائیں';

  @override
  String get authSignUpDone => 'اکاؤنٹ بن گیا';

  @override
  String get authSignUpDoneBody =>
      'اگر ای میل آئی ہے تو پہلے اس کی تصدیق کریں، پھر طالب علم کے طور پر لاگ اِن کریں۔';

  @override
  String get authBackToLogin => 'لاگ اِن پر واپس';

  @override
  String get authResetTitle => 'پاس ورڈ دوبارہ بنائیں';

  @override
  String get authResetSubtitle =>
      'ہم آپ کو نیا پاس ورڈ بنانے کا لنک ای میل کریں گے۔';

  @override
  String get authResetSend => 'لنک بھیجیں';

  @override
  String get authResetSent =>
      'اگر اس ای میل کا اکاؤنٹ ہے تو لنک بھیج دیا گیا ہے۔';

  @override
  String get authNewPasswordTitle => 'نیا پاس ورڈ بنائیں';

  @override
  String get authNewPasswordSubtitle => 'اپنے اکاؤنٹ کے لیے نیا پاس ورڈ چنیں۔';

  @override
  String get authNewPassword => 'نیا پاس ورڈ';

  @override
  String get authNewPasswordRepeat => 'نیا پاس ورڈ دوبارہ لکھیں';

  @override
  String get authPasswordsDiffer => 'پاس ورڈ ایک جیسے نہیں ہیں۔';

  @override
  String get authNewPasswordSave => 'نیا پاس ورڈ محفوظ کریں';

  @override
  String get authNewPasswordSaved => 'آپ کا نیا پاس ورڈ محفوظ ہو گیا ہے۔';

  @override
  String get authSamePassword =>
      'براہ کرم ایسا پاس ورڈ چنیں جو پہلے استعمال نہ ہوا ہو۔';

  @override
  String get tabHome => 'ہوم';

  @override
  String get tabHabits => 'عادتیں';

  @override
  String get tabLibrary => 'لائبریری';

  @override
  String get tabCare => 'مدد';

  @override
  String get tabProfile => 'پروفائل';

  @override
  String get homeHello => 'السلام علیکم';

  @override
  String get homeHelloSub => 'آہستہ سے سانس لیں۔ آج آپ کیسے ہیں؟';

  @override
  String get tabHabitsTitle => 'آپ کی عادتیں';

  @override
  String get tabHabitsSub => 'نیند، اسکرین ٹائم اور قدم';

  @override
  String get tabLibraryTitle => 'ویلنیس لائبریری';

  @override
  String get tabLibrarySub => 'سکون کے لیے مختصر مشقیں، مضامین اور آوازیں';

  @override
  String get tabCareTitle => 'مدد اور سہارا';

  @override
  String get tabCareSub => 'یونیورسٹی کاؤنسلر سے بات کریں';

  @override
  String get tabProfileTitle => 'پروفائل اور رازداری';

  @override
  String get tabProfileSub => 'آپ کا اکاؤنٹ، زبان اور شیئرنگ';

  @override
  String get homeCheckinTitle => 'روزانہ کا جائزہ';

  @override
  String get homeCheckinBody =>
      '10 مختصر سوال، آپ کی ڈائری اور عادتیں۔ تقریباً 5 منٹ۔';

  @override
  String get homeStartCheckin => 'جائزہ شروع کریں';

  @override
  String get homeYourLevel => 'آپ کے دباؤ کی سطح';

  @override
  String get homeWhy => 'کیوں؟';

  @override
  String get homeNoResult =>
      'ابھی کوئی نتیجہ نہیں۔ پہلے جائزے کے بعد آپ کے دباؤ کی اندازاً سطح یہاں نظر آئے گی۔';

  @override
  String homeLevelFrom(String date) {
    return '$date کے جائزے سے';
  }

  @override
  String get homeDiary => 'نجی ڈائری';

  @override
  String get homeDiarySub =>
      'اپنے دن کے بارے میں لکھیں یا بولیں — صرف آپ پڑھ سکتے ہیں';

  @override
  String get homeChat => 'بات کریں';

  @override
  String get homeChatSub => 'MindEase اسسٹنٹ (AI) سے بات کریں';

  @override
  String get homeBreathing => 'فوری سکون: 4-7-8 سانس';

  @override
  String get homeBreathingSub => '4 سیکنڈ سانس اندر · 7 روکیں · 8 باہر';

  @override
  String get homeCare => 'کاؤنسلر سے بات کریں';

  @override
  String get homeCareSub => 'نجی سیشن بک کریں';

  @override
  String get homeCommunity => 'کمیونٹی';

  @override
  String get homeCommunitySub => 'دوسرے طلبہ سے گمنام سہارا';

  @override
  String get notifTitle => 'اطلاعات';

  @override
  String get notifEmpty => 'کوئی نئی اطلاع نہیں۔';

  @override
  String get notifBooked => 'آپ کی ملاقات کی درخواست بھیج دی گئی۔';

  @override
  String get notifConfirmed => 'آپ کی ملاقات کی تصدیق ہو گئی۔';

  @override
  String get notifRejected => 'کاؤنسلر یہ وقت نہیں لے سکے۔ کوئی اور وقت چنیں۔';

  @override
  String get notifCancelled => 'ایک ملاقات منسوخ ہو گئی۔';

  @override
  String get notifCompleted => 'ایک ملاقات مکمل ہو گئی۔';

  @override
  String get notifOther => 'آپ کے لیے ایک اطلاع ہے۔';

  @override
  String get counselorPortalTitle => 'کاؤنسلر پورٹل';

  @override
  String get counselorPortalSub => 'طلبہ کی مدد کرنے کا شکریہ';

  @override
  String get profileLogout => 'لاگ آؤٹ';

  @override
  String get resultOutOf100 => '/ 100';

  @override
  String trendsTitle(int days) {
    return 'پچھلے $days دن';
  }

  @override
  String get trends7d => '7 دن';

  @override
  String get trends30d => '30 دن';

  @override
  String get trendsEmpty => 'آپ کے جائزوں کے بعد پیش رفت یہاں نظر آئے گی۔';

  @override
  String trendsAverage(String score) {
    return 'اوسط: $score';
  }

  @override
  String get habitsTitle => 'آج کی عادتیں';

  @override
  String get habitsStep => 'جائزہ · عادتیں';

  @override
  String get habitsIntro =>
      'آج کی نیند، اسکرین ٹائم اور قدم لکھیں۔ جو معلوم نہ ہو وہ چھوڑ دیں۔';

  @override
  String get habitsSleep => 'نیند';

  @override
  String get habitsSleepHint => 'پچھلی رات کتنے گھنٹے سوئے (مثلاً 6.5)';

  @override
  String get habitsSleepField => 'نیند کے گھنٹے';

  @override
  String get habitsScreen => 'اسکرین ٹائم';

  @override
  String get habitsScreenHint => 'فون اور کمپیوٹر، پڑھائی کے علاوہ';

  @override
  String get habitsHours => 'گھنٹے';

  @override
  String get habitsMinutes => 'منٹ';

  @override
  String get habitsSteps => 'قدم';

  @override
  String get habitsStepsHint => 'اپنے فون یا گھڑی سے';

  @override
  String get habitsStepsField => 'آج کے قدم';

  @override
  String get habitsSkipped => 'چھوڑ دیا';

  @override
  String get habitsClear => 'مٹائیں';

  @override
  String get habitsPhoneNote =>
      'عادتیں آپ کے نتیجے کا ایک حصہ ہیں۔ چھوڑی گئی عادتیں شامل نہیں ہوتیں۔';

  @override
  String get habitsSleepInvalid => 'نیند 0 سے 24 گھنٹے کے درمیان ہونی چاہیے۔';

  @override
  String get habitsScreenInvalid =>
      'اسکرین ٹائم زیادہ سے زیادہ 24 گھنٹے، منٹ 0 سے 59۔';

  @override
  String get habitsStepsInvalid => 'قدم 100,000 تک کا پورا عدد ہونا چاہیے۔';

  @override
  String get habitsSaveFailed =>
      'محفوظ نہیں ہو سکا۔ انٹرنیٹ دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get habitsSave => 'عادتیں محفوظ کریں';

  @override
  String get habitsSaveContinue => 'محفوظ کریں اور نتیجہ دیکھیں';

  @override
  String get habitsSkipAll => 'آج عادتیں چھوڑ دیں';

  @override
  String get habitsToday => 'آج کی عادتیں';

  @override
  String get habitsLog => 'شامل کریں';

  @override
  String get habitsEdit => 'بدلیں';

  @override
  String habitsHoursShort(String hours) {
    return '$hours گھنٹے';
  }

  @override
  String get habitsSleepShort => 'نیند';

  @override
  String get habitsScreenShort => 'اسکرین';

  @override
  String get habitsStepsShort => 'قدم';

  @override
  String get habitsLast7 => 'پچھلے 7 دن';

  @override
  String get habitsNoData => 'کوئی ڈیٹا نہیں';

  @override
  String get habitsNoneYet => 'پچھلے 7 دنوں میں کوئی عادت محفوظ نہیں۔';

  @override
  String get resultTitle => 'آپ کا نتیجہ';

  @override
  String get resultWorking => 'آپ کا جائزہ جوڑا جا رہا ہے…';

  @override
  String get resultHeading => 'آج کے جائزے سے دباؤ کی اندازاً سطح';

  @override
  String get resultLowSentence =>
      'آج آپ کے دباؤ کی اندازاً سطح کم ہے۔ جو چیزیں مدد کرتی ہیں انہیں جاری رکھیں۔';

  @override
  String get resultModerateSentence =>
      'آپ کے دباؤ کی اندازاً سطح درمیانی ہے۔ مختصر وقفے اور اچھی نیند مدد کر سکتے ہیں۔';

  @override
  String get resultHighSentence =>
      'آج آپ کے دباؤ کی اندازاً سطح زیادہ ہے۔ آپ کو یہ اکیلے نہیں سنبھالنا۔';

  @override
  String get resultParts => 'اس میں کیا شامل ہے';

  @override
  String get resultPartQuestions => 'سوالات';

  @override
  String get resultPartDiary => 'ڈائری';

  @override
  String get resultPartHabits => 'عادتیں';

  @override
  String resultPartValue(String score, String weight) {
    return '$score · $weight';
  }

  @override
  String get resultPartsNote =>
      'فیصد بتاتا ہے کہ ہر حصے کا کتنا وزن تھا۔ چھوڑے گئے حصے شامل نہیں ہوتے اور باقی کا وزن بڑھ جاتا ہے۔';

  @override
  String get resultCounselorTitle => 'کسی سے بات کرنا مدد کر سکتا ہے';

  @override
  String get resultCounselorBody =>
      'یونیورسٹی کا کاؤنسلر آپ کی بات سن سکتا ہے اور اگلے دنوں کی منصوبہ بندی میں مدد کر سکتا ہے۔ بکنگ نجی ہے۔';

  @override
  String get resultMayHelp => 'ابھی کیا مدد کر سکتا ہے';

  @override
  String get resultDone => 'مکمل';

  @override
  String get contentTypeExercise => 'مشق';

  @override
  String get contentTypeArticle => 'مضمون';

  @override
  String get contentTypeStory => 'کہانی';

  @override
  String get contentTypeMusic => 'موسیقی';

  @override
  String get contentTypeVideo => 'ویڈیو';

  @override
  String get contentTypeRecitation => 'تلاوت';

  @override
  String contentMinutes(int minutes) {
    return '$minutes منٹ';
  }

  @override
  String get contentSearch => 'مشقیں، مضامین، موسیقی تلاش کریں…';

  @override
  String get contentAll => 'سب';

  @override
  String get contentFavourites => 'پسندیدہ';

  @override
  String get contentNone => 'آپ کی تلاش یا فلٹر سے کچھ نہیں ملا۔';

  @override
  String get contentNoFavourites =>
      'ابھی کوئی پسندیدہ نہیں۔ کسی چیز پر دل دبائیں تاکہ وہ یہاں رہے۔';

  @override
  String get contentSuggested => 'آپ کے لیے تجاویز';

  @override
  String get contentForLevel => 'آپ کی سطح کے لیے';

  @override
  String contentForTopic(String topic) {
    return '$topic کے بارے میں';
  }

  @override
  String get contentDetailTitle => 'ویلنیس لائبریری';

  @override
  String get contentFavourite => 'پسندیدہ میں شامل کریں';

  @override
  String get contentUnfavourite => 'پسندیدہ سے ہٹائیں';

  @override
  String get contentFavouriteFailed => 'ابھی پسندیدہ تبدیل نہیں ہو سکا۔';

  @override
  String contentAvgImprovement(String points) {
    return 'طلبہ نے اس کے بعد اوسطاً $points درجے زیادہ سکون محسوس کیا۔';
  }

  @override
  String get contentStart => 'شروع کریں';

  @override
  String get contentOpen => 'کھولیں';

  @override
  String get contentOpenFailed => 'یہ لنک آپ کے فون پر نہیں کھل سکا۔';

  @override
  String get ratingTitle => 'آپ کتنا دباؤ محسوس کر رہے ہیں؟';

  @override
  String get ratingHelp =>
      'اختیاری۔ 1 = پُرسکون، 10 = بہت دباؤ۔ اس سے ہم بہتر تجاویز دے سکتے ہیں۔';

  @override
  String get ratingBefore => 'پہلے';

  @override
  String get ratingAfter => 'بعد میں';

  @override
  String get ratingCalm => 'پُرسکون';

  @override
  String get ratingVery => 'بہت دباؤ';

  @override
  String get ratingSave => 'ریٹنگ محفوظ کریں';

  @override
  String ratingSaved(int before, int after) {
    return 'محفوظ ہو گیا: پہلے $before، بعد میں $after۔';
  }

  @override
  String ratingSavedBetter(int before, int after) {
    return 'محفوظ ہو گیا: $before سے $after۔ بہت خوب — آپ کچھ بہتر محسوس کر رہے ہیں۔';
  }

  @override
  String get ratingFailed => 'ریٹنگ محفوظ نہیں ہو سکی۔ دوبارہ کوشش کریں۔';

  @override
  String get breathTitle => '4-7-8 سانس';

  @override
  String get breathPattern => '4 سیکنڈ سانس اندر · 7 روکیں · 8 باہر · 4 چکر';

  @override
  String get breathReady => 'تیار';

  @override
  String get breathReadyHelp => 'آرام سے بیٹھیں اور تیار ہوں تو شروع دبائیں۔';

  @override
  String get breathIn => 'سانس اندر';

  @override
  String get breathInHelp => 'ناک سے آہستہ سانس اندر لیں۔';

  @override
  String get breathHold => 'روکیں';

  @override
  String get breathHoldHelp => 'آرام سے سانس روکیں، زور نہ لگائیں۔';

  @override
  String get breathOut => 'سانس باہر';

  @override
  String get breathOutHelp => 'منہ سے آہستہ آہستہ سانس باہر نکالیں۔';

  @override
  String get breathPaused => 'رکا ہوا';

  @override
  String get breathPausedHelp => 'جاری رکھنے کے لیے دوبارہ شروع دبائیں۔';

  @override
  String get breathDone => 'بہت خوب';

  @override
  String get breathDoneHelp =>
      'ایک لمحہ رک کر محسوس کریں کہ اب آپ کیسا محسوس کر رہے ہیں۔';

  @override
  String breathRound(int round, int total) {
    return 'چکر $round از $total';
  }

  @override
  String get breathStart => 'شروع کریں';

  @override
  String get breathResume => 'دوبارہ شروع';

  @override
  String get breathAgain => 'پھر سے شروع کریں';

  @override
  String get breathPause => 'روکیں';

  @override
  String get breathFinish => 'ختم کریں';

  @override
  String get sessionVideo => 'ویڈیو';

  @override
  String get sessionVoice => 'وائس کال';

  @override
  String get sessionChat => 'چیٹ';

  @override
  String get sessionInPerson => 'بالمشافہ';

  @override
  String get bookFree => 'مفت';

  @override
  String bookFeePkr(int fee) {
    return '$fee روپے';
  }

  @override
  String get apptPending => 'انتظار میں';

  @override
  String get apptConfirmed => 'تصدیق شدہ';

  @override
  String get apptRejected => 'ممکن نہیں';

  @override
  String get apptCancelled => 'منسوخ';

  @override
  String get apptCompleted => 'مکمل';

  @override
  String get apptJoin => 'شامل ہوں';

  @override
  String get apptCancel => 'منسوخ کریں';

  @override
  String get apptKeep => 'رہنے دیں';

  @override
  String get apptCancelTitle => 'یہ ملاقات منسوخ کریں؟';

  @override
  String get apptCancelBody =>
      'کاؤنسلر کو بتا دیا جائے گا۔ آپ کبھی بھی دوبارہ بک کر سکتے ہیں۔';

  @override
  String apptPaymentLater(int fee) {
    return 'فیس $fee روپے: ادائیگی کا مرحلہ بعد میں آئے گا (ٹیسٹ موڈ)۔';
  }

  @override
  String get careMySessions => 'آپ کے سیشن';

  @override
  String get careNoSessions => 'کوئی سیشن بک نہیں۔';

  @override
  String get careCounselors => 'یونیورسٹی کاؤنسلرز';

  @override
  String get careNoCounselors => 'ابھی کوئی کاؤنسلر دستیاب نہیں۔';

  @override
  String get careBook => 'نجی سیشن بک کریں';

  @override
  String get careCounselor => 'کاؤنسلر';

  @override
  String get carePrivacy =>
      'بکنگ سے آپ کی ڈائری یا نتائج شیئر نہیں ہوتے۔ شیئرنگ پروفائل میں الگ انتخاب ہے۔';

  @override
  String get bookTitle => 'سیشن بک کریں';

  @override
  String get bookCounselor => 'کاؤنسلر';

  @override
  String get bookType => 'سیشن کی قسم';

  @override
  String get bookDay => 'دن';

  @override
  String get bookTime => 'وقت';

  @override
  String get bookNote => 'ملاقات کی وجہ (اختیاری)';

  @override
  String get bookNoteHelp => 'اسے صرف یہی کاؤنسلر پڑھ سکتا ہے۔';

  @override
  String get bookFeeFree => 'یہ سیشن مفت ہے۔';

  @override
  String bookFeePaid(int fee) {
    return 'فیس: $fee روپے۔ پہلے کاؤنسلر تصدیق کرے گا؛ ادائیگی کا مرحلہ بعد میں آئے گا (ٹیسٹ موڈ)۔';
  }

  @override
  String get bookSubmit => 'درخواست بھیجیں';

  @override
  String get bookSlotTaken => 'یہ وقت ابھی بک ہو گیا۔ کوئی اور وقت چنیں۔';

  @override
  String get bookTooSoon => 'کم از کم 30 منٹ بعد کا وقت چنیں۔';

  @override
  String get bookCounselorGone => 'یہ کاؤنسلر اب دستیاب نہیں۔';

  @override
  String get bookFailed =>
      'درخواست نہیں بھیجی جا سکی۔ انٹرنیٹ دیکھیں اور دوبارہ کوشش کریں۔';

  @override
  String get bookSentTitle => 'درخواست بھیج دی گئی';

  @override
  String get bookSentBody => 'کاؤنسلر کے جواب پر آپ کو اطلاع ملے گی۔';

  @override
  String get bookSeeSessions => 'میرے سیشن دیکھیں';

  @override
  String get consentSharing =>
      'شیئرنگ آن: یہ کاؤنسلر آپ کے نتائج، عادتیں، ڈائری اور چیٹ دیکھ سکتا ہے۔';

  @override
  String get consentNotSharing => 'شیئر نہیں ہو رہا۔';

  @override
  String consentConfirmTitle(String name) {
    return '$name کے ساتھ شیئر کریں؟';
  }

  @override
  String get consentConfirmBody =>
      'شیئرنگ آن ہونے تک وہ آپ کے نتائج، رجحان، عادتیں، ڈائری اور چیٹ دیکھ سکیں گے۔ آپ کبھی بھی بند کر سکتے ہیں؛ یہ فوراً رک جاتی ہے۔';

  @override
  String get consentYes => 'شیئر کریں';

  @override
  String get consentNo => 'منسوخ';

  @override
  String consentOn(String name) {
    return '$name کے ساتھ شیئرنگ آن ہے۔';
  }

  @override
  String consentOff(String name) {
    return '$name کے ساتھ شیئرنگ بند ہو گئی۔';
  }

  @override
  String get profileStudent => 'طالب علم اکاؤنٹ';

  @override
  String get profileLanguage => 'ایپ کی زبان';

  @override
  String get profileLanguageHelp =>
      'جائزے کے سوالات اپنی اسکرین پر کسی اور زبان میں بھی دکھائے جا سکتے ہیں۔';

  @override
  String get profileSharing => 'کاؤنسلرز کے ساتھ شیئرنگ';

  @override
  String get profileSharingHelp =>
      'شروع میں بند ہے۔ صرف اُس کاؤنسلر کے لیے آن کریں جس پر آپ کو بھروسہ ہو۔';

  @override
  String get profileHistory => 'میرے پچھلے جائزے';

  @override
  String get profileLogoutAsk => 'اس فون پر MindEase سے لاگ آؤٹ کریں؟';

  @override
  String get introSkip => 'چھوڑیں';

  @override
  String get introNext => 'اگلا';

  @override
  String get intro2Title => 'دو منٹ میں اپنا جائزہ';

  @override
  String get intro2Body =>
      '10 مختصر سوالوں کے جواب دیں، اپنے دن کے بارے میں لکھیں یا بولیں، اور چاہیں تو نیند، اسکرین ٹائم اور قدم شامل کریں۔';

  @override
  String get intro3Title => 'وجہ جانیں اور مدد پائیں';

  @override
  String get intro3Body =>
      'اپنے دباؤ کی اندازاً سطح اور اس کی بڑی وجوہات آسان الفاظ میں دیکھیں، پھر پُرسکون مواد، سانس کی مشق آزمائیں یا کونسلر سے بات کریں۔';

  @override
  String get authWelcomeSubtitle =>
      'جاری رکھنے کے لیے اکاؤنٹ بنائیں یا سائن اِن کریں۔';

  @override
  String get authSignInTitle => 'سائن اِن';

  @override
  String get authSignInSubtitle => 'طلبہ اور کونسلر یہاں سائن اِن کریں۔';

  @override
  String get authHaveAccount => 'میرا اکاؤنٹ پہلے سے ہے';

  @override
  String get authPasswordIncorrect => 'پاس ورڈ درست نہیں۔ دوبارہ کوشش کریں۔';

  @override
  String get authUnknownEmail =>
      'اس ای میل سے کوئی اکاؤنٹ نہیں۔ پہلے اکاؤنٹ بنائیں۔';

  @override
  String get authInvalidDetails =>
      'کچھ معلومات درست نہیں۔ دیکھ کر دوبارہ کوشش کریں۔';

  @override
  String get authDepartment => 'شعبہ';

  @override
  String get authDepartmentMissing => 'براہ کرم اپنا شعبہ منتخب کریں۔';

  @override
  String get authCounselorSignUpLink =>
      'میں کاؤنسلر ہوں: کاؤنسلر اکاؤنٹ بنائیں';

  @override
  String get authCounselorSignUpTitle => 'کاؤنسلر اکاؤنٹ';

  @override
  String get authCounselorSignUpSubtitle =>
      'طلبہ کے بُک کرنے سے پہلے MindEase ایڈمن آپ کی تفصیلات چیک کرے گا۔';

  @override
  String get authCounselorTitleHelp => 'مثلاً: کلینیکل سائیکالوجسٹ، ایم فل';

  @override
  String get authCounselorTitleMissing => 'براہ کرم اپنی قابلیت یا عہدہ لکھیں۔';

  @override
  String get authCounselorFee => 'فی سیشن فیس روپے میں (0 = مفت)';

  @override
  String get authCounselorFeeInvalid => '0 سے 100000 تک فیس لکھیں۔';

  @override
  String get authCounselorCreate => 'کاؤنسلر اکاؤنٹ بنائیں';

  @override
  String get authNotAvailable => 'یہ ابھی دستیاب نہیں ہے۔';

  @override
  String get notifNewRequest => 'ایک طالب علم نے سیشن کی نئی درخواست بھیجی ہے۔';

  @override
  String get notifStudentCancelled => 'ایک طالب علم نے سیشن منسوخ کر دیا۔';

  @override
  String get notifConsentGiven =>
      'ایک طالب علم نے اپنے اسٹریس لیول آپ کے ساتھ شیئر کرنا شروع کیے۔';

  @override
  String get notifConsentWithdrawn =>
      'ایک طالب علم نے آپ کے ساتھ شیئر کرنا بند کر دیا۔';

  @override
  String get cTabSessions => 'سیشن';

  @override
  String get cTabStudents => 'طلبہ';

  @override
  String get cTabNotes => 'نوٹس';

  @override
  String get cSessionsSub => 'درخواستیں اور سیشن';

  @override
  String get cStudentsSub => 'وہ طلبہ جو اپنے لیول آپ سے شیئر کرتے ہیں';

  @override
  String get cNotesSub => 'نجی نوٹس: صرف آپ پڑھ سکتے ہیں';

  @override
  String get cProfileSub => 'طلبہ کے لیے آپ کا کارڈ';

  @override
  String get cStatToday => 'آج';

  @override
  String get cStatRequests => 'درخواستیں';

  @override
  String get cStatSharing => 'شیئرنگ';

  @override
  String get cRequests => 'نئی درخواستیں';

  @override
  String get cNoRequests => 'کوئی نئی درخواست نہیں۔';

  @override
  String get cUpcoming => 'آنے والے سیشن';

  @override
  String get cNoUpcoming =>
      'کوئی آنے والا سیشن نہیں۔ نئی بُکنگ \"نئی درخواستیں\" میں نظر آئیں گی۔';

  @override
  String get cToComplete => 'ختم ہو گئے: مکمل کا نشان لگائیں';

  @override
  String get cPast => 'پچھلے سیشن';

  @override
  String get cNoPast => 'ابھی کوئی پچھلا سیشن نہیں۔';

  @override
  String get cAccept => 'قبول کریں';

  @override
  String get cDecline => 'انکار کریں';

  @override
  String get cComplete => 'مکمل کا نشان لگائیں';

  @override
  String get cAccepted => 'سیشن قبول ہو گیا۔ طالب علم کو بتا دیا گیا۔';

  @override
  String get cDeclined => 'درخواست سے انکار ہو گیا۔ طالب علم کو بتا دیا گیا۔';

  @override
  String get cCompleted => 'مکمل کا نشان لگ گیا۔';

  @override
  String get cNotAllowed =>
      'یہ سیشن اب تبدیل نہیں ہو سکتا۔ فہرست اپ ڈیٹ ہو گئی۔';

  @override
  String get cAcceptTitle => 'یہ سیشن قبول کریں؟';

  @override
  String get cMeetingLink => 'میٹنگ لنک (اختیاری)';

  @override
  String get cMeetingLinkHelp => 'https:// سے شروع ہو، مثلاً Jitsi Meet لنک۔';

  @override
  String get cLinkInvalid => 'لنک https:// سے شروع ہونا چاہیے';

  @override
  String get cDeclineTitle => 'اس درخواست سے انکار کریں؟';

  @override
  String get cDeclineBody =>
      'طالب علم کو بتا دیا جائے گا اور وہ دوسرا وقت چن سکتا ہے۔';

  @override
  String get cGoBack => 'واپس';

  @override
  String get cStudent => 'طالب علم';

  @override
  String cStudentNote(String note) {
    return 'طالب علم کا نوٹ: $note';
  }

  @override
  String get cPaid => 'ادا شدہ';

  @override
  String get cUnpaid => 'ابھی ادا نہیں ہوا';

  @override
  String get cSharedHelp =>
      'یہاں صرف وہ طلبہ نظر آتے ہیں جنہوں نے آپ کے لیے شیئرنگ آن کی۔ آپ صرف ان کا اسٹریس لیول اور رجحان دیکھتے ہیں، ڈائری یا چیٹ کبھی نہیں۔';

  @override
  String get cNoStudents => 'ابھی کوئی طالب علم آپ کے ساتھ شیئر نہیں کر رہا۔';

  @override
  String cSharingSince(String date) {
    return '$date سے شیئر کر رہے ہیں';
  }

  @override
  String get cLevelsTitle => 'دن بہ دن اسٹریس لیول';

  @override
  String get cLatest => 'تازہ ترین اندازاً لیول';

  @override
  String get cNoResults => 'ابھی کوئی چیک اِن شیئر نہیں ہوا۔';

  @override
  String get cNoLonger => 'یہ طالب علم اب آپ کے ساتھ شیئر نہیں کر رہا۔';

  @override
  String cScore(String score) {
    return 'اسکور $score';
  }

  @override
  String get cOnlyLevels => 'ڈائری اور چیٹ طالب علم تک ہی نجی رہتی ہیں۔';

  @override
  String get cNewNote => 'نیا نوٹ';

  @override
  String get cEditNote => 'نوٹ میں ترمیم';

  @override
  String get cNoteHint => 'سیشن میں جو محسوس کیا وہ لکھیں…';

  @override
  String get cNoteSave => 'نوٹ محفوظ کریں';

  @override
  String get cNoteUpdate => 'نوٹ اپ ڈیٹ کریں';

  @override
  String get cNoteSaved => 'نوٹ محفوظ ہو گیا۔';

  @override
  String get cNoteDeleted => 'نوٹ حذف ہو گیا۔';

  @override
  String get cNoteDeleteTitle => 'یہ نوٹ حذف کریں؟';

  @override
  String get cDelete => 'حذف کریں';

  @override
  String get cNoNotes => 'ابھی کوئی نوٹ نہیں۔';

  @override
  String get cNoNoteStudents => 'سیشن قبول کرنے کے بعد آپ نوٹ لکھ سکتے ہیں۔';

  @override
  String get cNoteEmpty => 'پہلے نوٹ لکھیں۔';

  @override
  String get cVerified => 'MindEase سے تصدیق شدہ';

  @override
  String get cFee => 'فیس';

  @override
  String get cWaitingTitle => 'منظوری کا انتظار';

  @override
  String get cWaitingBody =>
      'شامل ہونے کا شکریہ۔ MindEase ایڈمن ہر کاؤنسلر اکاؤنٹ کو استعمال سے پہلے چیک کرتا ہے۔ براہ کرم بعد میں دوبارہ دیکھیں۔';

  @override
  String get cWaitingCheck => 'دوبارہ دیکھیں';

  @override
  String get cWaitingYourDetails => 'آپ کی تفصیلات';

  @override
  String get cAccount => 'کاؤنسلر اکاؤنٹ';

  @override
  String get authPasswordWeak =>
      'کمزور پاس ورڈ۔ براہِ کرم نیچے دیے گئے تمام اصول پورے کریں۔';

  @override
  String pwStrength(String level) {
    return 'پاس ورڈ کی مضبوطی: $level';
  }

  @override
  String get pwWeak => 'کمزور';

  @override
  String get pwMedium => 'درمیانہ';

  @override
  String get pwStrong => 'مضبوط';

  @override
  String get pwNeeds => 'ابھی یہ باقی ہے:';

  @override
  String get pwAllRules => 'تمام اصول پورے ہیں';

  @override
  String get pwRuleUpper => 'ایک بڑا انگریزی حرف (A–Z)';

  @override
  String get pwRuleLower => 'ایک چھوٹا انگریزی حرف (a–z)';

  @override
  String get pwRuleDigit => 'ایک ہندسہ (0–9)';

  @override
  String get pwRuleSpecial => 'ایک خاص نشان (! @ # - …)';

  @override
  String get authNameLettersOnly => 'براہ کرم اپنا نام صرف حروف میں لکھیں۔';

  @override
  String get authAge => 'عمر';

  @override
  String authAgeMissing(int min, int max) {
    return 'براہ کرم اپنی عمر منتخب کریں ($min سے $max)۔';
  }

  @override
  String get deptCs => 'کمپیوٹر سائنس';

  @override
  String get deptSe => 'سافٹ ویئر انجینئرنگ';

  @override
  String get deptEce => 'الیکٹریکل اینڈ کمپیوٹر انجینئرنگ';

  @override
  String get deptMe => 'مکینیکل انجینئرنگ';

  @override
  String get deptCe => 'سول انجینئرنگ';

  @override
  String get deptMs => 'مینجمنٹ سائنسز';

  @override
  String get deptMath => 'ریاضی';

  @override
  String get deptPhy => 'فزکس';

  @override
  String get deptHum => 'ہیومینیٹیز';

  @override
  String get deptOther => 'دیگر';

  @override
  String get authConfirmPassword => 'پاس ورڈ دوبارہ لکھیں';

  @override
  String get authFormIncomplete => 'آگے بڑھنے کے لیے ہر خانہ درست بھریں۔';

  @override
  String get authCheckEmailTitle => 'اپنا ان باکس دیکھیں';

  @override
  String authCheckEmailBody(String email) {
    return 'ہم نے $email پر ایک لنک بھیجا ہے۔ اپنا ان باکس (اور اسپیم فولڈر) دیکھیں اور اسی فون پر لنک کھول کر اپنا اکاؤنٹ کنفرم کریں۔';
  }

  @override
  String get authResend => 'ای میل دوبارہ بھیجیں';

  @override
  String authResendIn(int seconds) {
    return '$seconds سیکنڈ بعد دوبارہ بھیجیں';
  }

  @override
  String get authResent => 'دوبارہ بھیج دی گئی۔ براہ کرم اپنا ان باکس دیکھیں۔';

  @override
  String get authRateLimited =>
      'تھوڑی دیر میں بہت زیادہ ای میلز۔ براہ کرم ایک منٹ انتظار کر کے دوبارہ کوشش کریں۔';

  @override
  String get authLinkProblemTitle => 'یہ لنک اب کام نہیں کرتا';

  @override
  String get authLinkExpiredBody =>
      'یہ لنک ختم ہو چکا ہے یا پہلے استعمال ہو چکا ہے۔ اگر آپ اپنی ای میل کنفرم کر چکے ہیں تو بس سائن اِن کریں۔ ورنہ نیچے سے نیا لنک منگوائیں۔';

  @override
  String get authLinkInvalidBody =>
      'اس لنک میں کوئی مسئلہ ہے۔ براہ کرم نیچے سے نیا لنک منگوائیں۔';

  @override
  String get authSendNewConfirmLink => 'نیا تصدیقی لنک بھیجیں';

  @override
  String get authSendNewResetLink => 'نیا ری سیٹ لنک بھیجیں';

  @override
  String get authNewPasswordSavedSignIn =>
      'آپ کا نیا پاس ورڈ محفوظ ہو گیا ہے۔ براہ کرم اس سے سائن اِن کریں۔';

  @override
  String get profileEdit => 'پروفائل میں تبدیلی';

  @override
  String get profileSave => 'محفوظ کریں';

  @override
  String get profileSaved => 'پروفائل محفوظ ہو گئی';

  @override
  String get profileSaveFailed =>
      'محفوظ نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get profileNotSet => 'ابھی شامل نہیں';

  @override
  String get profileCompleteTitle => 'اپنی پروفائل مکمل کریں';

  @override
  String get profileCompleteBody =>
      'اپنی عمر اور شعبہ شامل کریں۔ آپ انہیں کسی بھی وقت پروفائل میں بدل سکتے ہیں۔';

  @override
  String get profileCompleteSkip => 'ابھی نہیں';

  @override
  String get netOfflineBanner => 'انٹرنیٹ کنکشن نہیں ہے';

  @override
  String get netServerDownBanner => 'اس وقت مائنڈ ایز سے رابطہ نہیں ہو رہا';

  @override
  String get netOfflineBody =>
      'انٹرنیٹ کنکشن نہیں ہے۔ آپ کا کام اسی فون پر محفوظ ہے۔ کنکٹ ہو کر دوبارہ کوشش کریں۔';

  @override
  String get netServerDownBody =>
      'آپ آن لائن ہیں، لیکن مائنڈ ایز کا سرور جواب نہیں دے رہا۔ تھوڑی دیر بعد دوبارہ کوشش کریں۔';

  @override
  String get netTimeout =>
      'سرور بہت دیر لگا رہا ہے۔ براہ کرم دوبارہ کوشش کریں۔';

  @override
  String get netNeedsInternet =>
      'اس کے لیے انٹرنیٹ چاہیے۔ کنکٹ ہو کر دوبارہ کوشش کریں۔';

  @override
  String get netBackOnline => 'دوبارہ آن لائن';

  @override
  String get netDraftRestored => 'آپ نے پہلے جو لکھا تھا وہ محفوظ رکھا گیا۔';

  @override
  String homeHelloName(String name) {
    return 'السلام علیکم، $name';
  }

  @override
  String get pwChangeTitle => 'پاس ورڈ تبدیل کریں';

  @override
  String get pwChangeSub =>
      'اپنا موجودہ پاس ورڈ لکھیں، پھر نیا پاس ورڈ دو بار لکھیں۔';

  @override
  String get pwCurrent => 'موجودہ پاس ورڈ';

  @override
  String get pwChangeSave => 'پاس ورڈ تبدیل کریں';

  @override
  String get pwChanged =>
      'آپ کا پاس ورڈ تبدیل ہو گیا۔ اگلی بار نئے پاس ورڈ سے سائن اِن کریں۔';

  @override
  String get pwWrongCurrent => 'موجودہ پاس ورڈ درست نہیں ہے۔';

  @override
  String get pwChangeFailed =>
      'پاس ورڈ تبدیل نہیں ہو سکا۔ براہِ کرم دوبارہ کوشش کریں۔';

  @override
  String get pwTooMany => 'بہت زیادہ کوششیں۔ ایک منٹ رک کر دوبارہ کوشش کریں۔';
}

/// The translations for Urdu, using the Latin script (`ur_Latn`).
class AppLocalizationsUrLatn extends AppLocalizationsUr {
  AppLocalizationsUrLatn() : super('ur_Latn');

  @override
  String get notDiagnosis =>
      'MindEase aam madad deta hai aur yeh koi tibbi tashkhees nahin hai.';

  @override
  String get commonRetry => 'Dobara koshish karein';

  @override
  String get commonLoading => 'Load ho raha hai…';

  @override
  String get checkinTitle => 'Aaj ka check-in';

  @override
  String get checkinIntro => '10 mukhtasar sawalaat, taqreeban 2 minute';

  @override
  String get checkinStart => 'Shuru karein';

  @override
  String get checkinContinue => 'Jaari rakhein';

  @override
  String checkinProgressSoFar(int answered, int total) {
    return '$total mein se $answered ke jawab diye';
  }

  @override
  String get checkinDoneTitle => 'Aaj ke liye mukammal';

  @override
  String get checkinDoneBody =>
      'Aap ne aaj ke sawalaat mukammal kar liye. Aap naye sawalaat ke saath dobara de sakte hain; aaj ke liye aakhri koshish gini jaye gi.';

  @override
  String get checkinSeeResult => 'Mera natija dekhein';

  @override
  String checkinProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get checkinInstruction =>
      'Sochein ke haal hi mein aap ne kaisa mehsoos kiya hai.';

  @override
  String get checkinLanguageLabel => 'Sawal ki zaban';

  @override
  String get checkinLangEn => 'EN';

  @override
  String get checkinLangUr => 'اردو';

  @override
  String get checkinLangRoman => 'Roman';

  @override
  String get checkinShowAllThree => 'Teenon zabanein dikhayein';

  @override
  String get checkinBack => 'Peechhe';

  @override
  String get checkinNext => 'Aage';

  @override
  String get checkinReviewAction => 'Jawabaat dekhein';

  @override
  String get checkinSaving => 'Mehfooz ho raha hai…';

  @override
  String get checkinSaveFailed =>
      'Aap ka jawab mehfooz nahin hua. Barah-e-karam apna internet dekhein aur dobara koshish karein.';

  @override
  String get checkinReviewTitle => 'Apne jawabaat dekhein';

  @override
  String get checkinReviewHint => 'Jawab badalne ke liye us par tap karein.';

  @override
  String get checkinNotAnswered => 'Jawab nahin diya';

  @override
  String get checkinSubmit => 'Jama karein';

  @override
  String checkinSubmitBlocked(int total) {
    return 'Pehle tamam $total sawalaat ke jawab dein.';
  }

  @override
  String get checkinResultTitle => 'Aap ke sawalnamay ka natija';

  @override
  String get checkinResultScore => 'Sawalnamay ka score';

  @override
  String get checkinResultOutOf => '100 mein se';

  @override
  String get checkinResultLevel => 'Zehni dabao ki andazan satah';

  @override
  String get checkinResultOnlyQuestions =>
      'Yeh sirf aap ke 10 jawabaat par mabni hai. Diary aur aadaat ke saath mukammal natija agle marhale mein aayega.';

  @override
  String get checkinFinish => 'Theek hai';

  @override
  String get levelLow => 'Kam';

  @override
  String get levelModerate => 'Darmiyani';

  @override
  String get levelHigh => 'Zyada';

  @override
  String get diaryTitle => 'Aaj ki diary';

  @override
  String get diaryIntro =>
      'Apne din ke baare mein chand lines likhein, English, Urdu ya Roman Urdu mein. Ye ikhtiyari hai.';

  @override
  String get diaryHint => 'Aap ka din kaisa guzra? Aap ke zehan mein kya hai?';

  @override
  String get diaryLanguage => 'Zaban';

  @override
  String get diarySave => 'Diary mehfooz karein';

  @override
  String get diaryUpdate => 'Tabdeeliyan mehfooz karein';

  @override
  String get diaryTooShort =>
      'Aap ki diary score mein shamil karne ke liye bohat mukhtasar thi. Yeh mehfooz hai, aur aap ka nateeja aap ke jawabaat aur aadaat se banta hai.';

  @override
  String get checkinTooShort =>
      'Tajweez ke liye aap ke alfaaz bohat kam thay. Baraye meherbani khud aik jawab chunein.';

  @override
  String get diarySaved => 'Diary mehfooz ho gayi';

  @override
  String get diaryTopics => 'Jin mauzuaat ka zikr hua';

  @override
  String get diaryContinue => 'Aage';

  @override
  String get diarySkip => 'Diary chor dein';

  @override
  String get diaryPrivate =>
      'Aap ki diary niji hai. Ise sirf aap parh sakte hain, jab tak aap khud kisi counselor ke saath share na karein.';

  @override
  String get helpTitle =>
      'Aap ahem hain, aur aap ko ye akele bardasht nahi karna.';

  @override
  String get helpTrusted =>
      'Abhi kisi aise shakhs se baat karein jis par aap bharosa karte hain, koi dost ya ghar ka fard.';

  @override
  String get helpCounselor => 'Apni university ke counselor se baat karein.';

  @override
  String get helpHelpline =>
      'Mental health helpline par call karein. (Numbers check karne ke baad shamil kiye jayenge.)';

  @override
  String get helpEmergency =>
      'Agar aap foran khatre mein hain to emergency service ko call karein.';

  @override
  String get helpNotEmergency => 'MindEase emergency service nahi hai.';

  @override
  String get helpClose => 'Band karein';

  @override
  String get reviewDiaryTitle => 'Aaj ki diary';

  @override
  String get reviewDiaryEmpty =>
      'Abhi koi diary nahi. Aap jama karne ke baad ya abhi likh sakte hain.';

  @override
  String get reviewDiaryWrite => 'Diary likhein';

  @override
  String get topic_studies => 'Parhai / imtihan';

  @override
  String get topic_exams => 'Imtihan';

  @override
  String get topic_sleep => 'Neend';

  @override
  String get topic_family => 'Ghar wale';

  @override
  String get topic_friends => 'Dost';

  @override
  String get topic_money => 'Paise';

  @override
  String get topic_health => 'Sehat / jism';

  @override
  String get topic_assignments => 'Assignments / deadline';

  @override
  String get topic_work => 'Kaam / naukri';

  @override
  String get topic_caregiving => 'Bachon ya rishtedaron ki dekh bhaal';

  @override
  String get topic_relationships => 'Rishte / dost';

  @override
  String get topic_future => 'Mustaqbil / career';

  @override
  String get topic_loneliness => 'Tanhai';

  @override
  String get topic_good_mood => 'Acha mood';

  @override
  String get topic_rest => 'Aram / sukoon';

  @override
  String get topic_social => 'Doston / ghar walon ke sath waqt';

  @override
  String get topic_exercise => 'Warzish / bahar waqt';

  @override
  String get topic_faith => 'Ibadat / dua';

  @override
  String get moodCalm =>
      'Koi dabao nazar nahi aaya — aik pursukoon din lagta hai';

  @override
  String get moodOrdinary =>
      'Aik aam din — koi pareshan kun baat nazar nahi aayi';

  @override
  String get topic_other => 'Aam dabao';

  @override
  String get explainTitle => 'Ye natija kyun?';

  @override
  String get explainDiaryTitle => 'Diary ka ye score kyun?';

  @override
  String get explainChartHint =>
      'Oopar jane wali pattiyon ne dabao barhaya. Neeche jane wali pattiyon ne ise kam karne mein madad ki.';

  @override
  String get explainRaised => 'izafa';

  @override
  String get explainLowered => 'madad';

  @override
  String get explainNoWords =>
      'Aap ki diary mein koi khaas lafz numayan nahi tha.';

  @override
  String get explainPreviewTitle => 'Aaj ka aap ka natija';

  @override
  String get explainPreviewNote =>
      'Sawalnama, diary aur aadaat mil kar. Chhore gaye hisse shamil nahi kiye jate.';

  @override
  String get checkinWriteInstead => 'Khud likhein';

  @override
  String get checkinWriteHint =>
      'Apne alfaaz mein jawab dein (English, Urdu ya Roman Urdu)';

  @override
  String get checkinGetSuggestion => 'Jawab tajweez karein';

  @override
  String checkinSuggested(String option) {
    return 'Tajweez: $option';
  }

  @override
  String get checkinSuggestionNote =>
      'Ye hamare text model ki sirf ek tajweez hai. Faisla aap ka hai.';

  @override
  String get checkinConfirm => 'Tasdeeq karein';

  @override
  String get checkinChange => 'Badlein';

  @override
  String get checkinPickOption =>
      'Barah-e-karam wo jawab chunein jo sab se mauzoon ho.';

  @override
  String get checkinWrittenSaved => 'Aap ke alfaaz ke saath mehfooz ho gaya.';

  @override
  String get diaryRecord => 'Awaaz record karein';

  @override
  String get diaryStop => 'Rokein';

  @override
  String diaryRecording(String time) {
    return 'Recording… $time / 2:00';
  }

  @override
  String get diaryConverting => 'Text mein badal rahe hain…';

  @override
  String get diaryVoiceCheck =>
      'Mehfooz karne se pehle text dekhein aur ghalat alfaaz theek kar lein.';

  @override
  String get diaryMicDenied =>
      'Awaaz ke liye MindEase ko microphone ki ijazat chahiye. Aap phir bhi diary likh sakte hain.';

  @override
  String get diaryOpenSettings => 'Settings';

  @override
  String get diaryVoiceDown =>
      'Awaaz abhi dastiyab nahi. Baraye meherbani apni diary likh dein.';

  @override
  String get chatTitle => 'Baat karein';

  @override
  String get chatNew => 'Nayi chat';

  @override
  String get chatHint =>
      'Kuch bhi poochein ya likhein aap kaisa mehsoos kar rahe hain…';

  @override
  String get chatSend => 'Bhejein';

  @override
  String get chatAiLabel => 'AI ka likha hua';

  @override
  String get chatEmpty =>
      'Assalam o Alaikum! Main MindEase ka madadgar hoon. Parhai, imtihan, waqt ki planning, sehatmand aadaat, rishton ya career ke baare mein poochein — ya bas batayein aap ka din kaisa guzra.';

  @override
  String get chatUseResult => 'Mera taaza nateeja istemal karein';

  @override
  String get chatUseResultHelp =>
      'Madadgar ko sirf aap ka stress level aur aham wajoohat batayi jati hain, diary kabhi nahi.';

  @override
  String get chatTalkCounselor => 'Counselor se baat karein';

  @override
  String get chatSuggestCounselor =>
      'University ka counselor is mein madad kar sakta hai.';

  @override
  String get chatTyping => 'Madadgar likh raha hai…';

  @override
  String get chatBusy =>
      'Madadgar masroof hai, baraye meherbani ek minute baad dobara koshish karein.';

  @override
  String get chatLimit =>
      'Aaj ki chat ki hadd poori ho gayi. Kal dobara aayein ya counselor se baat karein.';

  @override
  String get chatCounselorSoon => 'Counselor ki booking jald aa rahi hai.';

  @override
  String get communityTitle => 'Community';

  @override
  String get communityNewPost => 'Nayi post';

  @override
  String get communityMyPosts => 'Meri posts';

  @override
  String get communityEmpty => 'Abhi koi post nahi. Sab se pehle aap likhein.';

  @override
  String get communityMyEmpty => 'Aap ne abhi koi post nahi ki.';

  @override
  String communityPostAs(String alias) {
    return 'Aap $alias ke naam se likhein ge. Aap ka asal naam kabhi nahi dikhaya jata.';
  }

  @override
  String get communityRules =>
      'Meherbani se baat karein. Naam, phone number ya zaati maloomat na likhein. Na-munasib post report ki ja sakti hai.';

  @override
  String get communityHint => 'Jo dil mein hai woh likhein…';

  @override
  String get communityPublish => 'Post karein';

  @override
  String get communitySave => 'Mehfooz karein';

  @override
  String get communityEdit => 'Tabdeel karein';

  @override
  String get communityDelete => 'Delete karein';

  @override
  String get communityDeleteConfirm => 'Yeh post delete karein?';

  @override
  String get communityCancel => 'Cancel';

  @override
  String get communityNotPublished => 'Aap ki post publish nahi hui.';

  @override
  String get communityEditNotSaved => 'Aap ki tabdeeli mehfooz nahi hui.';

  @override
  String get communityPosted => 'Post ho gayi.';

  @override
  String get communityReport => 'Report karein';

  @override
  String get communityReportTitle => 'Aap ise kyun report kar rahe hain?';

  @override
  String get communityReportSent =>
      'Shukriya. Jaaize tak yeh chhupa diya gaya hai.';

  @override
  String get communityReasonUnkind => 'Badtameezi ya tang karna';

  @override
  String get communityReasonHarmful => 'Nuqsan deh ya khatarnak';

  @override
  String get communityReasonSpam => 'Spam ya ishtehar';

  @override
  String get communityReasonPrivate => 'Zaati maloomat';

  @override
  String get communityReasonOther => 'Kuch aur';

  @override
  String get communityReplies => 'Jawabat';

  @override
  String get communityReplyHint => 'Meherban jawab likhein…';

  @override
  String get communityReplySend => 'Jawab dein';

  @override
  String get communitySupport => 'Himayat';

  @override
  String get communityCounselor => 'Counselor';

  @override
  String get communityStatusHeld => 'Publish nahi hui';

  @override
  String get communityStatusReview => 'Jaaize mein';

  @override
  String get communityStatusRemoved => 'Hata di gayi';

  @override
  String get checkinAgain => 'Dobara dein';

  @override
  String checkinAttemptsToday(int count) {
    return 'Aaj mukammal: $count';
  }

  @override
  String get checkinHistory => 'Mere pichhle check-ins';

  @override
  String get checkinHistoryEmpty => 'Abhi koi mukammal check-in nahi.';

  @override
  String checkinAttempt(int n) {
    return 'Koshish $n';
  }

  @override
  String get checkinCountsForDay => 'Is din ke liye gina gaya';

  @override
  String get chatMyChats => 'Meri chats';

  @override
  String get chatNoChats => 'Abhi koi chat nahi. Nayi shuru karein.';

  @override
  String get chatUntitled => 'Nayi chat';

  @override
  String get chatDelete => 'Chat delete karein';

  @override
  String get chatDeleteConfirm =>
      'Yeh chat delete karein? Is ke messages hamesha ke liye mit jayenge.';

  @override
  String get chatDeleteYes => 'Delete';

  @override
  String get chatCancel => 'Cancel';

  @override
  String get chatRecord => 'Bol kar message likhein';

  @override
  String get chatStopRecording => 'Rokein aur text banayein';

  @override
  String chatRecording(String time) {
    return 'Recording… $time / 2:00';
  }

  @override
  String get chatConverting => 'Text mein badal rahe hain…';

  @override
  String get chatVoiceCheck =>
      'Bhejne se pehle text dekhein aur ghalat alfaaz theek kar lein.';

  @override
  String get chatMicDenied =>
      'Awaaz ke message ke liye MindEase ko microphone ki ijazat chahiye. Aap phir bhi likh sakte hain.';

  @override
  String get chatVoiceDown =>
      'Awaaz abhi dastiyab nahi. Baraye meherbani apna message likh dein.';

  @override
  String get chatListen => 'Parh kar sunayein';

  @override
  String get chatStopListening => 'Sunana rokein';

  @override
  String get chatNoVoice =>
      'Is phone mein is zaban ki awaaz nahi hai. Phone ki text-to-speech settings mein install karein.';

  @override
  String get commonError =>
      'Kuch ghalat ho gaya. Baraye meherbani dobara koshish karein.';

  @override
  String get chatDeleted => 'Chat delete ho gayi';

  @override
  String get checkinHistoryStart => 'Check-in shuru karein';

  @override
  String get brandBreathe => 'Saans lein';

  @override
  String get brandReflect => 'Sochein';

  @override
  String get brandHeal => 'Sukoon paayein';

  @override
  String get splashCompanion => 'Zehni sukoon mein aap ka saathi ♡';

  @override
  String get introTitle => 'Achi cheezein waqt leti hain…';

  @override
  String get introBody =>
      'Aik naram aur private jagah: apne stress ka jaiza lein, rozana ki achi aadatein banayein aur university mein madad payein.';

  @override
  String get introStart => 'Chalein shuru karein';

  @override
  String get authWelcome => 'Aap ki pur-sukoon jagah mein khush aamdeed';

  @override
  String get authChooseRole => 'Batayein aap kaise aage barhna chahte hain.';

  @override
  String get authRoleStudent => 'Student';

  @override
  String get authRoleStudentHelp =>
      'Check-in karein, aadatein banayein aur madad payein.';

  @override
  String get authRoleCounselor => 'Counselor';

  @override
  String get authRoleCounselorHelp =>
      'Session sambhalein aur students ki madad karein.';

  @override
  String get authStudentTitle => 'Student sign in';

  @override
  String get authStudentSubtitle =>
      'Apne zehan ke liye aik pur-sukoon lamha lein aur aaj ka check-in karein.';

  @override
  String get authCounselorTitle => 'Counselor sign in';

  @override
  String get authCounselorQualification => 'Qualification / title';

  @override
  String get authCounselorSubtitle =>
      'Session sambhalein aur un students ki madad karein jinhon ne aap se waqt liya.';

  @override
  String get authCounselorNote =>
      'Counselor bhi account bana sakte hain. MindEase admin har counselor account ko istemal se pehle check karta hai.';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authShowPassword => 'Password dikhayein';

  @override
  String get authHidePassword => 'Password chhupayein';

  @override
  String get authEmailInvalid =>
      'Baraye meharbani sahi email likhein, jaise name@example.com.';

  @override
  String get authPasswordMissing => 'Baraye meharbani password likhein.';

  @override
  String get authSignIn => 'Sign in karein';

  @override
  String get authForgot => 'Password bhool gaye?';

  @override
  String get authNewStudent => 'Naye student? Account banayein';

  @override
  String get authWrongPassword => 'Email ya password sahi nahi.';

  @override
  String get authEmailNotConfirmed =>
      'Aap ki email abhi confirm nahi hui. Hamara bheja hua link kholein, ya usay dobara bhejein.';

  @override
  String get authEmailTaken =>
      'Is email se account pehle se mojood hai. Sign in karein.';

  @override
  String get authFailed =>
      'Sign in nahi ho saka. Internet check karein aur dobara koshish karein.';

  @override
  String get authNotStudent => 'Yeh student account nahi. “Counselor” chunein.';

  @override
  String get authNotCounselor =>
      'Yeh counselor account nahi. “Student” chunein.';

  @override
  String get authAdminUseWeb =>
      'Admin account is app ki bajaye MindEase admin website istemal karte hain.';

  @override
  String get authProfileMissing =>
      'Aap ka account abhi tayyar nahi. Baad mein koshish karein ya MindEase team se raabta karein.';

  @override
  String get authSuspended =>
      'Yeh account suspend hai. MindEase team se raabta karein.';

  @override
  String get authSignUpTitle => 'Student account banayein';

  @override
  String get authSignUpSubtitle =>
      'Stress check-in aur madad ke liye aap ki private jagah.';

  @override
  String get authFullName => 'Poora naam';

  @override
  String get authNameMissing => 'Baraye meharbani apna naam likhein.';

  @override
  String authPasswordRule(int count) {
    return 'Kam az kam $count huroof';
  }

  @override
  String get authAgree =>
      'Main samajhta/samajhti hoon ke MindEase aam madad deta hai aur yeh tibbi tashkhees nahi.';

  @override
  String get authAgreeMissing =>
      'Aage barhne ke liye khane par nishan lagayein.';

  @override
  String get authCreateAccount => 'Account banayein';

  @override
  String get authSignUpDone => 'Account ban gaya';

  @override
  String get authSignUpDoneBody =>
      'Agar email aayi hai to pehle confirm karein, phir student ke taur par sign in karein.';

  @override
  String get authBackToLogin => 'Sign in par wapas';

  @override
  String get authResetTitle => 'Password dobara banayein';

  @override
  String get authResetSubtitle =>
      'Hum aap ko naya password banane ka link email karenge.';

  @override
  String get authResetSend => 'Link bhejein';

  @override
  String get authResetSent =>
      'Agar is email ka account hai to link bhej diya gaya hai.';

  @override
  String get authNewPasswordTitle => 'Naya password banayein';

  @override
  String get authNewPasswordSubtitle =>
      'Apne account ke liye naya password chunein.';

  @override
  String get authNewPassword => 'Naya password';

  @override
  String get authNewPasswordRepeat => 'Naya password dobara likhein';

  @override
  String get authPasswordsDiffer => 'Password aik jaise nahi hain.';

  @override
  String get authNewPasswordSave => 'Naya password save karein';

  @override
  String get authNewPasswordSaved => 'Aap ka naya password save ho gaya hai.';

  @override
  String get authSamePassword =>
      'Barah-e-karam aisa password chunein jo pehle istemal na hua ho.';

  @override
  String get tabHome => 'Home';

  @override
  String get tabHabits => 'Aadatein';

  @override
  String get tabLibrary => 'Library';

  @override
  String get tabCare => 'Madad';

  @override
  String get tabProfile => 'Profile';

  @override
  String get homeHello => 'Assalam o Alaikum';

  @override
  String get homeHelloSub => 'Aahista se saans lein. Aaj aap kaise hain?';

  @override
  String get tabHabitsTitle => 'Aap ki aadatein';

  @override
  String get tabHabitsSub => 'Neend, screen time aur qadam';

  @override
  String get tabLibraryTitle => 'Wellness library';

  @override
  String get tabLibrarySub =>
      'Sukoon ke liye mukhtasar mashqein, articles aur awazein';

  @override
  String get tabCareTitle => 'Madad aur sahara';

  @override
  String get tabCareSub => 'University counselor se baat karein';

  @override
  String get tabProfileTitle => 'Profile aur privacy';

  @override
  String get tabProfileSub => 'Aap ka account, zubaan aur sharing';

  @override
  String get homeCheckinTitle => 'Rozana check-in';

  @override
  String get homeCheckinBody =>
      '10 mukhtasar sawal, aap ki diary aur aadatein. Taqreeban 5 minute.';

  @override
  String get homeStartCheckin => 'Check-in shuru karein';

  @override
  String get homeYourLevel => 'Aap ke stress ka level';

  @override
  String get homeWhy => 'Kyun?';

  @override
  String get homeNoResult =>
      'Abhi koi result nahi. Pehle check-in ke baad aap ke stress ka andaazan level yahan nazar aaye ga.';

  @override
  String homeLevelFrom(String date) {
    return '$date ke check-in se';
  }

  @override
  String get homeDiary => 'Private diary';

  @override
  String get homeDiarySub =>
      'Apne din ke baare mein likhein ya bolein — sirf aap parh sakte hain';

  @override
  String get homeChat => 'Baat karein';

  @override
  String get homeChatSub => 'MindEase assistant (AI) se baat karein';

  @override
  String get homeBreathing => 'Fori sukoon: 4-7-8 saans';

  @override
  String get homeBreathingSub => '4 second saans andar · 7 rokein · 8 bahar';

  @override
  String get homeCare => 'Counselor se baat karein';

  @override
  String get homeCareSub => 'Private session book karein';

  @override
  String get homeCommunity => 'Community';

  @override
  String get homeCommunitySub => 'Doosre students se gumnaam sahara';

  @override
  String get notifTitle => 'Notifications';

  @override
  String get notifEmpty => 'Koi nayi notification nahi.';

  @override
  String get notifBooked => 'Aap ki appointment ki darkhwast bhej di gayi.';

  @override
  String get notifConfirmed => 'Aap ki appointment confirm ho gayi.';

  @override
  String get notifRejected =>
      'Counselor yeh waqt nahi le sake. Koi aur waqt chunein.';

  @override
  String get notifCancelled => 'Aik appointment cancel ho gayi.';

  @override
  String get notifCompleted => 'Aik appointment mukammal ho gayi.';

  @override
  String get notifOther => 'Aap ke liye aik update hai.';

  @override
  String get counselorPortalTitle => 'Counselor portal';

  @override
  String get counselorPortalSub => 'Students ki madad karne ka shukriya';

  @override
  String get profileLogout => 'Log out';

  @override
  String get resultOutOf100 => '/ 100';

  @override
  String trendsTitle(int days) {
    return 'Pichle $days din';
  }

  @override
  String get trends7d => '7d';

  @override
  String get trends30d => '30d';

  @override
  String get trendsEmpty =>
      'Aap ke check-ins ke baad progress yahan nazar aaye gi.';

  @override
  String trendsAverage(String score) {
    return 'Average: $score';
  }

  @override
  String get habitsTitle => 'Aaj ki aadatein';

  @override
  String get habitsStep => 'Check-in · aadatein';

  @override
  String get habitsIntro =>
      'Aaj ki neend, screen time aur qadam likhein. Jo maloom na ho woh chhor dein.';

  @override
  String get habitsSleep => 'Neend';

  @override
  String get habitsSleepHint => 'Pichli raat kitne ghante soye (maslan 6.5)';

  @override
  String get habitsSleepField => 'Neend ke ghante';

  @override
  String get habitsScreen => 'Screen time';

  @override
  String get habitsScreenHint => 'Phone aur computer, parhai ke ilawa';

  @override
  String get habitsHours => 'Ghante';

  @override
  String get habitsMinutes => 'Minute';

  @override
  String get habitsSteps => 'Qadam';

  @override
  String get habitsStepsHint => 'Apne phone ya ghari se';

  @override
  String get habitsStepsField => 'Aaj ke qadam';

  @override
  String get habitsSkipped => 'Chhor diya';

  @override
  String get habitsClear => 'Mitayein';

  @override
  String get habitsPhoneNote =>
      'Aadatein aap ke result ka aik hissa hain. Chhori gayi aadatein shamil nahi hotin.';

  @override
  String get habitsSleepInvalid =>
      'Neend 0 se 24 ghante ke darmiyan honi chahiye.';

  @override
  String get habitsScreenInvalid =>
      'Screen time zyada se zyada 24 ghante, minute 0 se 59.';

  @override
  String get habitsStepsInvalid =>
      'Qadam 100,000 tak ka poora adad hona chahiye.';

  @override
  String get habitsSaveFailed =>
      'Save nahi ho saka. Internet check karein aur dobara koshish karein.';

  @override
  String get habitsSave => 'Aadatein save karein';

  @override
  String get habitsSaveContinue => 'Save karein aur result dekhein';

  @override
  String get habitsSkipAll => 'Aaj aadatein chhor dein';

  @override
  String get habitsToday => 'Aaj ki aadatein';

  @override
  String get habitsLog => 'Shamil karein';

  @override
  String get habitsEdit => 'Badlein';

  @override
  String habitsHoursShort(String hours) {
    return '$hours ghante';
  }

  @override
  String get habitsSleepShort => 'Neend';

  @override
  String get habitsScreenShort => 'Screen';

  @override
  String get habitsStepsShort => 'Qadam';

  @override
  String get habitsLast7 => 'Pichle 7 din';

  @override
  String get habitsNoData => 'Koi data nahi';

  @override
  String get habitsNoneYet => 'Pichle 7 dinon mein koi aadat save nahi.';

  @override
  String get resultTitle => 'Aap ka result';

  @override
  String get resultWorking => 'Aap ka check-in joda ja raha hai…';

  @override
  String get resultHeading => 'Aaj ke check-in se stress ka andaazan level';

  @override
  String get resultLowSentence =>
      'Aaj aap ke stress ka andaazan level kam hai. Jo cheezein madad karti hain unhein jari rakhein.';

  @override
  String get resultModerateSentence =>
      'Aap ke stress ka andaazan level darmiyana hai. Mukhtasar waqfay aur achi neend madad kar sakte hain.';

  @override
  String get resultHighSentence =>
      'Aaj aap ke stress ka andaazan level zyada hai. Aap ko yeh akele nahi sambhalna.';

  @override
  String get resultParts => 'Is mein kya shamil hai';

  @override
  String get resultPartQuestions => 'Sawalat';

  @override
  String get resultPartDiary => 'Diary';

  @override
  String get resultPartHabits => 'Aadatein';

  @override
  String resultPartValue(String score, String weight) {
    return '$score · $weight';
  }

  @override
  String get resultPartsNote =>
      'Percent batata hai ke har hissay ka kitna wazan tha. Chhoray gaye hissay shamil nahi hotay aur baqi ka wazan barh jata hai.';

  @override
  String get resultCounselorTitle => 'Kisi se baat karna madad kar sakta hai';

  @override
  String get resultCounselorBody =>
      'University ka counselor aap ki baat sun sakta hai aur aglay dinon ki planning mein madad kar sakta hai. Booking private hai.';

  @override
  String get resultMayHelp => 'Abhi kya madad kar sakta hai';

  @override
  String get resultDone => 'Mukammal';

  @override
  String get contentTypeExercise => 'Mashq';

  @override
  String get contentTypeArticle => 'Article';

  @override
  String get contentTypeStory => 'Kahani';

  @override
  String get contentTypeMusic => 'Music';

  @override
  String get contentTypeVideo => 'Video';

  @override
  String get contentTypeRecitation => 'Tilawat';

  @override
  String contentMinutes(int minutes) {
    return '$minutes minute';
  }

  @override
  String get contentSearch => 'Mashqein, articles, music talash karein…';

  @override
  String get contentAll => 'Sab';

  @override
  String get contentFavourites => 'Pasandeeda';

  @override
  String get contentNone => 'Aap ki talash ya filter se kuch nahi mila.';

  @override
  String get contentNoFavourites =>
      'Abhi koi pasandeeda nahi. Kisi cheez par dil dabayein taake woh yahan rahe.';

  @override
  String get contentSuggested => 'Aap ke liye tajaweez';

  @override
  String get contentForLevel => 'Aap ke level ke liye';

  @override
  String contentForTopic(String topic) {
    return '$topic ke baare mein';
  }

  @override
  String get contentDetailTitle => 'Wellness library';

  @override
  String get contentFavourite => 'Pasandeeda mein shamil karein';

  @override
  String get contentUnfavourite => 'Pasandeeda se hatayein';

  @override
  String get contentFavouriteFailed => 'Abhi pasandeeda tabdeel nahi ho saka.';

  @override
  String contentAvgImprovement(String points) {
    return 'Students ne is ke baad ausatan $points darje zyada sukoon mehsoos kiya.';
  }

  @override
  String get contentStart => 'Shuru karein';

  @override
  String get contentOpen => 'Kholein';

  @override
  String get contentOpenFailed => 'Yeh link aap ke phone par nahi khul saka.';

  @override
  String get ratingTitle => 'Aap kitna stress mehsoos kar rahe hain?';

  @override
  String get ratingHelp =>
      'Ikhtiyari. 1 = pur-sukoon, 10 = bohat stress. Is se hum behtar tajaweez de sakte hain.';

  @override
  String get ratingBefore => 'Pehle';

  @override
  String get ratingAfter => 'Baad mein';

  @override
  String get ratingCalm => 'Pur-sukoon';

  @override
  String get ratingVery => 'Bohat stress';

  @override
  String get ratingSave => 'Rating save karein';

  @override
  String ratingSaved(int before, int after) {
    return 'Save ho gaya: pehle $before, baad mein $after.';
  }

  @override
  String ratingSavedBetter(int before, int after) {
    return 'Save ho gaya: $before se $after. Bohat khoob — aap kuch behtar mehsoos kar rahe hain.';
  }

  @override
  String get ratingFailed => 'Rating save nahi ho saki. Dobara koshish karein.';

  @override
  String get breathTitle => '4-7-8 saans';

  @override
  String get breathPattern =>
      '4 second saans andar · 7 rokein · 8 bahar · 4 chakkar';

  @override
  String get breathReady => 'Tayyar';

  @override
  String get breathReadyHelp =>
      'Aaram se baithein aur tayyar hon to Shuru dabayein.';

  @override
  String get breathIn => 'Saans andar';

  @override
  String get breathInHelp => 'Naak se aahista saans andar lein.';

  @override
  String get breathHold => 'Rokein';

  @override
  String get breathHoldHelp => 'Aaram se saans rokein, zor na lagayein.';

  @override
  String get breathOut => 'Saans bahar';

  @override
  String get breathOutHelp => 'Munh se aahista aahista saans bahar nikalein.';

  @override
  String get breathPaused => 'Ruka hua';

  @override
  String get breathPausedHelp => 'Jari rakhne ke liye Dobara shuru dabayein.';

  @override
  String get breathDone => 'Bohat khoob';

  @override
  String get breathDoneHelp =>
      'Aik lamha ruk kar mehsoos karein ke ab aap kaisa mehsoos kar rahe hain.';

  @override
  String breathRound(int round, int total) {
    return 'Chakkar $round / $total';
  }

  @override
  String get breathStart => 'Shuru karein';

  @override
  String get breathResume => 'Dobara shuru';

  @override
  String get breathAgain => 'Phir se shuru karein';

  @override
  String get breathPause => 'Rokein';

  @override
  String get breathFinish => 'Khatam karein';

  @override
  String get sessionVideo => 'Video';

  @override
  String get sessionVoice => 'Voice call';

  @override
  String get sessionChat => 'Chat';

  @override
  String get sessionInPerson => 'Aamne saamne';

  @override
  String get bookFree => 'Muft';

  @override
  String bookFeePkr(int fee) {
    return 'PKR $fee';
  }

  @override
  String get apptPending => 'Intezar mein';

  @override
  String get apptConfirmed => 'Confirm';

  @override
  String get apptRejected => 'Mumkin nahi';

  @override
  String get apptCancelled => 'Cancel';

  @override
  String get apptCompleted => 'Mukammal';

  @override
  String get apptJoin => 'Join karein';

  @override
  String get apptCancel => 'Cancel karein';

  @override
  String get apptKeep => 'Rehne dein';

  @override
  String get apptCancelTitle => 'Yeh appointment cancel karein?';

  @override
  String get apptCancelBody =>
      'Counselor ko bata diya jaye ga. Aap kabhi bhi dobara book kar sakte hain.';

  @override
  String apptPaymentLater(int fee) {
    return 'Fee PKR $fee: payment ka marhala baad mein aaye ga (test mode).';
  }

  @override
  String get careMySessions => 'Aap ke sessions';

  @override
  String get careNoSessions => 'Koi session book nahi.';

  @override
  String get careCounselors => 'University counselors';

  @override
  String get careNoCounselors => 'Abhi koi counselor dastiyab nahi.';

  @override
  String get careBook => 'Private session book karein';

  @override
  String get careCounselor => 'Counselor';

  @override
  String get carePrivacy =>
      'Booking se aap ki diary ya results share nahi hotay. Sharing Profile mein alag intekhab hai.';

  @override
  String get bookTitle => 'Session book karein';

  @override
  String get bookCounselor => 'Counselor';

  @override
  String get bookType => 'Session ki qisam';

  @override
  String get bookDay => 'Din';

  @override
  String get bookTime => 'Waqt';

  @override
  String get bookNote => 'Mulaqat ki wajah (ikhtiyari)';

  @override
  String get bookNoteHelp => 'Isay sirf yehi counselor parh sakta hai.';

  @override
  String get bookFeeFree => 'Yeh session muft hai.';

  @override
  String bookFeePaid(int fee) {
    return 'Fee: PKR $fee. Pehle counselor confirm karega; payment ka marhala baad mein aaye ga (test mode).';
  }

  @override
  String get bookSubmit => 'Darkhwast bhejein';

  @override
  String get bookSlotTaken =>
      'Yeh waqt abhi book ho gaya. Koi aur waqt chunein.';

  @override
  String get bookTooSoon => 'Kam az kam 30 minute baad ka waqt chunein.';

  @override
  String get bookCounselorGone => 'Yeh counselor ab dastiyab nahi.';

  @override
  String get bookFailed =>
      'Darkhwast nahi bheji ja saki. Internet check karein aur dobara koshish karein.';

  @override
  String get bookSentTitle => 'Darkhwast bhej di gayi';

  @override
  String get bookSentBody =>
      'Counselor ke jawab par aap ko notification mile gi.';

  @override
  String get bookSeeSessions => 'Mere sessions dekhein';

  @override
  String get consentSharing =>
      'Sharing on: yeh counselor aap ke results, aadatein, diary aur chats dekh sakta hai.';

  @override
  String get consentNotSharing => 'Share nahi ho raha.';

  @override
  String consentConfirmTitle(String name) {
    return '$name ke saath share karein?';
  }

  @override
  String get consentConfirmBody =>
      'Sharing on hone tak woh aap ke results, trends, aadatein, diary aur chats dekh sakein ge. Aap kabhi bhi band kar sakte hain; yeh foran ruk jati hai.';

  @override
  String get consentYes => 'Share karein';

  @override
  String get consentNo => 'Cancel';

  @override
  String consentOn(String name) {
    return '$name ke saath sharing on hai.';
  }

  @override
  String consentOff(String name) {
    return '$name ke saath sharing band ho gayi.';
  }

  @override
  String get profileStudent => 'Student account';

  @override
  String get profileLanguage => 'App ki zubaan';

  @override
  String get profileLanguageHelp =>
      'Check-in ke sawalat apni screen par kisi aur zubaan mein bhi dikhaye ja sakte hain.';

  @override
  String get profileSharing => 'Counselors ke saath sharing';

  @override
  String get profileSharingHelp =>
      'Shuru mein band hai. Sirf us counselor ke liye on karein jis par aap ko bharosa ho.';

  @override
  String get profileHistory => 'Mere pichle check-ins';

  @override
  String get profileLogoutAsk => 'Is phone par MindEase se log out karein?';

  @override
  String get introSkip => 'Skip karein';

  @override
  String get introNext => 'Agla';

  @override
  String get intro2Title => 'Do minute mein apna jaiza';

  @override
  String get intro2Body =>
      '10 chhote sawalon ke jawab dein, apne din ke baare mein likhein ya bolein, aur chahein to neend, screen time aur qadam shamil karein.';

  @override
  String get intro3Title => 'Wajah janein aur madad payein';

  @override
  String get intro3Body =>
      'Apne stress ki andazan satah aur us ki bari wajoohat asaan alfaaz mein dekhein, phir pur-sukoon content, saans ki mashq aazmayein ya counselor se baat karein.';

  @override
  String get authWelcomeSubtitle =>
      'Jari rakhne ke liye account banayein ya sign in karein.';

  @override
  String get authSignInTitle => 'Sign in';

  @override
  String get authSignInSubtitle =>
      'Students aur counselors yahan sign in karein.';

  @override
  String get authHaveAccount => 'Mera account pehle se hai';

  @override
  String get authPasswordIncorrect =>
      'Password sahi nahi. Dobara koshish karein.';

  @override
  String get authUnknownEmail =>
      'Is email se koi account nahi. Pehle account banayein.';

  @override
  String get authInvalidDetails =>
      'Kuch maloomat sahi nahi. Dekh kar dobara koshish karein.';

  @override
  String get authDepartment => 'Department';

  @override
  String get authDepartmentMissing =>
      'Baraye meharbani apna department chunein.';

  @override
  String get authCounselorSignUpLink =>
      'Main counselor hoon: counselor account banayein';

  @override
  String get authCounselorSignUpTitle => 'Counselor account';

  @override
  String get authCounselorSignUpSubtitle =>
      'Students ke book karne se pehle MindEase admin aap ki details check karega.';

  @override
  String get authCounselorTitleHelp => 'Maslan: Clinical Psychologist, MPhil';

  @override
  String get authCounselorTitleMissing =>
      'Barah-e-karam apni qualification ya title likhein.';

  @override
  String get authCounselorFee => 'Fee per session PKR mein (0 = muft)';

  @override
  String get authCounselorFeeInvalid => '0 se 100000 tak fee likhein.';

  @override
  String get authCounselorCreate => 'Counselor account banayein';

  @override
  String get authNotAvailable => 'Yeh abhi dastiyab nahi hai.';

  @override
  String get notifNewRequest =>
      'Ek student ne session ki nayi request bheji hai.';

  @override
  String get notifStudentCancelled => 'Ek student ne session cancel kar diya.';

  @override
  String get notifConsentGiven =>
      'Ek student ne apne stress levels aap ke sath share karna shuru kiye.';

  @override
  String get notifConsentWithdrawn =>
      'Ek student ne aap ke sath share karna band kar diya.';

  @override
  String get cTabSessions => 'Sessions';

  @override
  String get cTabStudents => 'Students';

  @override
  String get cTabNotes => 'Notes';

  @override
  String get cSessionsSub => 'Requests aur sessions';

  @override
  String get cStudentsSub =>
      'Woh students jo apne levels aap se share karte hain';

  @override
  String get cNotesSub => 'Private notes: sirf aap parh sakte hain';

  @override
  String get cProfileSub => 'Students ke liye aap ka card';

  @override
  String get cStatToday => 'Aaj';

  @override
  String get cStatRequests => 'Requests';

  @override
  String get cStatSharing => 'Sharing';

  @override
  String get cRequests => 'Nayi requests';

  @override
  String get cNoRequests => 'Koi nayi request nahi.';

  @override
  String get cUpcoming => 'Aane wale sessions';

  @override
  String get cNoUpcoming =>
      'Koi aane wala session nahi. Nayi bookings \"Nayi requests\" mein nazar aayengi.';

  @override
  String get cToComplete => 'Khatam ho gaye: completed mark karein';

  @override
  String get cPast => 'Pichle sessions';

  @override
  String get cNoPast => 'Abhi koi pichla session nahi.';

  @override
  String get cAccept => 'Accept karein';

  @override
  String get cDecline => 'Inkar karein';

  @override
  String get cComplete => 'Completed mark karein';

  @override
  String get cAccepted => 'Session accept ho gaya. Student ko bata diya gaya.';

  @override
  String get cDeclined =>
      'Request se inkar ho gaya. Student ko bata diya gaya.';

  @override
  String get cCompleted => 'Completed mark ho gaya.';

  @override
  String get cNotAllowed =>
      'Yeh session ab change nahi ho sakta. List update ho gayi.';

  @override
  String get cAcceptTitle => 'Yeh session accept karein?';

  @override
  String get cMeetingLink => 'Meeting link (optional)';

  @override
  String get cMeetingLinkHelp =>
      'https:// se shuru ho, maslan Jitsi Meet link.';

  @override
  String get cLinkInvalid => 'Link https:// se shuru hona chahiye';

  @override
  String get cDeclineTitle => 'Is request se inkar karein?';

  @override
  String get cDeclineBody =>
      'Student ko bata diya jayega aur woh doosra waqt chun sakta hai.';

  @override
  String get cGoBack => 'Wapas';

  @override
  String get cStudent => 'Student';

  @override
  String cStudentNote(String note) {
    return 'Student ka note: $note';
  }

  @override
  String get cPaid => 'Paid';

  @override
  String get cUnpaid => 'Abhi paid nahi';

  @override
  String get cSharedHelp =>
      'Yahan sirf woh students nazar aate hain jinhon ne aap ke liye sharing on ki. Aap sirf un ka stress level aur trend dekhte hain, diary ya chat kabhi nahi.';

  @override
  String get cNoStudents => 'Abhi koi student aap ke sath share nahi kar raha.';

  @override
  String cSharingSince(String date) {
    return '$date se share kar rahe hain';
  }

  @override
  String get cLevelsTitle => 'Din ba din stress level';

  @override
  String get cLatest => 'Taaza tareen andazan level';

  @override
  String get cNoResults => 'Abhi koi check-in share nahi hua.';

  @override
  String get cNoLonger => 'Yeh student ab aap ke sath share nahi kar raha.';

  @override
  String cScore(String score) {
    return 'Score $score';
  }

  @override
  String get cOnlyLevels => 'Diary aur chat student tak hi private rehti hain.';

  @override
  String get cNewNote => 'Naya note';

  @override
  String get cEditNote => 'Note edit karein';

  @override
  String get cNoteHint => 'Session mein jo mehsoos kiya woh likhein…';

  @override
  String get cNoteSave => 'Note save karein';

  @override
  String get cNoteUpdate => 'Note update karein';

  @override
  String get cNoteSaved => 'Note save ho gaya.';

  @override
  String get cNoteDeleted => 'Note delete ho gaya.';

  @override
  String get cNoteDeleteTitle => 'Yeh note delete karein?';

  @override
  String get cDelete => 'Delete karein';

  @override
  String get cNoNotes => 'Abhi koi note nahi.';

  @override
  String get cNoNoteStudents =>
      'Session accept karne ke baad aap notes likh sakte hain.';

  @override
  String get cNoteEmpty => 'Pehle note likhein.';

  @override
  String get cVerified => 'MindEase se verified';

  @override
  String get cFee => 'Fee';

  @override
  String get cWaitingTitle => 'Approval ka intezar';

  @override
  String get cWaitingBody =>
      'Shamil hone ka shukriya. MindEase admin har counselor account ko istemal se pehle check karta hai. Barah-e-karam baad mein dobara dekhein.';

  @override
  String get cWaitingCheck => 'Dobara dekhein';

  @override
  String get cWaitingYourDetails => 'Aap ki details';

  @override
  String get cAccount => 'Counselor account';

  @override
  String get authPasswordWeak =>
      'Kamzor password. Baraye meharbani neeche diye gaye tamam usool poore karein.';

  @override
  String pwStrength(String level) {
    return 'Password ki mazbooti: $level';
  }

  @override
  String get pwWeak => 'Kamzor';

  @override
  String get pwMedium => 'Darmiyana';

  @override
  String get pwStrong => 'Mazboot';

  @override
  String get pwNeeds => 'Abhi yeh baqi hai:';

  @override
  String get pwAllRules => 'Tamam usool poore hain';

  @override
  String get pwRuleUpper => 'Aik bara English harf (A–Z)';

  @override
  String get pwRuleLower => 'Aik chhota English harf (a–z)';

  @override
  String get pwRuleDigit => 'Aik number (0–9)';

  @override
  String get pwRuleSpecial => 'Aik khaas nishan (! @ # - …)';

  @override
  String get authNameLettersOnly =>
      'Baraye meharbani apna naam sirf huroof mein likhein.';

  @override
  String get authAge => 'Umar';

  @override
  String authAgeMissing(int min, int max) {
    return 'Baraye meharbani apni umar chunein ($min se $max).';
  }

  @override
  String get deptCs => 'Computer Science';

  @override
  String get deptSe => 'Software Engineering';

  @override
  String get deptEce => 'Electrical and Computer Engineering';

  @override
  String get deptMe => 'Mechanical Engineering';

  @override
  String get deptCe => 'Civil Engineering';

  @override
  String get deptMs => 'Management Sciences';

  @override
  String get deptMath => 'Mathematics (Riyazi)';

  @override
  String get deptPhy => 'Physics';

  @override
  String get deptHum => 'Humanities';

  @override
  String get deptOther => 'Deegar';

  @override
  String get authConfirmPassword => 'Password dobara likhein';

  @override
  String get authFormIncomplete =>
      'Aage barhne ke liye har khana durust bharein.';

  @override
  String get authCheckEmailTitle => 'Apna inbox dekhein';

  @override
  String authCheckEmailBody(String email) {
    return 'Humne $email par aik link bheja hai. Apna inbox (aur spam folder) dekhein aur isi phone par link khol kar apna account confirm karein.';
  }

  @override
  String get authResend => 'Email dobara bhejein';

  @override
  String authResendIn(int seconds) {
    return '$seconds second baad dobara bhejein';
  }

  @override
  String get authResent =>
      'Dobara bhej di gayi. Baraye meharbani apna inbox dekhein.';

  @override
  String get authRateLimited =>
      'Thori der mein bohat zyada emails. Baraye meharbani aik minute intezar kar ke dobara koshish karein.';

  @override
  String get authLinkProblemTitle => 'Yeh link ab kaam nahi karta';

  @override
  String get authLinkExpiredBody =>
      'Yeh link khatam ho chuka hai ya pehle istemal ho chuka hai. Agar aap apni email confirm kar chuke hain to bas sign in karein. Warna neeche se naya link mangwayein.';

  @override
  String get authLinkInvalidBody =>
      'Is link mein koi masla hai. Baraye meharbani neeche se naya link mangwayein.';

  @override
  String get authSendNewConfirmLink => 'Naya confirmation link bhejein';

  @override
  String get authSendNewResetLink => 'Naya reset link bhejein';

  @override
  String get authNewPasswordSavedSignIn =>
      'Aap ka naya password mehfooz ho gaya hai. Baraye meharbani is se sign in karein.';

  @override
  String get profileEdit => 'Profile badlein';

  @override
  String get profileSave => 'Mehfooz karein';

  @override
  String get profileSaved => 'Profile mehfooz ho gayi';

  @override
  String get profileSaveFailed =>
      'Mehfooz nahi ho saka. Baraye meharbani dobara koshish karein.';

  @override
  String get profileNotSet => 'Abhi shamil nahi';

  @override
  String get profileCompleteTitle => 'Apni profile mukammal karein';

  @override
  String get profileCompleteBody =>
      'Apni umar aur department shamil karein. Aap inhein kisi bhi waqt Profile mein badal sakte hain.';

  @override
  String get profileCompleteSkip => 'Abhi nahi';

  @override
  String get netOfflineBanner => 'Internet connection nahin hai';

  @override
  String get netServerDownBanner => 'Is waqt MindEase se rabta nahin ho raha';

  @override
  String get netOfflineBody =>
      'Internet connection nahin hai. Aap ka kaam isi phone par mehfooz hai. Connect ho kar dobara koshish karein.';

  @override
  String get netServerDownBody =>
      'Aap online hain, lekin MindEase ka server jawab nahin de raha. Thori dair baad dobara koshish karein.';

  @override
  String get netTimeout =>
      'Server bohat dair laga raha hai. Baraye meharbani dobara koshish karein.';

  @override
  String get netNeedsInternet =>
      'Is ke liye internet chahiye. Connect ho kar dobara koshish karein.';

  @override
  String get netBackOnline => 'Dobara online';

  @override
  String get netDraftRestored =>
      'Aap ne pehle jo likha tha woh mehfooz rakha gaya.';

  @override
  String homeHelloName(String name) {
    return 'Assalam o Alaikum, $name';
  }

  @override
  String get pwChangeTitle => 'Password tabdeel karein';

  @override
  String get pwChangeSub =>
      'Apna mojooda password likhein, phir naya password do baar likhein.';

  @override
  String get pwCurrent => 'Mojooda password';

  @override
  String get pwChangeSave => 'Password tabdeel karein';

  @override
  String get pwChanged =>
      'Aap ka password tabdeel ho gaya. Agli baar naye password se sign in karein.';

  @override
  String get pwWrongCurrent => 'Mojooda password durust nahin hai.';

  @override
  String get pwChangeFailed =>
      'Password tabdeel nahin ho saka. Baraye meharbani dobara koshish karein.';

  @override
  String get pwTooMany =>
      'Bohat zyada koshishein. Ek minute ruk kar dobara koshish karein.';
}
