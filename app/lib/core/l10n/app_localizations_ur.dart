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
      'آپ نے آج کے سوالات مکمل کر لیے ہیں۔ نئے سوالات کے لیے کل دوبارہ آئیں۔';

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
      'Aap ne aaj ke sawalaat mukammal kar liye hain. Naye sawalaat ke liye kal dobara aayein.';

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
}
