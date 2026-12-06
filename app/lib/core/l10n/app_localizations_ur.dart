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
}
