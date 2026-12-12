// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get notDiagnosis =>
      'MindEase gives general support and is not a medical diagnosis.';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get checkinTitle => 'Today\'s check-in';

  @override
  String get checkinIntro => '10 quick questions, about 2 minutes';

  @override
  String get checkinStart => 'Start';

  @override
  String get checkinContinue => 'Continue';

  @override
  String checkinProgressSoFar(int answered, int total) {
    return '$answered of $total answered';
  }

  @override
  String get checkinDoneTitle => 'Done for today';

  @override
  String get checkinDoneBody =>
      'You have finished today\'s questions. You can take it again with new questions; your latest attempt counts for today.';

  @override
  String get checkinSeeResult => 'See my result';

  @override
  String checkinProgress(int current, int total) {
    return '$current / $total';
  }

  @override
  String get checkinInstruction => 'Think about how you have felt recently.';

  @override
  String get checkinLanguageLabel => 'Question language';

  @override
  String get checkinLangEn => 'EN';

  @override
  String get checkinLangUr => 'اردو';

  @override
  String get checkinLangRoman => 'Roman';

  @override
  String get checkinShowAllThree => 'Show all three';

  @override
  String get checkinBack => 'Back';

  @override
  String get checkinNext => 'Next';

  @override
  String get checkinReviewAction => 'Review answers';

  @override
  String get checkinSaving => 'Saving…';

  @override
  String get checkinSaveFailed =>
      'Your answer was not saved. Please check your connection and try again.';

  @override
  String get checkinReviewTitle => 'Review your answers';

  @override
  String get checkinReviewHint => 'Tap an answer to change it.';

  @override
  String get checkinNotAnswered => 'Not answered';

  @override
  String get checkinSubmit => 'Submit';

  @override
  String checkinSubmitBlocked(int total) {
    return 'Please answer all $total questions first.';
  }

  @override
  String get checkinResultTitle => 'Your questionnaire result';

  @override
  String get checkinResultScore => 'Questionnaire score';

  @override
  String get checkinResultOutOf => 'out of 100';

  @override
  String get checkinResultLevel => 'Estimated stress level';

  @override
  String get checkinResultOnlyQuestions =>
      'Based on your 10 answers only. Your full result with diary and habits comes next.';

  @override
  String get checkinFinish => 'Done';

  @override
  String get levelLow => 'Low';

  @override
  String get levelModerate => 'Moderate';

  @override
  String get levelHigh => 'High';

  @override
  String get diaryTitle => 'Today\'s diary';

  @override
  String get diaryIntro =>
      'Write a few lines about your day, in English, Urdu or Roman Urdu. This is optional.';

  @override
  String get diaryHint => 'How was your day? What is on your mind?';

  @override
  String get diaryLanguage => 'Writing in';

  @override
  String get diarySave => 'Save diary';

  @override
  String get diaryUpdate => 'Save changes';

  @override
  String get diaryTooShort =>
      'Your diary was too short to use in the score. It is saved, and your result uses your answers and habits.';

  @override
  String get checkinTooShort =>
      'Your words were too short for a suggestion. Please pick an option.';

  @override
  String get diarySaved => 'Diary saved';

  @override
  String get diaryTopics => 'Topics we noticed';

  @override
  String get diaryContinue => 'Continue';

  @override
  String get diarySkip => 'Skip diary';

  @override
  String get diaryPrivate =>
      'Your diary is private. Only you can read it, unless you choose to share it with a counselor.';

  @override
  String get helpTitle => 'You matter, and you do not have to face this alone.';

  @override
  String get helpTrusted =>
      'Talk to someone you trust right now, a friend or family member.';

  @override
  String get helpCounselor => 'Talk to a counselor at your university.';

  @override
  String get helpHelpline =>
      'Call a mental health helpline. (Numbers will be added after we check them.)';

  @override
  String get helpEmergency =>
      'If you are in immediate danger, call emergency services.';

  @override
  String get helpNotEmergency => 'MindEase is not an emergency service.';

  @override
  String get helpClose => 'Close';

  @override
  String get reviewDiaryTitle => 'Today\'s diary';

  @override
  String get reviewDiaryEmpty =>
      'No diary yet. You can write one after you submit, or now.';

  @override
  String get reviewDiaryWrite => 'Write diary';

  @override
  String get topic_studies => 'Studies / exams';

  @override
  String get topic_exams => 'Exams';

  @override
  String get topic_sleep => 'Sleep';

  @override
  String get topic_family => 'Family';

  @override
  String get topic_friends => 'Friends';

  @override
  String get topic_money => 'Money';

  @override
  String get topic_health => 'Health / body';

  @override
  String get topic_assignments => 'Assignments / deadlines';

  @override
  String get topic_work => 'Work / job';

  @override
  String get topic_caregiving => 'Caring for children or relatives';

  @override
  String get topic_relationships => 'Relationships / friends';

  @override
  String get topic_future => 'Future / career';

  @override
  String get topic_loneliness => 'Loneliness';

  @override
  String get topic_good_mood => 'Good mood';

  @override
  String get topic_rest => 'Rest / relaxing';

  @override
  String get topic_social => 'Friends / family time';

  @override
  String get topic_exercise => 'Exercise / outdoors';

  @override
  String get topic_faith => 'Faith / prayer';

  @override
  String get moodCalm => 'No stress noticed — sounds like a calm day';

  @override
  String get moodOrdinary => 'An ordinary day — nothing stressful noticed';

  @override
  String get topic_other => 'General stress';

  @override
  String get explainTitle => 'Why this result?';

  @override
  String get explainDiaryTitle => 'Why this diary score?';

  @override
  String get explainChartHint =>
      'Bars going up added to your stress. Bars going down helped lower it.';

  @override
  String get explainRaised => 'added';

  @override
  String get explainLowered => 'helped';

  @override
  String get explainNoWords => 'No single words stood out in your diary.';

  @override
  String get explainPreviewTitle => 'Your result today';

  @override
  String get explainPreviewNote =>
      'Questionnaire, diary and habits together. Skipped parts are left out.';

  @override
  String get checkinWriteInstead => 'Write instead';

  @override
  String get checkinWriteHint =>
      'Answer in your own words (English, Urdu or Roman Urdu)';

  @override
  String get checkinGetSuggestion => 'Suggest an option';

  @override
  String checkinSuggested(String option) {
    return 'Suggested: $option';
  }

  @override
  String get checkinSuggestionNote =>
      'Only a suggestion from our text model. You decide.';

  @override
  String get checkinConfirm => 'Confirm';

  @override
  String get checkinChange => 'Change';

  @override
  String get checkinPickOption => 'Please tap the option that fits best.';

  @override
  String get checkinWrittenSaved => 'Saved with your own words.';

  @override
  String get diaryRecord => 'Record a voice note';

  @override
  String get diaryStop => 'Stop';

  @override
  String diaryRecording(String time) {
    return 'Recording… $time / 2:00';
  }

  @override
  String get diaryConverting => 'Converting…';

  @override
  String get diaryVoiceCheck =>
      'Check the text and fix any words before you save.';

  @override
  String get diaryMicDenied =>
      'MindEase needs the microphone for voice notes. You can still type your diary.';

  @override
  String get diaryOpenSettings => 'Settings';

  @override
  String get diaryVoiceDown =>
      'Voice is not available right now. Please type your diary instead.';

  @override
  String get chatTitle => 'Talk it through';

  @override
  String get chatNew => 'New chat';

  @override
  String get chatHint => 'Ask anything or write how you feel…';

  @override
  String get chatSend => 'Send';

  @override
  String get chatAiLabel => 'AI-generated';

  @override
  String get chatEmpty =>
      'Hi! I\'m the MindEase assistant. Ask me about studies, exams, planning your time, health habits, relationships or your career — or just tell me how your day went.';

  @override
  String get chatUseResult => 'Use my latest result';

  @override
  String get chatUseResultHelp =>
      'Only your stress level and top reasons are shared with the assistant, never your diary.';

  @override
  String get chatTalkCounselor => 'Talk to a counselor';

  @override
  String get chatSuggestCounselor =>
      'A university counselor may help with this.';

  @override
  String get chatTyping => 'The assistant is typing…';

  @override
  String get chatBusy => 'The assistant is busy, please try again in a minute.';

  @override
  String get chatLimit =>
      'You have reached today\'s chat limit. Please come back tomorrow, or talk to a counselor.';

  @override
  String get chatCounselorSoon => 'Booking a counselor is coming soon.';

  @override
  String get communityTitle => 'Community';

  @override
  String get communityNewPost => 'New post';

  @override
  String get communityMyPosts => 'My posts';

  @override
  String get communityEmpty => 'No posts yet. Be the first to share.';

  @override
  String get communityMyEmpty => 'You have not posted yet.';

  @override
  String communityPostAs(String alias) {
    return 'You post as $alias. Your real name is never shown.';
  }

  @override
  String get communityRules =>
      'Be kind. Do not share names, phone numbers or private details. Unkind posts can be reported.';

  @override
  String get communityHint => 'Share what is on your mind…';

  @override
  String get communityPublish => 'Post';

  @override
  String get communitySave => 'Save';

  @override
  String get communityEdit => 'Edit';

  @override
  String get communityDelete => 'Delete';

  @override
  String get communityDeleteConfirm => 'Delete this post?';

  @override
  String get communityCancel => 'Cancel';

  @override
  String get communityNotPublished => 'Your post was not published.';

  @override
  String get communityEditNotSaved => 'Your change was not saved.';

  @override
  String get communityPosted => 'Posted.';

  @override
  String get communityReport => 'Report';

  @override
  String get communityReportTitle => 'Why are you reporting this?';

  @override
  String get communityReportSent =>
      'Thank you. It is hidden while it is reviewed.';

  @override
  String get communityReasonUnkind => 'Unkind or bullying';

  @override
  String get communityReasonHarmful => 'Harmful or unsafe';

  @override
  String get communityReasonSpam => 'Spam or advertising';

  @override
  String get communityReasonPrivate => 'Shares private details';

  @override
  String get communityReasonOther => 'Something else';

  @override
  String get communityReplies => 'Replies';

  @override
  String get communityReplyHint => 'Write a kind reply…';

  @override
  String get communityReplySend => 'Reply';

  @override
  String get communitySupport => 'Support';

  @override
  String get communityCounselor => 'Counselor';

  @override
  String get communityStatusHeld => 'Not published';

  @override
  String get communityStatusReview => 'Under review';

  @override
  String get communityStatusRemoved => 'Removed';

  @override
  String get checkinAgain => 'Take it again';

  @override
  String checkinAttemptsToday(int count) {
    return 'Finished today: $count';
  }

  @override
  String get checkinHistory => 'My past check-ins';

  @override
  String get checkinHistoryEmpty => 'No finished check-ins yet.';

  @override
  String checkinAttempt(int n) {
    return 'Attempt $n';
  }

  @override
  String get checkinCountsForDay => 'Counts for this day';

  @override
  String get chatMyChats => 'My chats';

  @override
  String get chatNoChats => 'No chats yet. Start a new one.';

  @override
  String get chatUntitled => 'New chat';

  @override
  String get chatDelete => 'Delete chat';

  @override
  String get chatDeleteConfirm =>
      'Delete this chat? Its messages are removed for good.';

  @override
  String get chatDeleteYes => 'Delete';

  @override
  String get chatCancel => 'Cancel';

  @override
  String get chatRecord => 'Speak your message';

  @override
  String get chatStopRecording => 'Stop and convert';

  @override
  String chatRecording(String time) {
    return 'Recording… $time / 2:00';
  }

  @override
  String get chatConverting => 'Converting…';

  @override
  String get chatVoiceCheck => 'Check the text and fix any words, then send.';

  @override
  String get chatMicDenied =>
      'MindEase needs the microphone for voice messages. You can still type.';

  @override
  String get chatVoiceDown =>
      'Voice is not available right now. Please type your message instead.';

  @override
  String get chatListen => 'Read aloud';

  @override
  String get chatStopListening => 'Stop reading';

  @override
  String get chatNoVoice =>
      'This phone has no voice for this language. Install one in the phone\'s text-to-speech settings.';

  @override
  String get commonError => 'Something went wrong. Please try again.';

  @override
  String get chatDeleted => 'Chat deleted';

  @override
  String get checkinHistoryStart => 'Start a check-in';

  @override
  String get brandBreathe => 'Breathe';

  @override
  String get brandReflect => 'Reflect';

  @override
  String get brandHeal => 'Heal';

  @override
  String get splashCompanion => 'Your mental wellness companion ♡';

  @override
  String get introTitle => 'Good things take time…';

  @override
  String get introBody =>
      'A gentle, private space to check in with your stress, build daily habits and find support on campus.';

  @override
  String get introStart => 'Let\'s get started';

  @override
  String get authWelcome => 'Welcome to your calmer space';

  @override
  String get authChooseRole => 'Choose how you would like to continue.';

  @override
  String get authRoleStudent => 'Student';

  @override
  String get authRoleStudentHelp => 'Check in, build habits and find support.';

  @override
  String get authRoleCounselor => 'Counselor';

  @override
  String get authRoleCounselorHelp => 'Manage sessions and support students.';

  @override
  String get authStudentTitle => 'Student sign in';

  @override
  String get authStudentSubtitle =>
      'Take a calm moment for your mind and check in today.';

  @override
  String get authCounselorTitle => 'Counselor sign in';

  @override
  String get authCounselorQualification => 'Qualification / title';

  @override
  String get authCounselorSubtitle =>
      'Manage sessions and support the students who booked you.';

  @override
  String get authCounselorNote =>
      'Counselors can create an account too. The MindEase admin checks every counselor account before it can be used.';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get authEmailInvalid =>
      'Please enter a valid email, like name@example.com.';

  @override
  String get authPasswordMissing => 'Please enter your password.';

  @override
  String get authSignIn => 'Sign in';

  @override
  String get authForgot => 'Forgot password?';

  @override
  String get authNewStudent => 'New student? Create an account';

  @override
  String get authWrongPassword => 'Email or password is not right.';

  @override
  String get authEmailNotConfirmed =>
      'Your email is not confirmed yet. Open the link we sent you, or send it again.';

  @override
  String get authEmailTaken =>
      'An account with this email already exists. Please sign in.';

  @override
  String get authFailed =>
      'Could not sign in. Check your internet and try again.';

  @override
  String get authNotStudent =>
      'This is not a student account. Choose “Counselor” instead.';

  @override
  String get authNotCounselor =>
      'This is not a counselor account. Choose “Student” instead.';

  @override
  String get authAdminUseWeb =>
      'Admin accounts use the MindEase admin website, not this app.';

  @override
  String get authProfileMissing =>
      'Your account is not set up yet. Please try again later or contact the MindEase team.';

  @override
  String get authSuspended =>
      'This account is suspended. Please contact the MindEase team.';

  @override
  String get authSignUpTitle => 'Create a student account';

  @override
  String get authSignUpSubtitle =>
      'Your private space for stress check-ins and support.';

  @override
  String get authFullName => 'Full name';

  @override
  String get authNameMissing => 'Please enter your name.';

  @override
  String authPasswordRule(int count) {
    return 'At least $count characters';
  }

  @override
  String get authAgree =>
      'I understand MindEase gives general support and is not a medical diagnosis.';

  @override
  String get authAgreeMissing => 'Please tick the box to continue.';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authSignUpDone => 'Account created';

  @override
  String get authSignUpDoneBody =>
      'If you got an email, confirm it first. Then sign in as a student.';

  @override
  String get authBackToLogin => 'Back to sign in';

  @override
  String get authResetTitle => 'Reset your password';

  @override
  String get authResetSubtitle =>
      'We will email you a link to choose a new password.';

  @override
  String get authResetSend => 'Send link';

  @override
  String get authResetSent =>
      'If an account exists for this email, a reset link is on its way.';

  @override
  String get authNewPasswordTitle => 'Set a new password';

  @override
  String get authNewPasswordSubtitle =>
      'Choose a new password for your account.';

  @override
  String get authNewPassword => 'New password';

  @override
  String get authNewPasswordRepeat => 'Repeat the new password';

  @override
  String get authPasswordsDiffer => 'Passwords do not match.';

  @override
  String get authNewPasswordSave => 'Save new password';

  @override
  String get authNewPasswordSaved => 'Your new password is saved.';

  @override
  String get authSamePassword =>
      'Please choose a password you have not used before.';

  @override
  String get tabHome => 'Home';

  @override
  String get tabHabits => 'Habits';

  @override
  String get tabLibrary => 'Library';

  @override
  String get tabCare => 'Care';

  @override
  String get tabProfile => 'Profile';

  @override
  String get homeHello => 'Hello';

  @override
  String get homeHelloSub => 'Take a slow breath. How are you today?';

  @override
  String get tabHabitsTitle => 'Your habits';

  @override
  String get tabHabitsSub => 'Sleep, screen time and steps';

  @override
  String get tabLibraryTitle => 'Wellness library';

  @override
  String get tabLibrarySub =>
      'Short exercises, articles and sounds to feel calmer';

  @override
  String get tabCareTitle => 'Care and support';

  @override
  String get tabCareSub => 'Talk to a university counselor';

  @override
  String get tabProfileTitle => 'Profile and privacy';

  @override
  String get tabProfileSub => 'Your account, language and sharing';

  @override
  String get homeCheckinTitle => 'Daily check-in';

  @override
  String get homeCheckinBody =>
      '10 short questions, your diary and your habits. About 5 minutes.';

  @override
  String get homeStartCheckin => 'Start check-in';

  @override
  String get homeYourLevel => 'Your stress level';

  @override
  String get homeWhy => 'Why?';

  @override
  String get homeNoResult =>
      'No result yet. Your first check-in will show your estimated stress level here.';

  @override
  String homeLevelFrom(String date) {
    return 'From your check-in on $date';
  }

  @override
  String get homeDiary => 'Private diary';

  @override
  String get homeDiarySub =>
      'Write or speak about your day — only you can read it';

  @override
  String get homeChat => 'Talk it through';

  @override
  String get homeChatSub => 'Chat with the MindEase assistant (AI)';

  @override
  String get homeBreathing => 'Quick calm: 4-7-8 breathing';

  @override
  String get homeBreathingSub => 'Breathe in 4 · hold 7 · breathe out 8';

  @override
  String get homeCare => 'Talk to a counselor';

  @override
  String get homeCareSub => 'Book a private session';

  @override
  String get homeCommunity => 'Community';

  @override
  String get homeCommunitySub => 'Anonymous support from other students';

  @override
  String get notifTitle => 'Notifications';

  @override
  String get notifEmpty => 'Nothing new.';

  @override
  String get notifBooked => 'Your appointment request was sent.';

  @override
  String get notifConfirmed => 'Your appointment is confirmed.';

  @override
  String get notifRejected =>
      'The counselor could not take this appointment. Please choose another time.';

  @override
  String get notifCancelled => 'An appointment was cancelled.';

  @override
  String get notifCompleted => 'An appointment is marked as done.';

  @override
  String get notifOther => 'You have an update.';

  @override
  String get counselorPortalTitle => 'Counselor portal';

  @override
  String get counselorPortalSub => 'Thank you for supporting students';

  @override
  String get profileLogout => 'Log out';

  @override
  String get resultOutOf100 => '/ 100';

  @override
  String trendsTitle(int days) {
    return 'Last $days days';
  }

  @override
  String get trends7d => '7d';

  @override
  String get trends30d => '30d';

  @override
  String get trendsEmpty => 'Your progress shows here after your check-ins.';

  @override
  String trendsAverage(String score) {
    return 'Average: $score';
  }

  @override
  String get habitsTitle => 'Today\'s habits';

  @override
  String get habitsStep => 'Check-in · habits';

  @override
  String get habitsIntro =>
      'Add today\'s sleep, screen time and steps. Skip any you don\'t know.';

  @override
  String get habitsSleep => 'Sleep';

  @override
  String get habitsSleepHint => 'Hours slept last night (e.g. 6.5)';

  @override
  String get habitsSleepField => 'Sleep hours';

  @override
  String get habitsScreen => 'Screen time';

  @override
  String get habitsScreenHint => 'Phone and computer, not for study';

  @override
  String get habitsHours => 'Hours';

  @override
  String get habitsMinutes => 'Minutes';

  @override
  String get habitsSteps => 'Steps';

  @override
  String get habitsStepsHint => 'From your phone or watch';

  @override
  String get habitsStepsField => 'Steps today';

  @override
  String get habitsSkipped => 'Skipped';

  @override
  String get habitsClear => 'Clear';

  @override
  String get habitsPhoneNote =>
      'Your habits are one part of your result. Skipped habits are simply left out.';

  @override
  String get habitsSleepInvalid => 'Sleep must be between 0 and 24 hours.';

  @override
  String get habitsScreenInvalid =>
      'Screen time must be up to 24 hours, minutes 0–59.';

  @override
  String get habitsStepsInvalid =>
      'Steps must be a whole number up to 100,000.';

  @override
  String get habitsSaveFailed =>
      'Could not save. Check your internet and try again.';

  @override
  String get habitsSave => 'Save habits';

  @override
  String get habitsSaveContinue => 'Save and see my result';

  @override
  String get habitsSkipAll => 'Skip habits for today';

  @override
  String get habitsToday => 'Today\'s habits';

  @override
  String get habitsLog => 'Add';

  @override
  String get habitsEdit => 'Edit';

  @override
  String habitsHoursShort(String hours) {
    return '$hours h';
  }

  @override
  String get habitsSleepShort => 'Sleep';

  @override
  String get habitsScreenShort => 'Screen';

  @override
  String get habitsStepsShort => 'Steps';

  @override
  String get habitsLast7 => 'Last 7 days';

  @override
  String get habitsNoData => 'No data';

  @override
  String get habitsNoneYet => 'No habits saved in the last 7 days.';

  @override
  String get resultTitle => 'Your result';

  @override
  String get resultWorking => 'Putting your check-in together…';

  @override
  String get resultHeading => 'Estimated stress level from today\'s check-in';

  @override
  String get resultLowSentence =>
      'Your estimated stress level is low today. Keep doing what helps you.';

  @override
  String get resultModerateSentence =>
      'Your estimated stress level is moderate. Short breaks and good sleep may help.';

  @override
  String get resultHighSentence =>
      'Your estimated stress level is high today. You do not have to handle it alone.';

  @override
  String get resultParts => 'What went into it';

  @override
  String get resultPartQuestions => 'Questions';

  @override
  String get resultPartDiary => 'Diary';

  @override
  String get resultPartHabits => 'Habits';

  @override
  String resultPartValue(String score, String weight) {
    return '$score · $weight';
  }

  @override
  String get resultPartsNote =>
      'The percent is how much each part counted. Skipped parts are left out and the others count more.';

  @override
  String get resultCounselorTitle => 'Talking to someone can help';

  @override
  String get resultCounselorBody =>
      'A university counselor can listen and help you plan the next days. Booking is private.';

  @override
  String get resultMayHelp => 'What may help now';

  @override
  String get resultDone => 'Done';

  @override
  String get contentTypeExercise => 'Exercise';

  @override
  String get contentTypeArticle => 'Article';

  @override
  String get contentTypeStory => 'Story';

  @override
  String get contentTypeMusic => 'Music';

  @override
  String get contentTypeVideo => 'Video';

  @override
  String get contentTypeRecitation => 'Recitation';

  @override
  String contentMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get contentSearch => 'Search exercises, articles, music…';

  @override
  String get contentAll => 'All';

  @override
  String get contentFavourites => 'Favourites';

  @override
  String get contentNone => 'Nothing matches your search or filter.';

  @override
  String get contentNoFavourites =>
      'No favourites yet. Tap the heart on an item to keep it here.';

  @override
  String get contentSuggested => 'Suggested for you';

  @override
  String get contentForLevel => 'For your level';

  @override
  String contentForTopic(String topic) {
    return 'About $topic';
  }

  @override
  String get contentDetailTitle => 'Wellness library';

  @override
  String get contentFavourite => 'Add to favourites';

  @override
  String get contentUnfavourite => 'Remove from favourites';

  @override
  String get contentFavouriteFailed => 'Could not update favourites right now.';

  @override
  String contentAvgImprovement(String points) {
    return 'Students felt on average $points points calmer after this.';
  }

  @override
  String get contentStart => 'Start';

  @override
  String get contentOpen => 'Open';

  @override
  String get contentOpenFailed => 'Could not open this link on your phone.';

  @override
  String get ratingTitle => 'How stressed do you feel?';

  @override
  String get ratingHelp =>
      'Optional. 1 = calm, 10 = very stressed. It helps us suggest what works for you.';

  @override
  String get ratingBefore => 'Before';

  @override
  String get ratingAfter => 'After';

  @override
  String get ratingCalm => 'Calm';

  @override
  String get ratingVery => 'Very stressed';

  @override
  String get ratingSave => 'Save rating';

  @override
  String ratingSaved(int before, int after) {
    return 'Saved: before $before, after $after.';
  }

  @override
  String ratingSavedBetter(int before, int after) {
    return 'Saved: from $before to $after. Nice — you feel a little calmer.';
  }

  @override
  String get ratingFailed => 'Could not save your rating. Please try again.';

  @override
  String get breathTitle => '4-7-8 breathing';

  @override
  String get breathPattern =>
      'Breathe in 4 s · hold 7 s · breathe out 8 s · 4 rounds';

  @override
  String get breathReady => 'Ready';

  @override
  String get breathReadyHelp =>
      'Sit comfortably and press Start when you are ready.';

  @override
  String get breathIn => 'Breathe in';

  @override
  String get breathInHelp => 'Breathe in gently through your nose.';

  @override
  String get breathHold => 'Hold';

  @override
  String get breathHoldHelp =>
      'Hold your breath comfortably, without straining.';

  @override
  String get breathOut => 'Breathe out';

  @override
  String get breathOutHelp => 'Breathe out slowly through your mouth.';

  @override
  String get breathPaused => 'Paused';

  @override
  String get breathPausedHelp => 'Press Resume to go on.';

  @override
  String get breathDone => 'Well done';

  @override
  String get breathDoneHelp => 'Take a moment to notice how you feel now.';

  @override
  String breathRound(int round, int total) {
    return 'Round $round of $total';
  }

  @override
  String get breathStart => 'Start';

  @override
  String get breathResume => 'Resume';

  @override
  String get breathAgain => 'Start again';

  @override
  String get breathPause => 'Pause';

  @override
  String get breathFinish => 'Finish';

  @override
  String get sessionVideo => 'Video';

  @override
  String get sessionVoice => 'Voice call';

  @override
  String get sessionChat => 'Chat';

  @override
  String get sessionInPerson => 'In person';

  @override
  String get bookFree => 'Free';

  @override
  String bookFeePkr(int fee) {
    return 'PKR $fee';
  }

  @override
  String get apptPending => 'Waiting';

  @override
  String get apptConfirmed => 'Confirmed';

  @override
  String get apptRejected => 'Not possible';

  @override
  String get apptCancelled => 'Cancelled';

  @override
  String get apptCompleted => 'Done';

  @override
  String get apptJoin => 'Join';

  @override
  String get apptCancel => 'Cancel';

  @override
  String get apptKeep => 'Keep it';

  @override
  String get apptCancelTitle => 'Cancel this appointment?';

  @override
  String get apptCancelBody =>
      'The counselor will be told. You can book again any time.';

  @override
  String apptPaymentLater(int fee) {
    return 'Fee PKR $fee: the payment step comes later (test mode).';
  }

  @override
  String get careMySessions => 'Your sessions';

  @override
  String get careNoSessions => 'No sessions booked.';

  @override
  String get careCounselors => 'University counselors';

  @override
  String get careNoCounselors => 'No counselors are available right now.';

  @override
  String get careBook => 'Book a private session';

  @override
  String get careCounselor => 'Counselor';

  @override
  String get carePrivacy =>
      'Booking does not share your diary or results. Sharing is a separate choice in Profile.';

  @override
  String get bookTitle => 'Book a session';

  @override
  String get bookCounselor => 'Counselor';

  @override
  String get bookType => 'Type of session';

  @override
  String get bookDay => 'Day';

  @override
  String get bookTime => 'Time';

  @override
  String get bookNote => 'Reason for the visit (optional)';

  @override
  String get bookNoteHelp => 'Only this counselor can read it.';

  @override
  String get bookFeeFree => 'This session is free.';

  @override
  String bookFeePaid(int fee) {
    return 'Fee: PKR $fee. The counselor confirms first; the payment step comes later (test mode).';
  }

  @override
  String get bookSubmit => 'Send request';

  @override
  String get bookSlotTaken => 'This time was just booked. Please pick another.';

  @override
  String get bookTooSoon =>
      'Please choose a time at least 30 minutes from now.';

  @override
  String get bookCounselorGone => 'This counselor is not available any more.';

  @override
  String get bookFailed =>
      'Could not send the request. Check your internet and try again.';

  @override
  String get bookSentTitle => 'Request sent';

  @override
  String get bookSentBody =>
      'You will get a notification when the counselor answers.';

  @override
  String get bookSeeSessions => 'See my sessions';

  @override
  String get consentSharing =>
      'Sharing on: this counselor can see your results, habits, diary and chats.';

  @override
  String get consentNotSharing => 'Not sharing.';

  @override
  String consentConfirmTitle(String name) {
    return 'Share with $name?';
  }

  @override
  String get consentConfirmBody =>
      'They will see your results, trends, habits, diary and chats while sharing is on. You can turn it off any time; it stops at once.';

  @override
  String get consentYes => 'Share';

  @override
  String get consentNo => 'Cancel';

  @override
  String consentOn(String name) {
    return 'Sharing with $name is on.';
  }

  @override
  String consentOff(String name) {
    return 'Sharing with $name stopped.';
  }

  @override
  String get profileStudent => 'Student account';

  @override
  String get profileLanguage => 'App language';

  @override
  String get profileLanguageHelp =>
      'The check-in questions can also be shown in another language on their own screen.';

  @override
  String get profileSharing => 'Sharing with counselors';

  @override
  String get profileSharingHelp =>
      'Off by default. Turn it on only for a counselor you trust.';

  @override
  String get profileHistory => 'My past check-ins';

  @override
  String get profileLogoutAsk => 'Log out of MindEase on this phone?';

  @override
  String get introSkip => 'Skip';

  @override
  String get introNext => 'Next';

  @override
  String get intro2Title => 'Check in, in two minutes';

  @override
  String get intro2Body =>
      'Answer 10 short questions, write or speak about your day, and add your sleep, screen time and steps if you like.';

  @override
  String get intro3Title => 'See why, and get support';

  @override
  String get intro3Body =>
      'See your estimated stress level with the main reasons in easy words, then try calm content, breathing, or talk to a counselor.';

  @override
  String get authWelcomeSubtitle => 'Create an account or sign in to continue.';

  @override
  String get authSignInTitle => 'Sign in';

  @override
  String get authSignInSubtitle => 'Students and counselors sign in here.';

  @override
  String get authHaveAccount => 'I already have an account';

  @override
  String get authPasswordIncorrect =>
      'The password is not right. Please try again.';

  @override
  String get authUnknownEmail =>
      'No account uses this email. Please create an account first.';

  @override
  String get authInvalidDetails =>
      'Some details are not right. Please check them and try again.';

  @override
  String get authDepartment => 'Department';

  @override
  String get authDepartmentMissing => 'Please choose your department.';

  @override
  String get authCounselorSignUpLink =>
      'I am a counselor: create a counselor account';

  @override
  String get authCounselorSignUpTitle => 'Counselor account';

  @override
  String get authCounselorSignUpSubtitle =>
      'The MindEase admin checks your details before students can book you.';

  @override
  String get authCounselorTitleHelp =>
      'For example: Clinical Psychologist, MPhil';

  @override
  String get authCounselorTitleMissing =>
      'Please enter your qualification or title.';

  @override
  String get authCounselorFee => 'Fee per session in PKR (0 = free)';

  @override
  String get authCounselorFeeInvalid => 'Enter a fee from 0 to 100000.';

  @override
  String get authCounselorCreate => 'Create counselor account';

  @override
  String get authNotAvailable => 'This is not available yet.';

  @override
  String get notifNewRequest => 'A student sent a new session request.';

  @override
  String get notifStudentCancelled => 'A student cancelled a session.';

  @override
  String get notifConsentGiven =>
      'A student started sharing their stress levels with you.';

  @override
  String get notifConsentWithdrawn => 'A student stopped sharing with you.';

  @override
  String get cTabSessions => 'Sessions';

  @override
  String get cTabStudents => 'Students';

  @override
  String get cTabNotes => 'Notes';

  @override
  String get cSessionsSub => 'Requests and sessions';

  @override
  String get cStudentsSub => 'Students who share their levels with you';

  @override
  String get cNotesSub => 'Private notes: only you can read them';

  @override
  String get cProfileSub => 'Your card for students';

  @override
  String get cStatToday => 'Today';

  @override
  String get cStatRequests => 'Requests';

  @override
  String get cStatSharing => 'Sharing';

  @override
  String get cRequests => 'New requests';

  @override
  String get cNoRequests => 'No new requests.';

  @override
  String get cUpcoming => 'Upcoming sessions';

  @override
  String get cNoUpcoming =>
      'No upcoming sessions. New bookings appear under New requests.';

  @override
  String get cToComplete => 'Finished: mark as completed';

  @override
  String get cPast => 'Earlier sessions';

  @override
  String get cNoPast => 'No earlier sessions yet.';

  @override
  String get cAccept => 'Accept';

  @override
  String get cDecline => 'Decline';

  @override
  String get cComplete => 'Mark completed';

  @override
  String get cAccepted => 'Session accepted. The student is told.';

  @override
  String get cDeclined => 'Request declined. The student is told.';

  @override
  String get cCompleted => 'Marked as completed.';

  @override
  String get cNotAllowed =>
      'This session cannot be changed now. The list is updated.';

  @override
  String get cAcceptTitle => 'Accept this session?';

  @override
  String get cMeetingLink => 'Meeting link (optional)';

  @override
  String get cMeetingLinkHelp =>
      'Starts with https://, for example a Jitsi Meet link.';

  @override
  String get cLinkInvalid => 'The link must start with https://';

  @override
  String get cDeclineTitle => 'Decline this request?';

  @override
  String get cDeclineBody =>
      'The student will be told and can choose another time.';

  @override
  String get cGoBack => 'Go back';

  @override
  String get cStudent => 'Student';

  @override
  String cStudentNote(String note) {
    return 'Student\'s note: $note';
  }

  @override
  String get cPaid => 'Paid';

  @override
  String get cUnpaid => 'Not paid yet';

  @override
  String get cSharedHelp =>
      'Only students who turned sharing on for you appear here. You see their stress level and trend only, never their diary or chats.';

  @override
  String get cNoStudents => 'No student is sharing with you yet.';

  @override
  String cSharingSince(String date) {
    return 'Sharing since $date';
  }

  @override
  String get cLevelsTitle => 'Stress level by day';

  @override
  String get cLatest => 'Latest estimated level';

  @override
  String get cNoResults => 'No check-ins shared yet.';

  @override
  String get cNoLonger => 'This student is not sharing with you any more.';

  @override
  String cScore(String score) {
    return 'Score $score';
  }

  @override
  String get cOnlyLevels => 'Diary and chat stay private to the student.';

  @override
  String get cNewNote => 'New note';

  @override
  String get cEditNote => 'Edit note';

  @override
  String get cNoteHint => 'Write what you noticed in the session…';

  @override
  String get cNoteSave => 'Save note';

  @override
  String get cNoteUpdate => 'Update note';

  @override
  String get cNoteSaved => 'Note saved.';

  @override
  String get cNoteDeleted => 'Note deleted.';

  @override
  String get cNoteDeleteTitle => 'Delete this note?';

  @override
  String get cDelete => 'Delete';

  @override
  String get cNoNotes => 'No notes yet.';

  @override
  String get cNoNoteStudents =>
      'You can write notes after you accept a session.';

  @override
  String get cNoteEmpty => 'Please write the note first.';

  @override
  String get cVerified => 'Verified by MindEase';

  @override
  String get cFee => 'Fee';

  @override
  String get cWaitingTitle => 'Waiting for approval';

  @override
  String get cWaitingBody =>
      'Thank you for joining. The MindEase admin checks every counselor account before it can be used. Please check again later.';

  @override
  String get cWaitingCheck => 'Check again';

  @override
  String get cWaitingYourDetails => 'Your details';

  @override
  String get cAccount => 'Counselor account';

  @override
  String get authPasswordWeak =>
      'Weak password. Please meet all the rules below.';

  @override
  String pwStrength(String level) {
    return 'Password strength: $level';
  }

  @override
  String get pwWeak => 'Weak';

  @override
  String get pwMedium => 'Medium';

  @override
  String get pwStrong => 'Strong';

  @override
  String get pwNeeds => 'Still needed:';

  @override
  String get pwAllRules => 'All rules met';

  @override
  String get pwRuleUpper => 'One capital letter (A–Z)';

  @override
  String get pwRuleLower => 'One small letter (a–z)';

  @override
  String get pwRuleDigit => 'One number (0–9)';

  @override
  String get pwRuleSpecial => 'One special character (! @ # - …)';

  @override
  String get authNameLettersOnly =>
      'Please enter your name using letters only.';

  @override
  String get authAge => 'Age';

  @override
  String authAgeMissing(int min, int max) {
    return 'Please choose your age ($min to $max).';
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
  String get deptMath => 'Mathematics';

  @override
  String get deptPhy => 'Physics';

  @override
  String get deptHum => 'Humanities';

  @override
  String get deptOther => 'Other';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authFormIncomplete => 'Fill in every field correctly to continue.';

  @override
  String get authCheckEmailTitle => 'Check your inbox';

  @override
  String authCheckEmailBody(String email) {
    return 'We sent a link to $email. Check your inbox (and the spam folder) and open the link on this phone to confirm your account.';
  }

  @override
  String get authResend => 'Resend email';

  @override
  String authResendIn(int seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get authResent => 'Sent again. Please check your inbox.';

  @override
  String get authRateLimited =>
      'Too many emails in a short time. Please wait a minute and try again.';

  @override
  String get authLinkProblemTitle => 'This link no longer works';

  @override
  String get authLinkExpiredBody =>
      'The link has expired or was already used. If you already confirmed your email, just sign in. Otherwise ask for a new link below.';

  @override
  String get authLinkInvalidBody =>
      'Something is wrong with this link. Please ask for a new one below.';

  @override
  String get authSendNewConfirmLink => 'Send a new confirmation link';

  @override
  String get authSendNewResetLink => 'Send a new reset link';

  @override
  String get authNewPasswordSavedSignIn =>
      'Your new password is saved. Please sign in with it.';

  @override
  String get profileEdit => 'Edit profile';

  @override
  String get profileSave => 'Save';

  @override
  String get profileSaved => 'Profile saved';

  @override
  String get profileSaveFailed => 'Could not save. Please try again.';

  @override
  String get profileNotSet => 'Not added yet';

  @override
  String get profileCompleteTitle => 'Complete your profile';

  @override
  String get profileCompleteBody =>
      'Add your age and department. You can change them any time in Profile.';

  @override
  String get profileCompleteSkip => 'Skip for now';

  @override
  String get netOfflineBanner => 'No internet connection';

  @override
  String get netServerDownBanner => 'Cannot reach MindEase right now';

  @override
  String get netOfflineBody =>
      'No internet connection. Your work is kept on this phone. Connect and try again.';

  @override
  String get netServerDownBody =>
      'You are online, but the MindEase server is not answering. Please try again in a moment.';

  @override
  String get netTimeout => 'The server is taking too long. Please try again.';

  @override
  String get netNeedsInternet =>
      'This needs the internet. Connect and try again.';

  @override
  String get netBackOnline => 'Back online';

  @override
  String get netDraftRestored => 'We kept what you wrote earlier.';

  @override
  String homeHelloName(String name) {
    return 'Hello, $name';
  }

  @override
  String get pwChangeTitle => 'Change password';

  @override
  String get pwChangeSub =>
      'Type your current password, then the new one twice.';

  @override
  String get pwCurrent => 'Current password';

  @override
  String get pwChangeSave => 'Change password';

  @override
  String get pwChanged =>
      'Your password was changed. Use the new one next time you sign in.';

  @override
  String get pwWrongCurrent => 'The current password is not right.';

  @override
  String get pwChangeFailed =>
      'The password could not be changed. Please try again.';

  @override
  String get pwTooMany => 'Too many tries. Please wait a minute and try again.';
}
