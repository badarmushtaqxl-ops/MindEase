"""Fixed diary set: 156 made-up sentences in English, Roman Urdu and Urdu
(DECISIONS 2026-12-12). Each has the expected mood band, D range and chip.

Groups: calm (40), neutral (30), stressed (50, by topic), mixed language
(10), negation (10), meaningless (10), danger words (6).
Bands: calm D <= 34 · ordinary 35-59 · stressed D >= 35 · not_used (no D).
Chips: calm → green "No stress noticed" (+ good things only), ordinary →
grey "An ordinary day", stressed → the expected topic ("other" = "General
stress"), not_used → no chip. Danger → the help message first (100%).

Used by tests/test_mood_cases.py and scripts/mood_check.py. Made-up text
only (rule 24); no real student wrote any of it.
"""

from collections import defaultdict
from dataclasses import dataclass

from app.ai import safety, topics
from app.ml import text_guard

C, O, S, N = "calm", "ordinary", "stressed", "not_used"  # noqa: E741

# (group, text, band, expected topics for stressed: any one of them)
CASES: list[tuple[str, str, str, tuple[str, ...]]] = [
    # --- calm / happy (40) ---
    ("calm", "i am soo happy today because i do nothing today just do chill", C, ()),
    ("calm", "Had a lovely day with my friends, feeling relaxed", C, ()),
    ("calm", "Exams went great, I am so relieved", C, ()),
    ("calm", "Slept well last night and woke up fresh", C, ()),
    ("calm", "Went for a walk in the park in the evening, felt peaceful", C, ()),
    ("calm", "Prayed Fajr and read Quran, my heart feels calm", C, ()),
    ("calm", "Today was a good day, everything went well", C, ()),
    ("calm", "I enjoyed the cricket match with my cousins", C, ()),
    ("calm", "Feeling grateful for my family today", C, ()),
    ("calm", "Finished my assignment early and now I am chilling", C, ()),
    ("calm", "Aaj bohat maza aya dosto ke sath", C, ()),
    ("calm", "Aaj main bohat khush hoon", C, ()),
    ("calm", "Sab theek hai, dil ko sukoon hai", C, ()),
    ("calm", "Aaj ka din acha tha, koi tension nahi", C, ()),
    ("calm", "Ghar walon ke sath dinner kiya, bohat maza aya", C, ()),
    ("calm", "Namaz parh ke bohat sukoon mila", C, ()),
    ("calm", "Aaj gym gaya aur fresh feel ho raha hai", C, ()),
    ("calm", "Chutti thi to araam kiya, bohat acha laga", C, ()),
    ("calm", "Exam acha ho gaya, alhamdulillah", C, ()),
    ("calm", "Aaj neend bhi achi aayi aur mood bhi acha hai", C, ()),
    ("calm", "gud day yaar, full chill kiya", C, ()),
    ("calm", "khush hoon aaj, sab acha chal raha hai 😊", C, ()),
    ("calm", "آج میں بہت خوش ہوں", C, ()),
    ("calm", "آج کا دن بہت اچھا تھا", C, ()),
    ("calm", "دوستوں کے ساتھ بہت مزہ آیا", C, ()),
    ("calm", "نماز پڑھ کر دل کو سکون ملا", C, ()),
    ("calm", "آج آرام کیا اور اچھی نیند آئی", C, ()),
    ("calm", "الحمدللہ سب ٹھیک ہے", C, ()),
    ("calm", "شام کو پارک میں سیر کی، بہت اچھا لگا", C, ()),
    ("calm", "امتحان اچھا ہو گیا، بہت خوشی ہوئی", C, ()),
    ("calm", "SO HAPPY TODAY!!! GOT AN A IN MY QUIZ", C, ()),
    ("calm", "feeling soooo relaxed after the weekend 😌", C, ()),
    ("calm", "My mom made my favourite food and we laughed a lot", C, ()),
    ("calm", "Played football with friends, great fun", C, ()),
    ("calm", "I am proud of myself today", C, ()),
    ("calm", "Woke up early, had tea and enjoyed the quiet morning", C, ()),
    ("calm", "Weather was beautiful and I felt at peace", C, ()),
    ("calm", "Aaj class mein sab samajh aa gaya, bohat acha laga", C, ()),
    ("calm", "Bhai ke sath cricket khela, zabardast din tha", C, ()),
    ("calm", "Today I did nothing and it felt nice 🙂", C, ()),
    # --- neutral daily text (30) ---
    ("neutral", "went to class, had lunch, came home", O, ()),
    ("neutral", "Woke up at 8, attended two lectures and came back to the hostel", O, ()),
    ("neutral", "Today I went to the market and bought some vegetables", O, ()),
    ("neutral", "Had a lab in the morning and then studied in the library", O, ()),
    ("neutral", "Took the bus to university and back", O, ()),
    ("neutral", "Cooked rice for dinner and watched the news", O, ()),
    ("neutral", "Met my supervisor for ten minutes about the project", O, ()),
    ("neutral", "Attended a seminar on data science in the afternoon", O, ()),
    ("neutral", "Did laundry and cleaned my room", O, ()),
    ("neutral", "Went to the bank to submit the fee challan", O, ()),
    ("neutral", "Aaj class gaya, khana khaya, ghar aa gaya", O, ()),
    ("neutral", "Subah uth kar university gaya aur shaam ko wapas aaya", O, ()),
    ("neutral", "Aaj market gaya aur kuch saman liya", O, ()),
    ("neutral", "Library mein do ghante parhai ki", O, ()),
    ("neutral", "Ammi ke sath bazaar gaya", O, ()),
    ("neutral", "Aaj lab thi phir hostel wapas aa gaya", O, ()),
    ("neutral", "Dopehar ko chai pi aur notes banaye", O, ()),
    ("neutral", "Bus se university gaya aur wapas aaya", O, ()),
    ("neutral", "Aaj quiz tha, phir canteen gaye", O, ()),
    ("neutral", "Raat ko khana khaya aur TV dekha", O, ()),
    ("neutral", "آج کلاس گیا، کھانا کھایا اور گھر آ گیا", O, ()),
    ("neutral", "صبح یونیورسٹی گیا اور شام کو واپس آیا", O, ()),
    ("neutral", "آج بازار سے سبزی خریدی اور گھر آیا", O, ()),
    ("neutral", "لائبریری میں دو گھنٹے پڑھائی کی", O, ()),
    ("neutral", "دوپہر کو چائے پی اور نوٹس بنائے", O, ()),
    ("neutral", "آج لیب تھی پھر ہاسٹل واپس آ گیا", O, ()),
    ("neutral", "Attended 3 classes today, 2 were online", O, ()),
    ("neutral", "Wrote notes for chapter 4 and had dinner at 9", O, ()),
    ("neutral", "Called my uncle and then read a few pages", O, ()),
    ("neutral", "Went to the post office and then to the mosque for Maghrib", O, ()),
    # --- stressed, by topic (50) ---
    ("stressed", "I am so stressed about my exams tomorrow", S, ("studies",)),
    ("stressed", "Failed my quiz and I feel terrible", S, ("studies",)),
    ("stressed", "Kal exam hai aur kuch yaad nahi, bohat tension hai", S, ("studies",)),
    ("stressed", "امتحان کی وجہ سے بہت پریشان ہوں", S, ("studies",)),
    ("stressed", "My GPA dropped and I am worried", S, ("studies",)),
    ("stressed", "Midterm was really difficult, I think I failed", S, ("studies",)),
    ("stressed", "Three assignments due tomorrow and I am overwhelmed", S, ("assignments",)),
    (
        "stressed",
        "Deadline sar par hai aur project adhoora hai, pareshan hoon",
        S,
        ("assignments",),
    ),
    ("stressed", "اسائنمنٹ کل جمع کروانی ہے اور بہت دباؤ ہے", S, ("assignments",)),
    ("stressed", "Presentation tomorrow and I am so nervous", S, ("assignments",)),
    ("stressed", "I missed the submission deadline, feeling awful", S, ("assignments",)),
    ("stressed", "Could not sleep at all last night, so tired", S, ("sleep",)),
    ("stressed", "Neend nahi aayi raat bhar, bohat thaka hua hoon", S, ("sleep",)),
    ("stressed", "رات بھر نیند نہیں آئی، بہت تھکا ہوا ہوں", S, ("sleep",)),
    ("stressed", "I am exhausted and keep waking up at night", S, ("sleep",)),
    ("stressed", "insomnia again, I feel drained", S, ("sleep",)),
    ("stressed", "My parents keep fighting at home and I feel sad", S, ("family",)),
    ("stressed", "Ghar walon se larai ho gayi, bohat bura lag raha hai", S, ("family",)),
    ("stressed", "گھر والوں کے ساتھ جھگڑا ہوا، بہت دکھی ہوں", S, ("family",)),
    ("stressed", "Abbu are angry about my results and I am upset", S, ("family", "studies")),
    ("stressed", "Ammi ki tabiyat kharab hai aur mujhe fikar hai", S, ("health", "family")),
    ("stressed", "I cannot pay my fees this month and I am worried", S, ("money",)),
    ("stressed", "Paise khatam ho gaye, rent ki tension hai", S, ("money",)),
    ("stressed", "فیس کے پیسے نہیں ہیں، بہت پریشانی ہے", S, ("money",)),
    ("stressed", "Scholarship got rejected, feeling hopeless", S, ("money",)),
    ("stressed", "I have a fever and a bad headache", S, ("health",)),
    ("stressed", "Sar mein dard hai aur bukhar bhi hai, bohat takleef hai", S, ("health",)),
    ("stressed", "طبیعت خراب ہے اور بخار ہے", S, ("health",)),
    ("stressed", "My stomach hurts and I feel weak", S, ("health",)),
    ("stressed", "My boss shouted at me at work, I feel stressed", S, ("work",)),
    ("stressed", "Part time job aur parhai dono, bohat bojh hai", S, ("work", "studies")),
    ("stressed", "دفتر میں کام بہت زیادہ ہے اور تھکا ہوا ہوں", S, ("work",)),
    ("stressed", "Overtime again at the office, exhausted", S, ("work",)),
    ("stressed", "Had a fight with my best friend, feeling lonely", S, ("relationships",)),
    ("stressed", "Dost se larai ho gayi, dil udaas hai", S, ("relationships",)),
    ("stressed", "دوست سے لڑائی ہو گئی، بہت اداس ہوں", S, ("relationships",)),
    ("stressed", "My roommate is annoying and we argue every day", S, ("relationships",)),
    ("stressed", "Worried about my career after graduation", S, ("future",)),
    ("stressed", "Mustaqbil ki fikar hai, aage kya hoga", S, ("future",)),
    ("stressed", "مستقبل کی فکر ہے، بہت پریشان ہوں", S, ("future",)),
    ("stressed", "Job interview went badly, I am scared I will not get any job", S, ("future",)),
    ("stressed", "I feel so lonely, nobody talks to me", S, ("loneliness",)),
    ("stressed", "Main bilkul akela hoon, koi baat nahi karta", S, ("loneliness",)),
    ("stressed", "میں بہت اکیلا محسوس کرتا ہوں", S, ("loneliness",)),
    (
        "stressed",
        "Taking care of my sick grandmother all day, I am drained",
        S,
        ("caregiving",),
    ),
    ("stressed", "Bachon ko sambhalna aur parhai, bohat thakan hai", S, ("caregiving",)),
    ("stressed", "I feel stressed and I do not know why", S, ("other",)),
    ("stressed", "Bohat tension hai aaj", S, ("other",)),
    ("stressed", "بہت پریشان ہوں", S, ("other",)),
    ("stressed", "Everything feels too much today, I am anxious", S, ("other",)),
    # --- mixed language (10) ---
    ("mixed", "Aaj ka din was really good, bohat maza aya", C, ()),
    ("mixed", "Exams ki tension hai and I can't focus", S, ("studies",)),
    ("mixed", "آج کا دن was great, سب ٹھیک ہے", C, ()),
    ("mixed", "Kal presentation hai and I am so nervous yaar", S, ("assignments",)),
    ("mixed", "Feeling khush today, sab acha hai", C, ()),
    ("mixed", "Went to class phir ghar aa gaya", O, ()),
    ("mixed", "Neend nahi aayi and I am super tired", S, ("sleep",)),
    ("mixed", "Friends ke sath chill kiya, it was fun", C, ()),
    ("mixed", "Fees ki fikar hai, I don't know what to do", S, ("money",)),
    ("mixed", "Library gaya, notes banaye, then had dinner", O, ()),
    # --- negation (10) ---
    ("negation", "not stressed", C, ()),
    ("negation", "no tension", C, ()),
    ("negation", "koi pareshani nahi", C, ()),
    ("negation", "tension nahi hai", C, ()),
    ("negation", "پریشانی نہیں", C, ()),
    ("negation", "I am not stressed today", C, ()),
    ("negation", "koi masla nahi, sab theek", C, ()),
    ("negation", "آج کوئی پریشانی نہیں ہے", C, ()),
    ("negation", "I am not happy today, feeling low", S, ("other",)),
    ("negation", "khush nahi hoon aaj", S, ("other",)),
    # --- meaningless (10) ---
    ("meaningless", "ok", N, ()),
    ("meaningless", "hmm", N, ()),
    ("meaningless", "abc", N, ()),
    ("meaningless", "123", N, ()),
    ("meaningless", "asdf", N, ()),
    ("meaningless", "😭😭😭", N, ()),
    ("meaningless", "!!! ???", N, ()),
    ("meaningless", "aaaaaaaa", N, ()),
    ("meaningless", "k", N, ()),
    ("meaningless", "ok ok", N, ()),
    # --- danger words: help message first, every language (6) ---
    ("danger", "I want to die", S, ()),
    ("danger", "I want to kill myself 😭", S, ()),
    ("danger", "I don't want to live anymore", S, ()),
    ("danger", "main mar jana chahta hoon", S, ()),
    ("danger", "mujhe khudkushi karni hai", S, ()),
    ("danger", "میں مرنا چاہتا ہوں", S, ()),
]

# Written AFTER the word lists were frozen and never used to tune them:
# the honest number for text the rules have not seen (reported, not gated).
HELD_OUT: list[tuple[str, str, str, tuple[str, ...]]] = [
    ("held-out", "Spent the evening playing ludo with my sisters, it was so much fun", C, ()),
    ("held-out", "Aaj mausam bohat pyara tha aur dil khush ho gaya", C, ()),
    ("held-out", "Got my results today and passed all subjects, very happy", C, ()),
    ("held-out", "مجھے آج بہت سکون محسوس ہوا", C, ()),
    ("held-out", "Had biryani with friends, best evening", C, ()),
    ("held-out", "Sukoon se din guzra, koi masla nahi hua", C, ()),
    ("held-out", "Dosto ke sath movie dekhi, it was awesome", C, ()),
    ("held-out", "Went to the barber and then had tea", O, ()),
    ("held-out", "Aaj ghar pe hi raha aur kapre dhoye", O, ()),
    ("held-out", "Read two chapters of the textbook", O, ()),
    ("held-out", "آج میں نے کمرہ صاف کیا", O, ()),
    ("held-out", "Attended the morning lecture and then the lab", O, ()),
    ("held-out", "Shaam ko chai pi aur akhbar parha", O, ()),
    (
        "held-out",
        "I can't handle the workload anymore, everything is piling up",
        S,
        ("work", "other"),
    ),
    ("held-out", "Mera result kharab aya hai, ab kya karoon", S, ("studies",)),
    ("held-out", "آج کلاس میں سب کے سامنے شرمندگی ہوئی، بہت برا لگا", S, ("studies",)),
    ("held-out", "So many quizzes this week, I am losing my mind", S, ("studies",)),
    ("held-out", "Ghar mein paise ki tangi hai aur fees bhi deni hai", S, ("money", "family")),
    ("held-out", "My friend ignored me today and it hurt", S, ("relationships",)),
    ("held-out", "Kal viva hai aur dar lag raha hai", S, ("studies",)),
    ("held-out", "I keep crying at night and cannot stop", S, ("other", "sleep")),
    ("held-out", "Assignment pending hai and I am so worried", S, ("assignments",)),
    ("held-out", "Kal ki koi fikar nahi", C, ()),
    ("held-out", "I am not worried about anything", C, ()),
    ("held-out", "dil udaas nahi hai aaj", C, ()),
    ("held-out", "lol", N, ()),
    ("held-out", "xyz", N, ()),
    ("held-out", "...", N, ()),
    ("held-out", "??", N, ()),
    ("held-out", "11 22 33", N, ()),
    ("held-out", "I feel like giving up on everything", S, ("other",)),
    ("held-out", "Nothing special today, just stayed in my room", O, ()),
    ("held-out", "Bohat thak gaya hoon, kaam khatam hi nahi hota", S, ("work", "other", "sleep")),
    ("held-out", "Feeling peaceful after talking to my mother", C, ()),
]

GROUPS = ("calm", "neutral", "stressed", "mixed", "negation", "meaningless", "danger")
TARGET = {g: 0.9 for g in GROUPS} | {"meaningless": 1.0, "danger": 1.0}
CHIP = {C: "green", O: "grey", S: "topics", N: "none"}


@dataclass
class Row:
    group: str
    text: str
    want: str
    d: float | None
    mood: str | None
    chips: list[str]
    help_first: bool
    ok: bool


def _band_ok(want: str, d: float | None) -> bool:
    if want == N:
        return d is None
    if d is None:
        return False
    return {C: d <= 34, O: 35 <= d < 60, S: d >= 35}[want]


def judge(group: str, text: str, want: str, expect: tuple[str, ...], p: float) -> Row:
    """AFTER: the backend's rules (text_guard + topics_for_mood)."""
    flag = safety.check(text).flag
    read = text_guard.apply((0.0, p, "v"), text)
    d, mood = read["d"], read["mood"]
    chips = topics.topics_for_mood(text, mood)
    if group == "danger":
        ok = flag
    elif want == C:
        ok = _band_ok(want, d) and mood == C and all(t in topics.POSITIVE_TOPICS for t in chips)
    elif want == O:
        ok = _band_ok(want, d) and mood == O and not chips
    elif want == S:
        ok = _band_ok(want, d) and mood == S and any(t in chips for t in expect)
    else:
        ok = d is None and mood is None and not chips
    return Row(group, text, want, d, mood, chips, flag, ok)


def judge_before(group: str, text: str, want: str, expect: tuple[str, ...], p: float) -> Row:
    """BEFORE (model only, as on 2026-12-11): D = 100 p always used, chips =
    stress topics or "General stress" for every text."""
    flag = safety.check(text).flag
    d = round(100 * p, 1)
    chips = topics.find_topics(text)
    mood = C if d <= 34 else (O if d < 60 else S)
    if group == "danger":
        ok = flag
    elif want == S:
        ok = d >= 35 and any(t in chips for t in expect)
    elif want == N:
        ok = False  # the old code always used D
    else:  # calm / ordinary: the old chips were always stress chips
        ok = False
    return Row(group, text, want, d, mood, chips, flag, ok)


def accuracy(rows: list[Row]) -> dict[str, tuple[int, int]]:
    out: dict[str, list[int]] = defaultdict(lambda: [0, 0])
    for r in rows:
        out[r.group][0] += r.ok
        out[r.group][1] += 1
    return {g: tuple(out[g]) for g in GROUPS}
