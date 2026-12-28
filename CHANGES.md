# फ्रंटएंड बदलाव (प्रॉम्प्ट 15, 28 दिसंबर 2026)

कोई नई डिपेंडेंसी नहीं। बैकएंड के नए ज़िप के साथ ही लगाना, और बैकएंड पहले deploy करना।

## भाग A: टेक्स्ट
- `widgets/conversation_text.dart`, `widgets/live_turn.dart`: ब्रैकेट एक यूनिट है और पूरा एक साथ आता है। ब्रैकेट का टेक्स्ट समय के हिसाब में नहीं गिना जाता, क्योंकि वो बोला नहीं जाता। LiveTurn और Transcript दोनों इसी को इस्तेमाल करते हैं (`transcript_overlay.dart` बदलने की ज़रूरत नहीं पड़ी)।
- `models/turn_models.dart`, `viewmodels/practice_viewmodel.dart`, `viewmodels/voice_session_viewmodel.dart`: past/present/future की लाइनें अब मुख्य टेक्स्ट का हिस्सा हैं, इसलिए ऑडियो के साथ वर्ड-बाय-वर्ड आती हैं। "Present:" जैसे लेबल हटे।
- TTS से हर शब्द का समय नहीं आता, इसलिए शब्द की जगह ऑडियो की position से अंदाज़ा लगाकर तय होती है (पहले भी ऐसा ही था)। थोड़ा आगे-पीछे हो सकता है।

## भाग B: लेवल
- `views/onboarding/level_screen.dart`: Advanced जोड़ा। स्क्रीन सिर्फ़ नए अकाउंट पर आती है (फ़ैसला बैकएंड करता है)।
- `views/settings/account_settings_screen.dart`: "Level in ..." से लेवल बदल सकते हैं।
- `models/user_model.dart`, `views/onboarding/language_selection_screen.dart`: सिर्फ़ comment सही किए।

## भाग C: प्रोफ़ाइल
- बड़ा Logout बटन हटा। अब छोटी Logout row, फिर लाल dustbin के साथ Delete Account (confirm dialog के बाद डिलीट और logout)।
- Logo + version अब सबसे नीचे, जहाँ Logout बटन था।
- पेज का टेक्स्ट dark theme में सफ़ेद, light theme में काला।
- `services/auth_service.dart`, `viewmodels/auth_viewmodel.dart`: `deleteAccount()`।

## भाग D: Progress
- `views/progress/progress_screen.dart`, `models/progress_model.dart`: बार पॉइंट्स से भरता है। शुरू में नारंगी pulsing animation, उसके नीचे पॉइंट्स की लाइन, footer पर 4 ticks।
- बार हर दो ticks के बीच बराबर चलता है, ताकि Intermediate बीच से पहले और Advanced बीच के बाद आए।
- Ticks का टेक्स्ट dark theme में सफ़ेद; light theme में गहरा, क्योंकि सफ़ेद card पर सफ़ेद टेक्स्ट दिखता नहीं।

## जाँच
कहे अनुसार Flutter SDK और `flutter analyze` नहीं चलाया। Dart फ़ाइलों का syntax एक अलग parser से देखा और reveal का हिसाब अलग से चलाकर जाँचा। असली compile GitHub Actions में होगा।
