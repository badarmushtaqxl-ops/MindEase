"""Which language and script a chat message is written in (M7): the chatbot
replies in the same one. Plain Python, no AI.

  ur      — mostly Urdu letters
  ur_latn — Roman Urdu: Latin letters with Urdu words (after the normaliser,
            so "nhi" counts as "nahi"); English mixed with Roman Urdu → Roman Urdu
  en      — Latin letters with English words
  fallback (the app's language) — when the text gives no signal ("ok", "👍")
"""

import re

from app.ai.normalise import normalise_text

_URDU_LETTER = re.compile(r"[؀-ۿ]")
_LATIN_LETTER = re.compile(r"[a-z]")
_WORD = re.compile(r"[a-z']+")

# Roman Urdu words that are NOT English words (so "is", "to", "me", "main",
# "hi", "us", "par", "so" are left out on purpose).
ROMAN = frozenset(
    """
    hai hain nahi nahin mein ka ki ke ko se aur kya kyun kyunke mujhe mera meri mere
    tha thi thay raha rahi rahe hoon hun bohot kal aaj yaar kaise kaisa kaisi kar karna
    karun karo karein chahta chahti chahiye aap ap tum theek acha achha bhi sab kuch ho
    gaya gayi gaye wala wali wale pata abhi phir lekin magar agar toh hum humein apna
    apni koi kaun kab kahan yeh woh wo jab tab bata batao batayein samajh nahi parhai
    imtihan neend ghar dost paise tension kaam zyada kam sakta sakti sakte lagta lagti
    hota hoti diya liya karta karti batain shukriya meherbani assalam salam
    """.split()
)
ENGLISH = frozenset(
    """
    the is are am i you my and to of in it what how can do does have has was were with
    for this that not me about please help feel feeling want need should could would
    will your there they we an a be been on at or but if why when which who tell explain
    """.split()
)

LANGUAGES = ("en", "ur", "ur_latn")


def detect(text: str, fallback: str = "en") -> str:
    """The language code of THIS message (one of LANGUAGES)."""
    fallback = fallback if fallback in LANGUAGES else "en"
    urdu = len(_URDU_LETTER.findall(text))
    latin = len(_LATIN_LETTER.findall(text.lower()))
    if urdu and urdu >= latin:
        return "ur"
    words = _WORD.findall(normalise_text(text))
    roman = sum(w in ROMAN for w in words)
    english = sum(w in ENGLISH for w in words)
    if roman >= 2 or (roman and roman >= english):
        return "ur_latn"
    if english:
        return "en"
    if latin:  # Latin letters but no clear word: keep the app's language, in Latin script
        return "ur_latn" if fallback == "ur" else fallback
    return fallback
