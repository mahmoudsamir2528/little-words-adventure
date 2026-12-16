/// Prepares text for text-to-speech.
///
/// Some TTS voices (notably web speechSynthesis voices) read
/// punctuation and symbols aloud by name — a praise string like
/// "برافو عليك!" comes out as "برافو عليك exclamation point", and
/// stacked punctuation repeats it over and over. Mahmoud heard
/// exactly that in Numbers Island, so nothing but speakable
/// characters may reach the speech engine.
///
/// [sanitizeSpeechText] keeps letters (Latin and Arabic, including
/// Arabic vowel marks such as shadda), digits (Western and Eastern
/// Arabic), apostrophes (for English words like "Let's"), and
/// single spaces. Everything else — exclamation/question marks,
/// Arabic punctuation (، ؟ ؛), emoji, stars, operators — becomes a
/// space, runs of spaces collapse, and a symbols-only string
/// becomes empty (callers treat empty as "say nothing").
///
/// Display text is unaffected: screens keep their cheerful "!"
/// on screen; only the spoken form is cleaned.
String sanitizeSpeechText(String text) {
  final StringBuffer out = StringBuffer();
  bool lastWasSpace = true; // Also trims leading separators.
  for (final int rune in text.runes) {
    if (_isSpeakableRune(rune)) {
      out.writeCharCode(rune);
      lastWasSpace = false;
    } else if (!lastWasSpace) {
      out.write(' ');
      lastWasSpace = true;
    }
  }
  return out.toString().trim();
}

/// Whether [rune] may be sent to the speech engine as-is.
bool _isSpeakableRune(int rune) {
  // Apostrophes keep English contractions intact ("Let's").
  if (rune == 0x27 || rune == 0x2019) return true;
  // Western digits and Latin letters.
  if (rune >= 0x30 && rune <= 0x39) return true;
  if (rune >= 0x41 && rune <= 0x5A) return true;
  if (rune >= 0x61 && rune <= 0x7A) return true;
  // Latin-1 letters (excluding × and ÷).
  if (rune >= 0xC0 && rune <= 0xFF && rune != 0xD7 && rune != 0xF7) {
    return true;
  }
  // Arabic letters (ء–ي).
  if (rune >= 0x0621 && rune <= 0x064A) return true;
  // Arabic vowel marks: tanwin, harakat, shadda, sukun.
  if (rune >= 0x064B && rune <= 0x0652) return true;
  // Tatweel and superscript alef.
  if (rune == 0x0640 || rune == 0x0670) return true;
  // Eastern Arabic digits (٠–٩).
  if (rune >= 0x0660 && rune <= 0x0669) return true;
  // Further Arabic letters (dotless forms and additions). The
  // Arabic punctuation block (، U+060C, ؛ U+061B, ؟ U+061F,
  // ٪ U+066A, ٫ U+066B, ٬ U+066C, ٭ U+066D) is deliberately
  // outside every range above and below.
  if (rune >= 0x066E && rune <= 0x06D3) return true;
  // Extended Arabic-Indic digits (۰–۹).
  if (rune >= 0x06F0 && rune <= 0x06F9) return true;
  if (rune >= 0x06FA && rune <= 0x06FC) return true;
  if (rune == 0x06FF) return true;
  return false;
}
