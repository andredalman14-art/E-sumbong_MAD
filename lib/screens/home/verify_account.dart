part of 'dashboard.dart';

class _VerifyAccount extends StatefulWidget {
  const _VerifyAccount(
      {required this.onBack, required this.service, this.pickImage});
  final ResidencyVerificationService service;
  final Future<XFile?> Function(ImageSource)? pickImage;
  final VoidCallback onBack;
  @override
  State<_VerifyAccount> createState() => _VerifyAccountState();
}

class _VerifyAccountState extends State<_VerifyAccount> {
  final fullName =
      TextEditingController(text: ResidentSession.instance.account.fullName);
  final contact = TextEditingController(
      text: ResidentSession.instance.account.mobileNumber);
  final address =
      TextEditingController(text: ResidentSession.instance.account.address);
  String? documentType;
  ResidencyId? selectedId;
  bool picking = false;
  int step = 0;

  @override
  void dispose() {
    fullName.dispose();
    contact.dispose();
    address.dispose();
    super.dispose();
  }

  void next() {
    if (step == 0) {
      if (fullName.text.trim().isEmpty ||
          Validators.mobile(contact.text) != null ||
          Validators.address(address.text) != null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Enter your full name, valid contact number, and complete residential address.')));
        return;
      }
      FocusScope.of(context).unfocus();
      setState(() => step = 1);
      return;
    }
    if (documentType == null || selectedId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Select an ID type and add a photo of your ID.')));
      return;
    }
    Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) => _VerifyReview(
                  document: documentType!,
                  fullName: fullName.text,
                  contact: contact.text,
                  address: address.text,
                  id: selectedId!,
                  service: widget.service,
                  onHome: widget.onBack,
                )));
  }

  Future<void> chooseDocument() async {
    final result = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (final type in [
                'Barangay ID',
                'National ID',
                "Driver License",
                'Voter ID',
                'Other Government ID'
              ])
                ListTile(
                    title: Text(type),
                    trailing: documentType == type
                        ? const Icon(Icons.check, color: _green)
                        : null,
                    onTap: () => Navigator.pop(context, type)),
              const SizedBox(height: 8),
            ])));
    if (result != null && mounted) setState(() => documentType = result);
  }

  Future<void> selectId() async {
    final source = await showModalBottomSheet<ImageSource>(
        context: context,
        showDragHandle: true,
        builder: (context) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Take ID Photo'),
                  onTap: () => Navigator.pop(context, ImageSource.camera)),
              ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Choose from Gallery'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery)),
            ])));
    if (source == null || !mounted) return;
    setState(() => picking = true);
    try {
      final image = await (widget.pickImage?.call(source) ??
          ImagePicker().pickImage(
              source: source,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 75,
              requestFullMetadata: false));
      if (image == null) return;
      final id = ResidencyId.fromBytes(image.name, await image.readAsBytes());
      final codec = await ui.instantiateImageCodec(id.bytes);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (mounted) setState(() => selectedId = id);
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Could not open this photo. Allow camera/photo access and try a JPG or PNG image.')));
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          leadingWidth: 60,
          leading: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: IconButton(
                  onPressed: step == 0
                      ? widget.onBack
                      : () => setState(() => step = 0),
                  style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF0F4F2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  icon: const Icon(Icons.chevron_left, color: _ink))),
          title: _label(_tr('verifyResidency'), 15, bold: true),
          actions: const [SizedBox(width: 60)]),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
          children: [
            _verificationStepper(step),
            const SizedBox(height: 20),
            if (step == 0) _personalInformation() else _residencyDocument(),
          ]));

  Widget _personalInformation() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label(_tr('stepOne'), 10, color: _green, bold: true),
        const SizedBox(height: 5),
        Row(children: [
          _softIcon(Icons.person_outline),
          const SizedBox(width: 10),
          Expanded(child: _label(_tr('personalInformation'), 20, bold: true))
        ]),
        const SizedBox(height: 8),
        _hint(_tr('residentIntro')),
        const SizedBox(height: 18),
        _field('Full Name', fullName),
        _field('Contact Number', contact),
        TextButton.icon(icon: const Icon(Icons.map_outlined), label: const Text('Choose residential address on map'),
          onPressed: () async {
            final selected = await showDialog<IncidentLocation>(context: context,
              builder: (_) => LocationPicker(searchQuery: address.text));
            if (mounted && selected != null) address.text = selected.address;
          }),
        _field('Complete Residential Address', address),
        const SizedBox(height: 14),
        _info(_tr('accurateInfo')),
        const SizedBox(height: 14),
        _primaryButton(_tr('continueDocument'), next),
      ]);

  Widget _residencyDocument() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label(_tr('stepTwo'), 10, color: _green, bold: true),
        const SizedBox(height: 5),
        Row(children: [
          _softIcon(Icons.description_outlined),
          const SizedBox(width: 10),
          Expanded(child: _label(_tr('residencyDocument'), 20, bold: true))
        ]),
        const SizedBox(height: 8),
        _hint(_tr('residentIntro')),
        const SizedBox(height: 18),
        _label(_tr('uploadProof'), 14, bold: true),
        const SizedBox(height: 4),
        _hint(
            'Select your ID type and upload a clear photo for barangay residency review.'),
        const SizedBox(height: 12),
        _field(_tr('documentType'), null,
            value: documentType ?? _tr('selectDocumentType'),
            dropdown: true,
            onTap: chooseDocument),
        const SizedBox(height: 12),
        if (selectedId != null) ...[
          ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(selectedId!.bytes,
                  height: 190,
                  fit: BoxFit.contain,
                  semanticLabel: 'Selected ID photo')),
          const SizedBox(height: 8),
          Text(selectedId!.name, style: const TextStyle(fontSize: 11)),
          TextButton.icon(
              onPressed:
                  picking ? null : () => setState(() => selectedId = null),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove ID photo')),
        ],
        OutlinedButton.icon(
            onPressed: picking ? null : selectId,
            icon: picking
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.add_photo_alternate_outlined),
            label:
                Text(selectedId == null ? 'Add ID Photo' : 'Replace ID Photo')),
        const SizedBox(height: 6),
        _hint(
            'Take a clear photo showing your name and residential address. JPG or PNG, up to 700 KB after resizing.'),
        const SizedBox(height: 14),
        _info(_tr('documentOnly')),
        const SizedBox(height: 18),
        _primaryButton(_tr('continueReview'), () {
          if (!picking) next();
        }),
      ]);

  Widget _verificationStepper(int current) => Row(children: [
        _step('1', _tr('personalInformation'), current >= 0),
        Expanded(
            child: Container(
                height: 2,
                color: current >= 1 ? _green : const Color(0xFFE2E6E9))),
        _step('2', _tr('residencyDocument'), current >= 1),
        Expanded(
            child: Container(
                height: 2,
                color: current >= 2 ? _green : const Color(0xFFE2E6E9))),
        _step('3', _tr('reviewSubmit'), current >= 2),
      ]);

  Widget _step(String number, String title, bool active) => SizedBox(
      width: 62,
      child: Column(children: [
        CircleAvatar(
            radius: 12,
            backgroundColor: active ? _green : Colors.white,
            child: _label(number, 9,
                color: active ? Colors.white : _muted, bold: true)),
        const SizedBox(height: 4),
        FittedBox(
            child: _label(title, 7,
                color: active ? _green : _muted, bold: active)),
      ]));

  Widget _field(String label, TextEditingController? controller,
      {String? value,
      bool dropdown = false,
      bool optional = false,
      VoidCallback? onTap}) {
    final child = Container(
        height: 42,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: const Color(0xFFE1E7E3)),
            borderRadius: BorderRadius.circular(9)),
        child: Row(children: [
          Expanded(
              child: controller != null
                  ? TextField(
                      controller: controller,
                      style: const TextStyle(fontSize: 11),
                      decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero))
                  : _label(value ?? '', 11,
                      color: value == null ? _muted : _ink)),
          if (optional) _label('Optional', 9, color: _muted),
          if (dropdown)
            const Icon(Icons.keyboard_arrow_down, size: 17, color: _ink),
        ]));
    return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(label, 9, color: _ink),
          const SizedBox(height: 4),
          onTap == null
              ? child
              : InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(9),
                  child: child)
        ]));
  }

  Widget _hint(String value) => Text(value,
      style: const TextStyle(fontSize: 10, height: 1.35, color: _muted));
  Widget _softIcon(IconData icon, {double size = 28}) => Container(
      width: size + 16,
      height: size + 16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: const Color(0xFFF3E8FF),
          borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: size * .55, color: _green));
  Widget _info(String value) => Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
          color: _mint,
          border: Border.all(color: const Color(0xFFE9D5FF)),
          borderRadius: BorderRadius.circular(9)),
      child: Row(children: [
        const Icon(Icons.info_outline, size: 15, color: _green),
        const SizedBox(width: 7),
        Expanded(child: _label(value, 9, color: const Color(0xFF3B5547)))
      ]));
  Widget _primaryButton(String text, VoidCallback onPressed) => SizedBox(
      height: 44,
      child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
              backgroundColor: _green,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9))),
          child: Text(text,
              style:
                  const TextStyle(fontSize: 10, fontWeight: FontWeight.w700))));
}
