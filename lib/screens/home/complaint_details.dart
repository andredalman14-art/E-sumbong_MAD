part of 'dashboard.dart';

class _ComplaintDetails extends StatefulWidget {
  const _ComplaintDetails({required this.ticket, required this.onNavigate});
  final _Ticket ticket;
  final ValueChanged<int> onNavigate;

  @override
  State<_ComplaintDetails> createState() => _ComplaintDetailsState();
}

class _ComplaintDetailsState extends State<_ComplaintDetails> {
  final _translated = <String, String>{};

  _Ticket get ticket => widget.ticket;
  ValueChanged<int> get onNavigate => widget.onNavigate;

  @override
  void initState() {
    super.initState();
    _loadTranslations();
  }

  String _decoded(String value) {
    try {
      return Uri.decodeComponent(value);
    } catch (_) {
      return value;
    }
  }

  Future<void> _loadTranslations() async {
    final description = ticket.description.isNotEmpty
        ? ticket.description
        : ticket.category.contains('Garbage')
            ? 'Uncollected waste along Mabini Street'
            : ticket.category.contains('Property')
                ? 'Boundary concern with adjacent property'
                : ticket.category.contains('Public')
                    ? 'Damaged streetlight near the covered court'
                    : 'very disturbing';
    final values = <String>[ticket.category, description];
    values.add(update);
    if (ticket.location != null) values.add(ticket.location!.address);
    for (final answer in ticket.answers.entries) {
      values.add(answer.key);
      values.add(answer.value);
    }
    final translated = await TranslationService.instance
        .translateAll(values, AppLanguageController.instance.current);
    if (!mounted) return;
    setState(() => _translated.addAll(translated));
  }

  String _value(String value) =>
      _translated[_decoded(value)] ?? _decoded(value);

  int get currentStep => ticket.status == _Status.resolved
      ? 4
      : ticket.status == _Status.review
          ? 3
          : 2;

  String get description => ticket.description.isNotEmpty
      ? ticket.description
      : ticket.category.contains('Garbage')
          ? 'Uncollected waste along Mabini Street'
          : ticket.category.contains('Property')
              ? 'Boundary concern with adjacent property'
              : ticket.category.contains('Public')
                  ? 'Damaged streetlight near the covered court'
                  : 'very disturbing';

  String get update => ticket.status == _Status.resolved
      ? 'Your complaint has been resolved by Barangay Officials.'
      : 'Your complaint was received and is awaiting verification.';

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF7F9F8),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          toolbarHeight: 39,
          centerTitle: true,
          leadingWidth: 42,
          leading: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFFF0F4F2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9)),
              ),
              icon: const Icon(Icons.chevron_left, size: 17, color: _ink),
            ),
          ),
          title: _label(_tr('complaintDetails'), 15, bold: true),
          actions: const [SizedBox(width: 42)],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(11, 12, 11, 32),
          children: [
            _summary(),
            const SizedBox(height: 10),
            _section(_tr('statusProgress'), _progress()),
            const SizedBox(height: 10),
            _section(_tr('complaintInformation'), _information()),
            if (ticket.evidence.isNotEmpty) ...[
              const SizedBox(height: 10),
              _section(_tr('supportingEvidence'), _evidence()),
            ],
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _updates(),
            ),
          ],
        ),
        bottomNavigationBar: _Navigation(selected: 1, onSelect: onNavigate),
      );

  Widget _summary() => Container(
        padding: const EdgeInsets.fromLTRB(13, 12, 13, 14),
        decoration: BoxDecoration(
          color: _green,
          borderRadius: BorderRadius.circular(10),
          image: const DecorationImage(
            image: AssetImage('assets/images/barangay_seal.png'),
            fit: BoxFit.none,
            scale: 3.2,
            opacity: .09,
            alignment: Alignment.center,
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: _label(_tr('referenceNumber'), 9,
                    color: const Color(0xFFD8F1DF))),
            _smallStatus(),
          ]),
          const SizedBox(height: 2),
          _label(ticket.id, 15, color: Colors.white, bold: true),
          const SizedBox(height: 10),
          const Divider(color: Color(0x2678B890), height: 1),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(
                child: _summaryValue(_tr('category'), _value(ticket.category))),
            Expanded(
                child: _summaryValue(_tr('submitted'), ticket.displayDate)),
          ]),
        ]),
      );

  Widget _smallStatus() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(999)),
        child: _label(
            ticket.status == _Status.resolved
                ? _tr('resolved')
                : _tr('submittedStatus'),
            9,
            color: Colors.white,
            bold: true),
      );

  Widget _summaryValue(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, 9, color: const Color(0xFFD8F1DF)),
          const SizedBox(height: 2),
          _label(value, 10, color: Colors.white, bold: true),
        ],
      );

  Widget _progress() {
    final names = [
      _tr('submittedStatus'),
      _tr('forVerification'),
      _tr('underReview'),
      _tr('resolved'),
    ];
    return Column(children: [
      for (var i = 0; i < names.length; i++)
        _progressRow(i, names[i], i + 1 == 1 ? 'Current status' : 'Upcoming',
            i + 1 < names.length),
    ]);
  }

  Widget _progressRow(
      int index, String title, String subtitle, bool connector) {
    final done = index + 1 <= currentStep;
    final active = index + 1 == currentStep;
    return SizedBox(
      height: connector ? 42 : 32,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 18,
          child: Stack(alignment: Alignment.topCenter, children: [
            if (connector)
              Positioned(
                  top: 15,
                  bottom: 0,
                  child: Container(
                      width: 1,
                      color: done ? _green : const Color(0xFFE2E8E4))),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                  color: done ? _green : Colors.white,
                  shape: BoxShape.circle,
                  border:
                      done ? null : Border.all(color: const Color(0xFFD9E0DC))),
              child: Center(
                  child: _label('${index + 1}', 8,
                      color: done ? Colors.white : _muted, bold: true)),
            ),
          ]),
        ),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(title, 11,
              color:
                  active ? _green : (done ? _green : const Color(0xFF68766D)),
              bold: true),
          const SizedBox(height: 1),
          _label(
              active ? subtitle : (done ? _tr('completed') : _tr('upcoming')),
              9,
              color: const Color(0xFFA3ADA7)),
        ]),
      ]),
    );
  }

  Widget _information() => SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (ticket.location != null)
              _infoValue(
                  _tr('incidentLocation'),
                  '${_value(ticket.location!.address)} (${ticket.location!.latitude.toStringAsFixed(5)}, ${ticket.location!.longitude.toStringAsFixed(5)})'),
            _infoValue(_tr('description'), _value(description)),
            for (final answer in ticket.answers.entries)
              _infoValue(_value(answer.key), _value(answer.value)),
          ],
        ),
      );

  Widget _evidence() => Column(
        children: [
          for (final item in ticket.evidence)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                  item.type == _EvidenceType.video
                      ? Icons.videocam_outlined
                      : item.type == _EvidenceType.audio
                          ? Icons.mic_none
                          : Icons.image_outlined,
                  color: _green),
              title: Text(item.caption.isEmpty
                  ? _tr('evidenceAttached')
                  : _value(item.caption)),
              subtitle: Text(item.type == _EvidenceType.video
                  ? _tr('videoEvidence')
                  : item.type == _EvidenceType.audio
                      ? _tr('voiceEvidence')
                      : _tr('photoEvidence')),
            ),
        ],
      );

  Widget _infoValue(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(label, 10, color: const Color(0xFF90A1B9)),
          const SizedBox(height: 3),
          _label(value, 12, color: const Color(0xFF1D293D), bold: true),
        ]),
      );

  Widget _updates() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label(_tr('barangayUpdates'), 11, bold: true),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFECEFF1))),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _label('${ticket.displayDate} • 4:45 PM', 7,
                color: const Color(0xFF90A1B9)),
            const SizedBox(height: 5),
            _label(_tr('complaintSubmitted'), 11,
                color: const Color(0xFF1D293D), bold: true),
            const SizedBox(height: 3),
            _label(_value(update), 9, color: const Color(0xFF90A1B9)),
          ]),
        ),
      ]);

  Widget _section(String title, Widget child) => Container(
        padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFECEFF1))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(title, 13, bold: true),
          const SizedBox(height: 12),
          child,
        ]),
      );
}
