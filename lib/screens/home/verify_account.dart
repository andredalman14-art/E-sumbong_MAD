part of 'dashboard.dart';

class _VerifyAccount extends StatefulWidget {
  const _VerifyAccount({required this.onBack});
  final VoidCallback onBack;
  @override
  State<_VerifyAccount> createState() => _VerifyAccountState();
}

class _VerifyAccountState extends State<_VerifyAccount> {
  final fullName = TextEditingController(text: 'Maria L. Santos');
  final contact = TextEditingController(text: '09XX XXX XXXX');
  final address =
      TextEditingController(text: '124 Mabini Street, Barangay Poblacion');
  final length = TextEditingController(text: '8 years');
  String purok = 'Purok 4';
  String? documentType;
  bool uploaded = false;
  int step = 0;

  @override
  void dispose() {
    fullName.dispose();
    contact.dispose();
    address.dispose();
    length.dispose();
    super.dispose();
  }

  void next() {
    if (step == 0) {
      setState(() => step = 1);
      return;
    }
    if (documentType == null || !uploaded) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Select a document type and upload proof of residency.')));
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
                  purok: purok,
                  lengthOfResidence: length.text,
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
                'Utility Bill',
                'Lease Agreement',
                'Certificate of Residency'
              ])
                ListTile(
                    title: Text(type),
                    trailing: documentType == type
                        ? const Icon(Icons.check, color: _green)
                        : null,
                    onTap: () => Navigator.pop(context, type)),
              const SizedBox(height: 8),
            ])));
    if (result != null) setState(() => documentType = result);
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
          title: _label('Verify Your Residency', 15, bold: true),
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
        _label('STEP 1 OF 3', 10, color: _green, bold: true),
        const SizedBox(height: 5),
        Row(children: [
          _softIcon(Icons.person_outline),
          const SizedBox(width: 10),
          _label('Personal Information', 20, bold: true)
        ]),
        const SizedBox(height: 8),
        _hint(
            'Before using the Barangay Poblacion Complaint Reporting System, please confirm that you are a resident of this barangay.'),
        const SizedBox(height: 18),
        _field('Full Name', fullName),
        _field('Contact Number', contact),
        _field('Complete Residential Address', address),
        _field('Purok', null, value: purok, dropdown: true),
        _field('Length of Residence', length, optional: true),
        const SizedBox(height: 14),
        _info(
            'Please provide accurate information to help barangay personnel verify your residency.'),
        const SizedBox(height: 14),
        _primaryButton('Continue to Document', next),
      ]);

  Widget _residencyDocument() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('STEP 2 OF 3', 10, color: _green, bold: true),
        const SizedBox(height: 5),
        Row(children: [
          _softIcon(Icons.description_outlined),
          const SizedBox(width: 10),
          _label('Residency Document', 20, bold: true)
        ]),
        const SizedBox(height: 8),
        _hint(
            'Before using the Barangay Poblacion Complaint Reporting System, please confirm that you are a resident of this barangay.'),
        const SizedBox(height: 18),
        _label('Upload Proof of Residency', 14, bold: true),
        const SizedBox(height: 4),
        _hint('Select an official document type accepted for this prototype.'),
        const SizedBox(height: 12),
        _field('Document Type', null,
            value: documentType ?? 'Select a document type',
            dropdown: true,
            onTap: chooseDocument),
        const SizedBox(height: 12),
        InkWell(
            onTap: () => setState(() => uploaded = !uploaded),
            borderRadius: BorderRadius.circular(14),
            child: Container(
                height: 110,
                decoration: BoxDecoration(
                    color: const Color(0xFFFCF9FF),
                    border: Border.all(color: const Color(0xFFE9D5FF)),
                    borderRadius: BorderRadius.circular(14)),
                child: Center(
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                      _softIcon(uploaded ? Icons.check : Icons.add, size: 30),
                      const SizedBox(height: 5),
                      _label(uploaded ? 'Document Uploaded' : 'Upload Document',
                          12,
                          color: _green, bold: true),
                      _label('Tap to select a sample file', 10, color: _muted),
                      _label('JPG, PNG, or PDF', 9, color: _muted),
                    ])))),
        const SizedBox(height: 14),
        _info(
            'Your submitted document will be used for residency verification by authorized barangay personnel only.'),
        const SizedBox(height: 18),
        _primaryButton('Continue to Review', next),
      ]);

  Widget _verificationStepper(int current) => Row(children: [
        _step('1', 'Personal Information', current >= 0),
        Expanded(
            child: Container(
                height: 2,
                color: current >= 1 ? _green : const Color(0xFFE2E6E9))),
        _step('2', 'Residency Document', current >= 1),
        Expanded(
            child: Container(
                height: 2,
                color: current >= 2 ? _green : const Color(0xFFE2E6E9))),
        _step('3', 'Review & Submit', current >= 2),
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
