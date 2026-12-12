"""Easy words for the explanation (MASTER-PLAN §12.3) in English, Urdu and
Roman Urdu. Rules: short and friendly; "added to", "helped", "may"; never
"caused by"; no illness names, no diagnosis, no medicine.

DRAFT translations — check them with the question translations.
"""

LANGS = ("en", "ur", "ur_latn")

LEVEL = {
    "low": {"en": "Low", "ur": "کم", "ur_latn": "kam"},
    "moderate": {"en": "Moderate", "ur": "درمیانی", "ur_latn": "darmiyani"},
    "high": {"en": "High", "ur": "زیادہ", "ur_latn": "zyada"},
}

# Bar-chart labels.
LABEL = {
    "area_A": {"en": "Studies and exams", "ur": "پڑھائی اور امتحانات", "ur_latn": "Parhai aur imtihanaat"},
    "area_B": {"en": "Mind and body", "ur": "ذہن اور جسم", "ur_latn": "Zehan aur jism"},
    "area_C": {"en": "Feelings and worries", "ur": "احساسات اور فکریں", "ur_latn": "Ehsasaat aur fikrein"},
    "area_D": {"en": "Coping and motivation", "ur": "حوصلہ اور مقابلہ", "ur_latn": "Hausla aur muqabla"},
    "area_E": {"en": "People, money, life outside", "ur": "لوگ، پیسے، باہر کی زندگی", "ur_latn": "Log, paise, bahar ki zindagi"},
    "area_F": {"en": "Effect on daily life", "ur": "روزمرہ زندگی پر اثر", "ur_latn": "Rozmarra zindagi par asar"},
    "diary": {"en": "Diary", "ur": "ڈائری", "ur_latn": "Diary"},
    "sleep": {"en": "Sleep hours", "ur": "نیند کے گھنٹے", "ur_latn": "Neend ke ghante"},
    "screen": {"en": "Screen time", "ur": "اسکرین ٹائم", "ur_latn": "Screen time"},
    "steps": {"en": "Walking", "ur": "چہل قدمی", "ur_latn": "Chehal qadmi"},
}  # fmt: skip

# Short phrases used inside the headline ("X and Y added the most"). Urdu and
# Roman Urdu are in the oblique form, because they always come before سے / نے.
SHORT = {
    "area_A": {"en": "your answers about studies and exams", "ur": "پڑھائی اور امتحانات کے بارے میں آپ کے جوابات", "ur_latn": "parhai aur imtihanaat ke baare mein aap ke jawabaat"},
    "area_B": {"en": "your answers about tiredness and focus", "ur": "تھکن اور توجہ کے بارے میں آپ کے جوابات", "ur_latn": "thakan aur tawajjuh ke baare mein aap ke jawabaat"},
    "area_C": {"en": "your answers about feelings and worries", "ur": "احساسات اور فکروں کے بارے میں آپ کے جوابات", "ur_latn": "ehsasaat aur fikron ke baare mein aap ke jawabaat"},
    "area_D": {"en": "your answers about coping and motivation", "ur": "حوصلے اور مقابلے کے بارے میں آپ کے جوابات", "ur_latn": "hausle aur muqable ke baare mein aap ke jawabaat"},
    "area_E": {"en": "your answers about people, money and life outside", "ur": "لوگوں، پیسوں اور باہر کی زندگی کے بارے میں آپ کے جوابات", "ur_latn": "logon, paison aur bahar ki zindagi ke baare mein aap ke jawabaat"},
    "area_F": {"en": "your answers about your daily life", "ur": "روزمرہ زندگی کے بارے میں آپ کے جوابات", "ur_latn": "rozmarra zindagi ke baare mein aap ke jawabaat"},
    "diary": {"en": "what you wrote in your diary", "ur": "آپ کی ڈائری میں لکھی باتوں", "ur_latn": "aap ki diary mein likhi baaton"},
    "sleep": {"en": "your sleep", "ur": "آپ کی نیند", "ur_latn": "aap ki neend"},
    "screen": {"en": "your screen time", "ur": "آپ کے اسکرین ٹائم", "ur_latn": "aap ke screen time"},
    "steps": {"en": "your walking", "ur": "آپ کی چہل قدمی", "ur_latn": "aap ki chehal qadmi"},
}  # fmt: skip

# One sentence + one small action for each piece that ADDED to the score.
REASON = {
    "area_A": (
        {"en": "Your answers about studies, assignments and exams added to today's stress.",
         "ur": "پڑھائی، اسائنمنٹس اور امتحانات کے بارے میں آپ کے جوابات نے آج کے دباؤ میں اضافہ کیا۔",
         "ur_latn": "Parhai, assignments aur imtihanaat ke baare mein aap ke jawabaat ne aaj ke dabao mein izafa kiya."},
        {"en": "Break revision into 25-minute blocks in the Planner.",
         "ur": "پلانر میں دہرائی کو 25 منٹ کے حصوں میں بانٹ لیں۔",
         "ur_latn": "Planner mein revision ko 25 minute ke hisson mein baant lein."},
    ),
    "area_B": (
        {"en": "Tiredness or poor focus from studies added to today's stress.",
         "ur": "پڑھائی کی وجہ سے تھکن یا کم توجہ نے آج کے دباؤ میں اضافہ کیا۔",
         "ur_latn": "Parhai ki wajah se thakan ya kam tawajjuh ne aaj ke dabao mein izafa kiya."},
        {"en": "Take a 10-minute break and drink some water.",
         "ur": "10 منٹ کا وقفہ لیں اور تھوڑا پانی پی لیں۔",
         "ur_latn": "10 minute ka waqfa lein aur thora paani pi lein."},
    ),
    "area_C": (
        {"en": "Feeling frustrated or worried about results added to today's stress.",
         "ur": "جھنجھلاہٹ یا نتائج کی فکر نے آج کے دباؤ میں اضافہ کیا۔",
         "ur_latn": "Jhunjhlahat ya nataij ki fikr ne aaj ke dabao mein izafa kiya."},
        {"en": "Try the 5-minute breathing exercise.",
         "ur": "5 منٹ کی سانس کی مشق آزمائیں۔",
         "ur_latn": "5 minute ki saans ki mashq aazmaayein."},
    ),
    "area_D": (
        {"en": "Putting tasks off or losing motivation added to today's stress.",
         "ur": "کام ٹالنے یا حوصلہ کم ہونے نے آج کے دباؤ میں اضافہ کیا۔",
         "ur_latn": "Kaam taalne ya hausla kam hone ne aaj ke dabao mein izafa kiya."},
        {"en": "Start with one small task for 10 minutes.",
         "ur": "10 منٹ کے لیے ایک چھوٹے کام سے شروع کریں۔",
         "ur_latn": "10 minute ke liye ek chhote kaam se shuru karein."},
    ),
    "area_E": (
        {"en": "Pressure from people, money or things outside university added to today's stress.",
         "ur": "لوگوں، پیسوں یا یونیورسٹی سے باہر کی باتوں نے آج کے دباؤ میں اضافہ کیا۔",
         "ur_latn": "Logon, paison ya university se bahar ki baaton ne aaj ke dabao mein izafa kiya."},
        {"en": "Talk to someone you trust, or try the community.",
         "ur": "کسی قابلِ بھروسہ شخص سے بات کریں، یا کمیونٹی آزمائیں۔",
         "ur_latn": "Kisi qabil-e-bharosa shakhs se baat karein, ya community aazmaayein."},
    ),
    "area_F": (
        {"en": "Feeling that stress is affecting your daily life added to today's stress.",
         "ur": "روزمرہ زندگی پر دباؤ کے اثر کے احساس نے آج کے دباؤ میں اضافہ کیا۔",
         "ur_latn": "Rozmarra zindagi par dabao ke asar ke ehsaas ne aaj ke dabao mein izafa kiya."},
        {"en": "Talking to a counselor may help.",
         "ur": "کسی کاؤنسلر سے بات کرنا مددگار ہو سکتا ہے۔",
         "ur_latn": "Kisi counselor se baat karna madadgaar ho sakta hai."},
    ),
    "diary": (
        {"en": "What you wrote{topics} added to today's stress.",
         "ur": "آپ کی{topics} لکھی باتوں نے آج کے دباؤ میں اضافہ کیا۔",
         "ur_latn": "Aap ki{topics} likhi baaton ne aaj ke dabao mein izafa kiya."},
        {"en": "Writing down three small wins may help.",
         "ur": "تین چھوٹی کامیابیاں لکھنا مددگار ہو سکتا ہے۔",
         "ur_latn": "Teen chhoti kamyabiyan likhna madadgaar ho sakta hai."},
    ),
    "sleep": (
        {"en": "Your sleep was outside 7–9 hours.",
         "ur": "آپ کی نیند 7 سے 9 گھنٹے کے درمیان نہیں تھی۔",
         "ur_latn": "Aap ki neend 7 se 9 ghante ke darmiyan nahi thi."},
        {"en": "Aim for a regular bedtime tonight.",
         "ur": "آج رات وقت پر سونے کی کوشش کریں۔",
         "ur_latn": "Aaj raat waqt par sone ki koshish karein."},
    ),
    "screen": (
        {"en": "Your screen time was high.",
         "ur": "آپ کا اسکرین ٹائم زیادہ تھا۔",
         "ur_latn": "Aap ka screen time zyada tha."},
        {"en": "Put the phone away 1 hour before sleep.",
         "ur": "سونے سے 1 گھنٹہ پہلے فون رکھ دیں۔",
         "ur_latn": "Sone se 1 ghanta pehle phone rakh dein."},
    ),
    "steps": (
        {"en": "You walked less today.",
         "ur": "آج آپ نے کم چہل قدمی کی۔",
         "ur_latn": "Aaj aap ne kam chehal qadmi ki."},
        {"en": "A 10-minute walk may help.",
         "ur": "10 منٹ کی چہل قدمی مددگار ہو سکتی ہے۔",
         "ur_latn": "10 minute ki chehal qadmi madadgaar ho sakti hai."},
    ),
}  # fmt: skip

# Diary topics inside the diary sentence: " about exams and sleep".
TOPIC = {
    "studies": {"en": "studies", "ur": "پڑھائی", "ur_latn": "parhai"},
    "exams": {"en": "exams", "ur": "امتحان", "ur_latn": "imtihan"},
    "sleep": {"en": "sleep", "ur": "نیند", "ur_latn": "neend"},
    "family": {"en": "family", "ur": "گھر والوں", "ur_latn": "ghar walon"},
    "friends": {"en": "friends", "ur": "دوستوں", "ur_latn": "doston"},
    "money": {"en": "money", "ur": "پیسوں", "ur_latn": "paison"},
    "health": {"en": "health", "ur": "صحت", "ur_latn": "sehat"},
    # Topic set of 2026-12-06 (studies now includes exams; "other" has no words
    # here, so it is left out of the sentence). "exams" / "friends" stay for old entries.
    "assignments": {"en": "assignments", "ur": "اسائنمنٹس", "ur_latn": "assignments"},
    "work": {"en": "work", "ur": "کام", "ur_latn": "kaam"},
    "caregiving": {"en": "caring for others", "ur": "دیکھ بھال", "ur_latn": "dekh bhaal"},
    "relationships": {"en": "relationships", "ur": "رشتوں", "ur_latn": "rishton"},
    "future": {"en": "the future", "ur": "مستقبل", "ur_latn": "mustaqbil"},
    "loneliness": {"en": "loneliness", "ur": "تنہائی", "ur_latn": "tanhai"},
}
AND = {"en": " and ", "ur": " اور ", "ur_latn": " aur "}
TOPICS_WRAP = {
    "en": " about {t}",  # "What you wrote about exams and sleep added…"
    "ur": " {t} کے بارے میں",  # "آپ کی امتحان اور نیند کے بارے میں لکھی باتوں…"
    "ur_latn": " {t} ke baare mein",
}
NO_TOPICS = {"en": " in your diary", "ur": " ڈائری میں", "ur_latn": " diary mein"}

HEADLINE_TOP2 = {
    "en": "Today's stress is {level}. {a} and {b} added the most.",
    "ur": "آج کا ذہنی دباؤ {level} ہے۔ سب سے زیادہ اضافہ {a} اور {b} سے ہوا۔",
    "ur_latn": "Aaj ka zehni dabao {level} hai. Sab se zyada izafa {a} aur {b} se hua.",
}
HEADLINE_TOP1 = {
    "en": "Today's stress is {level}. {a} added the most.",
    "ur": "آج کا ذہنی دباؤ {level} ہے۔ سب سے زیادہ اضافہ {a} سے ہوا۔",
    "ur_latn": "Aaj ka zehni dabao {level} hai. Sab se zyada izafa {a} se hua.",
}
HEADLINE_LOW_HELPED = {
    "en": "Today's stress is {level}. {a} helped the most.",
    "ur": "آج کا ذہنی دباؤ {level} ہے۔ سب سے زیادہ مدد {a} سے ملی۔",
    "ur_latn": "Aaj ka zehni dabao {level} hai. Sab se zyada madad {a} se mili.",
}
HEADLINE_PLAIN = {
    "en": "Today's stress is {level}.",
    "ur": "آج کا ذہنی دباؤ {level} ہے۔",
    "ur_latn": "Aaj ka zehni dabao {level} hai.",
}
HELPED = {
    "en": "{a} helped keep your stress lower today.",
    "ur": "{a} نے آج آپ کا دباؤ کم رکھنے میں مدد کی۔",
    "ur_latn": "{a} ne aaj aap ka dabao kam rakhne mein madad ki.",
}
# The diary's own effect (DECISIONS 2026-12-12): a calm diary LOWERS the
# score, a stressed one RAISES it.
DIARY_LOWERED = {
    "en": "Your diary sounded calm, so it lowered your score.",
    "ur": "آپ کی ڈائری پرسکون لگی، اس لیے اس نے آپ کا اسکور کم کیا۔",
    "ur_latn": "Aap ki diary pursukoon lagi, is liye us ne aap ka score kam kiya.",
}
DIARY_RAISED = {
    "en": "Your diary showed signs of stress, so it raised your score.",
    "ur": "آپ کی ڈائری میں دباؤ کی علامات تھیں، اس لیے اس نے آپ کا اسکور بڑھایا۔",
    "ur_latn": "Aap ki diary mein dabao ki alamaat thin, is liye us ne aap ka score barhaya.",
}
DIARY_NEUTRAL = {
    "en": "Your diary sounded like an ordinary day, so it changed your score very little.",
    "ur": "آپ کی ڈائری ایک عام دن جیسی لگی، اس لیے اس نے اسکور بہت کم بدلا۔",
    "ur_latn": "Aap ki diary aik aam din jaisi lagi, is liye us ne score bohat kam badla.",
}
REFERENCE_NOTE = {
    "middle": {
        "en": "Compared with the middle of the scale ({ref}).",
        "ur": "پیمانے کے درمیان ({ref}) کے مقابلے میں۔",
        "ur_latn": "Paimane ke darmiyan ({ref}) ke muqable mein.",
    },
    "baseline": {
        "en": "Compared with your usual.",
        "ur": "آپ کے معمول کے مقابلے میں۔",
        "ur_latn": "Aap ke maamool ke muqable mein.",
    },
}
DIARY_WORDS_UP = {
    "en": "Words like {w} made the diary sound more stressed.",
    "ur": "{w} جیسے الفاظ سے ڈائری میں زیادہ دباؤ محسوس ہوا۔",
    "ur_latn": "{w} jaise alfaaz se diary mein zyada dabao mehsoos hua.",
}
DIARY_WORDS_DOWN = {
    "en": "Words like {w} made it sound calmer.",
    "ur": "{w} جیسے الفاظ سے ڈائری پرسکون لگی۔",
    "ur_latn": "{w} jaise alfaaz se diary pursukoon lagi.",
}

NOT_DIAGNOSIS = {
    "en": "MindEase gives general support and is not a medical diagnosis.",
    "ur": "مائنڈ ایز عمومی مدد فراہم کرتا ہے اور یہ کوئی طبی تشخیص نہیں ہے۔",
    "ur_latn": "MindEase aam madad deta hai aur yeh koi tibbi tashkhees nahin hai.",
}
