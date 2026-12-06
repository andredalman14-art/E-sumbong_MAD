part of 'dashboard.dart';

class _ComplaintDetails extends StatelessWidget {
  const _ComplaintDetails({required this.ticket, required this.onNavigate});
  final _Ticket ticket;
  final ValueChanged<int> onNavigate;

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
          title: _label('Complaint Details', 15, bold: true),
          actions: const [SizedBox(width: 42)],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(11, 12, 11, 32),
          children: [
            _summary(),
            const SizedBox(height: 10),
            _section('Status progress', _progress()),
            const SizedBox(height: 10),
            _section('Complaint information', _information()),
            const SizedBox(height: 10),
            _updates(),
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
                child: _label('Reference number', 9,
                    color: const Color(0xFFD8F1DF))),
            _smallStatus(),
          ]),
          const SizedBox(height: 2),
          _label(ticket.id, 15, color: Colors.white, bold: true),
          const SizedBox(height: 10),
          const Divider(color: Color(0x2678B890), height: 1),
          const SizedBox(height: 9),
          Row(children: [
            Expanded(child: _summaryValue('Category', ticket.category)),
            Expanded(child: _summaryValue('Submitted', ticket.displayDate)),
          ]),
        ]),
      );

  Widget _smallStatus() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .15),
            borderRadius: BorderRadius.circular(999)),
        child: _label(
            ticket.status == _Status.resolved ? 'Resolved' : 'Submitted', 9,
            color: Colors.white, bold: true),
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
    const names = ['Submitted', 'For Verification', 'Under Review', 'Resolved'];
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
          _label(active ? subtitle : (done ? 'Completed' : 'Upcoming'), 9,
              color: const Color(0xFFA3ADA7)),
        ]),
      ]),
    );
  }

  Widget _information() => Column(children: [
        _infoValue('Submission method', 'Mobile App'),
        _infoValue('Description', description),
      ]);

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
        _label('Barangay updates', 11, bold: true),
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
            _label('Complaint submitted', 11,
                color: const Color(0xFF1D293D), bold: true),
            const SizedBox(height: 3),
            _label(update, 9, color: const Color(0xFF90A1B9)),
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
