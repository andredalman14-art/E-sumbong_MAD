import 'nearby_complaints.dart';
import '../../widgets/location_picker.dart';

import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_strings.dart';
import '../../core/routes/app_routes.dart';
import '../../services/auth_service.dart';
import '../../services/residency_verification_service.dart';
import '../../core/utils/validators.dart';
import '../../services/complaint_service.dart';
import '../../services/complaint_category.dart';
import '../../services/app_language.dart';
import '../../services/guided_assistant_ai.dart';
import '../../services/translation_service.dart';

part 'my_complaints.dart';
part 'submit_complaint.dart';
part 'complaint_reports.dart';
part 'report_preview.dart';
part 'complaint_details.dart';
part 'complaint_evidence.dart';
part 'notifications.dart';
part 'verify_account.dart';
part 'verify_status.dart';
part 'verify_review.dart';
part 'profile.dart';

const _green = Color(0xFF6D28D9);
const _ink = Color(0xFF1A1D1F);
const _muted = Color(0xFF7A828A);
const _mint = Color(0xFFF3E8FF);
const _background = Color(0xFFF8F9FA);
const _navIcons = ['21597', 'a4683', '2c1cd', '22b83', '69fad'];

String _tr(String key) => AppLanguageController.instance.text(key);

List<String> _localizedTabs() => [
  _tr('home'),
  _tr('complaints'),
  _tr('verifyAccount'),
  _tr('notifications'),
  _tr('profile'),
];

String _statusLabel(_Status status) => switch (status) {
  _Status.review => _tr('underReview'),
  _Status.verify => _tr('forVerification'),
  _Status.resolved => _tr('resolved'),
};

Future<String?> _speechLocaleForAppLanguage(stt.SpeechToText speech) async {
  await AppLanguageController.instance.load();
  final installed = await speech.locales();
  final prefixes = switch (AppLanguageController.instance.current) {
    AppLanguage.english => ['en'],
    AppLanguage.tagalog => ['fil', 'tl'],
    AppLanguage.cebuano => ['ceb'],
  };
  for (final prefix in prefixes) {
    for (final locale in installed) {
      if (locale.localeId.toLowerCase().startsWith(prefix)) {
        return locale.localeId;
      }
    }
  }
  return null;
}

void _showSpeechFallbackNotice(
  BuildContext context,
  String? localeId,
  bool alreadyShown,
  VoidCallback markShown,
) {
  if (localeId != null || alreadyShown) return;
  markShown();
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(_tr('speechLanguageFallback'))));
}

Widget _icon(String asset, double size, Color color) => SvgPicture.asset(
  'assets/icons/$asset.svg',
  width: size,
  height: size,
  excludeFromSemantics: true,
  colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
);

Text _label(
  String value,
  double size, {
  Color color = _ink,
  bool bold = false,
}) => Text(
  value,
  style: TextStyle(
    fontSize: size,
    color: color,
    fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
  ),
);

enum _Status {
  review('Under Review', Color(0xFFFDECE4), Color(0xFFC2592B)),
  verify('For Verification', Color(0xFFFEF5E1), Color(0xFFB47B17)),
  resolved('Resolved', Color(0xFFF3E8FF), Color(0xFF7C3AED));

  const _Status(this.label, this.fill, this.ink);
  final String label;
  final Color fill, ink;
}

class _Ticket {
  const _Ticket(
    this.id,
    this.category,
    this.date,
    this.status, [
    this.description = '',
    this.evidence = const [],
    this.answers = const {},
    this.location,
    this.events = const [],
  ]);
  final String id, category, description;
  final List<_Evidence> evidence;
  final Map<String, String> answers;
  final IncidentLocation? location;
  final List<_NoticeEvent> events;
  final DateTime date;
  final _Status status;
  // All category fields use a label; legacy description-bearing data stays intact.
  String get displayCategory =>
      ComplaintCategoryClassifier.resolve(category, description: description);
  String get month => const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ][date.month - 1];
  String get displayDate =>
      '$month ${date.day.toString().padLeft(2, '0')}, ${date.year}';
}

class Dashboard extends StatefulWidget {
  const Dashboard({
    super.key,
    this.complaintService,
    this.verificationService,
    this.pickVerificationImage,
  });
  final ResidencyVerificationService? verificationService;
  final Future<XFile?> Function(ImageSource)? pickVerificationImage;
  final ComplaintService? complaintService;
  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final List<_Ticket> tickets = [];
  String? _ownerId = ResidentSession.instance.userId;
  int tab = 0;
  String filter = 'Total', query = '';
  int unreadCount = 0;
  bool tracking = false;
  bool loadingComplaints = true;
  StreamSubscription<List<Map<String, dynamic>>>? _complaintSubscription;
  StreamSubscription<String?>? _verificationSubscription;
  String? _verificationStatus;
  late final ComplaintService _complaintService =
      widget.complaintService ?? ComplaintService();

  @override
  void initState() {
    super.initState();
    AppLanguageController.instance.load();
    ResidentSession.instance.addListener(_sessionChanged);
    _loadComplaints();
    _watchVerificationStatus();
  }

  @override
  void dispose() {
    ResidentSession.instance.removeListener(_sessionChanged);
    _complaintSubscription?.cancel();
    _verificationSubscription?.cancel();
    super.dispose();
  }

  void _sessionChanged() {
    if (_ownerId == ResidentSession.instance.userId) {
      if (mounted) setState(() {});
      return;
    }
    setState(() {
      _ownerId = ResidentSession.instance.userId;
      tickets.clear();
      unreadCount = 0;
      _verificationStatus = null;
      tab = 0;
      query = '';
      filter = 'Total';
    });
    _complaintSubscription?.cancel();
    _complaintSubscription = null;
    _verificationSubscription?.cancel();
    _verificationSubscription = null;
    AppLanguageController.instance.load();
    if (_ownerId != null) {
      _loadComplaints();
      _watchVerificationStatus();
    }
  }

  void _watchVerificationStatus() {
    final ownerId = _ownerId;
    if (ownerId == null) return;
    _verificationSubscription?.cancel();
    _verificationSubscription =
        (widget.verificationService ?? ResidencyVerificationService())
            .watchStatus(ownerId)
            .listen(
              (status) {
                if (!mounted || ownerId != _ownerId) return;
                setState(() => _verificationStatus = status);
                _refreshUnreadCount();
              },
              onError: (_) {
                if (mounted && ownerId == _ownerId) {
                  setState(() => _verificationStatus = null);
                }
              },
            );
  }

  Future<void> _refreshUnreadCount() async {
    final uid = _ownerId;
    if (uid == null) return;
    final preferences = await SharedPreferences.getInstance();
    if (!mounted || uid != _ownerId) return;
    final read =
        (preferences.getStringList(ResidentSession.readNotificationsKey(uid)) ??
                const <String>[])
            .toSet();
    final settings = preferences.getStringList(
      ResidentSession.notificationSettingsKey(uid),
    );
    final ids = <String>{
      if (settings == null || settings.length != 4 || settings[0] == '1')
        for (final ticket in tickets) ...{
          'complaint-${ticket.id}-${ticket.status.name}',
          for (final event in ticket.events) '${ticket.id}-${event.id}',
        },
      if (_verificationStatus != null &&
          (settings == null || settings.length != 4 || settings[1] == '1'))
        'verification-$_verificationStatus',
    };
    setState(() => unreadCount = ids.difference(read).length);
  }

  Future<void> _signOut() async {
    await const ResidentAuthService().signOut();
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (_) => false);
  }

  Future<void> _loadComplaints() async {
    final ownerId = _ownerId;
    await _complaintSubscription?.cancel();
    _complaintSubscription = _complaintService.watchComplaints().listen(
      (records) {
        if (!mounted || ownerId != _ownerId) return;
        setState(() {
          tickets
            ..clear()
            ..addAll(records.map(_ticketFromFirestore));
          _refreshUnreadCount();
          loadingComplaints = false;
        });
      },
      onError: (_) {
        if (mounted && ownerId == _ownerId) {
          setState(() => loadingComplaints = false);
        }
      },
    );
    try {
      final records = await _complaintService.loadComplaints();
      final loaded = records.map(_ticketFromFirestore).toList();
      if (!mounted || ownerId != _ownerId) return;
      setState(() {
        final existingIds = tickets.map((ticket) => ticket.id).toSet();
        tickets.insertAll(
          0,
          loaded.where((ticket) => !existingIds.contains(ticket.id)),
        );
        loadingComplaints = false;
      });
    } catch (_) {
      if (mounted && ownerId == _ownerId) {
        setState(() => loadingComplaints = false);
      }
    }
  }

  _Ticket _ticketFromFirestore(Map<String, dynamic> data) {
    final incident = (data['incident'] as Map?)?.cast<String, dynamic>() ?? {};
    final evidence = ((data['evidence'] as List?) ?? const [])
        .whereType<Map>()
        .map(
          (item) => _Evidence(
            path: item['path']?.toString() ?? '',
            type: _EvidenceType.values.firstWhere(
              (type) => type.name == item['type'],
              orElse: () => _EvidenceType.image,
            ),
            caption: item['caption']?.toString() ?? '',
          ),
        )
        .toList();
    final coordinates =
        incident['latitude'] is num && incident['longitude'] is num
        ? IncidentLocation(
            address: incident['location']?.toString() ?? '',
            latitude: (incident['latitude'] as num).toDouble(),
            longitude: (incident['longitude'] as num).toDouble(),
          )
        : null;
    final timestamp = data['submittedAt'];
    final date = timestamp is Timestamp ? timestamp.toDate() : DateTime.now();
    final personnel = (data['personnel'] as Map?)?.cast<String, dynamic>() ?? {};
    final events = <_NoticeEvent>[];
    for (final value in [
      ...(personnel['messages'] as List? ?? const []),
      ...(data['staffMessages'] as List? ?? const []),
    ]) {
      if (value is! Map || value['role'] == 'resident') continue;
      final id = value['id']?.toString();
      final text = value['text']?.toString().trim() ?? '';
      if (id == null || id.isEmpty || text.isEmpty) continue;
      events.add(_NoticeEvent(
        'message-$id',
        'New message from barangay staff',
        text,
        value['date']?.toString() ?? '',
      ));
    }
    for (final value in personnel['tasks'] as List? ?? const []) {
      if (value is! Map ||
          '${value['status']}'.toLowerCase() == 'completed') {
        continue;
      }
      final id = value['id']?.toString();
      final title = value['title']?.toString().trim() ?? '';
      if (id == null || id.isEmpty || title.isEmpty) continue;
      events.add(_NoticeEvent(
        'task-$id',
        'New next step',
        title,
        value['date']?.toString() ?? '',
      ));
    }
    for (final value in [
      ...(data['residentRequests'] as List? ?? const []),
      ...(personnel['requests'] as List? ?? const []),
    ]) {
      if (value is! Map || '${value['status']}'.toLowerCase() == 'pending') {
        continue;
      }
      final id = value['id']?.toString();
      final type = value['type']?.toString().trim() ?? 'Request';
      final status = value['status']?.toString().trim() ?? '';
      if (id == null || id.isEmpty || status.isEmpty) continue;
      events.add(_NoticeEvent(
        'request-$id-$status',
        'Request decision',
        '$type: $status',
        value['date']?.toString() ?? '',
      ));
    }
    return _Ticket(
      data['id']?.toString() ?? data['referenceNumber']?.toString() ?? '',
      data['category']?.toString() ?? 'Other',
      date,
      _statusFromString(data['status']?.toString()),
      data['description']?.toString() ?? '',
      evidence,
      ((data['answers'] as Map?) ?? const {}).map(
        (key, value) => MapEntry(key.toString(), value.toString()),
      ),
      coordinates,
      events,
    );
  }

  _Status _statusFromString(String? value) => _Status.values.firstWhere(
    (status) => status.name == value || status.label == value,
    orElse: () => _Status.review,
  );

  void select(int index, {String status = 'Total', bool search = false}) =>
      setState(() {
        tab = index;
        filter = status;
        query = '';
        tracking = search;
      });

  bool matches(_Ticket t, String status) =>
      status == 'Total' ||
      (status == 'Resolved') == (t.status == _Status.resolved);

  void sheet(String title, Widget content) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          0,
          24,
          24 + MediaQuery.viewInsetsOf(ctx).bottom,
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                _label(title, 21, bold: true),
                const SizedBox(height: 16),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }

  void details(_Ticket t) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => _ComplaintDetails(
        ticket: t,
        onNavigate: (index) {
          Navigator.popUntil(context, (route) => route.isFirst);
          select(index);
        },
      ),
    ),
  );

  void reports() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ComplaintReports(tickets: List.unmodifiable(tickets)),
      ),
    );
  }

  Future<void> submitComplaint() async {
    final ownerId = _ownerId;
    final draft = await Navigator.push<_ComplaintDraft>(
      context,
      MaterialPageRoute(builder: (_) => const _SubmitComplaint()),
    );
    if (!mounted || draft == null || ownerId == null || ownerId != _ownerId) {
      return;
    }
    final ticket = _Ticket(
      draft.referenceNumber,
      draft.category,
      draft.submittedAt,
      _Status.review,
      draft.description,
      draft.evidence,
      draft.answers,
      draft.location,
    );
    try {
      final cloudEvidence = await _complaintService.uploadEvidence(
        ticket.id,
        draft.evidence
            .map(
              (item) => {
                'path': item.path,
                'type': item.type.name,
                'caption': item.caption,
              },
            )
            .toList(),
      );
      await _complaintService
          .saveComplaint(
            id: ticket.id,
            category: ticket.category,
            description: ticket.description,
            residentName: draft.residentName,
            contactNumber: draft.contactNumber,
            address: draft.address,
            purok: draft.purok,
            incidentDate: draft.incidentDate,
            incidentTime: draft.incidentTime,
            incidentLocation: draft.incidentLocation,
            status: ticket.status.label,
            submittedAt: ticket.date,
            answers: draft.answers,
            evidence: cloudEvidence,
            location: draft.location == null
                ? null
                : {
                    'latitude': draft.location!.latitude,
                    'longitude': draft.location!.longitude,
                  },
          )
          .timeout(const Duration(seconds: 20));
      try {
        await _deleteComplaintDraft(ownerId);
      } catch (error) {
        debugPrint('Submitted complaint draft cleanup failed: $error');
      }
    } catch (error) {
      debugPrint('Firestore complaint sync failed: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Submission is still waiting for Firebase. Your draft and reference number are saved on this device. Reopen Submit Complaint when connected to retry safely.',
            ),
          ),
        );
      }
      return;
    }
    if (!mounted || ownerId != _ownerId) return;
    setState(() {
      tickets.insert(0, ticket);
      unreadCount += 1;
    });
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ComplaintSubmitted(
          ticket: ticket,
          onTrack: () => setState(() => tab = 1),
          onHome: () => setState(() => tab = 0),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: AppLanguageController.instance,
    builder: (context, _) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: tab == 0 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tab == 1 ? const Color(0xFFF7F9F8) : _background,
        body: tab == 0
            ? home()
            : tab == 1
            ? complaints()
            : tab == 2
            ? verifyAccount()
            : tab == 3
            ? notifications()
            : tab == 4
            ? profile()
            : SafeArea(
                child: ListView(
                  key: ValueKey(tab),
                  padding: const EdgeInsets.all(18),
                  children: [
                    _label(_localizedTabs()[tab], 24, bold: true),
                    const SizedBox(height: 18),
                    ...tabContent(),
                  ],
                ),
              ),
        bottomNavigationBar: tab == 2
            ? null
            : _Navigation(selected: tab, onSelect: select),
      ),
    ),
  );

  Widget notifications() => _Notifications(
    tickets: tickets,
    onDetails: details,
    verificationStatus: _verificationStatus,
    onUnreadChanged: (value) => setState(() => unreadCount = value),
    onVerification: () => setState(() => tab = 2),
  );

  Widget verifyAccount() => _VerifyAccount(
    onBack: () => setState(() => tab = 0),
    service: widget.verificationService ?? ResidencyVerificationService(),
    pickImage: widget.pickVerificationImage,
  );

  Widget profile() => _LiveProfile(
    key: ValueKey(_ownerId),
    ownerId: _ownerId,
    service: widget.verificationService ?? ResidencyVerificationService(),
    builder: (status) => _Profile(
      verificationStatus: status,
      account: ResidentSession.instance.account,
      onReports: reports,
      onAccountChanged: () => setState(() {}),
      onSignOut: _signOut,
    ),
  );

  Widget complaints() {
    final results = tickets.where(
      (t) =>
          matches(t, filter) &&
          '${t.id} ${t.displayCategory}'.toLowerCase().contains(
            query.toLowerCase().trim(),
          ),
    );
    return Column(
      children: [
        _ComplaintsHeader(onAdd: submitComplaint),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _ComplaintFilters(
            selected: filter,
            onSelect: (s) => setState(() => filter = s),
          ),
        ),
        Expanded(
          child: ListView(
            key: ValueKey(filter),
            padding: const EdgeInsets.all(20),
            children: [
              TextField(
                onChanged: (s) => setState(() => query = s),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: _tr('searchComplaints'),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: Color(0xFFE1E7E3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: Color(0xFFE1E7E3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: _green),
                  ),
                ),
              ),
              if (results.isEmpty) Text(_tr('noMatchingComplaints')),
              for (final t in results)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _ComplaintCard(ticket: t, onDetails: () => details(t)),
                ),
              OutlinedButton.icon(
                onPressed: reports,
                icon: _icon('complaints_report', 18, _green),
                label: _label(
                  _tr('viewReports'),
                  13,
                  color: _green,
                  bold: true,
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFE9D5FF)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> tabContent() {
    if (tab == 3) {
      return [
        for (final t in tickets)
          ListTile(
            leading: const Icon(Icons.notifications_outlined, color: _green),
            title: Text('${t.displayCategory}: ${_statusLabel(t.status)}'),
            subtitle: Text(t.id),
            onTap: () => details(t),
          ),
      ];
    }
    if (tab == 2) {
      return [
        const ListTile(
          leading: Icon(Icons.badge_outlined, color: _green),
          title: Text('Account not verified'),
          subtitle: Text(
            'Submit your ID in Verify Account for barangay review.',
          ),
        ),
      ];
    }
    return [
      const ListTile(
        leading: Icon(Icons.person_outline, color: _green),
        title: Text('User'),
        subtitle: Text('Barangay resident'),
      ),
      ListTile(
        leading: const Icon(Icons.logout),
        title: const Text('Sign out'),
        onTap: _signOut,
      ),
    ];
  }

  Widget home() {
    final top = MediaQuery.paddingOf(context).top;
    final heroHeight = 230.0 + top;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        Stack(
          children: [
            Container(
              height: heroHeight,
              clipBehavior: Clip.antiAlias,
              decoration: const BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: top + 36,
                    left: 0,
                    right: 0,
                    child: Image.asset(
                      'assets/images/barangay_seal.png',
                      height: 264,
                      opacity: const AlwaysStoppedAnimation(.14),
                      excludeFromSemantics: true,
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, top + 14, 16, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Image.asset(
                                'assets/images/e_sumbong_logo.png',
                                width: 32,
                                height: 32,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: AppStrings.appName,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                letterSpacing: -.7,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Notifications',
                              onPressed: () => select(3),
                              icon: Container(
                                width: 36,
                                height: 36,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF8B5CF6),
                                  shape: BoxShape.circle,
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    _icon('64f7b', 18, Colors.white),
                                    if (unreadCount > 0)
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: Badge.count(
                                          count: unreadCount,
                                          backgroundColor: Colors.red,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 36),
                        _label(
                          'Hello, ${ResidentSession.instance.account.firstName.isEmpty ? 'User' : ResidentSession.instance.account.firstName}!',
                          23,
                          color: Colors.white,
                          bold: true,
                        ),
                        const SizedBox(height: 5),
                        _label(
                          _tr('howHelp'),
                          11,
                          color: const Color(0xFFEDE9FE),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, heroHeight - 32, 16, 0),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: action(
                        _tr('submitComplaint'),
                        _tr('reportConcern'),
                        '7901f',
                        true,
                        submitComplaint,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: action(
                        _tr('trackComplaint'),
                        _tr('checkProgress'),
                        '84557',
                        false,
                        () => select(1, search: true),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _label(_tr('myComplaints'), 16, bold: true)),
                  TextButton(
                    onPressed: () => select(1),
                    child: _label(
                      _tr('viewAll'),
                      11,
                      color: _green,
                      bold: true,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  for (final s in ['Total', 'Active', 'Resolved']) ...[
                    if (s != 'Total') const SizedBox(width: 9),
                    Expanded(
                      child: _Panel(
                        onTap: () => select(1, status: s),
                        padding: 13,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 3.5,
                              backgroundColor: const {
                                'Total': Color(0xFF2F6FED),
                                'Active': Color(0xFFF59E0B),
                                'Resolved': Color(0xFF7C3AED),
                              }[s],
                            ),
                            const SizedBox(height: 6),
                            _label(
                              tickets
                                  .where((t) => matches(t, s))
                                  .length
                                  .toString()
                                  .padLeft(2, '0'),
                              20,
                              bold: true,
                            ),
                            _label(_tr(s.toLowerCase()), 10, color: _muted),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 21),
              TextButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NearbyComplaints()),
                ),
                icon: const Icon(Icons.near_me_outlined),
                label: const Text('Nearby complaints and petitions'),
              ),
              _label(_tr('recentComplaints'), 16, bold: true),
              const SizedBox(height: 12),
              for (final t in tickets.take(3)) ticketCard(t),
              const SizedBox(height: 8),
              _Panel(
                onTap: reports,
                color: _mint,
                border: const Color(0xFFE9D5FF),
                child: Row(
                  children: [
                    _icon('66a66', 20, _green),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _label(
                            _tr('complaintReports'),
                            13,
                            color: _green,
                            bold: true,
                          ),
                          const SizedBox(height: 3),
                          _label(_tr('monthlySummary'), 10, color: _green),
                        ],
                      ),
                    ),
                    _icon('476a3', 16, _green),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget action(
    String title,
    String subtitle,
    String icon,
    bool mint,
    VoidCallback tap,
  ) => _Panel(
    onTap: tap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: mint ? const Color(0xFFF3E8FF) : const Color(0xFFFDF3E7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: _icon(icon, 21, mint ? _green : const Color(0xFFC47B13)),
        ),
        const SizedBox(height: 12),
        _label(title, 13, bold: true),
        const SizedBox(height: 3),
        _label(subtitle, 10, color: _muted),
      ],
    ),
  );

  Widget ticketCard(_Ticket t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: _Panel(
      onTap: () => details(t),
      border: const Color(0xFFE1EAE4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _label(t.id, 10, color: _green, bold: true)),
              _badge(t.status),
            ],
          ),
          _label(t.displayCategory, 14, bold: true),
          const SizedBox(height: 11),
          Row(
            children: [
              _icon('a8f9d', 12, _muted),
              const SizedBox(width: 6),
              Expanded(child: _label(t.displayDate, 10, color: _muted)),
              _label(_tr('viewDetails'), 10, color: _green, bold: true),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _badge(_Status s) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  decoration: BoxDecoration(
    color: s.fill,
    borderRadius: BorderRadius.circular(999),
  ),
  child: _label(_statusLabel(s), 9, color: s.ink, bold: true),
);

class _Panel extends StatelessWidget {
  const _Panel({
    required this.child,
    required this.onTap,
    this.color = Colors.white,
    this.padding = 16,
    this.border,
  });
  final Widget child;
  final VoidCallback onTap;
  final Color color;
  final Color? border;
  final double padding;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    elevation: 3,
    shadowColor: const Color(0x181A0A3D),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: border == null ? BorderSide.none : BorderSide(color: border!),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: EdgeInsets.all(padding), child: child),
    ),
  );
}

class _Navigation extends StatelessWidget {
  const _Navigation({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        top: 20,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .06),
                blurRadius: 14,
              ),
            ],
          ),
        ),
      ),
      SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (int i = 0; i < _localizedTabs().length; i++)
              Expanded(
                child: Semantics(
                  selected: selected == i,
                  button: true,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(1, 0, 1, 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (i == 2)
                              Container(
                                width: 58,
                                height: 58,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _green,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 4,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x406D28D9),
                                      blurRadius: 12,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: _icon(_navIcons[i], 25, Colors.white),
                              )
                            else
                              Column(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 3,
                                    decoration: BoxDecoration(
                                      color: selected == i
                                          ? _green
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(height: 13),
                                  _icon(
                                    _navIcons[i],
                                    18,
                                    selected == i ? _green : _muted,
                                  ),
                                ],
                              ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: _label(
                                _localizedTabs()[i],
                                10,
                                color: i == 2 || i == selected
                                    ? _green
                                    : _muted,
                                bold: i == 2 || i == selected,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
