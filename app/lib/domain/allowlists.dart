/// A parsed DLT SMS header such as `AX-HDFCBK-S`.
class SenderHeader {
  const SenderHeader(this.region, this.header, this.suffix);
  final String region;
  final String header;
  final String suffix;

  static final RegExp _pattern = RegExp(
    r'^([A-Z0-9]{2})-([A-Z0-9]{3,9})-([A-Z])$',
  );

  /// Returns null for anything that is not a DLT header (for example personal
  /// phone numbers).
  static SenderHeader? tryParse(String raw) {
    final m = _pattern.firstMatch(raw.trim().toUpperCase());
    if (m == null) return null;
    return SenderHeader(m.group(1)!, m.group(2)!, m.group(3)!);
  }

  /// Only service (`S`) and transactional (`T`) headers are acceptable.
  bool get isTransactional => suffix == 'S' || suffix == 'T';
}

/// User-editable allowlist of bank/UPI sender HEADERs (without region/suffix).
class BankSenderAllowlist {
  BankSenderAllowlist(Iterable<String> headers)
    : headers = Set.unmodifiable(headers.map((h) => h.trim().toUpperCase()));

  /// Seeded with major banks and UPI apps.
  ///
  /// UNVERIFIED: header names are best-effort and must be checked against real
  /// messages on a device.
  factory BankSenderAllowlist.seeded() => BankSenderAllowlist([
    'HDFCBK', 'HDFCBN', //
    'SBIINB', 'SBIUPI', 'SBICRD', 'SBIPSG', //
    'ICICIB', 'ICICIT', //
    'AXISBK', //
    'KOTAKB', //
    'PNBSMS', 'BOIIND', 'CANBNK', 'UNIONB', 'IDFCFB', 'INDBNK', 'YESBNK',
    'PAYTMB', //
  ]);

  final Set<String> headers;

  bool contains(String header) => headers.contains(header.trim().toUpperCase());
  BankSenderAllowlist withAdded(String header) =>
      BankSenderAllowlist({...headers, header});
  BankSenderAllowlist withRemoved(String header) => BankSenderAllowlist(
    headers.where((h) => h != header.trim().toUpperCase()),
  );
}

/// Maps SMS headers to canonical bank keys (used for account tie-breaks).
class BankDirectory {
  BankDirectory(Map<String, String> headerToBank)
    : _map = {
        for (final e in headerToBank.entries) e.key.toUpperCase(): e.value,
      };

  /// UNVERIFIED seed, like [BankSenderAllowlist.seeded].
  factory BankDirectory.defaults() => BankDirectory({
    'HDFCBK': 'HDFC',
    'HDFCBN': 'HDFC',
    'SBIINB': 'SBI',
    'SBIUPI': 'SBI',
    'SBICRD': 'SBI',
    'SBIPSG': 'SBI',
    'ICICIB': 'ICICI',
    'ICICIT': 'ICICI',
    'AXISBK': 'AXIS',
    'KOTAKB': 'KOTAK',
    'PNBSMS': 'PNB',
    'BOIIND': 'BOI',
    'CANBNK': 'CANARA',
    'UNIONB': 'UNION',
    'IDFCFB': 'IDFC',
    'INDBNK': 'INDIAN',
    'YESBNK': 'YES',
  });

  final Map<String, String> _map;

  /// [sender] is a full header like `AX-HDFCBK-S`; returns null when unknown.
  String? bankForSender(String? sender) {
    if (sender == null) return null;
    final h = SenderHeader.tryParse(sender);
    return h == null ? null : _map[h.header];
  }
}

enum NotificationAppKind { payment, bank, sms }

class NotificationApp {
  const NotificationApp({
    required this.packageName,
    required this.label,
    required this.kind,
    this.enabled = true,
  });
  final String packageName;
  final String label;
  final NotificationAppKind kind;
  final bool enabled;

  NotificationApp copyWith({bool? enabled}) => NotificationApp(
    packageName: packageName,
    label: label,
    kind: kind,
    enabled: enabled ?? this.enabled,
  );
}

/// User-configurable allowlist of notification-source apps (CLAUDE.md 1.5).
class NotificationAppAllowlist {
  NotificationAppAllowlist(Iterable<NotificationApp> apps)
    : apps = List.unmodifiable(apps);

  /// UNVERIFIED seed except where CLAUDE.md names the package; confirm every
  /// package name on a device before release.
  factory NotificationAppAllowlist.seeded() => NotificationAppAllowlist(const [
    NotificationApp(
      packageName: 'com.google.android.apps.nbu.paisa.user',
      label: 'Google Pay',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'com.phonepe.app',
      label: 'PhonePe',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'net.one97.paytm',
      label: 'Paytm',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'in.org.npci.upiapp',
      label: 'BHIM',
      kind: NotificationAppKind.payment,
    ),
    NotificationApp(
      packageName: 'com.dreamplug.androidapp',
      label: 'CRED',
      kind: NotificationAppKind.payment,
    ),
    // Bank apps. UNVERIFIED package names: confirm on a device.
    NotificationApp(
      packageName: 'com.snapwork.hdfc',
      label: 'HDFC Bank',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.sbi.lotusintouch',
      label: 'SBI YONO',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.csam.icici.bank.imobile',
      label: 'ICICI iMobile',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.axis.mobile',
      label: 'Axis Mobile',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.msf.kbank.mobile',
      label: 'Kotak',
      kind: NotificationAppKind.bank,
    ),
    NotificationApp(
      packageName: 'com.google.android.apps.messaging',
      label: 'Google Messages',
      kind: NotificationAppKind.sms,
    ),
    NotificationApp(
      packageName: 'com.samsung.android.messaging',
      label: 'Samsung Messages',
      kind: NotificationAppKind.sms,
    ),
  ]);

  final List<NotificationApp> apps;

  NotificationApp? find(String packageName) {
    for (final a in apps) {
      if (a.packageName == packageName) return a;
    }
    return null;
  }

  /// True only when the package is on the list AND enabled.
  bool isAllowed(String packageName) => find(packageName)?.enabled ?? false;

  NotificationAppAllowlist withEnabled(String packageName, bool enabled) =>
      NotificationAppAllowlist(
        apps.map(
          (a) =>
              a.packageName == packageName ? a.copyWith(enabled: enabled) : a,
        ),
      );

  NotificationAppAllowlist withAdded(NotificationApp app) =>
      NotificationAppAllowlist([
        ...apps.where((a) => a.packageName != app.packageName),
        app,
      ]);
}
