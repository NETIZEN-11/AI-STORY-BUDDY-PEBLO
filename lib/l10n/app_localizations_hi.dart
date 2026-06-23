// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'पेब्लो स्टोरी बडी';

  @override
  String get poemTitle => 'मिलो नन्हीं बिल्ली';

  @override
  String get poemBody =>
      'मिलो बिल्ली चुपके से निकली एक दिन,\nचाँदी की बूँदों के पीछे भागी वो मन।\nबगिया भीगी, गड्ढे थे गहरे,\nमिलो डर गई, म्याऊँ की आवाज़ थी थोड़ी बहरे।\n\nउसने अपने पीले बिस्तर को याद किया,\nदूध की कटोरी का भी सपना बनाया।\nतभी झाड़ी से निकली एक जुगनू प्यारी,\nबोली \"मेरी रोशनी के पीछे आ, मेरी प्यारी।\"\n\nबारिश में भीगे, पेड़ों की फुसफुसाहट में,\nगौरैया, कंटीला सुअर, भँवरे की मधुर आहट में।\nजुगनू चमकता जैसे सोने का तारा,\nमिलो हिम्मत से चली, चाहे दूर हो नज़ारा।\n\nआख़िर में गेट से घर की सुनहरी रोशनी दिखी,\nम्याऊँ कर बोली \"शुक्रिया दोस्त\", ख़ुशी खिली।\nकम्बल पर लोटी, नरम और गरम,\nसुरक्षित, नींद में, तूफ़ान से दूर, मिलो सुकून से भरम।';

  @override
  String get readMe => 'मुझे कहानी सुनाओ';

  @override
  String get reading => 'पढ़ रहे हैं...';

  @override
  String get loading => 'लोड हो रहा है...';

  @override
  String get retry => 'फिर से कोशिश करें';

  @override
  String get showQuiz => 'प्रश्नोत्तरी दिखाएं';

  @override
  String get buddyHello =>
      'नमस्ते दोस्त! नीचे दबाओ, मैं तुम्हें कहानी सुनाता हूँ।';

  @override
  String get buddyReading => 'श्श्श... ध्यान से सुनो!';

  @override
  String get buddySuccess => 'वाह! तुमने कर दिखाया!';

  @override
  String get quizTitle => 'छोटा सा क्विज़!';

  @override
  String quizProgress(int current, int total) {
    return 'सवाल $current में से $total';
  }

  @override
  String get correct => 'सही जवाब!';

  @override
  String get wrong => 'उफ़! एक बार और कोशिश करो';

  @override
  String get allDone => 'वाह! तुमने सारे सवाल पूरे कर लिए!';

  @override
  String get nextQuestion => 'अगला सवाल!';

  @override
  String get errorGeneric =>
      'उफ़! स्टोरी बडी थोड़ा आराम कर रहा है। फिर कोशिश करते हैं।';

  @override
  String get errorNoTts =>
      'तुम्हारे फ़ोन में अभी कहानियाँ पढ़ने की सुविधा नहीं है।';

  @override
  String get errorSlowNetwork =>
      'कहानी लोड होने में थोड़ा समय लग रहा है। कृपया अपना इंटरनेट देखें और फिर कोशिश करें।';

  @override
  String get noQuizzes =>
      'इस कहानी के लिए अभी कोई सवाल नहीं है। थोड़ी देर बाद देखें!';

  @override
  String get languagePicker => 'भाषा';

  @override
  String get englishLabel => 'English';

  @override
  String get hindiLabel => 'हिन्दी';

  @override
  String get kannadaLabel => 'ಕನ್ನಡ';

  @override
  String get q1Question => 'कविता में नन्हीं बिल्ली का नाम क्या है?';

  @override
  String get q1Option0 => 'मिलो';

  @override
  String get q1Option1 => 'पिप';

  @override
  String get q1Option2 => 'चाँदा';

  @override
  String get q1Option3 => 'व्हिस्कर्स';

  @override
  String get q1Answer => 'मिलो';

  @override
  String get q2Question => 'मिलो शुरू में किसका पीछा कर रही थी?';

  @override
  String get q2Option0 => 'लाल गेंद';

  @override
  String get q2Option1 => 'चाँदी की बूँदें';

  @override
  String get q2Option2 => 'पीली चिड़िया';

  @override
  String get q2Option3 => 'गीला पत्ता';

  @override
  String get q2Answer => 'चाँदी की बूँदें';

  @override
  String get q3Question => 'मिलो की मदद के लिए झाड़ी से कौन निकला?';

  @override
  String get q3Option0 => 'एक प्यारा जुगनू';

  @override
  String get q3Option1 => 'एक भँवरा';

  @override
  String get q3Option2 => 'एक गौरैया';

  @override
  String get q3Option3 => 'एक कंटीला सुअर';

  @override
  String get q3Answer => 'एक प्यारा जुगनू';

  @override
  String get q4Question => 'आख़िर में मिलो कहाँ सो गई?';

  @override
  String get q4Option0 => 'पेड़ पर';

  @override
  String get q4Option1 => 'झाड़ी के नीचे';

  @override
  String get q4Option2 => 'घर पर अपने गरम कम्बल पर';

  @override
  String get q4Option3 => 'गड्ढों के पास';

  @override
  String get q4Answer => 'घर पर अपने गरम कम्बल पर';
}
