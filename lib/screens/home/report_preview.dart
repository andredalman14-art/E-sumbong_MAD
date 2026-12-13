part of 'dashboard.dart';

class _ReportPreview extends StatelessWidget {
  const _ReportPreview({required this.tickets, required this.selectedMonth});

  final List<_Ticket> tickets;
  final DateTime selectedMonth;

  String get monthName => const [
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
        'December'
      ][selectedMonth.month - 1];

  String _shortMonth(DateTime date) => const [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec'
      ][date.month - 1];

  String _category(String value) => value.contains('Garbage')
      ? 'Garbage / Cleanliness'
      : value.contains('Property')
          ? 'Property Disputes'
          : value;

  Color _statusColor(_Status status) => switch (status) {
        _Status.review => const Color(0xFFC2592B),
        _Status.verify => const Color(0xFFB47B17),
        _Status.resolved => const Color(0xFF7C3AED),
      };

  Color _statusFill(_Status status) => switch (status) {
        _Status.review => const Color(0xFFFDECE4),
        _Status.verify => const Color(0xFFFEF5E1),
        _Status.resolved => const Color(0xFFF3E8FF),
      };

  Future<void> _exportReport(BuildContext context) async {
    final statusCounts = {
      for (final status in _Status.values)
        _statusLabel(status):
            tickets.where((ticket) => ticket.status == status).length,
    };
    final rows = <List<String>>[
      [
        'E-Sumbong Monthly Complaint Summary',
        '$monthName ${selectedMonth.year}'
      ],
      [],
      ['Summary', 'Count'],
      ['Total complaints', '${tickets.length}'],
      for (final entry in statusCounts.entries)
        [entry.key, '${entry.value}'],
      [],
      ['Reference Number', 'Category', 'Status', 'Description', 'Date'],
      for (final ticket in tickets)
        [
          ticket.id,
          _category(ticket.category),
          _statusLabel(ticket.status),
          ticket.description.isEmpty
              ? 'No description provided'
              : ticket.description,
          ticket.displayDate,
        ],
    ];
    final csv = rows.map((row) => row.map(_escapeCsv).join(',')).join('\n');

    try {
      final uid = ResidentSession.instance.userId;
      if (uid == null) {
        throw const AuthException('Sign in to export your reports.');
      }
      final directory = await getApplicationDocumentsDirectory();
      final reports = await Directory(
              '${directory.path}/reports/${Uri.encodeComponent(uid)}')
          .create(recursive: true);
      final file = File(
          '${reports.path}/e-sumbong-report-${selectedMonth.year}-${selectedMonth.month.toString().padLeft(2, '0')}.csv');
      await file.writeAsString('\uFEFF$csv');
      if (!context.mounted) return;
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'text/csv')],
        subject:
            'E-Sumbong complaint report - $monthName ${selectedMonth.year}',
        text: 'Monthly complaint report for $monthName ${selectedMonth.year}',
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Unable to export the report. Please try again.')));
    }
  }

  String _escapeCsv(String value) => '"${value.replaceAll('"', '""')}"';

  @override
  Widget build(BuildContext context) {
    final active = tickets.where((t) => t.status != _Status.resolved).length;
    final resolved = tickets.where((t) => t.status == _Status.resolved).length;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBF9),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 70,
        leadingWidth: 62,
        leading: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 4),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                minimumSize: const Size.square(36),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFE1EAE5)),
                shape: const CircleBorder(),
              ),
              icon: const Icon(Icons.chevron_left, size: 20, color: _ink),
            ),
          ),
        ),
        titleSpacing: 8,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Complaint Reports',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            Text('Review and export your monthly case summary',
                style: TextStyle(fontSize: 9, color: _muted)),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          children: [
            _hero(tickets.length, active, resolved),
            const SizedBox(height: 10),
            const Text('Report month',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            _monthField(),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(
                    child: Text('Cases in this report',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w800))),
                Text('${tickets.length} records',
                    style: const TextStyle(fontSize: 9, color: _muted)),
              ],
            ),
            const SizedBox(height: 8),
            for (final ticket in tickets) ...[
              _caseCard(ticket),
              const SizedBox(height: 8),
            ],
            _infoNotice(),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: () => _exportReport(context),
              icon: const Icon(Icons.download_outlined, size: 16),
              label: const Text('Export CSV for Excel'),
              style: FilledButton.styleFrom(
                backgroundColor: _green,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                textStyle:
                    const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(int total, int active, int resolved) => Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
            color: _green,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x2E087344),
                  blurRadius: 10,
                  offset: Offset(0, 5))
            ]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('MONTHLY SUMMARY',
                          style: TextStyle(
                              color: Color(0xFFE9D5FF),
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1)),
                      const SizedBox(height: 5),
                      Text('$monthName ${selectedMonth.year}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w800)),
                    ],
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: const Color(0x1FFFFFFF),
                      borderRadius: BorderRadius.circular(9)),
                  child: const Icon(Icons.summarize_outlined,
                      color: Colors.white, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _heroMetric(total, 'Total cases')),
                Expanded(child: _heroMetric(active, 'Active')),
                Expanded(child: _heroMetric(resolved, 'Resolved')),
              ],
            ),
          ],
        ),
      );

  Widget _heroMetric(int value, String label) => Container(
        padding: const EdgeInsets.only(left: 0),
        decoration: const BoxDecoration(
            border: Border(right: BorderSide(color: Color(0x33FFFFFF)))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value.toString().padLeft(2, '0'),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1)),
            const SizedBox(height: 3),
            Text(label,
                style: const TextStyle(color: Color(0xFFC9E8D8), fontSize: 8)),
          ],
        ),
      );

  Widget _monthField() => Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFDCE8E1)),
            borderRadius: BorderRadius.circular(9)),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, color: _green, size: 15),
            const SizedBox(width: 8),
            Expanded(
                child: Text('$monthName ${selectedMonth.year}',
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600))),
          ],
        ),
      );

  Widget _caseCard(_Ticket ticket) => Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE4ECE7)),
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(color: Color(0x081A0A3D), blurRadius: 6)
            ]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ticket.id,
                            style: const TextStyle(
                                color: _green,
                                fontSize: 8,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text(_category(ticket.category),
                            style: const TextStyle(
                                fontSize: 11, fontWeight: FontWeight.w800)),
                      ]),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(
                      color: _statusFill(ticket.status),
                      borderRadius: BorderRadius.circular(999)),
                  child: Text(_statusLabel(ticket.status),
                      style: TextStyle(
                          color: _statusColor(ticket.status),
                          fontSize: 7,
                          fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
                ticket.description.isEmpty
                    ? 'No description provided'
                    : ticket.description,
                style:
                    const TextStyle(color: Color(0xFF60736A), fontSize: 8.5)),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Divider(height: 1, color: Color(0xFFEFF3F1)),
            ),
            const SizedBox(height: 6),
            Row(children: [
              const Icon(Icons.calendar_today_outlined,
                  size: 10, color: _muted),
              const SizedBox(width: 5),
              Text(
                  'Filed ${_shortMonth(ticket.date)} ${ticket.date.day.toString().padLeft(2, '0')}, ${ticket.date.year}',
                  style:
                      const TextStyle(color: Color(0xFF819088), fontSize: 8)),
            ]),
          ],
        ),
      );

  Widget _infoNotice() => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: const Color(0xFFFAF5FF),
            border: Border.all(color: const Color(0xFFDCEDE3)),
            borderRadius: BorderRadius.circular(9)),
        child: const Row(children: [
          Icon(Icons.description_outlined, color: _green, size: 16),
          SizedBox(width: 8),
          Expanded(
              child: Text(
                  'Export creates a spreadsheet-compatible CSV with each case’s actual details and a summary of complaint statuses.',
                  style: TextStyle(color: _muted, fontSize: 8, height: 1.45))),
        ]),
      );
}
