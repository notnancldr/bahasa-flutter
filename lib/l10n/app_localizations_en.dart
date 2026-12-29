// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get multiplayer_wifiDetected => 'Wi-Fi detected.';

  @override
  String get multiplayer_wifiUnavailable => 'Local Wi-Fi was not detected.';

  @override
  String get multiplayer_wifiUnknown => 'Wi-Fi status could not be checked.';

  @override
  String get multiplayer_wifiChecking => 'Checking Wi-Fi…';

  @override
  String get home_activeDeck => 'Current deck';

  @override
  String get home_continueStudy => 'Continue studying';

  @override
  String get home_createOrImport => 'Create or import a deck';

  @override
  String get home_createWithAi => 'Create a deck with AI';

  @override
  String get home_importFile => 'Import a deck file (.euy)';

  @override
  String get home_weeklyStreak => 'Streak this week';

  @override
  String get deck_details_title => 'Deck details';

  @override
  String get deck_details_vocabulary => 'Vocabulary';

  @override
  String get deck_details_batchHint => '10 cards per session';

  @override
  String get multiplayer_localStatus => 'Local Wi-Fi';

  @override
  String get multiplayer_localHint => 'Connect both devices to the same Wi-Fi.';

  @override
  String get appTitle => 'BASA';

  @override
  String get welcome_startUsing => 'Welcome to Basa';

  @override
  String get welcome_description =>
      'Learn new words with flashcards and short quizzes.';

  @override
  String get welcome_newProfile_title => 'Create a profile';

  @override
  String get welcome_newProfile_description =>
      'Choose a name and app language.';

  @override
  String get welcome_transfer_title => 'Transfer a profile';

  @override
  String get welcome_transfer_description =>
      'Bring your data from another device.';

  @override
  String get newProfile_title => 'New profile';

  @override
  String get newProfile_step_username_title => 'Choose a username';

  @override
  String get newProfile_step_username_description =>
      'This name will appear on your profile.';

  @override
  String get newProfile_step_username_fieldName => 'Username';

  @override
  String get newProfile_step_username_fieldPlaceholder =>
      'For example, rani.23';

  @override
  String get newProfile_step_username_fieldHint =>
      'Use 3–20 characters. Use A–Z, a–z or numbers, with single dots in between.';

  @override
  String get newProfile_step_language_title => 'App language';

  @override
  String get newProfile_step_language_description =>
      'Choose the language for menus and instructions. You can study other languages.';

  @override
  String get newProfile_step_language_search => 'Search language...';

  @override
  String get newProfile_nextButton => 'Continue';

  @override
  String get newProfile_saveButton => 'Save';

  @override
  String get newProfile_saving => 'Saving…';

  @override
  String get newProfile_saveError => 'Couldn’t save your profile. Try again.';

  @override
  String get newProfile_complete_title => 'Your profile is ready';

  @override
  String get securityFootnote => 'Your profile stays on this device.';

  @override
  String get transfer_listening_title => 'Waiting for Another Device';

  @override
  String get transfer_listening_description =>
      'Open Share Data in Basa on your old device. Scan this QR code or enter the full address.';

  @override
  String get transfer_listening_address => 'Address and one-time code';

  @override
  String get transfer_listening_aboveQr => 'or scan this code';

  @override
  String get transfer_listening_belowQr =>
      'Waiting for data from another device...';

  @override
  String get transfer_listening_note =>
      'Transfer uses TLS and verifies the certificate in the QR. Use trusted Wi-Fi and keep the invitation private.';

  @override
  String get transfer_receive_name => 'File transfer';

  @override
  String get transfer_receive_title => 'Receiving file';

  @override
  String get transfer_receive_description =>
      'Keep both devices connected while your profile is being transferred.';

  @override
  String get transfer_receive_process => 'Receiving';

  @override
  String get transfer_checkValid_name => 'File check';

  @override
  String get transfer_checkValid_title => 'Validating file';

  @override
  String get transfer_checkValid_description =>
      'Please wait while Basa checks the received file.';

  @override
  String get transfer_checkValid_process => 'Checking';

  @override
  String get transfer_checkValid_info_title => 'Checking profile data...';

  @override
  String get transfer_checkValid_info_description =>
      'Checking your study history, saved vocabulary and profile details.';

  @override
  String get transfer_error_invalid_title => 'Invalid Data';

  @override
  String get transfer_error_invalid_description =>
      'Transfer process was interrupted before all your profile data could be copied to this device.';

  @override
  String get transfer_error_cleanup_title => 'Check the receiving device';

  @override
  String get transfer_error_cleanup_description =>
      'Verify your profile and decks before trying again.';

  @override
  String get transfer_complete_title => 'Profile transferred';

  @override
  String get transfer_complete_description =>
      'Your profile is ready. You can continue learning on this device.';

  @override
  String get transfer_complete_profileInfo_title => 'Profile details';

  @override
  String get joinSince => 'Member since';

  @override
  String get username => 'Username';

  @override
  String get defaultLanguage => 'Default language';

  @override
  String get process_preparing => 'Preparing';

  @override
  String get process_gettingReady => 'Getting things ready';

  @override
  String get process_process => 'Processing';

  @override
  String get process_loading => 'Loading';

  @override
  String get back => 'Back';

  @override
  String get cancel => 'Cancel';

  @override
  String get done => 'Done';

  @override
  String get tryAgain => 'Try Again';

  @override
  String get copy => 'Copy';

  @override
  String get paste => 'Paste';

  @override
  String get copied => 'Copied!';

  @override
  String get pasted => 'Pasted!';

  @override
  String languageName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'id': 'Indonesian',
      'en': 'English',
      'es': 'Spanish',
      'ja': 'Japanese',
      'ko': 'Korean',
      'fr': 'French',
      'de': 'German',
      'it': 'Italian',
      'ru': 'Russian',
      'ar': 'Arabic',
      'nl': 'Dutch',
      'pt': 'Portuguese',
      'zh': 'Chinese',
      'th': 'Thai',
      'vi': 'Vietnamese',
      'tr': 'Turkish',
      'hi': 'Hindi',
      'sv': 'Swedish',
      'no': 'Norwegian',
      'da': 'Danish',
      'fi': 'Finnish',
      'pl': 'Polish',
      'uk': 'Ukrainian',
      'el': 'Greek',
      'he': 'Hebrew',
      'ms': 'Malay',
      'tl': 'Filipino',
      'cs': 'Czech',
      'hu': 'Hungarian',
      'ro': 'Romanian',
      'bg': 'Bulgarian',
      'hr': 'Croatian',
      'sk': 'Slovak',
      'sl': 'Slovenian',
      'sw': 'Swahili',
      'fa': 'Persian',
      'ur': 'Urdu',
      'bn': 'Bengali',
      'ta': 'Tamil',
      'lat': 'Latin',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String step(int first, int second) {
    return '$first of $second';
  }

  @override
  String get settings_title => 'Settings';

  @override
  String get settings_manageProfile => 'Manage profile';

  @override
  String get settings_activeStudent => 'Active Learner';

  @override
  String get settings_account_title => 'Account';

  @override
  String get settings_account_subtitle => 'Change username & photo';

  @override
  String get settings_theme_title => 'Theme';

  @override
  String get settings_theme_subtitleLight => 'Light mode (easy on the eyes)';

  @override
  String get settings_theme_subtitleDark => 'Dark mode (saves battery)';

  @override
  String get settings_theme_badgeLight => 'Light';

  @override
  String get settings_theme_badgeDark => 'Dark';

  @override
  String get settings_language_title => 'Language';

  @override
  String get settings_language_subtitle => 'Select app primary language';

  @override
  String get settings_language_alert_title => 'Change App & Deck Language';

  @override
  String get settings_language_alert_message =>
      'Changing the language here will cause future decks and explanations to be translated and explained using the selected language.';

  @override
  String get settings_language_alert_confirm => 'Change Language';

  @override
  String get settings_language_alert_cancel => 'Cancel';

  @override
  String get settings_notif_title => 'Notifications';

  @override
  String get settings_notif_subtitle => 'Daily learning reminders';

  @override
  String get settings_data_title => 'Data & Storage';

  @override
  String get settings_data_subtitle => 'Vocab storage and transfer profile';

  @override
  String get account_joinedSince => 'Joined since 2026.';

  @override
  String get account_editProfile => 'Edit Profile';

  @override
  String get account_editProfile_subtitle => 'Change photo or username.';

  @override
  String get account_deleteProfile => 'Delete Profile';

  @override
  String get account_deleteProfile_subtitle =>
      'Delete account and all data permanently.';

  @override
  String get account_footer => 'Basa • Your Language Learning Companion';

  @override
  String get account_delete_dialogTitle => 'Delete this profile?';

  @override
  String get account_delete_dialogBody =>
      'All your learning data will be permanently deleted and cannot be recovered.';

  @override
  String get account_delete_confirmButton => 'Delete';

  @override
  String get editProfile_title => 'Edit Profile';

  @override
  String get editProfile_subtitle =>
      'Manage your public information and learning account.';

  @override
  String get editProfile_changePhoto => 'Change Photo';

  @override
  String get editProfile_usernameLabel => 'Username';

  @override
  String get editProfile_usernameHint =>
      'You can use letters, numbers, or periods.';

  @override
  String get editProfile_tipTitle => 'Basa Community Tip';

  @override
  String get editProfile_tipBody =>
      'This username will be visible to peers on the weekly leaderboard.';

  @override
  String get editProfile_saveButton => 'Save Changes';

  @override
  String get theme_title => 'Theme';

  @override
  String get theme_subtitle => 'Choose the display that suits you best.';

  @override
  String get theme_light => 'Light';

  @override
  String get theme_dark => 'Dark';

  @override
  String get data_sectionStorage => 'STORAGE USAGE';

  @override
  String get data_download => 'Vocabulary Downloads';

  @override
  String data_downloadSubtitle(String sizeStr) {
    return '$sizeStr stored offline';
  }

  @override
  String get data_clear => 'Clear';

  @override
  String get data_sectionDataTransfer => 'DATA TRANSFER';

  @override
  String get data_dataTransfer => 'Data Transfer';

  @override
  String get data_dataTransfer_subtitle => 'Transfer data to your new device';

  @override
  String get data_sectionDanger => 'ADVANCED ACTIONS';

  @override
  String get data_deleteData => 'Delete Data';

  @override
  String get data_deleteData_subtitle => 'Delete all history and progress';

  @override
  String get shareData_invalidAddress =>
      'Enter the full address with the one-time code and certificate pin shown in the receiver QR code.';

  @override
  String get shareData_sent =>
      'File sent. Check the data on the receiving device.';

  @override
  String get shareData_title => 'Share Data';

  @override
  String get shareData_subtitle =>
      'Scan the QR or enter the full receiver address. The transfer uses a pinned session certificate. Use trusted Wi-Fi.';

  @override
  String get shareData_ipLabel => 'Receiver address and code';

  @override
  String get shareData_ipPlaceholder => '192.168.1.2:7000#…';

  @override
  String get shareData_startButton => 'Start Transfer';

  @override
  String get shareData_sending_overline => 'DATA & STORAGE';

  @override
  String get shareData_sending_title => 'Sending Data';

  @override
  String get shareData_sending_status =>
      'Please wait, data is being processed...';

  @override
  String get shareData_sending_note =>
      'Do not close the app during the transfer.';

  @override
  String get shareData_failed_title => 'Transfer failed';

  @override
  String get shareData_failed_body =>
      'Connection lost or code is no longer valid. Try again?';

  @override
  String get shareData_failed_no => 'No';

  @override
  String get shareData_or => 'or';

  @override
  String get shareData_scanQrButton => 'Scan QR Code';

  @override
  String get shareData_scanner_title => 'Scan Receiver QR';

  @override
  String get shareData_scanner_instruction =>
      'Point camera at the QR code on the receiver device';

  @override
  String get shareData_scanner_permission_denied =>
      'Camera permission is required to scan QR code';

  @override
  String get shareData_scanner_error => 'Unable to access camera';

  @override
  String get deleteData_dialog_title => 'Delete all data?';

  @override
  String get deleteData_dialog_body =>
      'This action cannot be undone. Type your username to confirm.';

  @override
  String get deleteData_dialog_confirmButton => 'Delete Data';

  @override
  String get deleteData_success_title => 'Data deleted successfully';

  @override
  String get deleteData_success_body =>
      'Your account still exists. You can start learning from scratch anytime.';

  @override
  String get deleteData_success_homeButton => 'Back to Home';

  @override
  String get tour_replay => 'Show tour';

  @override
  String get tour_skip => 'Skip';

  @override
  String get tour_next => 'Next';

  @override
  String get tour_ok => 'OK';

  @override
  String get tour_startTitle => 'Try five cards';

  @override
  String get tour_startHint =>
      'Save your first deck, then tap a card to see its meaning.';

  @override
  String get tour_reviewTitle => 'Keep learning';

  @override
  String get tour_reviewHint =>
      'Open this deck to practice with flashcards or take a quiz.';

  @override
  String get tour_deckTitle => 'Your collection';

  @override
  String get tour_deckHint =>
      'Open Deck to choose a set of cards or add a new one.';

  @override
  String get tour_streakTitle => 'Track your progress';

  @override
  String get tour_streakHint =>
      'Tap the flame to see your history. Use the help icon to replay this tour.';

  @override
  String home_streakDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days in a row',
      one: '1 day in a row',
      zero: 'Start learning today',
    );
    return '$_temp0';
  }

  @override
  String get home_viewHistory => 'View study history';

  @override
  String get home_starterTitle => 'Indonesian greetings';

  @override
  String get home_starterHint =>
      'Five cards for everyday conversations. Practice offline anytime.';

  @override
  String get home_starterAction => 'Save and study';

  @override
  String get home_starterSaving => 'Saving cards…';

  @override
  String get home_starterError => 'Couldn’t save the cards. Try again.';

  @override
  String get home_addOther => 'Add another deck';

  @override
  String get home_emptyDeckTitle => 'No decks yet';

  @override
  String get home_createDeckButton => 'Add a deck';

  @override
  String get home_neverStudied => 'Never studied.';

  @override
  String get home_lastStudiedToday => 'Last studied today.';

  @override
  String get home_lastStudiedYesterday => 'Last studied yesterday.';

  @override
  String get home_loadError => 'Could not load your study progress.';

  @override
  String get home_rarelyStudied => 'Suggested practice';

  @override
  String get home_reviewButton => 'Review';

  @override
  String home_lastStudiedDaysAgo(int days) {
    return 'Last studied $days days ago.';
  }

  @override
  String get home_recentActivityTitle => 'Recent Activity';

  @override
  String home_recentActivitySubtitle(int cards, int time, String unit) {
    String _temp0 = intl.Intl.pluralLogic(
      cards,
      locale: localeName,
      other: '$cards cards',
      one: '1 card',
    );
    String _temp1 = intl.Intl.pluralLogic(
      time,
      locale: localeName,
      other: '$time minutes ago',
      one: '1 minute ago',
    );
    String _temp2 = intl.Intl.pluralLogic(
      time,
      locale: localeName,
      other: '$time hours ago',
      one: '1 hour ago',
    );
    String _temp3 = intl.Intl.selectLogic(unit, {
      'justNow': 'Just now',
      'minutesAgo': '$_temp1',
      'hoursAgo': '$_temp2',
      'yesterday': 'Yesterday',
      'daysAgo': '$time days ago',
      'other': '$time',
    });
    return '$_temp0 • $_temp3';
  }

  @override
  String home_cardsCount(int count) {
    return '$count cards';
  }

  @override
  String home_timeHoursAgo(int hours) {
    return '$hours hours ago';
  }

  @override
  String get home_timeYesterday => 'Yesterday';

  @override
  String home_timeDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String get deck_method_title => 'Add a deck';

  @override
  String get deck_method_subtitle => 'A deck is a set of flashcards.';

  @override
  String get deck_method_generate_title => 'Create with AI';

  @override
  String get deck_method_generate_subtitle =>
      'Choose a language, topic and level.';

  @override
  String get deck_method_generate_cta => 'Start';

  @override
  String get deck_method_import_title => 'Import a deck';

  @override
  String get deck_method_import_subtitle =>
      'Choose an .euy file from this device.';

  @override
  String get deck_method_import_cta => 'Choose File';

  @override
  String get deck_gen_appbar_title => 'Generate Deck';

  @override
  String get deck_gen_name_title => 'Name your deck';

  @override
  String get deck_gen_name_desc => 'This name will appear in your deck list.';

  @override
  String get deck_gen_name_label => 'Deck Name';

  @override
  String get deck_gen_name_hint => 'Example: Basic Japanese Vocabulary...';

  @override
  String get deck_gen_country_title => 'Select Country';

  @override
  String get deck_gen_country_desc =>
      'Deck content will be tailored to this country.';

  @override
  String get deck_gen_country_search => 'Search Country';

  @override
  String get deck_gen_diff_title => 'Select Difficulty Level';

  @override
  String get deck_gen_diff_desc => 'This helps adjust the card difficulty.';

  @override
  String get deck_gen_diff_beginner => 'Beginner';

  @override
  String get deck_gen_diff_intermediate => 'Intermediate';

  @override
  String get deck_gen_diff_expert => 'Expert';

  @override
  String get deck_gen_desc_title => 'Add description';

  @override
  String get deck_gen_desc_subtitle =>
      'Tell a bit about your study focus for this deck.';

  @override
  String get deck_gen_desc_hint =>
      'Example: Focus on everyday vocabulary for casual conversation...';

  @override
  String get deck_gen_review_title => 'Review before creating';

  @override
  String get deck_gen_review_desc => 'Make sure the details below are correct.';

  @override
  String get deck_gen_review_change => 'Change';

  @override
  String get deck_gen_create_button => 'Create Deck';

  @override
  String get deck_gen_card_count => 'Number of cards';

  @override
  String get deck_gen_card_count_error => 'Enter a whole number of at least 1.';

  @override
  String get deck_gen_incomplete =>
      'There weren’t enough valid, unique cards. The deck wasn’t saved. Try fewer cards or a broader topic.';

  @override
  String get deck_gen_cancel_button => 'Cancel';

  @override
  String get deck_gen_progress_header => 'Creating Deck';

  @override
  String get deck_gen_progress_title => 'Preparing your deck...';

  @override
  String deck_gen_cards_collected_progress(int count, int total) {
    return 'Collected $count / $total cards';
  }

  @override
  String get deck_gen_in_progress_badge => 'Generating...';

  @override
  String get deck_run_in_background => 'Run in Background';

  @override
  String get deck_gen_error_title => 'Deck creation failed';

  @override
  String get deck_gen_error_subtitle =>
      'Something went wrong while preparing your deck. No partial data was saved.';

  @override
  String get deck_gen_error_try_model => 'Try another model on this API key';

  @override
  String get deck_gen_error_choose_key => 'Choose another API key';

  @override
  String get deck_gen_error_add_key => 'Add a new API key';

  @override
  String deck_gen_error_save_partial(int count) {
    return 'Save the $count completed cards';
  }

  @override
  String get deck_gen_draft_title => 'Deck draft saved';

  @override
  String get deck_gen_draft_help =>
      'Completed cards are safe on this device. Choose a connection to continue the remaining cards.';

  @override
  String get deck_gen_draft_resume => 'Resume generation';

  @override
  String get deck_gen_draft_later => 'Continue later';

  @override
  String get deck_gen_draft_discard => 'Discard draft';

  @override
  String get deck_gen_draft_pending =>
      'The last request stopped before its result was known. Continuing may send another paid request.';

  @override
  String get deck_back_to_home => 'Back to Home Page';

  @override
  String get deck_import_appbar_title => 'Import Deck';

  @override
  String get deck_import_title => 'Select deck file';

  @override
  String get deck_import_subtitle =>
      'Select a .euy file from your device storage.';

  @override
  String get deck_import_empty_title => 'No file chosen yet';

  @override
  String get deck_import_empty_format => 'Supported format: .euy';

  @override
  String get deck_import_pick_button => 'Choose from Storage';

  @override
  String get deck_import_change_file => 'Change File';

  @override
  String get deck_import_verifying_title => 'Verifying file...';

  @override
  String get deck_import_verifying_subtitle =>
      'Ensuring the file format and content are valid.';

  @override
  String get deck_import_importing_title => 'Importing Deck';

  @override
  String get deck_import_invalid_title => 'Invalid file';

  @override
  String get deck_import_invalid_subtitle =>
      'The selected file is corrupted or not a recognized .euy format.';

  @override
  String get deck_import_pick_another => 'Choose Another File';

  @override
  String get deck_import_ready_title => 'Deck is ready!';

  @override
  String get deck_import_ready_subtitle =>
      'Check the details below before proceeding.';

  @override
  String get deck_card_count_label => 'Card Count';

  @override
  String get deck_file_size_label => 'File Size';

  @override
  String get deck_continue => 'Continue';

  @override
  String get deck_page_placeholder => 'Deck';

  @override
  String get deck_compilation_title => 'Deck Compilation';

  @override
  String get deck_search_hint => 'Search your decks...';

  @override
  String get deck_select_all => 'Select all';

  @override
  String get deck_deselect_all => 'Deselect all';

  @override
  String deck_selected_count(int count) {
    return '$count deck selected';
  }

  @override
  String get deck_delete_button => 'Delete';

  @override
  String get deck_delete_dialog_title => 'Delete This Deck??';

  @override
  String get deck_delete_dialog_body =>
      'This action cannot be undone. Type your username to confirm.';

  @override
  String deck_delete_dialog_hint(String username) {
    return 'Type \"$username\"...';
  }

  @override
  String get deck_empty_search_title => 'No decks found';

  @override
  String get deck_add_fab_tooltip => 'Add Deck';

  @override
  String get nav_home => 'Home';

  @override
  String get nav_deck => 'Deck';

  @override
  String get nav_settings => 'Settings';

  @override
  String get deck_details_play_quiz => 'Play\nQuiz';

  @override
  String get deck_details_play_flashcard => 'Play\nFlash Card';

  @override
  String get deck_details_streak_label => 'Streak';

  @override
  String get deck_details_accuracy_label => 'Accuracy';

  @override
  String get deck_details_search_hint => 'Search cards...';

  @override
  String get deck_details_empty_cards => 'No cards found';

  @override
  String get deck_details_card_description_label => 'DESCRIPTION';

  @override
  String get deck_details_history_tooltip => 'History';

  @override
  String get deck_progress_no_practice => 'No practice this month';

  @override
  String get deck_progress_empty_day => 'No practice on this date.';

  @override
  String get deck_progress_empty_month => 'No practice in this month.';

  @override
  String get deck_progress_previous_year => 'Previous year';

  @override
  String get deck_progress_next_year => 'Next year';

  @override
  String get deck_progress_open_calendar => 'View calendar';

  @override
  String get deck_progress_correct => 'Correct';

  @override
  String get deck_progress_incorrect => 'Incorrect';

  @override
  String get deck_progress_load_error => 'Could not load statistics.';

  @override
  String get deck_progress_cards_error => 'Could not load cards.';

  @override
  String get deck_progress_streak_title => 'Active Time';

  @override
  String get deck_progress_accuracy_title => 'Accuracy';

  @override
  String get deck_progress_streaks_label => 'Streaks';

  @override
  String get deck_progress_accuracy_subtitle => 'This Month\'s Accuracy';

  @override
  String deck_progress_comparison_vs_last_month(String diff, int lastMonth) {
    return '$diff pts vs last month ($lastMonth%)';
  }

  @override
  String deck_progress_active_comparison_vs_last_month(
    int thisMonth,
    int lastMonth,
  ) {
    return '${thisMonth}m this month (${lastMonth}m last month)';
  }

  @override
  String get deck_progress_weekly_streaks_title => 'Weekly Streaks';

  @override
  String get deck_progress_weekly_hint =>
      'Tap a day to see your practice details.';

  @override
  String get deck_progress_day_mon_short => 'Mon';

  @override
  String get deck_progress_day_tue_short => 'Tue';

  @override
  String get deck_progress_day_wed_short => 'Wed';

  @override
  String get deck_progress_day_thu_short => 'Thu';

  @override
  String get deck_progress_day_fri_short => 'Fri';

  @override
  String get deck_progress_day_sat_short => 'Sat';

  @override
  String get deck_progress_day_sun_short => 'Sun';

  @override
  String get deck_progress_day_sun => 'Sun';

  @override
  String get deck_progress_day_mon => 'Mon';

  @override
  String get deck_progress_day_tue => 'Tue';

  @override
  String get deck_progress_day_wed => 'Wed';

  @override
  String get deck_progress_day_thu => 'Thu';

  @override
  String get deck_progress_day_fri => 'Fri';

  @override
  String get deck_progress_day_sat => 'Sat';

  @override
  String get deck_progress_tab_month => 'Month';

  @override
  String get deck_progress_tab_year => 'Year';

  @override
  String get deck_progress_metric_card => 'Cards';

  @override
  String get deck_progress_metric_accurate => 'Accuracy';

  @override
  String get deck_progress_metric_active => 'Active time';

  @override
  String get deck_progress_weakest_cards_title => 'Cards to review';

  @override
  String get deck_progress_weakest_empty =>
      'No cards studied in this period yet';

  @override
  String deck_progress_wrong_count(int count) {
    return '$count wrong';
  }

  @override
  String deck_progress_accurate_percent(int percent) {
    return '$percent% accuracy';
  }

  @override
  String get deck_learning_new => 'New';

  @override
  String get deck_learning_learning => 'Learning';

  @override
  String get deck_learning_mastered => 'Mastered';

  @override
  String deck_learning_progress(int learned, int total) {
    return '$learned/$total learned';
  }

  @override
  String get deck_details_quiz_locked_hint =>
      'Study at least one card batch first';

  @override
  String get deck_details_quiz_bypass => 'I already know some cards';

  @override
  String get deck_details_bypass_title => 'Choose cards you already know';

  @override
  String get deck_details_bypass_body =>
      'Choose up to 10 cards. They will enter Quiz without a Flashcard session.';

  @override
  String get deck_details_bypass_confirm => 'Continue to Quiz';

  @override
  String get quiz_no_eligible_cards =>
      'Study or mark some cards before starting Quiz.';

  @override
  String flashcard_continue_quiz(int count) {
    return 'Continue to Quiz ($count cards)';
  }

  @override
  String flashcard_next_batch(int count) {
    return 'Continue with the next $count cards';
  }

  @override
  String get flashcard_loadError =>
      'Couldn’t open this practice session. Try again.';

  @override
  String get flashcard_assess => 'Did you remember the meaning?';

  @override
  String get flashcard_title => 'Flashcard';

  @override
  String get flashcard_instruction => 'Guess the meaning, then flip the card.';

  @override
  String flashcard_card_progress(int current, int total) {
    return 'Card $current of $total';
  }

  @override
  String get flashcard_audio_unavailable =>
      'Audio is not available for this card';

  @override
  String get flashcard_bookmark_label => 'Card marker';

  @override
  String get flashcard_question_label => 'Question';

  @override
  String get flashcard_answer_label => 'Answer';

  @override
  String get flashcard_tap_to_flip => 'Tap to see meaning';

  @override
  String get flashcard_flip_button => 'Flip card';

  @override
  String get flashcard_not_memorized => 'Still learning';

  @override
  String get flashcard_memorized => 'Got it';

  @override
  String get flashcard_complete_title => 'Practice complete';

  @override
  String flashcard_complete_cards_value(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '1 card',
    );
    return '$_temp0';
  }

  @override
  String get flashcard_complete_memorized_label => 'Remembered';

  @override
  String get flashcard_complete_not_memorized_label => 'Still learning';

  @override
  String flashcard_complete_active_time_value(int minutes, int seconds) {
    return '$minutes min $seconds sec';
  }

  @override
  String get flashcard_complete_active_time_label => 'Study time';

  @override
  String get flashcard_complete_finish_button => 'Done';

  @override
  String get quiz_title => 'Quiz';

  @override
  String get quiz_mc_instruction =>
      'Choose the matching meaning for the word below:';

  @override
  String get quiz_context_instruction =>
      'Guess the vocabulary word based on this usage context:';

  @override
  String get quiz_jumble_instruction =>
      'Arrange the translation for this word:';

  @override
  String get quiz_jumble_placeholder => 'Tap words below to arrange them here';

  @override
  String get quiz_check_answer_button => 'Check Answer';

  @override
  String get quiz_feedback_correct_title => 'Spot On Answer';

  @override
  String get quiz_feedback_wrong_title => 'The correct answer is';

  @override
  String get quiz_continue_button => 'Continue';

  @override
  String quiz_complete_score_value(int correct, int total) {
    return '$correct / $total';
  }

  @override
  String get quiz_complete_correct_label => 'Correct Answers';

  @override
  String get deck_history_title => 'Activity History';

  @override
  String get deck_history_period_week => 'This week';

  @override
  String get deck_history_period_month => 'This month';

  @override
  String get deck_history_period_year => 'This year';

  @override
  String get deck_history_summary_week => 'This Week\'s Summary';

  @override
  String get deck_history_summary_month => 'This Month\'s Summary';

  @override
  String get deck_history_summary_year => 'This Year\'s Summary';

  @override
  String get deck_history_total_activities => 'Total Activities';

  @override
  String get deck_history_study_time => 'Study Time';

  @override
  String get deck_history_avg_accuracy => 'Avg. Accuracy';

  @override
  String deck_history_sessions_count(int count) {
    return '$count sessions';
  }

  @override
  String get deck_history_activities_title => 'Study Activities';

  @override
  String deck_history_activities_count(int count) {
    return '$count activities';
  }

  @override
  String get deck_history_empty_title => 'No Activities Yet';

  @override
  String get deck_history_empty_subtitle =>
      'Complete flashcard or quiz sessions to see your history here.';

  @override
  String get deck_history_quiz_label => 'Word Quiz';

  @override
  String get deck_history_flashcard_label => 'Flashcard';

  @override
  String deck_history_score_badge(int correct, int total) {
    return '$correct / $total Correct';
  }

  @override
  String deck_history_minutes_badge(int minutes) {
    return '$minutes Min';
  }

  @override
  String deck_history_seconds_badge(int seconds) {
    return '$seconds Sec';
  }

  @override
  String get deck_history_sheet_correct_answers => 'Correct Answers';

  @override
  String get deck_history_sheet_session_duration => 'Session Duration';

  @override
  String get deck_history_sheet_accuracy => 'Accuracy';

  @override
  String get deck_history_sheet_cards_studied => 'Cards studied';

  @override
  String get deck_history_sheet_mastered => 'Mastered';

  @override
  String get deck_history_sheet_needs_review => 'Needs Review';

  @override
  String get deck_history_sheet_close => 'Close details';

  @override
  String get deck_history_time_today => 'Today';

  @override
  String get deck_history_time_yesterday => 'Yesterday';

  @override
  String get nav_multiplayer => 'League';

  @override
  String get multiplayer_title => 'Play Together';

  @override
  String get multiplayer_banner_title => 'Practice with Friends';

  @override
  String get multiplayer_banner_desc =>
      'Cooperative learning for 2 players on the same Wi-Fi without internet quota.';

  @override
  String get multiplayer_create_room => 'Create New Room';

  @override
  String get multiplayer_create_room_desc => 'Set your device as host';

  @override
  String get multiplayer_join_room => 'Join Room';

  @override
  String get multiplayer_join_room_desc => 'Join an existing room';

  @override
  String get multiplayer_room_title => 'Room';

  @override
  String get multiplayer_room_ip_label => 'THIS DEVICE ADDRESS';

  @override
  String get multiplayer_room_scan_label => 'or scan this code';

  @override
  String get multiplayer_room_waiting =>
      'Waiting for data from another device...';

  @override
  String get multiplayer_room_wifi_note =>
      'The connection uses an invitation QR for TLS verification. Connect both devices to trusted Wi-Fi.';

  @override
  String get multiplayer_join_scan_qr => 'Tap to scan Host QR';

  @override
  String get multiplayer_join_or_scan => 'or enter IP address';

  @override
  String get multiplayer_join_ip_placeholder => 'Enter Host IP Address....';

  @override
  String get multiplayer_join_button => 'Join Room';

  @override
  String get multiplayer_lobby_title => 'Practice Lobby';

  @override
  String multiplayer_lobby_connected_count(int current, int total) {
    return 'Connected Players ($current/$total)';
  }

  @override
  String get multiplayer_lobby_role_host => 'Clue Giver';

  @override
  String get multiplayer_lobby_role_guesser => 'Guesser';

  @override
  String get multiplayer_lobby_ready => 'Ready';

  @override
  String get multiplayer_lobby_start_button => 'Choose Deck';

  @override
  String get multiplayer_lobby_waiting_host =>
      'Waiting for Host to choose deck...';

  @override
  String get multiplayer_select_deck_title => 'Choose Deck';

  @override
  String get multiplayer_select_deck_search => 'Search your deck...';

  @override
  String get multiplayer_game_title => 'Practice Together';

  @override
  String multiplayer_host_elaborate_prompt(String name) {
    return 'Explain to $name regarding the word above';
  }

  @override
  String multiplayer_guesser_listen_prompt(String name) {
    return 'Listen to explanation from $name';
  }

  @override
  String multiplayer_guesser_waiting_title(String name) {
    return 'Waiting for Answer from $name....';
  }

  @override
  String multiplayer_guesser_waiting_desc(String name) {
    return '$name (Clue Giver) is choosing an answer from the system. Stay relaxed and get ready!';
  }

  @override
  String get multiplayer_score_plus => '+1';

  @override
  String get multiplayer_score_minus => '-1';

  @override
  String get multiplayer_score_zero => '+0';

  @override
  String get multiplayer_score_label => 'Points';

  @override
  String get multiplayer_score_total => 'Your Current Total Score:';

  @override
  String multiplayer_score_points(int score) {
    return '$score Points';
  }

  @override
  String get multiplayer_continue_button => 'Continue Question';

  @override
  String get multiplayer_complete_title => 'Practice Session Completed';

  @override
  String multiplayer_complete_correct_count(int correct, int total) {
    return '$correct / $total';
  }

  @override
  String get multiplayer_complete_correct_label => 'Correct Answers';

  @override
  String get multiplayer_complete_time_label => 'Session Active Time';

  @override
  String get multiplayer_back_button => 'Back';

  @override
  String get multiplayer_history_title => 'Multiplayer History';

  @override
  String get multiplayer_leave_confirm_title => 'Leave Room?';

  @override
  String get multiplayer_leave_confirm_desc =>
      'The practice session will end for both players.';

  @override
  String get multiplayer_leave_confirm_yes => 'Leave';

  @override
  String get multiplayer_leave_confirm_no => 'Cancel';

  @override
  String get ai_mode_choose_title => 'Choose AI processing mode';

  @override
  String get ai_mode_choose_subtitle =>
      'You can start studying now. AI is only needed to generate cards. Turn it on later in Settings.';

  @override
  String get ai_mode_feature_header => 'Feature';

  @override
  String get ai_webUnavailable =>
      'Import a deck to start learning. AI generation is available on Android and iOS.';

  @override
  String get ai_setupRequired =>
      'Connect an API key and choose a model in Settings, or download local AI.';

  @override
  String get ai_skip => 'Continue without AI';

  @override
  String get ai_mode_online_header => 'Online';

  @override
  String get ai_mode_local_header => 'Local';

  @override
  String get ai_feature_unlimited_generation => 'No daily limit from Basa';

  @override
  String get ai_feature_offline_use => 'Can be used without internet (offline)';

  @override
  String get ai_feature_private_storage => 'Deck inputs stay on this device';

  @override
  String get ai_feature_requires_internet => 'Requires internet connection';

  @override
  String get ai_button_start_download => 'Download local AI (2.48 GB)';

  @override
  String get ai_button_continue_online => 'Connect online AI';

  @override
  String get ai_download_progress_title => 'Downloading local AI…';

  @override
  String get ai_download_continue_in_background => 'Continue while downloading';

  @override
  String get ai_download_retry => 'Retry Download';

  @override
  String get ai_download_error_title => 'Download failed';

  @override
  String get ai_download_error_hint =>
      'Check your connection and free space, or continue without AI.';

  @override
  String get ai_download_complete_title => 'Local AI is ready';

  @override
  String get ai_download_complete_subtitle =>
      'You can now create cards offline.';

  @override
  String get ai_download_complete_button => 'Done';

  @override
  String get ai_manage => 'Manage connections';

  @override
  String get ai_addConnection => 'Add connection';

  @override
  String get ai_connectionLabel => 'Connection name';

  @override
  String get ai_primary => 'Primary';

  @override
  String get ai_setPrimary => 'Make primary connection';

  @override
  String get ai_makePrimary => 'Make primary after saving';

  @override
  String get ai_moveUp => 'Move up in fallback order';

  @override
  String get ai_moveDown => 'Move down in fallback order';

  @override
  String get ai_renameConnection => 'Rename connection';

  @override
  String get ai_autoFallback => 'Model Auto-Fallback';

  @override
  String get ai_autoFallbackHint =>
      'Off by default. When enabled, another model on this key may send paid requests.';

  @override
  String get ai_key => 'API key';

  @override
  String get ai_provider => 'Provider';

  @override
  String ai_connect(String provider) {
    return 'Connect to $provider';
  }

  @override
  String get ai_disconnect => 'Disconnect';

  @override
  String get ai_replace => 'Use another key';

  @override
  String get ai_remember => 'Remember on this device';

  @override
  String get ai_session => 'This session only';

  @override
  String get ai_active => 'Active';

  @override
  String get ai_safety =>
      'By default, the key is cleared when the app closes. Saved keys can be at risk on a compromised device.';

  @override
  String get ai_catalogNotice =>
      'Only the selected provider receives the key to list models. This does not generate a deck.';

  @override
  String ai_tokens(int count) {
    return '$count tokens';
  }

  @override
  String get ai_search => 'Search models';

  @override
  String get ai_refresh => 'Refresh';

  @override
  String get ai_unknown => 'Compatibility unknown';

  @override
  String get ai_recommended => 'Suggested for text';

  @override
  String get ai_previous => 'Last selection';

  @override
  String get ai_pick => 'Choose a text model to create decks.';

  @override
  String get ai_missing => 'Select a model again to continue.';

  @override
  String get ai_save => 'Save and use';

  @override
  String get ai_incomplete => 'Only some models were loaded.';

  @override
  String get ai_noMatch => 'No matching models.';

  @override
  String get ai_conflict => 'Check the key format and selected provider.';

  @override
  String ai_disclosure(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Up to $count requests may incur charges, including requests for missing cards.',
      one: 'One request may incur charges.',
    );
    return 'Your topic, language, level, description and generated words go to the provider. $_temp0';
  }

  @override
  String get ai_forwarded =>
      'OpenRouter may forward this data to the model provider.';

  @override
  String get ai_invalidKey => 'Key rejected. Check the API key and provider.';

  @override
  String get ai_permission => 'This key lacks permission for this request.';

  @override
  String get ai_catalogDenied => 'This key lacks permission to list models.';

  @override
  String get ai_model => 'Model unavailable. Choose another model in Settings.';

  @override
  String get ai_quota =>
      'Provider limit reached. Check your quota or try again later.';

  @override
  String get ai_rateLimited =>
      'The model is rate limited. Wait before trying again.';

  @override
  String get ai_offline => 'Could not connect. Check your internet connection.';

  @override
  String get ai_timeout => 'The request timed out.';

  @override
  String get ai_service => 'The provider could not process this request.';

  @override
  String get ai_empty => 'No suitable deck models were found.';

  @override
  String get ai_invalidOutput => 'The model did not return valid cards.';

  @override
  String get ai_storage =>
      'Secure storage is unavailable. Try using the key for this session only.';

  @override
  String get ai_cancelled => 'The connection changed. Generation stopped.';

  @override
  String get ai_busy => 'An operation is in progress. Wait until it finishes.';

  @override
  String get ai_uncertain =>
      'The request may have incurred charges. Check your provider usage before generating again.';

  @override
  String get settings_ai_title => 'AI Processing Mode';

  @override
  String get settings_ai_subtitle => 'Choose local AI or connect an API key';

  @override
  String get settings_local_model_status => 'Local Model Status';

  @override
  String settings_local_model_downloaded(String size) {
    return 'Downloaded ($size)';
  }

  @override
  String get settings_local_model_not_downloaded => 'Not Downloaded';

  @override
  String get settings_download_local_model => 'Download local AI (2.48 GB)';

  @override
  String get settings_delete_local_model => 'Delete Local Model';

  @override
  String get settings_cancel_download => 'Cancel';

  @override
  String get settings_delete_local_model_confirm_title =>
      'Delete Local AI Model?';

  @override
  String get settings_delete_local_model_confirm_desc =>
      'This removes the 2.48 GB model from your device. You can download it again.';

  @override
  String get settings_local_model_downloading =>
      'Downloading local AI model...';

  @override
  String get end_of_translation => '';

  @override
  String get voiceTitle => 'AI voice';

  @override
  String get voicePlay => 'Play pronunciation';

  @override
  String get voiceUnavailable =>
      'Install an offline voice for this language or prepare audio in Deck Details.';

  @override
  String get voiceDuplicate => 'This deck already exists. Import a new copy?';

  @override
  String get voiceInvalid =>
      'Audio is invalid or unsupported. Import cards without audio?';

  @override
  String get voiceCopy => 'Import a copy';

  @override
  String get voiceTextOnly => 'Text only';

  @override
  String get voiceCancel => 'Cancel';

  @override
  String get voiceAuto => 'Automatic';

  @override
  String get voiceNatural => 'Natural voice if available';

  @override
  String get voiceDevice => 'Device voice only';

  @override
  String get voiceOs => 'Use offline device speech if available. No download.';

  @override
  String get voiceDownload => 'Download';

  @override
  String get voiceStorage => 'Model storage';

  @override
  String get voiceKeep => 'Keep temporarily';

  @override
  String get voiceDelete => 'Delete model';

  @override
  String get voiceFinished => 'Deck audio is ready';

  @override
  String get voiceCache =>
      'Card audio stays available after removing the model. Unused models are cleared at startup after 7 days.';

  @override
  String get voiceEmpty => 'No cached models.';

  @override
  String get voiceLast => 'Last used';

  @override
  String get voiceDelayed => 'Removing after processing';

  @override
  String get voicePrepare => 'Prepare audio';

  @override
  String get voiceResume => 'Resume';

  @override
  String get voicePause => 'Pause';

  @override
  String get voiceQueued => 'Queued';

  @override
  String get voiceDownloading => 'Preparing model';

  @override
  String get voiceRendering => 'Generating audio';

  @override
  String get voiceFailed =>
      'Audio incomplete. Check your connection and retry.';

  @override
  String get voicePaused => 'Paused';

  @override
  String get voiceFull => 'Not enough storage.';

  @override
  String get voiceReady => 'Ready';

  @override
  String get voiceErrors => 'Failed';

  @override
  String get voiceRemaining => 'Remaining';

  @override
  String get voiceExport => 'Export .euy';

  @override
  String get voiceOversize => 'File exceeds 8 MiB. Export without audio?';

  @override
  String get voiceTooLarge => 'Deck text exceeds the 8 MiB limit.';

  @override
  String get voiceError => 'Operation failed. Check storage and try again.';

  @override
  String get voiceClips => 'Audio clips';

  @override
  String get voiceSave => 'Save';

  @override
  String get voiceComplete => 'All cards have audio.';

  @override
  String get voiceOffline =>
      'Cards without audio use offline device speech when available.';

  @override
  String deck_gen_saved_count(int count) {
    return '$count cards saved';
  }
}
