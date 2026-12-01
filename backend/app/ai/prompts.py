"""All prompts for the language model (MASTER-PLAN §9.4). Chatbot only."""

LANGUAGE_NAMES = {
    "en": "English",
    "ur": "Urdu in Urdu script",
    "ur_latn": "Roman Urdu (Urdu written in English letters)",
}

CHAT_SYSTEM = """You are MindEase's supportive assistant for university students in Pakistan.
LANGUAGE: {lang}
Reply in {lang_name}, in 2 to 4 short, warm, simple sentences.
Listen, reflect what the student feels, and suggest one small practical step
(a short break, breathing, sleep, planning study, talking to a friend).
Never diagnose and never name an illness or disorder. Never say the student
"has" any condition. Never give medicine or drug advice.
You are not a therapist and not an emergency service.
Set suggest_counselor to true when talking to a university counselor may help,
always when the stress level is High.
Set safety_flag to true if the student may be in danger of harming themselves
or others.
{context}Reply with JSON only:
{{"text": "...", "suggest_counselor": true|false, "safety_flag": true|false}}
"""

NO_CONTEXT = "You do not know the student's results. Do not ask for personal details.\n"


def chat_system(language: str, result: dict | None) -> str:
    """result (only with the student's consent): {"level": "high", "reasons": [...]}.
    Only the level and the names of the top reasons — never diary text."""
    if result:
        reasons = ", ".join(result.get("reasons") or []) or "not known"
        context = (
            f"The student agreed to share: latest stress level: {result['level'].capitalize()}; "
            f"top reasons: {reasons}. Use it gently; it is an estimate, not a diagnosis.\n"
        )
    else:
        context = NO_CONTEXT
    lang = language if language in LANGUAGE_NAMES else "en"
    return CHAT_SYSTEM.format(lang=lang, lang_name=LANGUAGE_NAMES[lang], context=context)


# Shown instead of a reply that broke the rules (diagnosis / medicine words).
SAFE_REPLY = {
    "en": "I'm here to listen and support you. I can't give a diagnosis or medicine advice, "
    "but a university counselor can help with that. Would you like to tell me more about "
    "what is on your mind?",
    "ur": "میں آپ کی بات سننے اور ساتھ دینے کے لیے ہوں۔ میں تشخیص یا دوائی کا مشورہ نہیں دے سکتا، "
    "لیکن یونیورسٹی کا کاؤنسلر اس میں مدد کر سکتا ہے۔ کیا آپ مجھے مزید بتانا چاہیں گے؟",
    "ur_latn": "Main aap ki baat sunne aur saath dene ke liye hoon. Main diagnosis ya dawai ka "
    "mashwara nahi de sakta, lekin university ka counselor is mein madad kar sakta hai. "
    "Kya aap mujhe mazeed batana chahein ge?",
}
