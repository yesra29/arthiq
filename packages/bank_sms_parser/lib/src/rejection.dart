/// Returns true when [text] looks like something that is not a completed
/// transaction: OTPs, promotions, due reminders, statements, future or failed
/// payments and payment requests.
bool looksLikeNonTransaction(String text) {
  for (final p in _rejectPatterns) {
    if (p.hasMatch(text)) return true;
  }
  return false;
}

RegExp _r(String source) => RegExp(source, caseSensitive: false);

final List<RegExp> _rejectPatterns = [
  // OTP / verification codes
  _r(r'\botp\b'),
  _r(r'one[\s-]?time\s+(?:password|pin|passcode)'),
  _r(r'verification\s+code|security\s+code|\bcvv\b'),
  // Promotions
  _r(r'\boffers?\b'),
  _r(r'pre[\s-]?approved'),
  // Reminders, dues and statements
  _r(r'\b(?:over)?due\b(?!\s+to\b)'),
  _r(r'\breminder\b'),
  _r(r'statement\s+(?:is\s+)?ready'),
  // Not yet happened
  _r(r'\b(?:will|to)\s+be\s+(?:debited|credited|charged|deducted)\b'),
  _r(r'\b(?:collect|payment|money)\s+requests?\b|\brequested\b'),
  // Did not happen
  _r(
    r'\b(?:failed|declined|unsuccessful)\b|not\s+successful|could\s+not\s+be\s+processed',
  ),
];
