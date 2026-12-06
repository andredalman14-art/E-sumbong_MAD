part of 'dashboard.dart';

class _ComplaintReports extends StatefulWidget {
  const _ComplaintReports({required this.tickets});
  final List<_Ticket> tickets;
  @override
  State<_ComplaintReports> createState() => _ComplaintReportsState();
}

class _ComplaintReportsState extends State<_ComplaintReports> {
  DateTime selectedMonth = DateTime(2026, 2);

  String _monthName(DateTime date) => const [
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
      ][date.month - 1];

  List<DateTime> get months {
    return List<DateTime>.generate(
      12,
      (index) => DateTime(selectedMonth.year, index + 1),
    );
  }

  Future<void> _chooseMonth() async {
    final choice = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .7,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Select month',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final month in months)
                      ListTile(
                        title: Text(_monthName(month)),
                        trailing: month.month == selectedMonth.month &&
                                month.year == selectedMonth.year
                            ? const Icon(Icons.check, color: _green)
                            : null,
                        onTap: () => Navigator.pop(sheetContext, month),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    setState(() => selectedMonth = choice);
  }

  Future<void> _chooseYear() async {
    final latestYear = DateTime.now().year;
    final years = <int>{
      for (var year = latestYear; year >= latestYear - 4; year--) year,
      selectedMonth.year,
    }.toList()
      ..sort((a, b) => b.compareTo(a));
    final choice = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .7,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 4, 24, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Select year',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (final year in years)
                      ListTile(
                        title: Text('$year'),
                        trailing: year == selectedMonth.year
                            ? const Icon(Icons.check, color: _green)
                            : null,
                        onTap: () => Navigator.pop(sheetContext, year),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    setState(() => selectedMonth = DateTime(choice, selectedMonth.month));
  }

  void _generate() {
    final selected = widget.tickets
        .where((ticket) =>
            ticket.date.year == selectedMonth.year &&
            ticket.date.month == selectedMonth.month)
        .toList();
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ReportPreview(
          tickets: selected,
          selectedMonth: selectedMonth,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF8FAF9),
        appBar: AppBar(
          automaticallyImplyLeading: false,
          centerTitle: true,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          toolbarHeight: 66,
          leadingWidth: 72,
          leading: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                tooltip: 'Back',
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(40),
                  backgroundColor: const Color(0xFFF0F4F2),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                icon: _icon('filing_back', 20, _ink),
              ),
            ),
          ),
          title: _label('My Complaint Reports', 17, bold: true),
          actions: const [SizedBox(width: 40)],
        ),
        body: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 29, 20, 24),
            children: [
              _label(
                  'Select a period to preview your personal complaint summary.',
                  13,
                  color: _muted),
              const SizedBox(height: 21),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: const Color(0xFFECEFF1)),
                  boxShadow: const [
                    BoxShadow(
                        color: Color(0x0A1A0A3D),
                        blurRadius: 12,
                        offset: Offset(0, 4))
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: _selector('Month', _monthName(selectedMonth),
                                _chooseMonth)),
                        const SizedBox(width: 12),
                        Expanded(
                            child: _selector(
                                'Year', '${selectedMonth.year}', _chooseYear)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _generate,
                      style: FilledButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      child: const Text('Generate Report'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'This report contains only your personal complaint records and does not include confidential barangay notes.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Color(0xFF90A1B9), fontSize: 11, height: 1.8),
              ),
            ],
          ),
        ),
        bottomNavigationBar: null,
      );

  Widget _selector(String label, String value, VoidCallback onTap) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(label, 11, color: const Color(0xFF435048), bold: true),
          const SizedBox(height: 7),
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
                side: const BorderSide(color: Color(0xFFDCE5DF))),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(11),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: [
                    Expanded(
                        child:
                            _label(value, 13, color: const Color(0xFF1D2C23))),
                    const Icon(Icons.keyboard_arrow_down,
                        size: 19, color: _ink),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
}
