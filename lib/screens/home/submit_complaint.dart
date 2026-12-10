part of 'dashboard.dart';

enum _EvidenceType { image, video, audio }

class _Evidence {
  const _Evidence({required this.path, required this.type, this.caption = ''});

  final String path;
  final _EvidenceType type;
  final String caption;
}

class _ComplaintDraft {
  const _ComplaintDraft({
    required this.category,
    required this.description,
    required this.residentName,
    required this.contactNumber,
    required this.address,
    required this.purok,
    required this.incidentDate,
    required this.incidentTime,
    required this.incidentLocation,
    required this.evidence,
    required this.answers,
    required this.location,
  });

  final String category;
  final String description;
  final String residentName;
  final String contactNumber;
  final String address;
  final String purok;
  final DateTime incidentDate;
  final String incidentTime;
  final String incidentLocation;
  final List<_Evidence> evidence;
  final Map<String, String> answers;
  final _IncidentLocation? location;
}

class _IncidentLocation {
  const _IncidentLocation({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  final String address;
  final double latitude;
  final double longitude;
}

class _CategoryQuestion {
  const _CategoryQuestion(this.id, this.label, this.hint);

  final String id;
  final String label;
  final String hint;
}

const _questionsByCategory = <_Category, List<_CategoryQuestion>>{
  _Category.noise: [
    _CategoryQuestion('noiseType', 'What kind of noise is involved?',
        'Music, construction, vehicles, or other noise'),
    _CategoryQuestion('noiseSchedule', 'When does it usually happen?',
        'For example: evenings or every weekend'),
  ],
  _Category.garbage: [
    _CategoryQuestion(
        'wasteType',
        'What waste or cleanliness issue is present?',
        'For example: uncollected waste or blocked drainage'),
    _CategoryQuestion('collectionArea', 'Where should it be collected?',
        'Street, landmark, or area'),
  ],
  _Category.property: [
    _CategoryQuestion(
        'propertyIssue',
        'What property issue should be reviewed?',
        'Boundary, access, damage, or another issue'),
    _CategoryQuestion(
        'otherParty', 'Who else is involved?', 'Name or description, if known'),
  ],
  _Category.safety: [
    _CategoryQuestion('hazardType', 'What hazard is present?',
        'For example: damaged streetlight or exposed wire'),
    _CategoryQuestion('immediateRisk', 'Is there an immediate risk to people?',
        'Describe who may be affected and why'),
  ],
  _Category.other: [
    _CategoryQuestion('otherImpact', 'Who or what is affected?',
        'Describe the people, property, or area affected'),
  ],
};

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
  final _otherComplaint = TextEditingController();
  final _questionControllers = <String, TextEditingController>{};
  final _speech = stt.SpeechToText();
  final List<_Evidence> evidence = [];
  _IncidentLocation? incidentLocation;
  bool _listeningToDescription = false;
  DateTime? _incidentDate;
  TimeOfDay? _incidentTime;
  _Category? category;
  int step = 1;
  String? error;

  @override
  void initState() {
    super.initState();
    _restoreDraft();
  }

  String _value(_ComplaintField field) => _fields[field]!.text.trim();

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    _otherComplaint.dispose();
    for (final controller in _questionControllers.values) {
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
    if (step == 1 &&
        category == _Category.other &&
        _otherComplaint.text.trim().isEmpty) {
      setState(() => error = 'Specify your complaint to continue.');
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
      final missingQuestion = _categoryQuestions.any((question) =>
          _questionControllers[question.id]?.text.trim().isEmpty ?? true);
      if (missingQuestion) {
        setState(() => error = 'Please answer the category questions.');
        return;
      }
      if (evidence.isEmpty) {
        setState(() => error =
            'Add at least one photo or video under Supporting evidence.');
        return;
      }
    }
    if (step == 3) {
      Navigator.pop(
          context,
          _ComplaintDraft(
            category: _categoryLabel,
            description: _value(_ComplaintField.description),
            residentName: _value(_ComplaintField.fullName),
            contactNumber: _value(_ComplaintField.contact),
            address: _value(_ComplaintField.address),
            purok: _value(_ComplaintField.purok),
            incidentDate: DateTime.tryParse(_value(_ComplaintField.date)) ??
                DateTime.now(),
            incidentTime: _value(_ComplaintField.time),
            incidentLocation: _value(_ComplaintField.location),
            evidence: List.unmodifiable(evidence),
            answers: {
              for (final question in _categoryQuestions)
                question.label: _questionControllers[question.id]!.text.trim(),
            },
            location: incidentLocation,
          ));
      _deleteDraft();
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
    final time = await showDialog<TimeOfDay>(
      context: context,
      builder: (_) => _ComplaintTimePicker(
        initialTime: _incidentTime ?? TimeOfDay.now(),
      ),
    );
    if (!mounted || time == null) return;
    _incidentTime = time;
    _fields[_ComplaintField.time]!.text = time.format(context);
  }

  Future<File> _draftFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/baryolink_complaint_draft.json');
  }

  Future<void> _restoreDraft() async {
    final file = await _draftFile();
    if (!await file.exists()) return;
    try {
      final data =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      final savedFields = data['fields'] as Map<String, dynamic>? ?? {};
      for (final field in _ComplaintField.values) {
        final value = savedFields[field.name];
        if (value is String) _fields[field]!.text = value;
      }
      final savedCategory = data['category'];
      if (savedCategory is String) {
        category = _Category.values.firstWhere(
          (item) => item.name == savedCategory,
          orElse: () => _Category.other,
        );
      }
      final savedOther = data['otherComplaint'];
      if (savedOther is String) _otherComplaint.text = savedOther;
      final savedAnswers = data['answers'] as Map<String, dynamic>? ?? {};
      for (final question
          in _questionsByCategory.values.expand((items) => items)) {
        final value = savedAnswers[question.id];
        if (value is String) _questionController(question).text = value;
      }
      final savedLocation = data['location'] as Map<String, dynamic>?;
      if (savedLocation != null) {
        incidentLocation = _IncidentLocation(
          address: savedLocation['address'] as String? ?? '',
          latitude: (savedLocation['latitude'] as num?)?.toDouble() ?? 10.3,
          longitude: (savedLocation['longitude'] as num?)?.toDouble() ?? 123.9,
        );
        _fields[_ComplaintField.location]!.text = incidentLocation!.address;
      }
      final savedEvidence = data['evidence'] as List<dynamic>? ?? [];
      for (final raw in savedEvidence) {
        if (raw is! Map<String, dynamic>) continue;
        final path = raw['path'];
        final typeName = raw['type'];
        if (path is! String || !await File(path).exists()) continue;
        final type = _EvidenceType.values.firstWhere(
          (item) => item.name == typeName,
          orElse: () => _EvidenceType.image,
        );
        evidence.add(_Evidence(
            path: path, type: type, caption: raw['caption'] as String? ?? ''));
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Saved draft restored.')));
      }
    } catch (_) {
      // A corrupt local draft must not prevent a new report from being filed.
    }
  }

  Future<void> _saveDraft() async {
    final file = await _draftFile();
    await file.writeAsString(jsonEncode({
      'category': category?.name,
      'otherComplaint': _otherComplaint.text.trim(),
      'fields': {
        for (final field in _ComplaintField.values) field.name: _value(field),
      },
      'answers': {
        for (final question
            in _questionsByCategory.values.expand((items) => items))
          question.id: _questionController(question).text.trim(),
      },
      if (incidentLocation != null)
        'location': {
          'address': incidentLocation!.address,
          'latitude': incidentLocation!.latitude,
          'longitude': incidentLocation!.longitude,
        },
      'evidence': [
        for (final item in evidence)
          {'path': item.path, 'type': item.type.name, 'caption': item.caption},
      ],
    }));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draft saved on this device.')));
  }

  Future<void> _deleteDraft() async {
    final file = await _draftFile();
    if (await file.exists()) await file.delete();
  }

  Future<void> _addEvidence(_EvidenceType type, ImageSource source) async {
    final picker = ImagePicker();
    final XFile? file = type == _EvidenceType.video
        ? await picker.pickVideo(source: source)
        : await picker.pickImage(
            source: source, imageQuality: 85, maxWidth: 1600);
    if (!mounted || file == null) return;
    final caption = await _captionDialog();
    if (!mounted || caption == null) return;
    setState(() => evidence
        .add(_Evidence(path: file.path, type: type, caption: caption.trim())));
  }

  Future<void> _toggleDescriptionSpeech() async {
    if (_listeningToDescription) {
      await _speech.stop();
      if (mounted) setState(() => _listeningToDescription = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if (mounted && status == 'done') {
          setState(() => _listeningToDescription = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _listeningToDescription = false);
      },
    );
    if (!available || !mounted) return;
    setState(() => _listeningToDescription = true);
    await _speech.listen(
      onResult: (result) {
        final controller = _fields[_ComplaintField.description]!;
        controller.value = controller.value.copyWith(
          text: result.recognizedWords,
          selection: TextSelection.collapsed(
            offset: result.recognizedWords.length,
          ),
        );
        if (mounted) setState(() {});
      },
    );
  }

  Future<String?> _captionDialog() async {
    final controller = TextEditingController();
    final caption = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add evidence caption'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 2,
          decoration:
              const InputDecoration(hintText: 'What does this evidence show?'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Skip')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: const Text('Add')),
        ],
      ),
    );
    controller.dispose();
    return caption;
  }

  Widget _evidenceSection() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('Supporting evidence', 15, bold: true),
          const SizedBox(height: 4),
          _label('Add at least one photo or video as supporting evidence.', 11,
              color: evidence.isEmpty ? Colors.red : _muted),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                  onPressed: () =>
                      _addEvidence(_EvidenceType.image, ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 17),
                  label: const Text('Photo')),
              OutlinedButton.icon(
                  onPressed: () =>
                      _addEvidence(_EvidenceType.image, ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 17),
                  label: const Text('Gallery')),
              OutlinedButton.icon(
                  onPressed: () =>
                      _addEvidence(_EvidenceType.video, ImageSource.camera),
                  icon: const Icon(Icons.videocam_outlined, size: 17),
                  label: const Text('Video')),
            ],
          ),
          if (evidence.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < evidence.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                    evidence[i].type == _EvidenceType.video
                        ? Icons.videocam_outlined
                        : evidence[i].type == _EvidenceType.audio
                            ? Icons.mic_none
                            : Icons.image_outlined,
                    color: _green),
                title: Text(evidence[i].caption.isEmpty
                    ? 'Evidence ${i + 1}'
                    : evidence[i].caption),
                subtitle: Text(evidence[i].type == _EvidenceType.video
                    ? 'Video attached'
                    : evidence[i].type == _EvidenceType.audio
                        ? 'Voice recording attached'
                        : 'Photo attached'),
                trailing: IconButton(
                    tooltip: 'Remove evidence',
                    onPressed: () => setState(() => evidence.removeAt(i)),
                    icon: const Icon(Icons.close)),
              ),
          ],
        ],
      );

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
              suffixIcon: field == _ComplaintField.description
                  ? IconButton(
                      tooltip: _listeningToDescription
                          ? 'Stop voice input'
                          : 'Use voice input',
                      onPressed: _toggleDescriptionSpeech,
                      icon: Icon(
                        _listeningToDescription ? Icons.stop : Icons.mic_none,
                        color: _listeningToDescription ? Colors.red : _green,
                      ),
                    )
                  : null,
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
            _input(_ComplaintField.location, onTap: _pickLocation),
            _input(_ComplaintField.people),
            _input(_ComplaintField.description),
            const SizedBox(height: 14),
            _categoryQuestionForm(),
            const SizedBox(height: 22),
            _evidenceSection(),
          ],
        ),
      );

  String _reviewValue(_ComplaintField field) =>
      _value(field).isEmpty ? 'Not specified' : _value(field);

  String get _categoryLabel => category == _Category.other
      ? 'Other: ${_otherComplaint.text.trim()}'
      : category!.title;

  List<_CategoryQuestion> get _categoryQuestions =>
      category == null ? const [] : _questionsByCategory[category] ?? const [];

  TextEditingController _questionController(_CategoryQuestion question) =>
      _questionControllers.putIfAbsent(question.id, TextEditingController.new);

  Future<void> _pickLocation() async {
    final selected = await showDialog<_IncidentLocation>(
      context: context,
      builder: (_) => _LocalMapPicker(initial: incidentLocation),
    );
    if (!mounted || selected == null) return;
    setState(() {
      incidentLocation = selected;
      _fields[_ComplaintField.location]!.text = selected.address;
    });
  }

  Future<void> _openAssistant() async {
    final result = await showDialog<_AssistantResult>(
      context: context,
      builder: (_) => const _GuidedAssistantDialog(),
    );
    if (!mounted || result == null || result.description.trim().isEmpty) return;
    final text = result.description.trim();
    final lower = text.toLowerCase();
    final suggested = result.category ??
        (lower.contains('garbage') ||
                lower.contains('waste') ||
                lower.contains('drain')
            ? _Category.garbage
            : lower.contains('property') ||
                    lower.contains('boundary') ||
                    lower.contains('neighbor')
                ? _Category.property
                : lower.contains('streetlight') ||
                        lower.contains('hazard') ||
                        lower.contains('danger')
                    ? _Category.safety
                    : lower.contains('noise') || lower.contains('music')
                        ? _Category.noise
                        : _Category.other);
    setState(() {
      category = suggested;
      _fields[_ComplaintField.description]!.text = text;
      if (result.location?.isNotEmpty == true) {
        _fields[_ComplaintField.location]!.text = result.location!;
      }
      if (result.people?.isNotEmpty == true) {
        _fields[_ComplaintField.people]!.text = result.people!;
      }
      if (result.time?.isNotEmpty == true) {
        _fields[_ComplaintField.time]!.text = result.time!;
      }
      if (result.date != null) {
        _incidentDate = result.date;
        _fields[_ComplaintField.date]!.text =
            MaterialLocalizations.of(context).formatMediumDate(result.date!);
      }
      if (suggested == _Category.other) _otherComplaint.text = text;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text('Draft prepared as ${suggested.title}. Please review it.')));
  }

  Widget _categoryQuestionForm() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('Category questions', 15, bold: true),
          const SizedBox(height: 5),
          _label('These answers help route your report correctly.', 11,
              color: _muted),
          const SizedBox(height: 14),
          for (final question in _categoryQuestions) ...[
            _label(question.label, 12, bold: true),
            const SizedBox(height: 6),
            TextFormField(
              controller: _questionController(question),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) =>
                  value?.trim().isNotEmpty == true ? null : 'Required',
              decoration: InputDecoration(
                hintText: question.hint,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E9EC))),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE5E9EC))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _green)),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      );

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
              Expanded(child: _label(_categoryLabel, 14, bold: true)),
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
        if (evidence.isNotEmpty) ...[
          const SizedBox(height: 14),
          _reviewCard(
            title: 'Supporting Evidence',
            onEdit: () => setState(() => step = 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in evidence)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                            item.type == _EvidenceType.video
                                ? Icons.videocam_outlined
                                : item.type == _EvidenceType.audio
                                    ? Icons.mic_none
                                    : Icons.image_outlined,
                            color: _green,
                            size: 19),
                        const SizedBox(width: 9),
                        Expanded(
                            child: Text(item.caption.isEmpty
                                ? 'Evidence attached'
                                : item.caption)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (_categoryQuestions.isNotEmpty) ...[
          const SizedBox(height: 14),
          _reviewCard(
            title: 'Category Answers',
            onEdit: () => setState(() => step = 2),
            child: _reviewDetails([
              for (final question in _categoryQuestions)
                (
                  question.label,
                  _questionController(question).text.trim(),
                  false,
                ),
            ]),
          ),
        ],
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
  Widget build(BuildContext context) => PopScope<_ComplaintDraft>(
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
                  if (step != 3) ...[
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
                        ][step - 1],
                        24,
                        bold: true),
                    const SizedBox(height: 8),
                  ],
                  if (step == 1) ...[
                    _label(
                        'Select the category that best describes your concern.',
                        14,
                        color: _muted),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: _openAssistant,
                      icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: const Text('Describe with guided assistant'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _green,
                        minimumSize: const Size.fromHeight(46),
                        side: const BorderSide(color: Color(0xFFE9D5FF)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                    const SizedBox(height: 18),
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
                    if (category == _Category.other) ...[
                      const SizedBox(height: 16),
                      _label('Specify your complaint', 12, bold: true),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _otherComplaint,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (_) {
                          if (error != null) setState(() => error = null);
                        },
                        decoration: InputDecoration(
                          hintText: 'Describe the complaint you want to report',
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding:
                              const EdgeInsets.fromLTRB(13, 12, 13, 13),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFE5E9EC)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide:
                                const BorderSide(color: Color(0xFFE5E9EC)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: _green),
                          ),
                        ),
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
                  OutlinedButton.icon(
                    onPressed: _saveDraft,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text('Save draft on this device'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _green,
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: Color(0xFFE9D5FF)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 10),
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

class _AssistantResult {
  const _AssistantResult({
    required this.description,
    this.category,
    this.location,
    this.people,
    this.time,
    this.date,
  });

  final String description;
  final _Category? category;
  final String? location;
  final String? people;
  final String? time;
  final DateTime? date;
}

class _AssistantMessage {
  const _AssistantMessage(this.text, {required this.fromUser});

  final String text;
  final bool fromUser;
}

class _GuidedAssistantDialog extends StatefulWidget {
  const _GuidedAssistantDialog();

  @override
  State<_GuidedAssistantDialog> createState() => _GuidedAssistantDialogState();
}

class _GuidedAssistantDialogState extends State<_GuidedAssistantDialog> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _speech = stt.SpeechToText();
  final _answers = <String, String>{};
  final _messages = <_AssistantMessage>[];
  int _questionIndex = 0;
  bool _listening = false;

  static const _questions = [
    ('description', 'What happened? Can you tell me about the problem?'),
    (
      'location',
      'Where did this happen? Include a street, purok, sitio, or landmark.'
    ),
    (
      'people',
      'Are there people involved? Share their names or describe their involvement, if known.'
    ),
    (
      'frequency',
      'When does it happen, and is it a one-time or recurring concern?'
    ),
  ];

  @override
  void initState() {
    super.initState();
    _messages.add(const _AssistantMessage(
      "Hello! I'm your AI Complaint Assistant. I'll help you file your barangay complaint. You can answer in English, Filipino, or Cebuano.",
      fromUser: false,
    ));
    _messages.add(_AssistantMessage(_questions[0].$2, fromUser: false));
  }

  @override
  void dispose() {
    _speech.stop();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _toggleSpeech() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (status) {
        if (mounted && status == 'done') setState(() => _listening = false);
      },
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    if (!available || !mounted) return;
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (result) {
        _controller.value = _controller.value.copyWith(
          text: result.recognizedWords,
          selection: TextSelection.collapsed(
            offset: result.recognizedWords.length,
          ),
        );
        if (mounted) setState(() {});
      },
    );
  }

  void _send() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    _controller.clear();
    _answers[_questions[_questionIndex].$1] = value;
    _messages.add(_AssistantMessage(value, fromUser: true));
    if (_questionIndex < _questions.length - 1) {
      _questionIndex++;
      _messages.add(
          _AssistantMessage(_questions[_questionIndex].$2, fromUser: false));
    } else {
      _messages.add(const _AssistantMessage(
        "Thank you! I've gathered the information. Review the summary below, then confirm to prepare the complaint form.",
        fromUser: false,
      ));
    }
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  _Category? _category() {
    final text = (_answers['description'] ?? '').toLowerCase();
    if (text.contains('garbage') ||
        text.contains('waste') ||
        text.contains('drain')) {
      return _Category.garbage;
    }
    if (text.contains('property') ||
        text.contains('boundary') ||
        text.contains('neighbor')) {
      return _Category.property;
    }
    if (text.contains('streetlight') ||
        text.contains('hazard') ||
        text.contains('danger')) {
      return _Category.safety;
    }
    if (text.contains('noise') ||
        text.contains('music') ||
        text.contains('loud')) {
      return _Category.noise;
    }
    return null;
  }

  String? _extractTime(String value) {
    final match = RegExp(
      r'\b(?:at\s*)?(1[0-2]|0?[1-9])(?::([0-5]\d))?\s*(am|pm)\b',
      caseSensitive: false,
    ).firstMatch(value);
    if (match == null) return null;
    final hour = match.group(1)!.padLeft(2, '0');
    final minute = (match.group(2) ?? '00').padLeft(2, '0');
    return '$hour:$minute ${match.group(3)!.toUpperCase()}';
  }

  DateTime? _extractDate(String value) {
    final match = RegExp(
      r'\b(January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sep|Sept|Oct|Nov|Dec)\s+(\d{1,2})(?:,)?\s+(\d{4})\b',
      caseSensitive: false,
    ).firstMatch(value);
    if (match == null) return null;
    const months = {
      'jan': 1,
      'january': 1,
      'feb': 2,
      'february': 2,
      'mar': 3,
      'march': 3,
      'apr': 4,
      'april': 4,
      'may': 5,
      'jun': 6,
      'june': 6,
      'jul': 7,
      'july': 7,
      'aug': 8,
      'august': 8,
      'sep': 9,
      'sept': 9,
      'september': 9,
      'oct': 10,
      'october': 10,
      'nov': 11,
      'november': 11,
      'dec': 12,
      'december': 12,
    };
    final month = months[match.group(1)!.toLowerCase()];
    if (month == null) return null;
    return DateTime.tryParse(
        '${match.group(3)}-${month.toString().padLeft(2, '0')}-${match.group(2)!.padLeft(2, '0')}');
  }

  void _confirm() {
    final description = [
      _answers['description'],
      if ((_answers['frequency'] ?? '').isNotEmpty)
        'Frequency: ${_answers['frequency']}',
    ].whereType<String>().where((item) => item.isNotEmpty).join('\n');
    Navigator.pop(
      context,
      _AssistantResult(
        description: description,
        category: _category(),
        location: _answers['location'],
        people: _answers['people'],
        time: _extractTime(_answers['frequency'] ?? '') ??
            _extractTime(_answers['description'] ?? ''),
        date: _extractDate(_answers['frequency'] ?? '') ??
            _extractDate(_answers['description'] ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final complete = _questionIndex == _questions.length - 1 &&
        _answers.length == _questions.length;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .82,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Column(
              children: [
                Row(children: [
                  const Expanded(
                    child: Text('AI complaint assistant',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w600)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ]),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return Align(
                        alignment: message.fromUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 300),
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: message.fromUser
                                ? const Color(0xFFEDE9FE)
                                : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(message.text),
                        ),
                      );
                    },
                  ),
                ),
                if (complete)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F5FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Complaint: ${_category()?.title ?? 'Other'}\n'
                      'Location: ${_answers['location']}\n'
                      'People involved: ${_answers['people']}',
                    ),
                  ),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Type your answer...',
                        border: UnderlineInputBorder(),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Voice input',
                    onPressed: _toggleSpeech,
                    icon: Icon(
                      _listening ? Icons.stop : Icons.mic_none,
                      color: _listening ? Colors.red : _green,
                    ),
                  ),
                  IconButton(
                      onPressed: _send,
                      icon: const Icon(Icons.send, color: _green)),
                ]),
                const SizedBox(height: 10),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: complete ? _confirm : null,
                    child: const Text('Use this information'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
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

class _LocalMapPicker extends StatefulWidget {
  const _LocalMapPicker({this.initial});

  final _IncidentLocation? initial;

  @override
  State<_LocalMapPicker> createState() => _LocalMapPickerState();
}

class _LocalMapPickerState extends State<_LocalMapPicker> {
  late final TextEditingController address;
  Offset pin = const Offset(.5, .45);

  @override
  void initState() {
    super.initState();
    address = TextEditingController(text: widget.initial?.address ?? '');
  }

  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  void setPin(Offset position, Size size) => setState(() {
        pin = Offset((position.dx / size.width).clamp(.08, .92),
            (position.dy / size.height).clamp(.08, .92));
      });

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final mapHeight =
        (MediaQuery.sizeOf(context).height * .24).clamp(150.0, 190.0);
    return Dialog(
      insetPadding: EdgeInsets.fromLTRB(24, 20, 24, 20 + keyboardInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Confirm incident location',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            const Text(
                'Tap or drag the pin to the incident. You can also enter a landmark below.'),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) => GestureDetector(
                onTapUp: (details) => setPin(details.localPosition,
                    Size(constraints.maxWidth, mapHeight)),
                onPanUpdate: (details) => setPin(details.localPosition,
                    Size(constraints.maxWidth, mapHeight)),
                child: SizedBox(
                  height: mapHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                          child: CustomPaint(painter: _MapGridPainter())),
                      Align(
                        alignment: Alignment(pin.dx * 2 - 1, pin.dy * 2 - 1),
                        child: const Icon(Icons.location_pin,
                            color: _green, size: 38),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: address,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                  labelText: 'Address or landmark',
                  hintText: 'Street, landmark, or area'),
            ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel')),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final value = address.text.trim();
                  if (value.isEmpty) return;
                  Navigator.pop(
                    context,
                    _IncidentLocation(
                      address: value,
                      latitude: 10.3157 + (pin.dy - .5) * .01,
                      longitude: 123.8854 + (pin.dx - .5) * .01,
                    ),
                  );
                },
                child: const Text('Confirm pin'),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xFFE8F0E9);
    canvas.drawRect(Offset.zero & size, background);
    final roads = Paint()
      ..color = Colors.white.withValues(alpha: .9)
      ..strokeWidth = 12;
    canvas.drawLine(Offset(0, size.height * .26),
        Offset(size.width, size.height * .62), roads);
    canvas.drawLine(Offset(size.width * .18, size.height),
        Offset(size.width * .76, 0), roads);
    final blocks = Paint()
      ..color = const Color(0xFFB8D1BC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var x = 18.0; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), blocks);
    }
    for (var y = 18.0; y < size.height; y += 36) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), blocks);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ComplaintTimePicker extends StatefulWidget {
  const _ComplaintTimePicker({required this.initialTime});

  final TimeOfDay initialTime;

  @override
  State<_ComplaintTimePicker> createState() => _ComplaintTimePickerState();
}

class _ComplaintTimePickerState extends State<_ComplaintTimePicker> {
  late final TextEditingController _hourController;
  late final TextEditingController _minuteController;
  late bool _isPm;

  @override
  void initState() {
    super.initState();
    final hour = widget.initialTime.hourOfPeriod == 0
        ? 12
        : widget.initialTime.hourOfPeriod;
    _hourController =
        TextEditingController(text: hour.toString().padLeft(2, '0'));
    _minuteController = TextEditingController(
        text: widget.initialTime.minute.toString().padLeft(2, '0'));
    _isPm = widget.initialTime.period == DayPeriod.pm;
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  int _parse(TextEditingController controller, int fallback, int max) {
    final value = int.tryParse(controller.text);
    return value == null ? fallback : value.clamp(0, max);
  }

  void _selectHour(int hour) {
    _hourController.text = hour.toString().padLeft(2, '0');
    _hourController.selection = TextSelection.collapsed(
      offset: _hourController.text.length,
    );
    setState(() {});
  }

  void _submit() {
    final hour = _parse(_hourController, 12, 12);
    final minute = _parse(_minuteController, 0, 59);
    final normalizedHour = hour == 12 ? 0 : hour;
    Navigator.pop(
      context,
      TimeOfDay(
        hour: normalizedHour + (_isPm ? 12 : 0),
        minute: minute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Select time'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: _timeField(_hourController, 'HH', 12)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(':', style: TextStyle(fontSize: 34)),
                  ),
                  Expanded(child: _timeField(_minuteController, 'MM', 59)),
                ],
              ),
              const SizedBox(height: 18),
              ToggleButtons(
                isSelected: [!_isPm, _isPm],
                onPressed: (index) => setState(() => _isPm = index == 1),
                borderRadius: BorderRadius.circular(10),
                selectedColor: Colors.white,
                fillColor: _green,
                children: const [
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22),
                    child: Text('AM'),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 22),
                    child: Text('PM'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Hour',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var hour = 0; hour <= 12; hour++)
                    ChoiceChip(
                      label: Text(hour.toString().padLeft(2, '0')),
                      selected: _parse(_hourController, 12, 12) == hour,
                      onSelected: (_) => _selectHour(hour),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(onPressed: _submit, child: const Text('OK')),
        ],
      );

  Widget _timeField(TextEditingController controller, String label, int max) =>
      TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: _green.withValues(alpha: .12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        onChanged: (_) => setState(() {}),
      );
}
