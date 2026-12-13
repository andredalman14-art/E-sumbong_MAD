part of 'dashboard.dart';

Future<void> _deleteComplaintDraft(String ownerId) async {
  final directory = await getApplicationDocumentsDirectory();
  final file = File(
    '${directory.path}/${ResidentSession.draftFileName(ownerId)}',
  );
  if (await file.exists()) await file.delete();
}

enum _EvidenceType { image, video, audio }

class _Evidence {
  const _Evidence({required this.path, required this.type, this.caption = ''});

  final String path;
  final _EvidenceType type;
  final String caption;

  String get label => caption.isNotEmpty
      ? caption
      : switch (type) {
          _EvidenceType.image => _tr('photoEvidence'),
          _EvidenceType.video => _tr('videoEvidence'),
          _EvidenceType.audio => _tr('voiceEvidence'),
        };
}

class _ComplaintDraft {
  const _ComplaintDraft({
    required this.referenceNumber,
    required this.submittedAt,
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

  final String referenceNumber;
  final DateTime submittedAt;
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
  final IncidentLocation? location;
}

class _CategoryQuestion {
  const _CategoryQuestion(this.id, this.label, this.hint);

  final String id;
  final String label;
  final String hint;
}

const _questionsByCategory = <_Category, List<_CategoryQuestion>>{
  _Category.noise: [
    _CategoryQuestion(
      'noiseType',
      'What kind of noise is involved?',
      'Music, construction, vehicles, or other noise',
    ),
    _CategoryQuestion(
      'noiseSchedule',
      'When does it usually happen?',
      'For example: evenings or every weekend',
    ),
  ],
  _Category.garbage: [
    _CategoryQuestion(
      'wasteType',
      'What waste or cleanliness issue is present?',
      'For example: uncollected waste or blocked drainage',
    ),
    _CategoryQuestion(
      'collectionArea',
      'Where should it be collected?',
      'Street, landmark, or area',
    ),
  ],
  _Category.property: [
    _CategoryQuestion(
      'propertyIssue',
      'What property issue should be reviewed?',
      'Boundary, access, damage, or another issue',
    ),
    _CategoryQuestion(
      'otherParty',
      'Who else is involved?',
      'Name or description, if known',
    ),
  ],
  _Category.safety: [
    _CategoryQuestion(
      'hazardType',
      'What hazard is present?',
      'For example: damaged streetlight or exposed wire',
    ),
    _CategoryQuestion(
      'immediateRisk',
      'Is there an immediate risk to people?',
      'Describe who may be affected and why',
    ),
  ],
  _Category.other: [
    _CategoryQuestion(
      'otherImpact',
      'Who or what is affected?',
      'Describe the people, property, or area affected',
    ),
  ],
};

enum _Category {
  noise('Noise', 'Loud music, noise, and disturbances', 'noise'),
  garbage(
    'Garbage / Cleanliness',
    'Waste, drainage, and sanitation concerns',
    'garbage',
  ),
  property(
    'Property Disputes',
    'Boundary and neighborhood disputes',
    'property',
  ),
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
  fullName('Full Name'),
  contact('Contact Number'),
  address('Complete Address'),
  purok('Purok / Location'),
  date('Date of Incident'),
  time('Time of Incident'),
  location('Location of Incident', hint: 'Street, landmark, or area'),
  people('Person(s) Involved', hint: 'If known'),
  description(
    'Description of Complaint',
    hint: 'Describe what happened and any helpful details...',
  );

  const _ComplaintField(this.label, {this.hint});

  static const residentFields = [fullName, contact, address, purok];

  final String label;
  final String? hint;
}

class _SubmitComplaintState extends State<_SubmitComplaint> {
  final _ownerId = ResidentSession.instance.userId;
  String? _submissionReference;
  DateTime? _submissionDate;
  final _formKey = GlobalKey<FormState>();
  final _fields = {
    for (final field in _ComplaintField.values) field: TextEditingController(),
  };
  // Both steps edit the same description; submission never joins two versions.
  TextEditingController get _otherComplaint =>
      _fields[_ComplaintField.description]!;
  final _questionControllers = <String, TextEditingController>{};
  final _speech = stt.SpeechToText();
  final _audioRecorder = AudioRecorder();
  final List<_Evidence> evidence = [];
  IncidentLocation? incidentLocation;
  bool _listeningToDescription = false;
  bool _speechFallbackNoticeShown = false;
  bool _pickingEvidence = false;
  bool _savingDraft = false;
  bool _recordingEvidence = false;
  Duration _recordingDuration = Duration.zero;
  Timer? _recordingTimer;
  DateTime? _incidentDate;
  TimeOfDay? _incidentTime;
  _Category? category;
  int step = 1;
  String? error;

  @override
  void initState() {
    super.initState();
    final account = ResidentSession.instance.account;
    _fields[_ComplaintField.fullName]!.text = account.fullName;
    _fields[_ComplaintField.contact]!.text = account.mobileNumber;
    _fields[_ComplaintField.address]!.text = account.address;
    _fields[_ComplaintField.purok]!.text = account.purok;
    _restoreDraft();
  }

  String _value(_ComplaintField field) => _fields[field]!.text.trim();

  @override
  void dispose() {
    _recordingTimer?.cancel();
    unawaited(_disposeAudioRecorder());
    for (final controller in _fields.values) {
      controller.dispose();
    }
    for (final controller in _questionControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _disposeAudioRecorder() async {
    if (_recordingEvidence) await _audioRecorder.cancel();
    await _audioRecorder.dispose();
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

  Future<void> advance() async {
    if (_pickingEvidence || _savingDraft) return;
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
      final missingQuestion = _categoryQuestions.any(
        (question) =>
            _questionControllers[question.id]?.text.trim().isEmpty ?? true,
      );
      if (missingQuestion) {
        setState(() => error = 'Please answer the category questions.');
        return;
      }
      if (evidence.isEmpty) {
        setState(
          () => error =
              'Add a photo, video, or voice note under Supporting evidence.',
        );
        return;
      }
    }
    if (step == 3) {
      _savingDraft = true;
      try {
        _submissionReference ??= ComplaintService.newReferenceNumber(
          DateTime.now(),
        );
        _submissionDate ??= DateTime.now();
        await _writeDraft();
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Could not save this report on your device. Try again.',
              ),
            ),
          );
        }
        return;
      } finally {
        _savingDraft = false;
      }
      if (!mounted || _ownerId != ResidentSession.instance.userId) return;
      Navigator.pop(
        context,
        _ComplaintDraft(
          referenceNumber: _submissionReference!,
          submittedAt: _submissionDate!,
          category: _categoryLabel,
          description: _complaintDescription,
          residentName: _value(_ComplaintField.fullName),
          contactNumber: _value(_ComplaintField.contact),
          address: _value(_ComplaintField.address),
          purok: _value(_ComplaintField.purok),
          incidentDate:
              DateTime.tryParse(_value(_ComplaintField.date)) ?? DateTime.now(),
          incidentTime: _value(_ComplaintField.time),
          incidentLocation: _value(_ComplaintField.location),
          evidence: List.unmodifiable(evidence),
          answers: {
            for (final question in _categoryQuestions)
              question.label: _questionControllers[question.id]!.text.trim(),
          },
          location: incidentLocation,
        ),
      );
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
    _fields[_ComplaintField.date]!.text = MaterialLocalizations.of(context)
        .formatMediumDate(date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _incidentTime ?? TimeOfDay.now(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );
    if (!mounted || time == null) return;
    _incidentTime = time;
    _fields[_ComplaintField.time]!.text = MaterialLocalizations.of(context)
        .formatTimeOfDay(time, alwaysUse24HourFormat: false);
  }

  Future<File> _draftFile() async {
    if (_ownerId == null || _ownerId != ResidentSession.instance.userId) {
      throw const AuthException('Sign in to access your complaint draft.');
    }
    final directory = await getApplicationDocumentsDirectory();
    return File(
      '${directory.path}/${ResidentSession.draftFileName(_ownerId!)}',
    );
  }

  Future<void> _restoreDraft() async {
    if (_ownerId == null) return;
    final file = await _draftFile();
    if (!await file.exists()) return;
    try {
      final data =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      if (!mounted || _ownerId != ResidentSession.instance.userId) return;
      final savedFields = data['fields'] as Map<String, dynamic>? ?? {};
      for (final field in _ComplaintField.values) {
        final value = savedFields[field.name];
        if (value is String) _fields[field]!.text = value;
      }
      final savedCategory = data['category'];
      final savedReference = data['submissionReference'];
      if (savedReference is String) _submissionReference = savedReference;
      final savedSubmittedAt = data['submissionDate'];
      if (savedSubmittedAt is String) {
        _submissionDate = DateTime.tryParse(savedSubmittedAt);
      }
      if (savedCategory is String) {
        category = _Category.values.firstWhere(
          (item) => item.name == savedCategory,
          orElse: () => _Category.other,
        );
      }
      final savedOther = data['otherComplaint'];
      if (savedOther is String && _otherComplaint.text.trim().isEmpty) {
        _otherComplaint.text = savedOther;
      }
      final savedAnswers = data['answers'] as Map<String, dynamic>? ?? {};
      for (final question in _questionsByCategory.values.expand(
        (items) => items,
      )) {
        final value = savedAnswers[question.id];
        if (value is String) _questionController(question).text = value;
      }
      final savedLocation = data['location'] as Map<String, dynamic>?;
      if (savedLocation != null) {
        incidentLocation = IncidentLocation(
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
        evidence.add(
          _Evidence(
            path: path,
            type: type,
            caption: raw['caption'] as String? ?? '',
          ),
        );
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Saved draft restored.')));
      }
    } catch (_) {
      // A corrupt local draft must not prevent a new report from being filed.
    }
  }

  Future<void> _writeDraft() async {
    final file = await _draftFile();
    await file.writeAsString(
      jsonEncode({
        if (_submissionReference != null)
          'submissionReference': _submissionReference,
        if (_submissionDate != null)
          'submissionDate': _submissionDate!.toIso8601String(),
        'category': category?.name,
        'fields': {
          for (final field in _ComplaintField.values) field.name: _value(field),
        },
        'answers': {
          for (final question in _questionsByCategory.values.expand(
            (items) => items,
          ))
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
            {
              'path': item.path,
              'type': item.type.name,
              'caption': item.caption,
            },
        ],
      }),
    );
  }

  Future<void> _saveDraft() async {
    try {
      await _writeDraft();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save your draft. Check device storage and try again.',
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft saved on this device.')),
    );
  }

  Future<void> _addEvidence([_EvidenceType? cameraType]) async {
    if (_pickingEvidence) return;
    setState(() => _pickingEvidence = true);
    FocusScope.of(context).unfocus();
    final picker = ImagePicker();
    try {
      final file = await (switch (cameraType) {
        _EvidenceType.image => picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          maxWidth: 1600,
        ),
        _EvidenceType.video => picker.pickVideo(source: ImageSource.camera),
        _ => picker.pickMedia(),
      });
      if (file == null || !mounted) return;

      final mimeType = file.mimeType ?? lookupMimeType(file.path);
      final type =
          cameraType ??
          switch (mimeType?.split('/').first) {
            'video' => _EvidenceType.video,
            'image' => _EvidenceType.image,
            _ => throw const FormatException('Choose a photo or video file.'),
          };

      // Save a private copy because picker files are temporary.
      final documents = await getApplicationDocumentsDirectory();
      if (_ownerId == null || _ownerId != ResidentSession.instance.userId) {
        throw const AuthException('Sign in to attach evidence.');
      }
      final storage = await Directory(
        '${documents.path}/complaint_evidence/${Uri.encodeComponent(_ownerId!)}',
      ).create(recursive: true);
      final attachment = await storage.createTemp('attachment_');
      final name = Uri.file(file.path).pathSegments.last;
      final saved = await File(file.path).copy('${attachment.path}/$name');
      if (!mounted) return;
      setState(() {
        evidence.add(_Evidence(path: saved.path, type: type));
        error = null;
      });
    } catch (exception) {
      if (!mounted) return;
      final message = exception is FormatException
          ? exception.message
          : 'Could not attach the file. Try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _pickingEvidence = false);
    }
  }

  Future<void> _editEvidenceCaption(_Evidence item) async {
    final caption = await showDialog<String>(
      context: context,
      builder: (context) => _EvidenceCaptionDialog(caption: item.caption),
    );
    if (caption == null || !mounted) return;
    final index = evidence.indexOf(item);
    if (index < 0) return;
    final updated = _Evidence(
      path: item.path,
      type: item.type,
      caption: caption,
    );
    setState(() => evidence[index] = updated);
    try {
      await _writeDraft();
    } catch (_) {
      if (mounted) {
        setState(() => evidence[index] = item);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save the caption. Please try again.'),
          ),
        );
      }
    }
  }

  Future<void> _toggleEvidenceRecording() async {
    if (_pickingEvidence) return;
    if (_recordingEvidence) {
      try {
        final path = await _audioRecorder.stop();
        _recordingTimer?.cancel();
        if (mounted) {
          setState(() => _recordingEvidence = false);
          if (path != null && await File(path).exists()) {
            setState(
              () => evidence.add(
                _Evidence(path: path, type: _EvidenceType.audio),
              ),
            );
            await _writeDraft();
          }
        }
      } catch (_) {
        if (mounted) {
          setState(() => _recordingEvidence = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not save the voice recording. Try again.'),
            ),
          );
        }
      }
      return;
    }

    try {
      if (!await _audioRecorder.hasPermission()) {
        throw const AuthException(
          'Allow microphone access to record a voice note.',
        );
      }
      final documents = await getApplicationDocumentsDirectory();
      if (_ownerId == null || _ownerId != ResidentSession.instance.userId) {
        throw const AuthException('Sign in to attach evidence.');
      }
      final directory = await Directory(
        '${documents.path}/complaint_evidence/${Uri.encodeComponent(_ownerId!)}',
      ).create(recursive: true);
      final path =
          '${directory.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _audioRecorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc),
        path: path,
      );
      if (!mounted) return;
      setState(() {
        _recordingEvidence = true;
        _recordingDuration = Duration.zero;
      });
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _recordingDuration += const Duration(seconds: 1));
        }
      });
    } catch (error) {
      if (mounted) {
        final message = error is AuthException
            ? error.message
            : 'Could not start recording. Check microphone permission and try again.';
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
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
    String? localeId;
    try {
      localeId = await _speechLocaleForAppLanguage(_speech);
    } catch (_) {
      localeId = null;
    }
    if (!mounted) return;
    _showSpeechFallbackNotice(
      context,
      localeId,
      _speechFallbackNoticeShown,
      () => setState(() => _speechFallbackNoticeShown = true),
    );
    setState(() => _listeningToDescription = true);
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(localeId: localeId),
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

  Widget _evidenceSection() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label('Supporting evidence', 15, bold: true),
      const SizedBox(height: 4),
      _label(
        'Add a photo, video, or voice note as supporting evidence.',
        11,
        color: evidence.isEmpty ? Colors.red : _muted,
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _pickingEvidence
                ? null
                : () => _addEvidence(_EvidenceType.image),
            icon: const Icon(Icons.camera_alt_outlined, size: 17),
            label: const Text('Photo'),
          ),
          OutlinedButton.icon(
            onPressed: _pickingEvidence ? null : () => _addEvidence(),
            icon: const Icon(Icons.photo_library_outlined, size: 17),
            label: const Text('Gallery'),
          ),
          OutlinedButton.icon(
            onPressed: _pickingEvidence
                ? null
                : () => _addEvidence(_EvidenceType.video),
            icon: const Icon(Icons.videocam_outlined, size: 17),
            label: const Text('Video'),
          ),
          OutlinedButton.icon(
            onPressed: _pickingEvidence ? null : _toggleEvidenceRecording,
            icon: Icon(_recordingEvidence ? Icons.stop : Icons.mic),
            label: Text(
              _recordingEvidence
                  ? 'Stop recording (${_recordingDuration.inMinutes.toString().padLeft(2, '0')}:${(_recordingDuration.inSeconds % 60).toString().padLeft(2, '0')})'
                  : 'Record voice note',
            ),
          ),
        ],
      ),
      if (_pickingEvidence) const LinearProgressIndicator(),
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
          child: Container(
            decoration: multiline
                ? BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E9EC)),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _fields[field],
                  readOnly: onTap != null,
                  onTap: onTap,
                  keyboardType: switch (field) {
                    _ComplaintField.contact => TextInputType.phone,
                    _ComplaintField.description => TextInputType.multiline,
                    _ => TextInputType.text,
                  },
                  textInputAction: multiline
                      ? TextInputAction.newline
                      : TextInputAction.next,
                  maxLines: multiline ? 5 : 1,
                  style: const TextStyle(
                    color: textColor,
                    fontSize: 13,
                    height: 18 / 13,
                  ),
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
                        : const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 14,
                          ),
                    border: multiline ? InputBorder.none : border,
                    enabledBorder: multiline ? InputBorder.none : border,
                    focusedBorder: multiline
                        ? InputBorder.none
                        : border.copyWith(
                            borderSide: const BorderSide(color: _green),
                          ),
                    errorBorder: border.copyWith(
                      borderSide: BorderSide(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    suffixIcon: field == _ComplaintField.description
                        ? IconButton(
                            tooltip: _listeningToDescription
                                ? 'Stop voice input'
                                : '${_tr('voiceLanguageFollowsApp')} (${AppLanguageController.instance.current.label})',
                            onPressed: _toggleDescriptionSpeech,
                            icon: Icon(
                              _listeningToDescription
                                  ? Icons.stop
                                  : Icons.mic_none,
                              color: _listeningToDescription
                                  ? Colors.red
                                  : _green,
                            ),
                          )
                        : null,
                  ),
                ),
                if (multiline && evidence.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(13, 0, 13, 12),
                    child: _EvidencePreviews(
                      items: evidence,
                      onCaption: _editEvidenceCaption,
                      onRemove: (item) => setState(() => evidence.remove(item)),
                    ),
                  ),
              ],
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

  String _reviewValue(_ComplaintField field) {
    final value = field == _ComplaintField.description
        ? _complaintDescription
        : _value(field);
    return value.isEmpty ? 'Not specified' : value;
  }

  String get _complaintDescription => _value(_ComplaintField.description);

  String get _categoryLabel => category == _Category.other
      ? ComplaintCategoryClassifier.classify(_complaintDescription)
      : category!.title;

  _Category _suggestCategory(String description) {
    final title = ComplaintCategoryClassifier.classify(description);
    return _Category.values.firstWhere((value) => value.title == title);
  }

  List<_CategoryQuestion> get _categoryQuestions =>
      category == null ? const [] : _questionsByCategory[category] ?? const [];

  TextEditingController _questionController(_CategoryQuestion question) =>
      _questionControllers.putIfAbsent(question.id, TextEditingController.new);

  Future<void> _pickLocation() async {
    final selected = await showDialog<IncidentLocation>(
      context: context,
      builder: (_) => LocationPicker(initial: incidentLocation),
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
    final suggested = result.category ?? _suggestCategory(text);
    setState(() {
      category = suggested;
      _fields[_ComplaintField.description]!.text = text;
      if (result.location?.isNotEmpty == true) {
        _fields[_ComplaintField.location]!.text = result.location!;
      }
      if (result.exactLocation != null) {
        incidentLocation = result.exactLocation;
        _fields[_ComplaintField.location]!.text = result.exactLocation!.address;
      }
      if (result.people?.isNotEmpty == true) {
        _fields[_ComplaintField.people]!.text = result.people!;
      }
      if (result.time?.isNotEmpty == true) {
        _fields[_ComplaintField.time]!.text = result.time!;
      }
      if (result.date != null) {
        _incidentDate = result.date;
        _fields[_ComplaintField.date]!.text = MaterialLocalizations.of(context)
            .formatMediumDate(result.date!);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Draft prepared as ${suggested.title}. Please review it.',
        ),
      ),
    );
  }

  Widget _categoryQuestionForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _label('Category questions', 15, bold: true),
      const SizedBox(height: 5),
      _label(
        'These answers help route your report correctly.',
        11,
        color: _muted,
      ),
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
              borderSide: const BorderSide(color: Color(0xFFE5E9EC)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFE5E9EC)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _green),
            ),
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
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: italic ? const Color(0xFF9AA2AC) : _ink,
                  fontStyle: italic ? FontStyle.italic : FontStyle.normal,
                  fontWeight: italic ? FontWeight.w400 : FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _reviewCard({
    required String title,
    required VoidCallback onEdit,
    required Widget child,
  }) => Container(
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
              child: Text(
                title.toUpperCase(),
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.05,
                ),
              ),
            ),
            TextButton(
              onPressed: onEdit,
              style: TextButton.styleFrom(
                foregroundColor: _green,
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Edit',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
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
    final categoryData = _Category.values.firstWhere(
      (value) => value.title == _categoryLabel,
    );
    final description = _reviewValue(_ComplaintField.description);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'STEP 3 OF 3',
          style: TextStyle(
            color: _green,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        _label('Review & Submit', 24, bold: true),
        const SizedBox(height: 6),
        _label(
          'Please review your details before submitting.',
          14,
          color: _muted,
        ),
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
                  borderRadius: BorderRadius.circular(12),
                ),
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
                  false,
                ),
                ('Location', _reviewValue(_ComplaintField.location), false),
                (
                  'Persons Involved',
                  _reviewValue(_ComplaintField.people),
                  _value(_ComplaintField.people).isEmpty,
                ),
              ]),
              const Divider(height: 1, thickness: 1, color: Color(0xFFF1F3F5)),
              Padding(
                padding: const EdgeInsets.only(top: 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Description',
                      style: TextStyle(fontSize: 12, color: _muted),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      description,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                    if (evidence.isNotEmpty)
                      _EvidencePreviews(
                        items: evidence,
                        onCaption: _editEvidenceCaption,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
                  color: _green,
                ),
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
                  borderRadius: BorderRadius.circular(12),
                ),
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
                Text(
                  'STEP $step OF 3',
                  style: const TextStyle(
                    color: _green,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                _label(
                  ['What can we help with?', 'Complaint information'][step - 1],
                  24,
                  bold: true,
                ),
                const SizedBox(height: 8),
              ],
              if (step == 1) ...[
                _label(
                  'Select the category that best describes your concern.',
                  14,
                  color: _muted,
                ),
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
                      borderRadius: BorderRadius.circular(14),
                    ),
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
                      contentPadding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E9EC)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE5E9EC)),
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
                const Text(
                  'Provide complete and accurate information.',
                  style: TextStyle(fontSize: 14, color: _muted),
                ),
                const SizedBox(height: 28),
                _informationForm(),
              ],
              if (step == 3) _reviewStep(),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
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
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: advance,
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (step == 3) ...[
                      const Icon(
                        Icons.send_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                    ],
                    _label(
                      [
                        'Continue',
                        'Review Complaint',
                        'Submit Complaint',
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
                  child: const Icon(Icons.check, color: Colors.white, size: 34),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Complaint Submitted',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _ink,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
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
                  const Text(
                    'REFERENCE NUMBER',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: ticket.id));
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Copied!')),
                        );
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        ticket.id,
                        style: const TextStyle(
                          color: _green,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .45,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Save this reference number to track your complaint.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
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
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${const ['Barangay Officials will review your complaint.', 'You will receive notifications as the status updates.', 'You can track progress anytime from My Complaints.'].indexOf(entry) + 1}',
                              style: const TextStyle(
                                color: _green,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                entry,
                                style: const TextStyle(
                                  color: Color(0xFF4A5158),
                                  fontSize: 13,
                                  height: 1.35,
                                ),
                              ),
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
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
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
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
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
          color: Color(0x0A1A0A3D),
          blurRadius: 12,
          offset: Offset(0, 4),
        ),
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
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 1; i <= 3; i++) ...[
          if (i > 1)
            Container(
              width: 58,
              height: 2,
              color: i - 1 <= step ? _green : const Color(0xFFE2E6E9),
            ),
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i <= step ? _green : Colors.white,
              border: Border.all(
                color: i <= step ? _green : const Color(0xFFD5DCE0),
              ),
            ),
            child: i < step
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : _label(
                    '$i',
                    12,
                    color: i == step ? Colors.white : _muted,
                    bold: true,
                  ),
          ),
        ],
      ],
    ),
  );
}

class _AssistantResult {
  const _AssistantResult({
    required this.description,
    this.category,
    this.location,
    this.exactLocation,
    this.people,
    this.time,
    this.date,
  });

  final String description;
  final _Category? category;
  final String? location;
  final IncidentLocation? exactLocation;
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
  String? _currentQuestion = 'description';
  bool _listening = false;
  bool _thinking = false;
  bool _speechFallbackNoticeShown = false;
  bool _aiFallbackNoticeShown = false;
  bool _askedForTiming = false;
  int _locationRevision = 0;
  IncidentLocation? _selectedLocation;
  _Category? _categoryOverride;

  static const _reviewFields = [
    ('description', 'Complaint description'),
    ('location', 'Location or landmark'),
    ('frequency', 'Date and approximate time'),
    ('people', 'People involved (optional)'),
  ];

  @override
  void initState() {
    super.initState();
    GuidedAssistantAi.warmUp();
    _messages.add(_AssistantMessage(_tr('assistantWelcome'), fromUser: false));
    _messages.add(_AssistantMessage(_tr('assistantDescribe'), fromUser: false));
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
    String? localeId;
    try {
      localeId = await _speechLocaleForAppLanguage(_speech);
    } catch (_) {
      localeId = null;
    }
    if (!mounted) return;
    _showSpeechFallbackNotice(
      context,
      localeId,
      _speechFallbackNoticeShown,
      () => setState(() => _speechFallbackNoticeShown = true),
    );
    setState(() => _listening = true);
    await _speech.listen(
      listenOptions: stt.SpeechListenOptions(localeId: localeId),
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

  Future<void> _chooseLocation() async {
    final searchQuery = _currentQuestion == 'location'
        ? _controller.text.trim()
        : '';
    final location = await Navigator.push<IncidentLocation>(
      context,
      MaterialPageRoute(
        builder: (_) => LocationPicker(
          searchQuery: searchQuery.isEmpty ? null : searchQuery,
        ),
      ),
    );
    if (!mounted || location == null) return;
    final answeringLocation = _currentQuestion == 'location';
    setState(() {
      _selectedLocation = location;
      _answers['location'] = location.address;
      _locationRevision++;
      if (answeringLocation) {
        _controller.clear();
        _messages.add(_AssistantMessage(location.address, fromUser: true));
      }
    });
    if (answeringLocation) {
      _askForNextMissingDetail();
      setState(() {});
      _scrollToLatest();
    }
  }

  Future<void> _send() async {
    final value = _controller.text.trim();
    final question = _currentQuestion;
    if (value.isEmpty || question == null) return;
    _controller.clear();
    _answers[question] = _isUnknownAnswer(value) ? '' : value;
    _messages.add(_AssistantMessage(value, fromUser: true));
    final hadLocation = (_answers['location'] ?? '').trim().isNotEmpty;
    final useAi = GuidedAssistantAi.configured && !_isUnknownAnswer(value);
    final guessedLocation = question == 'description'
        ? _extractLocationMention(value)
        : null;
    if (!useAi && guessedLocation != null) {
      _answers['location'] = guessedLocation;
    }
    setState(() => _thinking = useAi);

    GuidedAssistantReply? aiReply;
    if (useAi) {
      _scrollToLatest();
      aiReply = await GuidedAssistantAi.respond(
        question: question,
        answer: value,
        history: _recentConversation(),
        knownAnswers: Map.of(_answers),
        language: AppLanguageController.instance.current.label,
      );
      if (!mounted) return;

      if (aiReply != null) {
        for (final entry in aiReply.fields.entries) {
          if ((_answers[entry.key] ?? '').trim().isEmpty) {
            _answers[entry.key] = entry.value;
          }
        }
      }
      if (aiReply == null && !_aiFallbackNoticeShown) {
        _messages.add(
          _AssistantMessage(_tr('assistantOffline'), fromUser: false),
        );
        _aiFallbackNoticeShown = true;
      }
    }

    if (question == 'description' &&
        (_answers['location'] ?? '').trim().isEmpty &&
        guessedLocation != null) {
      _answers['location'] = guessedLocation;
    }
    if (!hadLocation && (_answers['location'] ?? '').trim().isNotEmpty) {
      _messages.add(
        _AssistantMessage(_tr('assistantFoundLocation'), fromUser: false),
      );
    }
    _askForNextMissingDetail(acknowledgement: aiReply?.reply);
    setState(() => _thinking = false);
    _scrollToLatest();
  }

  void _scrollToLatest() {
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

  List<Map<String, String>> _recentConversation() {
    final currentMessageIndex = _messages.length - 1;
    final firstMessageIndex = currentMessageIndex > 3
        ? currentMessageIndex - 3
        : 0;
    return [
      for (var index = firstMessageIndex; index < currentMessageIndex; index++)
        {
          'role': _messages[index].fromUser ? 'user' : 'assistant',
          'content': _messages[index].text.length <= 240
              ? _messages[index].text
              : '${_messages[index].text.substring(0, 237).trimRight()}…',
        },
    ];
  }

  bool _isUnknownAnswer(String answer) => const {
    'no',
    'hindi',
    'wala',
    'dili',
    'unknown',
    'not sure',
    'not known',
    'n/a',
    'none',
    "don't know",
    'not applicable',
    'i do not know',
    'hindi ko alam',
    'di ko alam',
    'hindi alam',
    'dili ko kahibalo',
    'dili ko sure',
    'wala ko kabalo',
    'wala ko kahibalo',
    'ambot',
  }.contains(answer.trim().toLowerCase());

  String? _extractLocationMention(String description) {
    final patterns = [
      RegExp(
        r'\b((?:purok|sitio|barangay|brgy\.?|street|st\.?|road|rd\.?|avenue|ave\.?|plaza|school|court|market|bridge)\s+[^,.!?;\n]{1,70})',
        caseSensitive: false,
      ),
      RegExp(
        r'\b(?:in front of|across from|malapit sa|duol sa|tapad sa|near|beside|along|outside|at|sa)\s+([^,.!?;\n]{2,80})',
        caseSensitive: false,
      ),
    ];
    String? extracted;
    for (final pattern in patterns) {
      for (final match in pattern.allMatches(description)) {
        final place = match.group(1)?.trim();
        if (place == null ||
            RegExp(
              r'^(?:night|morning|evening|noon|midnight)\b',
              caseSensitive: false,
            ).hasMatch(place) ||
            RegExp(
              r'^(?:around|about)\s+\d',
              caseSensitive: false,
            ).hasMatch(place) ||
            _extractTime(place) != null) {
          continue;
        }
        extracted = place;
      }
    }
    return extracted;
  }

  void _askForNextMissingDetail({String? acknowledgement}) {
    if (acknowledgement != null && acknowledgement.isNotEmpty) {
      _messages.add(_AssistantMessage(acknowledgement, fromUser: false));
    }
    if (!_answers.containsKey('location')) {
      _currentQuestion = 'location';
      _messages.add(
        _AssistantMessage(_tr('assistantLocation'), fromUser: false),
      );
      return;
    }

    final description = _answers['description'] ?? '';
    final timing = _answers['frequency'] ?? '';
    final dateMissing =
        _extractDate(description) == null && _extractDate(timing) == null;
    final timeMissing =
        _extractTime(description) == null && _extractTime(timing) == null;
    if (!_askedForTiming && (dateMissing || timeMissing)) {
      _askedForTiming = true;
      _currentQuestion = 'frequency';
      final prompt = dateMissing && timeMissing
          ? _tr('assistantDateTime')
          : dateMissing
          ? _tr('assistantDateOnly')
          : _tr('assistantTimeOnly');
      _messages.add(_AssistantMessage(prompt, fromUser: false));
      return;
    }

    _currentQuestion = null;
    _messages.add(
      _AssistantMessage(_tr('assistantReadyToReview'), fromUser: false),
    );
  }

  _Category _category() {
    if (_categoryOverride != null) return _categoryOverride!;
    final title = ComplaintCategoryClassifier.classify(
      _answers['description'] ?? '',
    );
    return _Category.values.firstWhere((value) => value.title == title);
  }

  String? _extractTime(String value) {
    final match = RegExp(
      r'\b(?:at\s*)?(1[0-2]|0?[1-9])(?::([0-5]\d))?\s*(am|pm)\b',
      caseSensitive: false,
    ).firstMatch(value);
    if (match == null) {
      final twentyFourHour = RegExp(r'\b([01]?\d|2[0-3]):([0-5]\d)\b')
          .firstMatch(value);
      if (twentyFourHour == null) return null;
      return '${twentyFourHour.group(1)!.padLeft(2, '0')}:${twentyFourHour.group(2)}';
    }
    final hour = match.group(1)!.padLeft(2, '0');
    final minute = (match.group(2) ?? '00').padLeft(2, '0');
    return '$hour:$minute ${match.group(3)!.toUpperCase()}';
  }

  DateTime? _extractDate(String value) {
    final isoDate = RegExp(r'\b(\d{4}-\d{2}-\d{2})\b').firstMatch(value);
    if (isoDate != null) return DateTime.tryParse(isoDate.group(1)!);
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
      '${match.group(3)}-${month.toString().padLeft(2, '0')}-${match.group(2)!.padLeft(2, '0')}',
    );
  }

  void _confirm() {
    final description = [
      _answers['description'],
      if ((_answers['frequency'] ?? '').trim().isNotEmpty)
        'Incident timing: ${_answers['frequency']}',
    ].whereType<String>().where((item) => item.isNotEmpty).join('\n');
    Navigator.pop(
      context,
      _AssistantResult(
        description: description,
        category: _category(),
        location: _answers['location'],
        exactLocation: _selectedLocation,
        people: (_answers['people']?.trim().isEmpty ?? true)
            ? null
            : _answers['people'],
        time:
            _extractTime(_answers['frequency'] ?? '') ??
            _extractTime(_answers['description'] ?? ''),
        date:
            _extractDate(_answers['frequency'] ?? '') ??
            _extractDate(_answers['description'] ?? ''),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final complete = _currentQuestion == null;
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
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Guided complaint assistant',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _messages.length + (_thinking ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_thinking && index == _messages.length) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(_tr('assistantThinking')),
                              ],
                            ),
                          ),
                        );
                      }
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<_Category>(
                          initialValue: _category(),
                          decoration: const InputDecoration(
                            labelText: 'Suggested category',
                          ),
                          items: _Category.values
                              .map(
                                (item) => DropdownMenuItem(
                                  value: item,
                                  child: Text(item.title),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _categoryOverride = value),
                        ),
                        for (final question in _reviewFields)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: TextFormField(
                              key: ValueKey(
                                question.$1 == 'location'
                                    ? 'location-$_locationRevision'
                                    : question.$1,
                              ),
                              initialValue: _answers[question.$1] ?? '',
                              decoration: InputDecoration(
                                labelText: question.$2,
                                suffixIcon: question.$1 == 'location'
                                    ? IconButton(
                                        tooltip: _tr('chooseLocationOnMap'),
                                        onPressed: _chooseLocation,
                                        icon: const Icon(Icons.map_outlined),
                                      )
                                    : null,
                              ),
                              onChanged: (value) =>
                                  _answers[question.$1] = value,
                            ),
                          ),
                      ],
                    ),
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        enabled: !complete && !_thinking,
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
                    if (_currentQuestion == 'location')
                      IconButton(
                        tooltip: _tr('chooseLocationOnMap'),
                        onPressed: _thinking ? null : _chooseLocation,
                        icon: const Icon(Icons.map_outlined, color: _green),
                      ),
                    IconButton(
                      tooltip:
                          '${_tr('voiceLanguageFollowsApp')} (${AppLanguageController.instance.current.label})',
                      onPressed: complete || _thinking ? null : _toggleSpeech,
                      icon: Icon(
                        _listening ? Icons.stop : Icons.mic_none,
                        color: _listening ? Colors.red : _green,
                      ),
                    ),
                    IconButton(
                      onPressed: complete || _thinking ? null : _send,
                      icon: const Icon(Icons.send, color: _green),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: complete ? _confirm : null,
                      child: const Text('Confirm and prepare report'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.option,
    required this.selected,
    required this.onTap,
  });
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
          width: selected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: _icon('filing_${option.icon}', 20, _green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label(option.title, 14, bold: true),
                    const SizedBox(height: 3),
                    _label(option.subtitle, 11, color: _muted),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? _green : Colors.white,
                  border: Border.all(
                    color: selected ? _green : const Color(0xFFCFD6DC),
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? const CircleAvatar(
                        radius: 4,
                        backgroundColor: Colors.white,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
