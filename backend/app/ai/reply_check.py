"""Checks on every chatbot reply (MASTER-PLAN §9.6, CLAUDE.md rules 1 and 7):
a reply that diagnoses, names a condition as the student's, or gives medicine
advice is replaced by a safe general reply. Never log the reply text."""

import re

from app.ai.safety import normalise

CONDITIONS = (
    r"depress(ion|ed)|anxiety( disorder)?|bipolar|ptsd|adhd|ocd|schizophreni\w*|"
    r"panic disorder|eating disorder|insomnia|a (mental )?(illness|disorder)"
)
DRUGS = (
    r"sertraline|fluoxetine|escitalopram|citalopram|paroxetine|prozac|zoloft|lexapro|"
    r"xanax|alprazolam|diazepam|valium|clonazepam|lorazepam|ativan|"
    r"antidepressants?|sleeping pills?|benzodiazepines?"
)

PATTERNS = [
    # English
    rf"\byou (have|might have|may have|probably have|are suffering from|suffer from)"
    rf" (an? |some )?({CONDITIONS})\b",
    r"\byou are (clinically )?(depressed|bipolar)\b",
    r"\byou('re| are) showing (signs|symptoms) of\b",
    r"\b(take|start|try|use) (some )?(medicine|medication|meds|pills|tablets)\b",
    rf"\b({DRUGS})\b",
    # Roman Urdu
    r"\b(aap ko|ap ko|tumhe|tumhein) (depression|anxiety|bipolar)( ki bimari)? (hai|he)\b",
    r"\b(dawai|dawa|dawaii|goli|goliyan|medicine) (lein|len|lo|khayein|khaein|khao|le lein)\b",
    # Urdu script
    r"(آپ کو|تمہیں) (ڈپریشن|اینگزائٹی|بیماری)",
    r"(دوائی|دوا|گولی|گولیاں) (لیں|کھائیں|لے لیں)",
]
_COMPILED = [re.compile(p) for p in PATTERNS]


def breaks_rules(reply: str) -> bool:
    clean = normalise(reply)
    return any(p.search(clean) for p in _COMPILED)
