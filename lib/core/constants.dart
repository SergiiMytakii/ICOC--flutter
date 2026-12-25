import 'dart:ui';

const List<Color> dividerColors = [
  Color(0xFFFF595E),
  Color(0xffffca3a),
  Color(0xff8ac926),
  Color(0xff1982c4),
  Color(0xff6a4c93)
];

class ScreenColors {
  static const general = Color(0xff6a4c93);
  static const churchContacts = Color(0xfff56b0a);
  static const songBook = Color(0xffff595e);
  static const video = Color(0xffffca3a);
  static const comics = Color(0xffc72d79);
  static const bibleStudy = Color(0xff8ac926);
  static const QandA = Color(0xff1982c4);
}

const String email = 'serjmitaki@gmail.com';
const String payPalAccount = 'serjmitaki@gmail.com';
const String usdtWallet = 'TF9irV2F7CoGVpZFvDxvV7hzmT9esWanjf';
const String monoBankCard = '4441111042365647';
const appUrlPlayMarket =
    'https://play.google.com/store/apps/details?id=ru.icoc.app';
const appUrlAppStore = 'https://apps.apple.com/us/app/icoc/id1585486521';

enum SlideActions { AllSongs, Favorites, Playlists }

const YOUTUBE_API_KEY = 'AIzaSyA-Hp3iqUoRZKhVwZ3lqFOOwntlkOaZg5I';

const String YOUTUBE_TERMS_OF_SERVISES = 'https://www.youtube.com/t/terms';
const String YOUTUBE_PRIVACY_POLICIES = 'https://policies.google.com/privacy';
const String ICOC_WEB_PAGE = 'https://icoc.netlify.app';
const comicsHost = 'lumencomics.art';
const churchContactsUrl =
    'https://icoc-maps-demo.vasiliysergeevich94.chatgpt.site/';

class StorageKeys {
  static const String orderByTitle = 'orderByTitle';
  static const String allSongsLanguages = 'allSongsLanguages';
  static const String primaryLang = 'primaryLang';
  static const String allSongsTextKeys = 'allSongsTextKeys'; //todo remove later
  static const String locale = 'locale';
  static const String fontSize = 'fontSize';
  static const String bibleStudyLanguages = 'bibleStudyLanguages';
  static const String qAndALanguages = 'qAndALanguages';
  static const String qAndAReadPosition = 'qAndAReadPosition';
  static const String notifications = 'notifications';
  static const String fcmToken = 'fcmToken';
  static const String notificationLangs = 'notificationLangs';
  static const String notificationTopics = 'notificationTopics';
  static const String videosAllLanguages = 'videosAllLanguages';
  static const String firstAppRunDate = 'firstAppRunDate';
  static const String shouldVideoFilterAnimate = 'shouldVideoFilterAnimate';
  static const String shouldShowTooltip = 'shouldShowTooltip';
  static const String shouldSongsFilterAnimate = 'shouldSongsFilterAnimate';
  static const String shouldBibleStudyFilterAnimate =
      'shouldBibleStudyFilterAnimate';
  static const String bibleStudyReadPosition = 'bibleStudyReadPosition';
  static const String songTranspose = 'songTranspose';
  static const String songScrollSpeed = 'songScrollSpeed';
  static const String wallLanguages = 'wallLanguages';
  static const String shouldWallFilterAnimate = 'shouldWallFilterAnimate';
  static const String insightsLanguages = 'insightsLanguages';
  static const String insightsDisplayName = 'insightsDisplayName';
  static const String insightsLikedPosts = 'insightsLikedPosts';
  static const String insightsLastViewedPostId = 'insightsLastViewedPostId';
  static const String insightsLastViewedPostCreatedAt =
      'insightsLastViewedPostCreatedAt';
  static const String youtubeWatchProgress = 'youtubeWatchProgress';
  static const String notificationsPermissionAsked =
      'notificationsPermissionAsked';
  static const String notificationsPermissionReminderLastCheckAt =
      'notificationsPermissionReminderLastCheckAt';
  static const String notificationsPermissionReminderDeclines =
      'notificationsPermissionReminderDeclines';
  static const String deviceId = 'deviceId';
  static const String bibleVerseTranslation = 'bibleVerseTranslation';
  static const String insightsLastKnownPostIds = 'insightsLastKnownPostIds';
  static const String songsLastKnownIds = 'songsLastKnownIds';
  static const String bibleStudyLastKnownTopicIds =
      'bibleStudyLastKnownTopicIds';
  static const String bibleStudyLastKnownLessonIds =
      'bibleStudyLastKnownLessonIds';
  // Add more keys as needed
}

class FeatureFlags {
  static const bool bibleReferencePopup = true;
}

Map<String, String> languagesCodes = {
  'en': 'English',
  'uk': 'Ukrainian',
  'ru': 'Russian',
  'pl': 'Polish',
  'lv': 'Latvian',
  'et': 'Estonian',
  'fr': 'French',
  'de': 'German',
  'bg': 'Bulgarian',
  'it': 'Italian',
  'lt': 'Lithuanian',
  'no': 'Norwegian',
  'ro': 'Romanian',
  'es': 'Spanish',
  'sv': 'Swedish',
};

Map<String, String> languageDisplayNames = {
  ...languagesCodes,
  'sk': 'Slovak',
  'sl': 'Slovenian',
  'fi': 'Finnish',
  'sq': 'Albanian',
  'eu': 'Basque',
  'be': 'Belarusian',
  'bs': 'Bosnian',
  'ca': 'Catalan',
  'hr': 'Croatian',
  'cs': 'Czech',
  'da': 'Danish',
  'nl': 'Dutch',
  'el': 'Greek',
  'hu': 'Hungarian',
  'ga': 'Irish',
  'lb': 'Luxembourgish',
  'mk': 'Macedonian',
  'pt': 'Portuguese',
  'sr': 'Serbian',
};

enum FirebaseCollections {
  SongsV2,
  BibleStudy,
  BibleStudyV2,
  Notifications,
  QandA,
  Video,
  Feedback,
  QandALangs,
  Insights
}

enum OrderEnum { ascending, descending, random }

enum Languages {
  en,
  et,
  fr,
  de,
  bg,
  it,
  lv,
  lt,
  no,
  pl,
  ro,
  ru,
  es,
  sv,
  uk,
  sk,
  sl,
  fi,
  sq,
  eu,
  be,
  bs,
  ca,
  hr,
  cs,
  da,
  nl,
  el,
  hu,
  ga,
  lb,
  mk,
  pt,
  sr,
  defaultLang
}
