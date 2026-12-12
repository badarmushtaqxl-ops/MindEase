import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ur.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
    Locale.fromSubtags(languageCode: 'ur', scriptCode: 'Latn'),
  ];

  /// No description provided for @notDiagnosis.
  ///
  /// In en, this message translates to:
  /// **'MindEase gives general support and is not a medical diagnosis.'**
  String get notDiagnosis;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// No description provided for @checkinTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s check-in'**
  String get checkinTitle;

  /// No description provided for @checkinIntro.
  ///
  /// In en, this message translates to:
  /// **'10 quick questions, about 2 minutes'**
  String get checkinIntro;

  /// No description provided for @checkinStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get checkinStart;

  /// No description provided for @checkinContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get checkinContinue;

  /// No description provided for @checkinProgressSoFar.
  ///
  /// In en, this message translates to:
  /// **'{answered} of {total} answered'**
  String checkinProgressSoFar(int answered, int total);

  /// No description provided for @checkinDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Done for today'**
  String get checkinDoneTitle;

  /// No description provided for @checkinDoneBody.
  ///
  /// In en, this message translates to:
  /// **'You have finished today\'s questions. You can take it again with new questions; your latest attempt counts for today.'**
  String get checkinDoneBody;

  /// No description provided for @checkinSeeResult.
  ///
  /// In en, this message translates to:
  /// **'See my result'**
  String get checkinSeeResult;

  /// No description provided for @checkinProgress.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String checkinProgress(int current, int total);

  /// No description provided for @checkinInstruction.
  ///
  /// In en, this message translates to:
  /// **'Think about how you have felt recently.'**
  String get checkinInstruction;

  /// No description provided for @checkinLanguageLabel.
  ///
  /// In en, this message translates to:
  /// **'Question language'**
  String get checkinLanguageLabel;

  /// No description provided for @checkinLangEn.
  ///
  /// In en, this message translates to:
  /// **'EN'**
  String get checkinLangEn;

  /// No description provided for @checkinLangUr.
  ///
  /// In en, this message translates to:
  /// **'اردو'**
  String get checkinLangUr;

  /// No description provided for @checkinLangRoman.
  ///
  /// In en, this message translates to:
  /// **'Roman'**
  String get checkinLangRoman;

  /// No description provided for @checkinShowAllThree.
  ///
  /// In en, this message translates to:
  /// **'Show all three'**
  String get checkinShowAllThree;

  /// No description provided for @checkinBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get checkinBack;

  /// No description provided for @checkinNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get checkinNext;

  /// No description provided for @checkinReviewAction.
  ///
  /// In en, this message translates to:
  /// **'Review answers'**
  String get checkinReviewAction;

  /// No description provided for @checkinSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get checkinSaving;

  /// No description provided for @checkinSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your answer was not saved. Please check your connection and try again.'**
  String get checkinSaveFailed;

  /// No description provided for @checkinReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your answers'**
  String get checkinReviewTitle;

  /// No description provided for @checkinReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Tap an answer to change it.'**
  String get checkinReviewHint;

  /// No description provided for @checkinNotAnswered.
  ///
  /// In en, this message translates to:
  /// **'Not answered'**
  String get checkinNotAnswered;

  /// No description provided for @checkinSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get checkinSubmit;

  /// No description provided for @checkinSubmitBlocked.
  ///
  /// In en, this message translates to:
  /// **'Please answer all {total} questions first.'**
  String checkinSubmitBlocked(int total);

  /// No description provided for @checkinResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Your questionnaire result'**
  String get checkinResultTitle;

  /// No description provided for @checkinResultScore.
  ///
  /// In en, this message translates to:
  /// **'Questionnaire score'**
  String get checkinResultScore;

  /// No description provided for @checkinResultOutOf.
  ///
  /// In en, this message translates to:
  /// **'out of 100'**
  String get checkinResultOutOf;

  /// No description provided for @checkinResultLevel.
  ///
  /// In en, this message translates to:
  /// **'Estimated stress level'**
  String get checkinResultLevel;

  /// No description provided for @checkinResultOnlyQuestions.
  ///
  /// In en, this message translates to:
  /// **'Based on your 10 answers only. Your full result with diary and habits comes next.'**
  String get checkinResultOnlyQuestions;

  /// No description provided for @checkinFinish.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get checkinFinish;

  /// No description provided for @levelLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get levelLow;

  /// No description provided for @levelModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get levelModerate;

  /// No description provided for @levelHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get levelHigh;

  /// No description provided for @diaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s diary'**
  String get diaryTitle;

  /// No description provided for @diaryIntro.
  ///
  /// In en, this message translates to:
  /// **'Write a few lines about your day, in English, Urdu or Roman Urdu. This is optional.'**
  String get diaryIntro;

  /// No description provided for @diaryHint.
  ///
  /// In en, this message translates to:
  /// **'How was your day? What is on your mind?'**
  String get diaryHint;

  /// No description provided for @diaryLanguage.
  ///
  /// In en, this message translates to:
  /// **'Writing in'**
  String get diaryLanguage;

  /// No description provided for @diarySave.
  ///
  /// In en, this message translates to:
  /// **'Save diary'**
  String get diarySave;

  /// No description provided for @diaryUpdate.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get diaryUpdate;

  /// No description provided for @diaryTooShort.
  ///
  /// In en, this message translates to:
  /// **'Your diary was too short to use in the score. It is saved, and your result uses your answers and habits.'**
  String get diaryTooShort;

  /// No description provided for @checkinTooShort.
  ///
  /// In en, this message translates to:
  /// **'Your words were too short for a suggestion. Please pick an option.'**
  String get checkinTooShort;

  /// No description provided for @diarySaved.
  ///
  /// In en, this message translates to:
  /// **'Diary saved'**
  String get diarySaved;

  /// No description provided for @diaryTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics we noticed'**
  String get diaryTopics;

  /// No description provided for @diaryContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get diaryContinue;

  /// No description provided for @diarySkip.
  ///
  /// In en, this message translates to:
  /// **'Skip diary'**
  String get diarySkip;

  /// No description provided for @diaryPrivate.
  ///
  /// In en, this message translates to:
  /// **'Your diary is private. Only you can read it, unless you choose to share it with a counselor.'**
  String get diaryPrivate;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'You matter, and you do not have to face this alone.'**
  String get helpTitle;

  /// No description provided for @helpTrusted.
  ///
  /// In en, this message translates to:
  /// **'Talk to someone you trust right now, a friend or family member.'**
  String get helpTrusted;

  /// No description provided for @helpCounselor.
  ///
  /// In en, this message translates to:
  /// **'Talk to a counselor at your university.'**
  String get helpCounselor;

  /// No description provided for @helpHelpline.
  ///
  /// In en, this message translates to:
  /// **'Call a mental health helpline. (Numbers will be added after we check them.)'**
  String get helpHelpline;

  /// No description provided for @helpEmergency.
  ///
  /// In en, this message translates to:
  /// **'If you are in immediate danger, call emergency services.'**
  String get helpEmergency;

  /// No description provided for @helpNotEmergency.
  ///
  /// In en, this message translates to:
  /// **'MindEase is not an emergency service.'**
  String get helpNotEmergency;

  /// No description provided for @helpClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get helpClose;

  /// No description provided for @reviewDiaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s diary'**
  String get reviewDiaryTitle;

  /// No description provided for @reviewDiaryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No diary yet. You can write one after you submit, or now.'**
  String get reviewDiaryEmpty;

  /// No description provided for @reviewDiaryWrite.
  ///
  /// In en, this message translates to:
  /// **'Write diary'**
  String get reviewDiaryWrite;

  /// No description provided for @topic_studies.
  ///
  /// In en, this message translates to:
  /// **'Studies / exams'**
  String get topic_studies;

  /// No description provided for @topic_exams.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get topic_exams;

  /// No description provided for @topic_sleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get topic_sleep;

  /// No description provided for @topic_family.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get topic_family;

  /// No description provided for @topic_friends.
  ///
  /// In en, this message translates to:
  /// **'Friends'**
  String get topic_friends;

  /// No description provided for @topic_money.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get topic_money;

  /// No description provided for @topic_health.
  ///
  /// In en, this message translates to:
  /// **'Health / body'**
  String get topic_health;

  /// No description provided for @topic_assignments.
  ///
  /// In en, this message translates to:
  /// **'Assignments / deadlines'**
  String get topic_assignments;

  /// No description provided for @topic_work.
  ///
  /// In en, this message translates to:
  /// **'Work / job'**
  String get topic_work;

  /// No description provided for @topic_caregiving.
  ///
  /// In en, this message translates to:
  /// **'Caring for children or relatives'**
  String get topic_caregiving;

  /// No description provided for @topic_relationships.
  ///
  /// In en, this message translates to:
  /// **'Relationships / friends'**
  String get topic_relationships;

  /// No description provided for @topic_future.
  ///
  /// In en, this message translates to:
  /// **'Future / career'**
  String get topic_future;

  /// No description provided for @topic_loneliness.
  ///
  /// In en, this message translates to:
  /// **'Loneliness'**
  String get topic_loneliness;

  /// No description provided for @topic_good_mood.
  ///
  /// In en, this message translates to:
  /// **'Good mood'**
  String get topic_good_mood;

  /// No description provided for @topic_rest.
  ///
  /// In en, this message translates to:
  /// **'Rest / relaxing'**
  String get topic_rest;

  /// No description provided for @topic_social.
  ///
  /// In en, this message translates to:
  /// **'Friends / family time'**
  String get topic_social;

  /// No description provided for @topic_exercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise / outdoors'**
  String get topic_exercise;

  /// No description provided for @topic_faith.
  ///
  /// In en, this message translates to:
  /// **'Faith / prayer'**
  String get topic_faith;

  /// No description provided for @moodCalm.
  ///
  /// In en, this message translates to:
  /// **'No stress noticed — sounds like a calm day'**
  String get moodCalm;

  /// No description provided for @moodOrdinary.
  ///
  /// In en, this message translates to:
  /// **'An ordinary day — nothing stressful noticed'**
  String get moodOrdinary;

  /// No description provided for @topic_other.
  ///
  /// In en, this message translates to:
  /// **'General stress'**
  String get topic_other;

  /// No description provided for @explainTitle.
  ///
  /// In en, this message translates to:
  /// **'Why this result?'**
  String get explainTitle;

  /// No description provided for @explainDiaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Why this diary score?'**
  String get explainDiaryTitle;

  /// No description provided for @explainChartHint.
  ///
  /// In en, this message translates to:
  /// **'Bars going up added to your stress. Bars going down helped lower it.'**
  String get explainChartHint;

  /// No description provided for @explainRaised.
  ///
  /// In en, this message translates to:
  /// **'added'**
  String get explainRaised;

  /// No description provided for @explainLowered.
  ///
  /// In en, this message translates to:
  /// **'helped'**
  String get explainLowered;

  /// No description provided for @explainNoWords.
  ///
  /// In en, this message translates to:
  /// **'No single words stood out in your diary.'**
  String get explainNoWords;

  /// No description provided for @explainPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your result today'**
  String get explainPreviewTitle;

  /// No description provided for @explainPreviewNote.
  ///
  /// In en, this message translates to:
  /// **'Questionnaire, diary and habits together. Skipped parts are left out.'**
  String get explainPreviewNote;

  /// No description provided for @checkinWriteInstead.
  ///
  /// In en, this message translates to:
  /// **'Write instead'**
  String get checkinWriteInstead;

  /// No description provided for @checkinWriteHint.
  ///
  /// In en, this message translates to:
  /// **'Answer in your own words (English, Urdu or Roman Urdu)'**
  String get checkinWriteHint;

  /// No description provided for @checkinGetSuggestion.
  ///
  /// In en, this message translates to:
  /// **'Suggest an option'**
  String get checkinGetSuggestion;

  /// No description provided for @checkinSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested: {option}'**
  String checkinSuggested(String option);

  /// No description provided for @checkinSuggestionNote.
  ///
  /// In en, this message translates to:
  /// **'Only a suggestion from our text model. You decide.'**
  String get checkinSuggestionNote;

  /// No description provided for @checkinConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get checkinConfirm;

  /// No description provided for @checkinChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get checkinChange;

  /// No description provided for @checkinPickOption.
  ///
  /// In en, this message translates to:
  /// **'Please tap the option that fits best.'**
  String get checkinPickOption;

  /// No description provided for @checkinWrittenSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved with your own words.'**
  String get checkinWrittenSaved;

  /// No description provided for @diaryRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a voice note'**
  String get diaryRecord;

  /// No description provided for @diaryStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get diaryStop;

  /// No description provided for @diaryRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording… {time} / 2:00'**
  String diaryRecording(String time);

  /// No description provided for @diaryConverting.
  ///
  /// In en, this message translates to:
  /// **'Converting…'**
  String get diaryConverting;

  /// No description provided for @diaryVoiceCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the text and fix any words before you save.'**
  String get diaryVoiceCheck;

  /// No description provided for @diaryMicDenied.
  ///
  /// In en, this message translates to:
  /// **'MindEase needs the microphone for voice notes. You can still type your diary.'**
  String get diaryMicDenied;

  /// No description provided for @diaryOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get diaryOpenSettings;

  /// No description provided for @diaryVoiceDown.
  ///
  /// In en, this message translates to:
  /// **'Voice is not available right now. Please type your diary instead.'**
  String get diaryVoiceDown;

  /// No description provided for @chatTitle.
  ///
  /// In en, this message translates to:
  /// **'Talk it through'**
  String get chatTitle;

  /// No description provided for @chatNew.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatNew;

  /// No description provided for @chatHint.
  ///
  /// In en, this message translates to:
  /// **'Ask anything or write how you feel…'**
  String get chatHint;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatAiLabel.
  ///
  /// In en, this message translates to:
  /// **'AI-generated'**
  String get chatAiLabel;

  /// No description provided for @chatEmpty.
  ///
  /// In en, this message translates to:
  /// **'Hi! I\'m the MindEase assistant. Ask me about studies, exams, planning your time, health habits, relationships or your career — or just tell me how your day went.'**
  String get chatEmpty;

  /// No description provided for @chatUseResult.
  ///
  /// In en, this message translates to:
  /// **'Use my latest result'**
  String get chatUseResult;

  /// No description provided for @chatUseResultHelp.
  ///
  /// In en, this message translates to:
  /// **'Only your stress level and top reasons are shared with the assistant, never your diary.'**
  String get chatUseResultHelp;

  /// No description provided for @chatTalkCounselor.
  ///
  /// In en, this message translates to:
  /// **'Talk to a counselor'**
  String get chatTalkCounselor;

  /// No description provided for @chatSuggestCounselor.
  ///
  /// In en, this message translates to:
  /// **'A university counselor may help with this.'**
  String get chatSuggestCounselor;

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'The assistant is typing…'**
  String get chatTyping;

  /// No description provided for @chatBusy.
  ///
  /// In en, this message translates to:
  /// **'The assistant is busy, please try again in a minute.'**
  String get chatBusy;

  /// No description provided for @chatLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached today\'s chat limit. Please come back tomorrow, or talk to a counselor.'**
  String get chatLimit;

  /// No description provided for @chatCounselorSoon.
  ///
  /// In en, this message translates to:
  /// **'Booking a counselor is coming soon.'**
  String get chatCounselorSoon;

  /// No description provided for @communityTitle.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get communityTitle;

  /// No description provided for @communityNewPost.
  ///
  /// In en, this message translates to:
  /// **'New post'**
  String get communityNewPost;

  /// No description provided for @communityMyPosts.
  ///
  /// In en, this message translates to:
  /// **'My posts'**
  String get communityMyPosts;

  /// No description provided for @communityEmpty.
  ///
  /// In en, this message translates to:
  /// **'No posts yet. Be the first to share.'**
  String get communityEmpty;

  /// No description provided for @communityMyEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not posted yet.'**
  String get communityMyEmpty;

  /// No description provided for @communityPostAs.
  ///
  /// In en, this message translates to:
  /// **'You post as {alias}. Your real name is never shown.'**
  String communityPostAs(String alias);

  /// No description provided for @communityRules.
  ///
  /// In en, this message translates to:
  /// **'Be kind. Do not share names, phone numbers or private details. Unkind posts can be reported.'**
  String get communityRules;

  /// No description provided for @communityHint.
  ///
  /// In en, this message translates to:
  /// **'Share what is on your mind…'**
  String get communityHint;

  /// No description provided for @communityPublish.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get communityPublish;

  /// No description provided for @communitySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get communitySave;

  /// No description provided for @communityEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get communityEdit;

  /// No description provided for @communityDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get communityDelete;

  /// No description provided for @communityDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this post?'**
  String get communityDeleteConfirm;

  /// No description provided for @communityCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get communityCancel;

  /// No description provided for @communityNotPublished.
  ///
  /// In en, this message translates to:
  /// **'Your post was not published.'**
  String get communityNotPublished;

  /// No description provided for @communityEditNotSaved.
  ///
  /// In en, this message translates to:
  /// **'Your change was not saved.'**
  String get communityEditNotSaved;

  /// No description provided for @communityPosted.
  ///
  /// In en, this message translates to:
  /// **'Posted.'**
  String get communityPosted;

  /// No description provided for @communityReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get communityReport;

  /// No description provided for @communityReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Why are you reporting this?'**
  String get communityReportTitle;

  /// No description provided for @communityReportSent.
  ///
  /// In en, this message translates to:
  /// **'Thank you. It is hidden while it is reviewed.'**
  String get communityReportSent;

  /// No description provided for @communityReasonUnkind.
  ///
  /// In en, this message translates to:
  /// **'Unkind or bullying'**
  String get communityReasonUnkind;

  /// No description provided for @communityReasonHarmful.
  ///
  /// In en, this message translates to:
  /// **'Harmful or unsafe'**
  String get communityReasonHarmful;

  /// No description provided for @communityReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam or advertising'**
  String get communityReasonSpam;

  /// No description provided for @communityReasonPrivate.
  ///
  /// In en, this message translates to:
  /// **'Shares private details'**
  String get communityReasonPrivate;

  /// No description provided for @communityReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get communityReasonOther;

  /// No description provided for @communityReplies.
  ///
  /// In en, this message translates to:
  /// **'Replies'**
  String get communityReplies;

  /// No description provided for @communityReplyHint.
  ///
  /// In en, this message translates to:
  /// **'Write a kind reply…'**
  String get communityReplyHint;

  /// No description provided for @communityReplySend.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get communityReplySend;

  /// No description provided for @communitySupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get communitySupport;

  /// No description provided for @communityCounselor.
  ///
  /// In en, this message translates to:
  /// **'Counselor'**
  String get communityCounselor;

  /// No description provided for @communityStatusHeld.
  ///
  /// In en, this message translates to:
  /// **'Not published'**
  String get communityStatusHeld;

  /// No description provided for @communityStatusReview.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get communityStatusReview;

  /// No description provided for @communityStatusRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get communityStatusRemoved;

  /// No description provided for @checkinAgain.
  ///
  /// In en, this message translates to:
  /// **'Take it again'**
  String get checkinAgain;

  /// No description provided for @checkinAttemptsToday.
  ///
  /// In en, this message translates to:
  /// **'Finished today: {count}'**
  String checkinAttemptsToday(int count);

  /// No description provided for @checkinHistory.
  ///
  /// In en, this message translates to:
  /// **'My past check-ins'**
  String get checkinHistory;

  /// No description provided for @checkinHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No finished check-ins yet.'**
  String get checkinHistoryEmpty;

  /// No description provided for @checkinAttempt.
  ///
  /// In en, this message translates to:
  /// **'Attempt {n}'**
  String checkinAttempt(int n);

  /// No description provided for @checkinCountsForDay.
  ///
  /// In en, this message translates to:
  /// **'Counts for this day'**
  String get checkinCountsForDay;

  /// No description provided for @chatMyChats.
  ///
  /// In en, this message translates to:
  /// **'My chats'**
  String get chatMyChats;

  /// No description provided for @chatNoChats.
  ///
  /// In en, this message translates to:
  /// **'No chats yet. Start a new one.'**
  String get chatNoChats;

  /// No description provided for @chatUntitled.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatUntitled;

  /// No description provided for @chatDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get chatDelete;

  /// No description provided for @chatDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat? Its messages are removed for good.'**
  String get chatDeleteConfirm;

  /// No description provided for @chatDeleteYes.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get chatDeleteYes;

  /// No description provided for @chatCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatCancel;

  /// No description provided for @chatRecord.
  ///
  /// In en, this message translates to:
  /// **'Speak your message'**
  String get chatRecord;

  /// No description provided for @chatStopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop and convert'**
  String get chatStopRecording;

  /// No description provided for @chatRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording… {time} / 2:00'**
  String chatRecording(String time);

  /// No description provided for @chatConverting.
  ///
  /// In en, this message translates to:
  /// **'Converting…'**
  String get chatConverting;

  /// No description provided for @chatVoiceCheck.
  ///
  /// In en, this message translates to:
  /// **'Check the text and fix any words, then send.'**
  String get chatVoiceCheck;

  /// No description provided for @chatMicDenied.
  ///
  /// In en, this message translates to:
  /// **'MindEase needs the microphone for voice messages. You can still type.'**
  String get chatMicDenied;

  /// No description provided for @chatVoiceDown.
  ///
  /// In en, this message translates to:
  /// **'Voice is not available right now. Please type your message instead.'**
  String get chatVoiceDown;

  /// No description provided for @chatListen.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get chatListen;

  /// No description provided for @chatStopListening.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get chatStopListening;

  /// No description provided for @chatNoVoice.
  ///
  /// In en, this message translates to:
  /// **'This phone has no voice for this language. Install one in the phone\'s text-to-speech settings.'**
  String get chatNoVoice;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get commonError;

  /// No description provided for @chatDeleted.
  ///
  /// In en, this message translates to:
  /// **'Chat deleted'**
  String get chatDeleted;

  /// No description provided for @checkinHistoryStart.
  ///
  /// In en, this message translates to:
  /// **'Start a check-in'**
  String get checkinHistoryStart;

  /// No description provided for @brandBreathe.
  ///
  /// In en, this message translates to:
  /// **'Breathe'**
  String get brandBreathe;

  /// No description provided for @brandReflect.
  ///
  /// In en, this message translates to:
  /// **'Reflect'**
  String get brandReflect;

  /// No description provided for @brandHeal.
  ///
  /// In en, this message translates to:
  /// **'Heal'**
  String get brandHeal;

  /// No description provided for @splashCompanion.
  ///
  /// In en, this message translates to:
  /// **'Your mental wellness companion ♡'**
  String get splashCompanion;

  /// No description provided for @introTitle.
  ///
  /// In en, this message translates to:
  /// **'Good things take time…'**
  String get introTitle;

  /// No description provided for @introBody.
  ///
  /// In en, this message translates to:
  /// **'A gentle, private space to check in with your stress, build daily habits and find support on campus.'**
  String get introBody;

  /// No description provided for @introStart.
  ///
  /// In en, this message translates to:
  /// **'Let\'s get started'**
  String get introStart;

  /// No description provided for @authWelcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to your calmer space'**
  String get authWelcome;

  /// No description provided for @authChooseRole.
  ///
  /// In en, this message translates to:
  /// **'Choose how you would like to continue.'**
  String get authChooseRole;

  /// No description provided for @authRoleStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get authRoleStudent;

  /// No description provided for @authRoleStudentHelp.
  ///
  /// In en, this message translates to:
  /// **'Check in, build habits and find support.'**
  String get authRoleStudentHelp;

  /// No description provided for @authRoleCounselor.
  ///
  /// In en, this message translates to:
  /// **'Counselor'**
  String get authRoleCounselor;

  /// No description provided for @authRoleCounselorHelp.
  ///
  /// In en, this message translates to:
  /// **'Manage sessions and support students.'**
  String get authRoleCounselorHelp;

  /// No description provided for @authStudentTitle.
  ///
  /// In en, this message translates to:
  /// **'Student sign in'**
  String get authStudentTitle;

  /// No description provided for @authStudentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Take a calm moment for your mind and check in today.'**
  String get authStudentSubtitle;

  /// No description provided for @authCounselorTitle.
  ///
  /// In en, this message translates to:
  /// **'Counselor sign in'**
  String get authCounselorTitle;

  /// No description provided for @authCounselorQualification.
  ///
  /// In en, this message translates to:
  /// **'Qualification / title'**
  String get authCounselorQualification;

  /// No description provided for @authCounselorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage sessions and support the students who booked you.'**
  String get authCounselorSubtitle;

  /// No description provided for @authCounselorNote.
  ///
  /// In en, this message translates to:
  /// **'Counselors can create an account too. The MindEase admin checks every counselor account before it can be used.'**
  String get authCounselorNote;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @authEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email, like name@example.com.'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordMissing.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get authPasswordMissing;

  /// No description provided for @authSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignIn;

  /// No description provided for @authForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgot;

  /// No description provided for @authNewStudent.
  ///
  /// In en, this message translates to:
  /// **'New student? Create an account'**
  String get authNewStudent;

  /// No description provided for @authWrongPassword.
  ///
  /// In en, this message translates to:
  /// **'Email or password is not right.'**
  String get authWrongPassword;

  /// No description provided for @authEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Your email is not confirmed yet. Open the link we sent you, or send it again.'**
  String get authEmailNotConfirmed;

  /// No description provided for @authEmailTaken.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists. Please sign in.'**
  String get authEmailTaken;

  /// No description provided for @authFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not sign in. Check your internet and try again.'**
  String get authFailed;

  /// No description provided for @authNotStudent.
  ///
  /// In en, this message translates to:
  /// **'This is not a student account. Choose “Counselor” instead.'**
  String get authNotStudent;

  /// No description provided for @authNotCounselor.
  ///
  /// In en, this message translates to:
  /// **'This is not a counselor account. Choose “Student” instead.'**
  String get authNotCounselor;

  /// No description provided for @authAdminUseWeb.
  ///
  /// In en, this message translates to:
  /// **'Admin accounts use the MindEase admin website, not this app.'**
  String get authAdminUseWeb;

  /// No description provided for @authProfileMissing.
  ///
  /// In en, this message translates to:
  /// **'Your account is not set up yet. Please try again later or contact the MindEase team.'**
  String get authProfileMissing;

  /// No description provided for @authSuspended.
  ///
  /// In en, this message translates to:
  /// **'This account is suspended. Please contact the MindEase team.'**
  String get authSuspended;

  /// No description provided for @authSignUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a student account'**
  String get authSignUpTitle;

  /// No description provided for @authSignUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your private space for stress check-ins and support.'**
  String get authSignUpSubtitle;

  /// No description provided for @authFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get authFullName;

  /// No description provided for @authNameMissing.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name.'**
  String get authNameMissing;

  /// No description provided for @authPasswordRule.
  ///
  /// In en, this message translates to:
  /// **'At least {count} characters'**
  String authPasswordRule(int count);

  /// No description provided for @authAgree.
  ///
  /// In en, this message translates to:
  /// **'I understand MindEase gives general support and is not a medical diagnosis.'**
  String get authAgree;

  /// No description provided for @authAgreeMissing.
  ///
  /// In en, this message translates to:
  /// **'Please tick the box to continue.'**
  String get authAgreeMissing;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authCreateAccount;

  /// No description provided for @authSignUpDone.
  ///
  /// In en, this message translates to:
  /// **'Account created'**
  String get authSignUpDone;

  /// No description provided for @authSignUpDoneBody.
  ///
  /// In en, this message translates to:
  /// **'If you got an email, confirm it first. Then sign in as a student.'**
  String get authSignUpDoneBody;

  /// No description provided for @authBackToLogin.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get authBackToLogin;

  /// No description provided for @authResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get authResetTitle;

  /// No description provided for @authResetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We will email you a link to choose a new password.'**
  String get authResetSubtitle;

  /// No description provided for @authResetSend.
  ///
  /// In en, this message translates to:
  /// **'Send link'**
  String get authResetSend;

  /// No description provided for @authResetSent.
  ///
  /// In en, this message translates to:
  /// **'If an account exists for this email, a reset link is on its way.'**
  String get authResetSent;

  /// No description provided for @authNewPasswordTitle.
  ///
  /// In en, this message translates to:
  /// **'Set a new password'**
  String get authNewPasswordTitle;

  /// No description provided for @authNewPasswordSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password for your account.'**
  String get authNewPasswordSubtitle;

  /// No description provided for @authNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get authNewPassword;

  /// No description provided for @authNewPasswordRepeat.
  ///
  /// In en, this message translates to:
  /// **'Repeat the new password'**
  String get authNewPasswordRepeat;

  /// No description provided for @authPasswordsDiffer.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authPasswordsDiffer;

  /// No description provided for @authNewPasswordSave.
  ///
  /// In en, this message translates to:
  /// **'Save new password'**
  String get authNewPasswordSave;

  /// No description provided for @authNewPasswordSaved.
  ///
  /// In en, this message translates to:
  /// **'Your new password is saved.'**
  String get authNewPasswordSaved;

  /// No description provided for @authSamePassword.
  ///
  /// In en, this message translates to:
  /// **'Please choose a password you have not used before.'**
  String get authSamePassword;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get tabHabits;

  /// No description provided for @tabLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get tabLibrary;

  /// No description provided for @tabCare.
  ///
  /// In en, this message translates to:
  /// **'Care'**
  String get tabCare;

  /// No description provided for @tabProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get tabProfile;

  /// No description provided for @homeHello.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeHello;

  /// No description provided for @homeHelloSub.
  ///
  /// In en, this message translates to:
  /// **'Take a slow breath. How are you today?'**
  String get homeHelloSub;

  /// No description provided for @tabHabitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your habits'**
  String get tabHabitsTitle;

  /// No description provided for @tabHabitsSub.
  ///
  /// In en, this message translates to:
  /// **'Sleep, screen time and steps'**
  String get tabHabitsSub;

  /// No description provided for @tabLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Wellness library'**
  String get tabLibraryTitle;

  /// No description provided for @tabLibrarySub.
  ///
  /// In en, this message translates to:
  /// **'Short exercises, articles and sounds to feel calmer'**
  String get tabLibrarySub;

  /// No description provided for @tabCareTitle.
  ///
  /// In en, this message translates to:
  /// **'Care and support'**
  String get tabCareTitle;

  /// No description provided for @tabCareSub.
  ///
  /// In en, this message translates to:
  /// **'Talk to a university counselor'**
  String get tabCareSub;

  /// No description provided for @tabProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile and privacy'**
  String get tabProfileTitle;

  /// No description provided for @tabProfileSub.
  ///
  /// In en, this message translates to:
  /// **'Your account, language and sharing'**
  String get tabProfileSub;

  /// No description provided for @homeCheckinTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily check-in'**
  String get homeCheckinTitle;

  /// No description provided for @homeCheckinBody.
  ///
  /// In en, this message translates to:
  /// **'10 short questions, your diary and your habits. About 5 minutes.'**
  String get homeCheckinBody;

  /// No description provided for @homeStartCheckin.
  ///
  /// In en, this message translates to:
  /// **'Start check-in'**
  String get homeStartCheckin;

  /// No description provided for @homeYourLevel.
  ///
  /// In en, this message translates to:
  /// **'Your stress level'**
  String get homeYourLevel;

  /// No description provided for @homeWhy.
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get homeWhy;

  /// No description provided for @homeNoResult.
  ///
  /// In en, this message translates to:
  /// **'No result yet. Your first check-in will show your estimated stress level here.'**
  String get homeNoResult;

  /// No description provided for @homeLevelFrom.
  ///
  /// In en, this message translates to:
  /// **'From your check-in on {date}'**
  String homeLevelFrom(String date);

  /// No description provided for @homeDiary.
  ///
  /// In en, this message translates to:
  /// **'Private diary'**
  String get homeDiary;

  /// No description provided for @homeDiarySub.
  ///
  /// In en, this message translates to:
  /// **'Write or speak about your day — only you can read it'**
  String get homeDiarySub;

  /// No description provided for @homeChat.
  ///
  /// In en, this message translates to:
  /// **'Talk it through'**
  String get homeChat;

  /// No description provided for @homeChatSub.
  ///
  /// In en, this message translates to:
  /// **'Chat with the MindEase assistant (AI)'**
  String get homeChatSub;

  /// No description provided for @homeBreathing.
  ///
  /// In en, this message translates to:
  /// **'Quick calm: 4-7-8 breathing'**
  String get homeBreathing;

  /// No description provided for @homeBreathingSub.
  ///
  /// In en, this message translates to:
  /// **'Breathe in 4 · hold 7 · breathe out 8'**
  String get homeBreathingSub;

  /// No description provided for @homeCare.
  ///
  /// In en, this message translates to:
  /// **'Talk to a counselor'**
  String get homeCare;

  /// No description provided for @homeCareSub.
  ///
  /// In en, this message translates to:
  /// **'Book a private session'**
  String get homeCareSub;

  /// No description provided for @homeCommunity.
  ///
  /// In en, this message translates to:
  /// **'Community'**
  String get homeCommunity;

  /// No description provided for @homeCommunitySub.
  ///
  /// In en, this message translates to:
  /// **'Anonymous support from other students'**
  String get homeCommunitySub;

  /// No description provided for @notifTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notifTitle;

  /// No description provided for @notifEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing new.'**
  String get notifEmpty;

  /// No description provided for @notifBooked.
  ///
  /// In en, this message translates to:
  /// **'Your appointment request was sent.'**
  String get notifBooked;

  /// No description provided for @notifConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Your appointment is confirmed.'**
  String get notifConfirmed;

  /// No description provided for @notifRejected.
  ///
  /// In en, this message translates to:
  /// **'The counselor could not take this appointment. Please choose another time.'**
  String get notifRejected;

  /// No description provided for @notifCancelled.
  ///
  /// In en, this message translates to:
  /// **'An appointment was cancelled.'**
  String get notifCancelled;

  /// No description provided for @notifCompleted.
  ///
  /// In en, this message translates to:
  /// **'An appointment is marked as done.'**
  String get notifCompleted;

  /// No description provided for @notifOther.
  ///
  /// In en, this message translates to:
  /// **'You have an update.'**
  String get notifOther;

  /// No description provided for @counselorPortalTitle.
  ///
  /// In en, this message translates to:
  /// **'Counselor portal'**
  String get counselorPortalTitle;

  /// No description provided for @counselorPortalSub.
  ///
  /// In en, this message translates to:
  /// **'Thank you for supporting students'**
  String get counselorPortalSub;

  /// No description provided for @profileLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get profileLogout;

  /// No description provided for @resultOutOf100.
  ///
  /// In en, this message translates to:
  /// **'/ 100'**
  String get resultOutOf100;

  /// No description provided for @trendsTitle.
  ///
  /// In en, this message translates to:
  /// **'Last {days} days'**
  String trendsTitle(int days);

  /// No description provided for @trends7d.
  ///
  /// In en, this message translates to:
  /// **'7d'**
  String get trends7d;

  /// No description provided for @trends30d.
  ///
  /// In en, this message translates to:
  /// **'30d'**
  String get trends30d;

  /// No description provided for @trendsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your progress shows here after your check-ins.'**
  String get trendsEmpty;

  /// No description provided for @trendsAverage.
  ///
  /// In en, this message translates to:
  /// **'Average: {score}'**
  String trendsAverage(String score);

  /// No description provided for @habitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s habits'**
  String get habitsTitle;

  /// No description provided for @habitsStep.
  ///
  /// In en, this message translates to:
  /// **'Check-in · habits'**
  String get habitsStep;

  /// No description provided for @habitsIntro.
  ///
  /// In en, this message translates to:
  /// **'Add today\'s sleep, screen time and steps. Skip any you don\'t know.'**
  String get habitsIntro;

  /// No description provided for @habitsSleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get habitsSleep;

  /// No description provided for @habitsSleepHint.
  ///
  /// In en, this message translates to:
  /// **'Hours slept last night (e.g. 6.5)'**
  String get habitsSleepHint;

  /// No description provided for @habitsSleepField.
  ///
  /// In en, this message translates to:
  /// **'Sleep hours'**
  String get habitsSleepField;

  /// No description provided for @habitsScreen.
  ///
  /// In en, this message translates to:
  /// **'Screen time'**
  String get habitsScreen;

  /// No description provided for @habitsScreenHint.
  ///
  /// In en, this message translates to:
  /// **'Phone and computer, not for study'**
  String get habitsScreenHint;

  /// No description provided for @habitsHours.
  ///
  /// In en, this message translates to:
  /// **'Hours'**
  String get habitsHours;

  /// No description provided for @habitsMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get habitsMinutes;

  /// No description provided for @habitsSteps.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get habitsSteps;

  /// No description provided for @habitsStepsHint.
  ///
  /// In en, this message translates to:
  /// **'From your phone or watch'**
  String get habitsStepsHint;

  /// No description provided for @habitsStepsField.
  ///
  /// In en, this message translates to:
  /// **'Steps today'**
  String get habitsStepsField;

  /// No description provided for @habitsSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get habitsSkipped;

  /// No description provided for @habitsClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get habitsClear;

  /// No description provided for @habitsPhoneNote.
  ///
  /// In en, this message translates to:
  /// **'Your habits are one part of your result. Skipped habits are simply left out.'**
  String get habitsPhoneNote;

  /// No description provided for @habitsSleepInvalid.
  ///
  /// In en, this message translates to:
  /// **'Sleep must be between 0 and 24 hours.'**
  String get habitsSleepInvalid;

  /// No description provided for @habitsScreenInvalid.
  ///
  /// In en, this message translates to:
  /// **'Screen time must be up to 24 hours, minutes 0–59.'**
  String get habitsScreenInvalid;

  /// No description provided for @habitsStepsInvalid.
  ///
  /// In en, this message translates to:
  /// **'Steps must be a whole number up to 100,000.'**
  String get habitsStepsInvalid;

  /// No description provided for @habitsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Check your internet and try again.'**
  String get habitsSaveFailed;

  /// No description provided for @habitsSave.
  ///
  /// In en, this message translates to:
  /// **'Save habits'**
  String get habitsSave;

  /// No description provided for @habitsSaveContinue.
  ///
  /// In en, this message translates to:
  /// **'Save and see my result'**
  String get habitsSaveContinue;

  /// No description provided for @habitsSkipAll.
  ///
  /// In en, this message translates to:
  /// **'Skip habits for today'**
  String get habitsSkipAll;

  /// No description provided for @habitsToday.
  ///
  /// In en, this message translates to:
  /// **'Today\'s habits'**
  String get habitsToday;

  /// No description provided for @habitsLog.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get habitsLog;

  /// No description provided for @habitsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get habitsEdit;

  /// No description provided for @habitsHoursShort.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String habitsHoursShort(String hours);

  /// No description provided for @habitsSleepShort.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get habitsSleepShort;

  /// No description provided for @habitsScreenShort.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get habitsScreenShort;

  /// No description provided for @habitsStepsShort.
  ///
  /// In en, this message translates to:
  /// **'Steps'**
  String get habitsStepsShort;

  /// No description provided for @habitsLast7.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get habitsLast7;

  /// No description provided for @habitsNoData.
  ///
  /// In en, this message translates to:
  /// **'No data'**
  String get habitsNoData;

  /// No description provided for @habitsNoneYet.
  ///
  /// In en, this message translates to:
  /// **'No habits saved in the last 7 days.'**
  String get habitsNoneYet;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Your result'**
  String get resultTitle;

  /// No description provided for @resultWorking.
  ///
  /// In en, this message translates to:
  /// **'Putting your check-in together…'**
  String get resultWorking;

  /// No description provided for @resultHeading.
  ///
  /// In en, this message translates to:
  /// **'Estimated stress level from today\'s check-in'**
  String get resultHeading;

  /// No description provided for @resultLowSentence.
  ///
  /// In en, this message translates to:
  /// **'Your estimated stress level is low today. Keep doing what helps you.'**
  String get resultLowSentence;

  /// No description provided for @resultModerateSentence.
  ///
  /// In en, this message translates to:
  /// **'Your estimated stress level is moderate. Short breaks and good sleep may help.'**
  String get resultModerateSentence;

  /// No description provided for @resultHighSentence.
  ///
  /// In en, this message translates to:
  /// **'Your estimated stress level is high today. You do not have to handle it alone.'**
  String get resultHighSentence;

  /// No description provided for @resultParts.
  ///
  /// In en, this message translates to:
  /// **'What went into it'**
  String get resultParts;

  /// No description provided for @resultPartQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get resultPartQuestions;

  /// No description provided for @resultPartDiary.
  ///
  /// In en, this message translates to:
  /// **'Diary'**
  String get resultPartDiary;

  /// No description provided for @resultPartHabits.
  ///
  /// In en, this message translates to:
  /// **'Habits'**
  String get resultPartHabits;

  /// No description provided for @resultPartValue.
  ///
  /// In en, this message translates to:
  /// **'{score} · {weight}'**
  String resultPartValue(String score, String weight);

  /// No description provided for @resultPartsNote.
  ///
  /// In en, this message translates to:
  /// **'The percent is how much each part counted. Skipped parts are left out and the others count more.'**
  String get resultPartsNote;

  /// No description provided for @resultCounselorTitle.
  ///
  /// In en, this message translates to:
  /// **'Talking to someone can help'**
  String get resultCounselorTitle;

  /// No description provided for @resultCounselorBody.
  ///
  /// In en, this message translates to:
  /// **'A university counselor can listen and help you plan the next days. Booking is private.'**
  String get resultCounselorBody;

  /// No description provided for @resultMayHelp.
  ///
  /// In en, this message translates to:
  /// **'What may help now'**
  String get resultMayHelp;

  /// No description provided for @resultDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get resultDone;

  /// No description provided for @contentTypeExercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get contentTypeExercise;

  /// No description provided for @contentTypeArticle.
  ///
  /// In en, this message translates to:
  /// **'Article'**
  String get contentTypeArticle;

  /// No description provided for @contentTypeStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get contentTypeStory;

  /// No description provided for @contentTypeMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get contentTypeMusic;

  /// No description provided for @contentTypeVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get contentTypeVideo;

  /// No description provided for @contentTypeRecitation.
  ///
  /// In en, this message translates to:
  /// **'Recitation'**
  String get contentTypeRecitation;

  /// No description provided for @contentMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String contentMinutes(int minutes);

  /// No description provided for @contentSearch.
  ///
  /// In en, this message translates to:
  /// **'Search exercises, articles, music…'**
  String get contentSearch;

  /// No description provided for @contentAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get contentAll;

  /// No description provided for @contentFavourites.
  ///
  /// In en, this message translates to:
  /// **'Favourites'**
  String get contentFavourites;

  /// No description provided for @contentNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches your search or filter.'**
  String get contentNone;

  /// No description provided for @contentNoFavourites.
  ///
  /// In en, this message translates to:
  /// **'No favourites yet. Tap the heart on an item to keep it here.'**
  String get contentNoFavourites;

  /// No description provided for @contentSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested for you'**
  String get contentSuggested;

  /// No description provided for @contentForLevel.
  ///
  /// In en, this message translates to:
  /// **'For your level'**
  String get contentForLevel;

  /// No description provided for @contentForTopic.
  ///
  /// In en, this message translates to:
  /// **'About {topic}'**
  String contentForTopic(String topic);

  /// No description provided for @contentDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Wellness library'**
  String get contentDetailTitle;

  /// No description provided for @contentFavourite.
  ///
  /// In en, this message translates to:
  /// **'Add to favourites'**
  String get contentFavourite;

  /// No description provided for @contentUnfavourite.
  ///
  /// In en, this message translates to:
  /// **'Remove from favourites'**
  String get contentUnfavourite;

  /// No description provided for @contentFavouriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update favourites right now.'**
  String get contentFavouriteFailed;

  /// No description provided for @contentAvgImprovement.
  ///
  /// In en, this message translates to:
  /// **'Students felt on average {points} points calmer after this.'**
  String contentAvgImprovement(String points);

  /// No description provided for @contentStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get contentStart;

  /// No description provided for @contentOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get contentOpen;

  /// No description provided for @contentOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this link on your phone.'**
  String get contentOpenFailed;

  /// No description provided for @ratingTitle.
  ///
  /// In en, this message translates to:
  /// **'How stressed do you feel?'**
  String get ratingTitle;

  /// No description provided for @ratingHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional. 1 = calm, 10 = very stressed. It helps us suggest what works for you.'**
  String get ratingHelp;

  /// No description provided for @ratingBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get ratingBefore;

  /// No description provided for @ratingAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get ratingAfter;

  /// No description provided for @ratingCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get ratingCalm;

  /// No description provided for @ratingVery.
  ///
  /// In en, this message translates to:
  /// **'Very stressed'**
  String get ratingVery;

  /// No description provided for @ratingSave.
  ///
  /// In en, this message translates to:
  /// **'Save rating'**
  String get ratingSave;

  /// No description provided for @ratingSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved: before {before}, after {after}.'**
  String ratingSaved(int before, int after);

  /// No description provided for @ratingSavedBetter.
  ///
  /// In en, this message translates to:
  /// **'Saved: from {before} to {after}. Nice — you feel a little calmer.'**
  String ratingSavedBetter(int before, int after);

  /// No description provided for @ratingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your rating. Please try again.'**
  String get ratingFailed;

  /// No description provided for @breathTitle.
  ///
  /// In en, this message translates to:
  /// **'4-7-8 breathing'**
  String get breathTitle;

  /// No description provided for @breathPattern.
  ///
  /// In en, this message translates to:
  /// **'Breathe in 4 s · hold 7 s · breathe out 8 s · 4 rounds'**
  String get breathPattern;

  /// No description provided for @breathReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get breathReady;

  /// No description provided for @breathReadyHelp.
  ///
  /// In en, this message translates to:
  /// **'Sit comfortably and press Start when you are ready.'**
  String get breathReadyHelp;

  /// No description provided for @breathIn.
  ///
  /// In en, this message translates to:
  /// **'Breathe in'**
  String get breathIn;

  /// No description provided for @breathInHelp.
  ///
  /// In en, this message translates to:
  /// **'Breathe in gently through your nose.'**
  String get breathInHelp;

  /// No description provided for @breathHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get breathHold;

  /// No description provided for @breathHoldHelp.
  ///
  /// In en, this message translates to:
  /// **'Hold your breath comfortably, without straining.'**
  String get breathHoldHelp;

  /// No description provided for @breathOut.
  ///
  /// In en, this message translates to:
  /// **'Breathe out'**
  String get breathOut;

  /// No description provided for @breathOutHelp.
  ///
  /// In en, this message translates to:
  /// **'Breathe out slowly through your mouth.'**
  String get breathOutHelp;

  /// No description provided for @breathPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get breathPaused;

  /// No description provided for @breathPausedHelp.
  ///
  /// In en, this message translates to:
  /// **'Press Resume to go on.'**
  String get breathPausedHelp;

  /// No description provided for @breathDone.
  ///
  /// In en, this message translates to:
  /// **'Well done'**
  String get breathDone;

  /// No description provided for @breathDoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Take a moment to notice how you feel now.'**
  String get breathDoneHelp;

  /// No description provided for @breathRound.
  ///
  /// In en, this message translates to:
  /// **'Round {round} of {total}'**
  String breathRound(int round, int total);

  /// No description provided for @breathStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get breathStart;

  /// No description provided for @breathResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get breathResume;

  /// No description provided for @breathAgain.
  ///
  /// In en, this message translates to:
  /// **'Start again'**
  String get breathAgain;

  /// No description provided for @breathPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get breathPause;

  /// No description provided for @breathFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get breathFinish;

  /// No description provided for @sessionVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get sessionVideo;

  /// No description provided for @sessionVoice.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get sessionVoice;

  /// No description provided for @sessionChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get sessionChat;

  /// No description provided for @sessionInPerson.
  ///
  /// In en, this message translates to:
  /// **'In person'**
  String get sessionInPerson;

  /// No description provided for @bookFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get bookFree;

  /// No description provided for @bookFeePkr.
  ///
  /// In en, this message translates to:
  /// **'PKR {fee}'**
  String bookFeePkr(int fee);

  /// No description provided for @apptPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get apptPending;

  /// No description provided for @apptConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get apptConfirmed;

  /// No description provided for @apptRejected.
  ///
  /// In en, this message translates to:
  /// **'Not possible'**
  String get apptRejected;

  /// No description provided for @apptCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get apptCancelled;

  /// No description provided for @apptCompleted.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get apptCompleted;

  /// No description provided for @apptJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get apptJoin;

  /// No description provided for @apptCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get apptCancel;

  /// No description provided for @apptKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get apptKeep;

  /// No description provided for @apptCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this appointment?'**
  String get apptCancelTitle;

  /// No description provided for @apptCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The counselor will be told. You can book again any time.'**
  String get apptCancelBody;

  /// No description provided for @apptPaymentLater.
  ///
  /// In en, this message translates to:
  /// **'Fee PKR {fee}: the payment step comes later (test mode).'**
  String apptPaymentLater(int fee);

  /// No description provided for @careMySessions.
  ///
  /// In en, this message translates to:
  /// **'Your sessions'**
  String get careMySessions;

  /// No description provided for @careNoSessions.
  ///
  /// In en, this message translates to:
  /// **'No sessions booked.'**
  String get careNoSessions;

  /// No description provided for @careCounselors.
  ///
  /// In en, this message translates to:
  /// **'University counselors'**
  String get careCounselors;

  /// No description provided for @careNoCounselors.
  ///
  /// In en, this message translates to:
  /// **'No counselors are available right now.'**
  String get careNoCounselors;

  /// No description provided for @careBook.
  ///
  /// In en, this message translates to:
  /// **'Book a private session'**
  String get careBook;

  /// No description provided for @careCounselor.
  ///
  /// In en, this message translates to:
  /// **'Counselor'**
  String get careCounselor;

  /// No description provided for @carePrivacy.
  ///
  /// In en, this message translates to:
  /// **'Booking does not share your diary or results. Sharing is a separate choice in Profile.'**
  String get carePrivacy;

  /// No description provided for @bookTitle.
  ///
  /// In en, this message translates to:
  /// **'Book a session'**
  String get bookTitle;

  /// No description provided for @bookCounselor.
  ///
  /// In en, this message translates to:
  /// **'Counselor'**
  String get bookCounselor;

  /// No description provided for @bookType.
  ///
  /// In en, this message translates to:
  /// **'Type of session'**
  String get bookType;

  /// No description provided for @bookDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get bookDay;

  /// No description provided for @bookTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get bookTime;

  /// No description provided for @bookNote.
  ///
  /// In en, this message translates to:
  /// **'Reason for the visit (optional)'**
  String get bookNote;

  /// No description provided for @bookNoteHelp.
  ///
  /// In en, this message translates to:
  /// **'Only this counselor can read it.'**
  String get bookNoteHelp;

  /// No description provided for @bookFeeFree.
  ///
  /// In en, this message translates to:
  /// **'This session is free.'**
  String get bookFeeFree;

  /// No description provided for @bookFeePaid.
  ///
  /// In en, this message translates to:
  /// **'Fee: PKR {fee}. The counselor confirms first; the payment step comes later (test mode).'**
  String bookFeePaid(int fee);

  /// No description provided for @bookSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send request'**
  String get bookSubmit;

  /// No description provided for @bookSlotTaken.
  ///
  /// In en, this message translates to:
  /// **'This time was just booked. Please pick another.'**
  String get bookSlotTaken;

  /// No description provided for @bookTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Please choose a time at least 30 minutes from now.'**
  String get bookTooSoon;

  /// No description provided for @bookCounselorGone.
  ///
  /// In en, this message translates to:
  /// **'This counselor is not available any more.'**
  String get bookCounselorGone;

  /// No description provided for @bookFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the request. Check your internet and try again.'**
  String get bookFailed;

  /// No description provided for @bookSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get bookSentTitle;

  /// No description provided for @bookSentBody.
  ///
  /// In en, this message translates to:
  /// **'You will get a notification when the counselor answers.'**
  String get bookSentBody;

  /// No description provided for @bookSeeSessions.
  ///
  /// In en, this message translates to:
  /// **'See my sessions'**
  String get bookSeeSessions;

  /// No description provided for @consentSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing on: this counselor can see your results, habits, diary and chats.'**
  String get consentSharing;

  /// No description provided for @consentNotSharing.
  ///
  /// In en, this message translates to:
  /// **'Not sharing.'**
  String get consentNotSharing;

  /// No description provided for @consentConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Share with {name}?'**
  String consentConfirmTitle(String name);

  /// No description provided for @consentConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'They will see your results, trends, habits, diary and chats while sharing is on. You can turn it off any time; it stops at once.'**
  String get consentConfirmBody;

  /// No description provided for @consentYes.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get consentYes;

  /// No description provided for @consentNo.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get consentNo;

  /// No description provided for @consentOn.
  ///
  /// In en, this message translates to:
  /// **'Sharing with {name} is on.'**
  String consentOn(String name);

  /// No description provided for @consentOff.
  ///
  /// In en, this message translates to:
  /// **'Sharing with {name} stopped.'**
  String consentOff(String name);

  /// No description provided for @profileStudent.
  ///
  /// In en, this message translates to:
  /// **'Student account'**
  String get profileStudent;

  /// No description provided for @profileLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get profileLanguage;

  /// No description provided for @profileLanguageHelp.
  ///
  /// In en, this message translates to:
  /// **'The check-in questions can also be shown in another language on their own screen.'**
  String get profileLanguageHelp;

  /// No description provided for @profileSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing with counselors'**
  String get profileSharing;

  /// No description provided for @profileSharingHelp.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Turn it on only for a counselor you trust.'**
  String get profileSharingHelp;

  /// No description provided for @profileHistory.
  ///
  /// In en, this message translates to:
  /// **'My past check-ins'**
  String get profileHistory;

  /// No description provided for @profileLogoutAsk.
  ///
  /// In en, this message translates to:
  /// **'Log out of MindEase on this phone?'**
  String get profileLogoutAsk;

  /// No description provided for @introSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get introSkip;

  /// No description provided for @introNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get introNext;

  /// No description provided for @intro2Title.
  ///
  /// In en, this message translates to:
  /// **'Check in, in two minutes'**
  String get intro2Title;

  /// No description provided for @intro2Body.
  ///
  /// In en, this message translates to:
  /// **'Answer 10 short questions, write or speak about your day, and add your sleep, screen time and steps if you like.'**
  String get intro2Body;

  /// No description provided for @intro3Title.
  ///
  /// In en, this message translates to:
  /// **'See why, and get support'**
  String get intro3Title;

  /// No description provided for @intro3Body.
  ///
  /// In en, this message translates to:
  /// **'See your estimated stress level with the main reasons in easy words, then try calm content, breathing, or talk to a counselor.'**
  String get intro3Body;

  /// No description provided for @authWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create an account or sign in to continue.'**
  String get authWelcomeSubtitle;

  /// No description provided for @authSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInTitle;

  /// No description provided for @authSignInSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Students and counselors sign in here.'**
  String get authSignInSubtitle;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'I already have an account'**
  String get authHaveAccount;

  /// No description provided for @authPasswordIncorrect.
  ///
  /// In en, this message translates to:
  /// **'The password is not right. Please try again.'**
  String get authPasswordIncorrect;

  /// No description provided for @authUnknownEmail.
  ///
  /// In en, this message translates to:
  /// **'No account uses this email. Please create an account first.'**
  String get authUnknownEmail;

  /// No description provided for @authInvalidDetails.
  ///
  /// In en, this message translates to:
  /// **'Some details are not right. Please check them and try again.'**
  String get authInvalidDetails;

  /// No description provided for @authDepartment.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get authDepartment;

  /// No description provided for @authDepartmentMissing.
  ///
  /// In en, this message translates to:
  /// **'Please choose your department.'**
  String get authDepartmentMissing;

  /// No description provided for @authCounselorSignUpLink.
  ///
  /// In en, this message translates to:
  /// **'I am a counselor: create a counselor account'**
  String get authCounselorSignUpLink;

  /// No description provided for @authCounselorSignUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Counselor account'**
  String get authCounselorSignUpTitle;

  /// No description provided for @authCounselorSignUpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The MindEase admin checks your details before students can book you.'**
  String get authCounselorSignUpSubtitle;

  /// No description provided for @authCounselorTitleHelp.
  ///
  /// In en, this message translates to:
  /// **'For example: Clinical Psychologist, MPhil'**
  String get authCounselorTitleHelp;

  /// No description provided for @authCounselorTitleMissing.
  ///
  /// In en, this message translates to:
  /// **'Please enter your qualification or title.'**
  String get authCounselorTitleMissing;

  /// No description provided for @authCounselorFee.
  ///
  /// In en, this message translates to:
  /// **'Fee per session in PKR (0 = free)'**
  String get authCounselorFee;

  /// No description provided for @authCounselorFeeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a fee from 0 to 100000.'**
  String get authCounselorFeeInvalid;

  /// No description provided for @authCounselorCreate.
  ///
  /// In en, this message translates to:
  /// **'Create counselor account'**
  String get authCounselorCreate;

  /// No description provided for @authNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'This is not available yet.'**
  String get authNotAvailable;

  /// No description provided for @notifNewRequest.
  ///
  /// In en, this message translates to:
  /// **'A student sent a new session request.'**
  String get notifNewRequest;

  /// No description provided for @notifStudentCancelled.
  ///
  /// In en, this message translates to:
  /// **'A student cancelled a session.'**
  String get notifStudentCancelled;

  /// No description provided for @notifConsentGiven.
  ///
  /// In en, this message translates to:
  /// **'A student started sharing their stress levels with you.'**
  String get notifConsentGiven;

  /// No description provided for @notifConsentWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'A student stopped sharing with you.'**
  String get notifConsentWithdrawn;

  /// No description provided for @cTabSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get cTabSessions;

  /// No description provided for @cTabStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get cTabStudents;

  /// No description provided for @cTabNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get cTabNotes;

  /// No description provided for @cSessionsSub.
  ///
  /// In en, this message translates to:
  /// **'Requests and sessions'**
  String get cSessionsSub;

  /// No description provided for @cStudentsSub.
  ///
  /// In en, this message translates to:
  /// **'Students who share their levels with you'**
  String get cStudentsSub;

  /// No description provided for @cNotesSub.
  ///
  /// In en, this message translates to:
  /// **'Private notes: only you can read them'**
  String get cNotesSub;

  /// No description provided for @cProfileSub.
  ///
  /// In en, this message translates to:
  /// **'Your card for students'**
  String get cProfileSub;

  /// No description provided for @cStatToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get cStatToday;

  /// No description provided for @cStatRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get cStatRequests;

  /// No description provided for @cStatSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get cStatSharing;

  /// No description provided for @cRequests.
  ///
  /// In en, this message translates to:
  /// **'New requests'**
  String get cRequests;

  /// No description provided for @cNoRequests.
  ///
  /// In en, this message translates to:
  /// **'No new requests.'**
  String get cNoRequests;

  /// No description provided for @cUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming sessions'**
  String get cUpcoming;

  /// No description provided for @cNoUpcoming.
  ///
  /// In en, this message translates to:
  /// **'No upcoming sessions. New bookings appear under New requests.'**
  String get cNoUpcoming;

  /// No description provided for @cToComplete.
  ///
  /// In en, this message translates to:
  /// **'Finished: mark as completed'**
  String get cToComplete;

  /// No description provided for @cPast.
  ///
  /// In en, this message translates to:
  /// **'Earlier sessions'**
  String get cPast;

  /// No description provided for @cNoPast.
  ///
  /// In en, this message translates to:
  /// **'No earlier sessions yet.'**
  String get cNoPast;

  /// No description provided for @cAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get cAccept;

  /// No description provided for @cDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get cDecline;

  /// No description provided for @cComplete.
  ///
  /// In en, this message translates to:
  /// **'Mark completed'**
  String get cComplete;

  /// No description provided for @cAccepted.
  ///
  /// In en, this message translates to:
  /// **'Session accepted. The student is told.'**
  String get cAccepted;

  /// No description provided for @cDeclined.
  ///
  /// In en, this message translates to:
  /// **'Request declined. The student is told.'**
  String get cDeclined;

  /// No description provided for @cCompleted.
  ///
  /// In en, this message translates to:
  /// **'Marked as completed.'**
  String get cCompleted;

  /// No description provided for @cNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This session cannot be changed now. The list is updated.'**
  String get cNotAllowed;

  /// No description provided for @cAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Accept this session?'**
  String get cAcceptTitle;

  /// No description provided for @cMeetingLink.
  ///
  /// In en, this message translates to:
  /// **'Meeting link (optional)'**
  String get cMeetingLink;

  /// No description provided for @cMeetingLinkHelp.
  ///
  /// In en, this message translates to:
  /// **'Starts with https://, for example a Jitsi Meet link.'**
  String get cMeetingLinkHelp;

  /// No description provided for @cLinkInvalid.
  ///
  /// In en, this message translates to:
  /// **'The link must start with https://'**
  String get cLinkInvalid;

  /// No description provided for @cDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline this request?'**
  String get cDeclineTitle;

  /// No description provided for @cDeclineBody.
  ///
  /// In en, this message translates to:
  /// **'The student will be told and can choose another time.'**
  String get cDeclineBody;

  /// No description provided for @cGoBack.
  ///
  /// In en, this message translates to:
  /// **'Go back'**
  String get cGoBack;

  /// No description provided for @cStudent.
  ///
  /// In en, this message translates to:
  /// **'Student'**
  String get cStudent;

  /// No description provided for @cStudentNote.
  ///
  /// In en, this message translates to:
  /// **'Student\'s note: {note}'**
  String cStudentNote(String note);

  /// No description provided for @cPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get cPaid;

  /// No description provided for @cUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet'**
  String get cUnpaid;

  /// No description provided for @cSharedHelp.
  ///
  /// In en, this message translates to:
  /// **'Only students who turned sharing on for you appear here. You see their stress level and trend only, never their diary or chats.'**
  String get cSharedHelp;

  /// No description provided for @cNoStudents.
  ///
  /// In en, this message translates to:
  /// **'No student is sharing with you yet.'**
  String get cNoStudents;

  /// No description provided for @cSharingSince.
  ///
  /// In en, this message translates to:
  /// **'Sharing since {date}'**
  String cSharingSince(String date);

  /// No description provided for @cLevelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Stress level by day'**
  String get cLevelsTitle;

  /// No description provided for @cLatest.
  ///
  /// In en, this message translates to:
  /// **'Latest estimated level'**
  String get cLatest;

  /// No description provided for @cNoResults.
  ///
  /// In en, this message translates to:
  /// **'No check-ins shared yet.'**
  String get cNoResults;

  /// No description provided for @cNoLonger.
  ///
  /// In en, this message translates to:
  /// **'This student is not sharing with you any more.'**
  String get cNoLonger;

  /// No description provided for @cScore.
  ///
  /// In en, this message translates to:
  /// **'Score {score}'**
  String cScore(String score);

  /// No description provided for @cOnlyLevels.
  ///
  /// In en, this message translates to:
  /// **'Diary and chat stay private to the student.'**
  String get cOnlyLevels;

  /// No description provided for @cNewNote.
  ///
  /// In en, this message translates to:
  /// **'New note'**
  String get cNewNote;

  /// No description provided for @cEditNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get cEditNote;

  /// No description provided for @cNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Write what you noticed in the session…'**
  String get cNoteHint;

  /// No description provided for @cNoteSave.
  ///
  /// In en, this message translates to:
  /// **'Save note'**
  String get cNoteSave;

  /// No description provided for @cNoteUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update note'**
  String get cNoteUpdate;

  /// No description provided for @cNoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Note saved.'**
  String get cNoteSaved;

  /// No description provided for @cNoteDeleted.
  ///
  /// In en, this message translates to:
  /// **'Note deleted.'**
  String get cNoteDeleted;

  /// No description provided for @cNoteDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this note?'**
  String get cNoteDeleteTitle;

  /// No description provided for @cDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cDelete;

  /// No description provided for @cNoNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet.'**
  String get cNoNotes;

  /// No description provided for @cNoNoteStudents.
  ///
  /// In en, this message translates to:
  /// **'You can write notes after you accept a session.'**
  String get cNoNoteStudents;

  /// No description provided for @cNoteEmpty.
  ///
  /// In en, this message translates to:
  /// **'Please write the note first.'**
  String get cNoteEmpty;

  /// No description provided for @cVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified by MindEase'**
  String get cVerified;

  /// No description provided for @cFee.
  ///
  /// In en, this message translates to:
  /// **'Fee'**
  String get cFee;

  /// No description provided for @cWaitingTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get cWaitingTitle;

  /// No description provided for @cWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you for joining. The MindEase admin checks every counselor account before it can be used. Please check again later.'**
  String get cWaitingBody;

  /// No description provided for @cWaitingCheck.
  ///
  /// In en, this message translates to:
  /// **'Check again'**
  String get cWaitingCheck;

  /// No description provided for @cWaitingYourDetails.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get cWaitingYourDetails;

  /// No description provided for @cAccount.
  ///
  /// In en, this message translates to:
  /// **'Counselor account'**
  String get cAccount;

  /// No description provided for @authPasswordWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak password. Please meet all the rules below.'**
  String get authPasswordWeak;

  /// No description provided for @pwStrength.
  ///
  /// In en, this message translates to:
  /// **'Password strength: {level}'**
  String pwStrength(String level);

  /// No description provided for @pwWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak'**
  String get pwWeak;

  /// No description provided for @pwMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get pwMedium;

  /// No description provided for @pwStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong'**
  String get pwStrong;

  /// No description provided for @pwNeeds.
  ///
  /// In en, this message translates to:
  /// **'Still needed:'**
  String get pwNeeds;

  /// No description provided for @pwAllRules.
  ///
  /// In en, this message translates to:
  /// **'All rules met'**
  String get pwAllRules;

  /// No description provided for @pwRuleUpper.
  ///
  /// In en, this message translates to:
  /// **'One capital letter (A–Z)'**
  String get pwRuleUpper;

  /// No description provided for @pwRuleLower.
  ///
  /// In en, this message translates to:
  /// **'One small letter (a–z)'**
  String get pwRuleLower;

  /// No description provided for @pwRuleDigit.
  ///
  /// In en, this message translates to:
  /// **'One number (0–9)'**
  String get pwRuleDigit;

  /// No description provided for @pwRuleSpecial.
  ///
  /// In en, this message translates to:
  /// **'One special character (! @ # - …)'**
  String get pwRuleSpecial;

  /// No description provided for @authNameLettersOnly.
  ///
  /// In en, this message translates to:
  /// **'Please enter your name using letters only.'**
  String get authNameLettersOnly;

  /// No description provided for @authAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get authAge;

  /// No description provided for @authAgeMissing.
  ///
  /// In en, this message translates to:
  /// **'Please choose your age ({min} to {max}).'**
  String authAgeMissing(int min, int max);

  /// No description provided for @deptCs.
  ///
  /// In en, this message translates to:
  /// **'Computer Science'**
  String get deptCs;

  /// No description provided for @deptSe.
  ///
  /// In en, this message translates to:
  /// **'Software Engineering'**
  String get deptSe;

  /// No description provided for @deptEce.
  ///
  /// In en, this message translates to:
  /// **'Electrical and Computer Engineering'**
  String get deptEce;

  /// No description provided for @deptMe.
  ///
  /// In en, this message translates to:
  /// **'Mechanical Engineering'**
  String get deptMe;

  /// No description provided for @deptCe.
  ///
  /// In en, this message translates to:
  /// **'Civil Engineering'**
  String get deptCe;

  /// No description provided for @deptMs.
  ///
  /// In en, this message translates to:
  /// **'Management Sciences'**
  String get deptMs;

  /// No description provided for @deptMath.
  ///
  /// In en, this message translates to:
  /// **'Mathematics'**
  String get deptMath;

  /// No description provided for @deptPhy.
  ///
  /// In en, this message translates to:
  /// **'Physics'**
  String get deptPhy;

  /// No description provided for @deptHum.
  ///
  /// In en, this message translates to:
  /// **'Humanities'**
  String get deptHum;

  /// No description provided for @deptOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get deptOther;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPassword;

  /// No description provided for @authFormIncomplete.
  ///
  /// In en, this message translates to:
  /// **'Fill in every field correctly to continue.'**
  String get authFormIncomplete;

  /// No description provided for @authCheckEmailTitle.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox'**
  String get authCheckEmailTitle;

  /// No description provided for @authCheckEmailBody.
  ///
  /// In en, this message translates to:
  /// **'We sent a link to {email}. Check your inbox (and the spam folder) and open the link on this phone to confirm your account.'**
  String authCheckEmailBody(String email);

  /// No description provided for @authResend.
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get authResend;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds} s'**
  String authResendIn(int seconds);

  /// No description provided for @authResent.
  ///
  /// In en, this message translates to:
  /// **'Sent again. Please check your inbox.'**
  String get authResent;

  /// No description provided for @authRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many emails in a short time. Please wait a minute and try again.'**
  String get authRateLimited;

  /// No description provided for @authLinkProblemTitle.
  ///
  /// In en, this message translates to:
  /// **'This link no longer works'**
  String get authLinkProblemTitle;

  /// No description provided for @authLinkExpiredBody.
  ///
  /// In en, this message translates to:
  /// **'The link has expired or was already used. If you already confirmed your email, just sign in. Otherwise ask for a new link below.'**
  String get authLinkExpiredBody;

  /// No description provided for @authLinkInvalidBody.
  ///
  /// In en, this message translates to:
  /// **'Something is wrong with this link. Please ask for a new one below.'**
  String get authLinkInvalidBody;

  /// No description provided for @authSendNewConfirmLink.
  ///
  /// In en, this message translates to:
  /// **'Send a new confirmation link'**
  String get authSendNewConfirmLink;

  /// No description provided for @authSendNewResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send a new reset link'**
  String get authSendNewResetLink;

  /// No description provided for @authNewPasswordSavedSignIn.
  ///
  /// In en, this message translates to:
  /// **'Your new password is saved. Please sign in with it.'**
  String get authNewPasswordSavedSignIn;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get profileEdit;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileSave;

  /// No description provided for @profileSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved'**
  String get profileSaved;

  /// No description provided for @profileSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Please try again.'**
  String get profileSaveFailed;

  /// No description provided for @profileNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not added yet'**
  String get profileNotSet;

  /// No description provided for @profileCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete your profile'**
  String get profileCompleteTitle;

  /// No description provided for @profileCompleteBody.
  ///
  /// In en, this message translates to:
  /// **'Add your age and department. You can change them any time in Profile.'**
  String get profileCompleteBody;

  /// No description provided for @profileCompleteSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip for now'**
  String get profileCompleteSkip;

  /// No description provided for @netOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'No internet connection'**
  String get netOfflineBanner;

  /// No description provided for @netServerDownBanner.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach MindEase right now'**
  String get netServerDownBanner;

  /// No description provided for @netOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Your work is kept on this phone. Connect and try again.'**
  String get netOfflineBody;

  /// No description provided for @netServerDownBody.
  ///
  /// In en, this message translates to:
  /// **'You are online, but the MindEase server is not answering. Please try again in a moment.'**
  String get netServerDownBody;

  /// No description provided for @netTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server is taking too long. Please try again.'**
  String get netTimeout;

  /// No description provided for @netNeedsInternet.
  ///
  /// In en, this message translates to:
  /// **'This needs the internet. Connect and try again.'**
  String get netNeedsInternet;

  /// No description provided for @netBackOnline.
  ///
  /// In en, this message translates to:
  /// **'Back online'**
  String get netBackOnline;

  /// No description provided for @netDraftRestored.
  ///
  /// In en, this message translates to:
  /// **'We kept what you wrote earlier.'**
  String get netDraftRestored;

  /// No description provided for @homeHelloName.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String homeHelloName(String name);

  /// No description provided for @pwChangeTitle.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get pwChangeTitle;

  /// No description provided for @pwChangeSub.
  ///
  /// In en, this message translates to:
  /// **'Type your current password, then the new one twice.'**
  String get pwChangeSub;

  /// No description provided for @pwCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get pwCurrent;

  /// No description provided for @pwChangeSave.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get pwChangeSave;

  /// No description provided for @pwChanged.
  ///
  /// In en, this message translates to:
  /// **'Your password was changed. Use the new one next time you sign in.'**
  String get pwChanged;

  /// No description provided for @pwWrongCurrent.
  ///
  /// In en, this message translates to:
  /// **'The current password is not right.'**
  String get pwWrongCurrent;

  /// No description provided for @pwChangeFailed.
  ///
  /// In en, this message translates to:
  /// **'The password could not be changed. Please try again.'**
  String get pwChangeFailed;

  /// No description provided for @pwTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Please wait a minute and try again.'**
  String get pwTooMany;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ur'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'ur':
      {
        switch (locale.scriptCode) {
          case 'Latn':
            return AppLocalizationsUrLatn();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ur':
      return AppLocalizationsUr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
