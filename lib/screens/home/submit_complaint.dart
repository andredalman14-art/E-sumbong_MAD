part of 'dashboard.dart';

enum _Category {
  noise('Noise', 'Loud music, noise, and disturbances', 'noise'),
  garbage('Garbage / Cleanliness', 'Waste, drainage, and sanitation concerns',
      'garbage'),
  property(
      'Property Disputes', 'Boundary and neighborhood disputes', 'property'),
  safety('Safety', 'Hazards and community safety concerns', 'safety'),
  other('Other', 'Concerns not listed in other categories', 'other');

  const _Category(this.title, this.subtitle, this.icon);
  final String title, subtitle, icon;
}

class _SubmitComplaint extends StatefulWidget {
  const _SubmitComplaint();
  @override
  State<_SubmitComplaint> createState() => _SubmitComplaintState();
}

enum _ComplaintField {
  fullName('Full Name', initialValue: 'Maria L. Santos'),
  contact('Contact Number', initialValue: '09XX XXX XXXX'),
  address('Complete Address',
      initialValue: '124 Mabini Street, Barangay Poblacion'),
  purok('Purok / Location', initialValue: 'Purok 4'),
  date('Date of Incident'),
  time('Time of Incident'),
  location('Location of Incident', hint: 'Street, landmark, or area'),
  people('Person(s) Involved', hint: 'If known'),
  description(
    'Description of Complaint',
    hint: 'Describe what happened and any helpful details...',
  );

  const _ComplaintField(this.label, {this.initialValue = '', this.hint});

  static const residentFields = [fullName, contact, address, purok];

  final String label;
  final String initialValue;
  final String? hint;
}

class _SubmitComplaintState extends State<_SubmitComplaint> {
  final _formKey = GlobalKey<FormState>();
  final _fields = {
    for (final field in _ComplaintField.values)
      field: TextEditingController(text: field.initialValue),
  };
  DateTime? _incidentDate;
  TimeOfDay? _incidentTime;
  _Category? category;
  int step = 1;
  String? error;

  String _value(_ComplaintField field) => _fields[field]!.text.trim();

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void back() {
    if (step == 1) {
      Navigator.pop(context);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      step--;
      error = null;
    });
  }

  void advance() {
    if (category == null) {
      setState(() => error = 'Select a category to continue.');
      return;
    }
    if (step == 2) {
      final invalid = _formKey.currentState!.validateGranularly();
      if (invalid.isNotEmpty) {
        Scrollable.ensureVisible(
          invalid.first.context,
          duration: const Duration(milliseconds: 220),
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        );
        return;
      }
    }
    if (step == 3) {
      Navigator.pop(
          context, (category!.title, _value(_ComplaintField.description)));
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      step++;
      error = null;
    });
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: today,
      initialDate: _incidentDate ?? today,
    );
    if (!mounted || date == null) return;
    _incidentDate = date;
    _fields[_ComplaintField.date]!.text =
        MaterialLocalizations.of(context).formatMediumDate(date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _incidentTime ?? TimeOfDay.now(),
    );
    if (!mounted || time == null) return;
    _incidentTime = time;
    _fields[_ComplaintField.time]!.text = time.format(context);
  }

  Widget _input(_ComplaintField field, {VoidCallback? onTap}) {
    final optional = field == _ComplaintField.people;
    final multiline = field == _ComplaintField.description;
    const textColor = Color(0xFF3A4046);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE5E9EC)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _label(field.label, 12, color: textColor)),
            if (optional) _label('Optional', 10, color: _muted),
          ],
        ),
        const SizedBox(height: 6),
        Semantics(
          label: field.label,
          child: TextFormField(
            controller: _fields[field],
            readOnly: onTap != null,
            onTap: onTap,
            keyboardType: switch (field) {
              _ComplaintField.contact => TextInputType.phone,
              _ComplaintField.description => TextInputType.multiline,
              _ => TextInputType.text,
            },
            textInputAction:
                multiline ? TextInputAction.newline : TextInputAction.next,
            maxLines: multiline ? 5 : 1,
            style: const TextStyle(
                color: textColor, fontSize: 13, height: 18 / 13),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (value) =>
                optional || (value?.trim().isNotEmpty ?? false)
                    ? null
                    : 'Required',
            decoration: InputDecoration(
              hintText: field.hint,
              hintStyle: const TextStyle(color: Color(0xFF9AA2AC)),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: multiline
                  ? const EdgeInsets.fromLTRB(13, 12, 13, 13)
                  : const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
              border: border,
              enabledBorder: border,
              focusedBorder:
                  border.copyWith(borderSide: const BorderSide(color: _green)),
              errorBorder: border.copyWith(
                borderSide:
                    BorderSide(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _informationForm() => Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label('Resident information', 15, bold: true),
            const SizedBox(height: 16),
            for (final field in _ComplaintField.residentFields) _input(field),
            const SizedBox(height: 24),
            _label('Incident details', 15, bold: true),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _input(_ComplaintField.date, onTap: _pickDate)),
                const SizedBox(width: 12),
                Expanded(child: _input(_ComplaintField.time, onTap: _pickTime)),
              ],
            ),
            const SizedBox(height: 12),
            _input(_ComplaintField.location),
            _input(_ComplaintField.people),
            _input(_ComplaintField.description),
          ],
        ),
      );

  String _reviewValue(_ComplaintField field) =>
      _value(field).isEmpty ? 'Not specified' : _value(field);

  Widget _reviewRow(String label, String value, {bool italic = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(label,
                  style: const TextStyle(fontSize: 12, color: _muted)),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: italic ? const Color(0xFF9AA2AC) : _ink,
                    fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                    fontWeight: italic ? FontWeight.w400 : FontWeight.w600,
                  )),
            ),
          ],
        ),
      );

  Widget _reviewCard({
    required String title,
    required VoidCallback onEdit,
    required Widget child,
  }) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECEFF1)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A1A0A3D),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title.toUpperCase(),
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.05,
                      )),
                ),
                TextButton(
                  onPressed: onEdit,
                  style: TextButton.styleFrom(
                    foregroundColor: _green,
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Edit',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      );

  Widget _reviewDetails(List<(String, String, bool)> rows) => Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F5)),
            _reviewRow(rows[i].$1, rows[i].$2, italic: rows[i].$3),
          ],
        ],
      );

  Widget _reviewStep() {
    final categoryData = category!;
    final description = _reviewValue(_ComplaintField.description);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('STEP 3 OF 3',
            style: TextStyle(
                color: _green,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3)),
        const SizedBox(height: 8),
        _label('Review & Submit', 24, bold: true),
        const SizedBox(height: 6),
        _label('Please review your details before submitting.', 14,
            color: _muted),
        const SizedBox(height: 20),
        _reviewCard(
          title: 'Complaint Category',
          onEdit: () => setState(() => step = 1),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: const Color(0xFFF3E8FF),
                    borderRadius: BorderRadius.circular(12)),
                child: _icon('filing_${categoryData.icon}', 19, _green),
              ),
              const SizedBox(width: 12),
              _label(categoryData.title, 14, bold: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _reviewCard(
          title: 'Resident Information',
          onEdit: () => setState(() => step = 2),
          child: _reviewDetails([
            ('Full Name', _reviewValue(_ComplaintField.fullName), false),
            ('Contact Number', _reviewValue(_ComplaintField.contact), false),
            ('Address', _reviewValue(_ComplaintField.address), false),
            ('Purok', _reviewValue(_ComplaintField.purok), false),
          ]),
        ),
        const SizedBox(height: 14),
        _reviewCard(
          title: 'Incident Details',
          onEdit: () => setState(() => step = 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _reviewDetails([
                (
                  'Date & Time',
                  '${_reviewValue(_ComplaintField.date)} • ${_reviewValue(_ComplaintField.time)}',
                  false
                ),
                ('Location', _reviewValue(_ComplaintField.location), false),
                (
                  'Persons Involved',
                  _reviewValue(_ComplaintField.people),
                  _value(_ComplaintField.people).isEmpty
                ),
              ]),
              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F5)),
              Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Description',
                        style: TextStyle(fontSize: 12, color: _muted)),
                    const SizedBox(height: 5),
                    Text(description,
                        style: const TextStyle(
                            color: _ink, fontSize: 12.5, height: 1.4)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF3E8FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE9D5FF)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: _green, size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: _label(
                    'Your complaint will be reviewed by Barangay Officials. Your personal information is kept confidential.',
                    12.5,
                    color: _green),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope<(String, String)>(
        canPop: step == 1,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) back();
        },
        child: Scaffold(
          backgroundColor: _background,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            centerTitle: true,
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            toolbarHeight: 68,
            leadingWidth: 72,
            leading: Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  tooltip: 'Back',
                  onPressed: back,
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
            title: _label('Submit a Complaint', 17, bold: true),
          ),
          body: SafeArea(
            top: false,
            child: SingleChildScrollView(
              key: ValueKey(step),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Progress(step: step),
                  const SizedBox(height: 24),
                  Text('STEP $step OF 3',
                      style: const TextStyle(
                        color: _green,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                      )),
                  const SizedBox(height: 8),
                  _label(
                      [
                        'What can we help with?',
                        'Complaint information',
                        'Review your complaint',
                      ][step - 1],
                      24,
                      bold: true),
                  const SizedBox(height: 8),
                  if (step == 1) ...[
                    _label(
                        'Select the category that best describes your concern.',
                        14,
                        color: _muted),
                    const SizedBox(height: 24),
                    for (final option in _Category.values) ...[
                      if (option != _Category.noise) const SizedBox(height: 12),
                      _CategoryCard(
                        option: option,
                        selected: category == option,
                        onTap: () => setState(() {
                          category = option;
                          error = null;
                        }),
                      ),
                    ],
                  ],
                  if (step == 2) ...[
                    const Text('Provide complete and accurate information.',
                        style: TextStyle(fontSize: 14, color: _muted)),
                    const SizedBox(height: 28),
                    _informationForm(),
                  ],
                  if (step == 3) _reviewStep(),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(error!,
                            style: TextStyle(
                                color: Theme.of(context).colorScheme.error)),
                      ),
                    ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: advance,
                    style: FilledButton.styleFrom(
                      backgroundColor: _green,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (step == 3) ...[
                          const Icon(Icons.send_outlined,
                              size: 18, color: Colors.white),
                          const SizedBox(width: 8),
                        ],
                        _label(
                          [
                            'Continue',
                            'Review Complaint',
                            'Submit Complaint'
                          ][step - 1],
                          14,
                          color: Colors.white,
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _ComplaintSubmitted extends StatelessWidget {
  const _ComplaintSubmitted({
    required this.ticket,
    required this.onTrack,
    required this.onHome,
  });

  final _Ticket ticket;
  final VoidCallback onTrack;
  final VoidCallback onHome;

  void _close(BuildContext context, VoidCallback callback) {
    Navigator.of(context).pop();
    callback();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 40, 24, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 4),
                Center(
                  child: Container(
                    width: 96,
                    height: 96,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE6F4EC),
                      shape: BoxShape.circle,
                    ),
                    child: Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: _green,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check,
                          color: Colors.white, size: 34),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                _label('Complaint Submitted', 24, bold: true),
                const SizedBox(height: 8),
                const Text(
                  'Your concern has been recorded and will be reviewed by Barangay Officials.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _muted, fontSize: 14, height: 1.45),
                ),
                const SizedBox(height: 24),
                _successCard(
                  child: Column(
                    children: [
                      const Text('REFERENCE NUMBER',
                          style: TextStyle(
                              color: _muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.15)),
                      const SizedBox(height: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () async {
                          await Clipboard.setData(
                              ClipboardData(text: ticket.id));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Copied!')));
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(ticket.id,
                              style: const TextStyle(
                                  color: _green,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: .45)),
                        ),
                      ),
                      const SizedBox(height: 7),
                      const Text(
                          'Save this reference number to track your complaint.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: _muted, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _successCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _label('What happens next?', 15, bold: true),
                      const SizedBox(height: 16),
                      for (final entry in const [
                        'Barangay Officials will review your complaint.',
                        'You will receive notifications as the status updates.',
                        'You can track progress anytime from My Complaints.',
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 24,
                                height: 24,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                    color: Color(0xFFF3E8FF),
                                    shape: BoxShape.circle),
                                child: Text(
                                    '${const [
                                          'Barangay Officials will review your complaint.',
                                          'You will receive notifications as the status updates.',
                                          'You can track progress anytime from My Complaints.',
                                        ].indexOf(entry) + 1}',
                                    style: const TextStyle(
                                        color: _green,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(entry,
                                      style: const TextStyle(
                                          color: Color(0xFF4A5158),
                                          fontSize: 13,
                                          height: 1.35)),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _close(context, onTrack),
                  icon: const Icon(Icons.search, size: 19),
                  label: const Text('Track My Complaint'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () => _close(context, onHome),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    backgroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    side: const BorderSide(color: Color(0xFFDCE3E0)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  child: const Text('Return to Home'),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _successCard({required Widget child}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFECEFF1)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A1A0A3D), blurRadius: 12, offset: Offset(0, 4))
          ],
        ),
        child: child,
      );
}

class _Progress extends StatelessWidget {
  const _Progress({required this.step});
  final int step;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (int i = 1; i <= 3; i++) ...[
          if (i > 1)
            Container(
                width: 58,
                height: 2,
                color: i - 1 <= step ? _green : const Color(0xFFE2E6E9)),
          Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i <= step ? _green : Colors.white,
                  border: Border.all(
                      color: i <= step ? _green : const Color(0xFFD5DCE0))),
              child: i < step
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : _label('$i', 12,
                      color: i == step ? Colors.white : _muted, bold: true)),
        ],
      ]));
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard(
      {required this.option, required this.selected, required this.onTap});
  final _Category option;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: Material(
          color: selected ? const Color(0xFFFCF9FF) : Colors.white,
          clipBehavior: Clip.antiAlias,
          elevation: 1,
          shadowColor: const Color(0x126D28D9),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                  color: selected ? _green : const Color(0xFFECEFF1),
                  width: selected ? 1.5 : 1)),
          child: InkWell(
              onTap: onTap,
              child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(12)),
                        child: _icon('filing_${option.icon}', 20, _green)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          _label(option.title, 14, bold: true),
                          const SizedBox(height: 3),
                          _label(option.subtitle, 11, color: _muted),
                        ])),
                    const SizedBox(width: 8),
                    Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? _green : Colors.white,
                            border: Border.all(
                                color:
                                    selected ? _green : const Color(0xFFCFD6DC),
                                width: 1.5)),
                        child: selected
                            ? const CircleAvatar(
                                radius: 4, backgroundColor: Colors.white)
                            : null),
                  ])))));
}
