part of 'dashboard.dart';

class _VerifyReview extends StatefulWidget {
  const _VerifyReview(
      {required this.document,
      required this.fullName,
      required this.contact,
      required this.address,
      required this.id,
      required this.service,
      required this.onHome});
  final String document, fullName, contact, address;
  final ResidencyId id;
  final ResidencyVerificationService service;
  final VoidCallback onHome;
  @override
  State<_VerifyReview> createState() => _VerifyReviewState();
}

class _VerifyReviewState extends State<_VerifyReview> {
  bool certified = false;
  bool submitting = false;
  Future<void> submit() async {
    if (submitting) return;
    if (!certified) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please confirm that your information is accurate.')));
      return;
    }
    setState(() => submitting = true);
    try {
      await widget.service.submit(
          fullName: widget.fullName,
          contact: widget.contact,
          address: widget.address,
          documentType: widget.document,
          id: widget.id);
      if (!mounted) return;
      Navigator.push<void>(
          context,
          MaterialPageRoute(
              builder: (_) => _VerifyStatus(
                  document: widget.document,
                  onHome: () {
                    Navigator.popUntil(context, (route) => route.isFirst);
                    widget.onHome();
                  })));
    } on AuthException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content:
                Text('Could not submit your verification. Please try again.')));
      }
    } finally {
      if (mounted) setState(() => submitting = false);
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
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFF0F4F2),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  icon: const Icon(Icons.chevron_left, color: _ink))),
          title: _label('Review Verification', 15, bold: true),
          actions: const [SizedBox(width: 60)]),
      body: ListView(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 24),
          children: [
            _verificationStepper(2),
            const SizedBox(height: 20),
            _label('FINAL STEP', 10, color: _green, bold: true),
            const SizedBox(height: 5),
            _label('Review verification details', 20, bold: true),
            const SizedBox(height: 6),
            _hint(
                'Check your information carefully before submitting it for personal review.'),
            const SizedBox(height: 16),
            _card(
                'Personal Information',
                [
                  _row('Full Name', widget.fullName),
                  _row('Contact Number', widget.contact)
                ],
                edit: () => Navigator.pop(context)),
            const SizedBox(height: 12),
            _card('Residential Address',
                [_row('Complete address', widget.address)],
                edit: () => Navigator.pop(context)),
            const SizedBox(height: 12),
            _card(
                'Residency ID',
                [
                  Image.memory(widget.id.bytes,
                      height: 170, fit: BoxFit.contain),
                  const SizedBox(height: 8),
                  _documentRow()
                ],
                edit: () => Navigator.pop(context)),
            const SizedBox(height: 12),
            _certification(),
            const SizedBox(height: 12),
            OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.edit_outlined, size: 14, color: _green),
                label:
                    _label('Edit Information', 10, color: _green, bold: true),
                style: OutlinedButton.styleFrom(
                    foregroundColor: _green,
                    minimumSize: const Size.fromHeight(38),
                    side: const BorderSide(color: Color(0xFFE9D5FF)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9)))),
            const SizedBox(height: 8),
            _primaryButton(
                submitting ? 'Uploading ID...' : 'Submit for Verification',
                submit),
          ]));

  Widget _verificationStepper(int current) => Row(children: [
        _step('1', 'Personal Information'),
        Expanded(child: Container(height: 2, color: _green)),
        _step('2', 'Residency Document'),
        Expanded(child: Container(height: 2, color: _green)),
        _step('3', 'Review & Submit')
      ]);
  Widget _step(String number, String title) => SizedBox(
      width: 62,
      child: Column(children: [
        CircleAvatar(
            radius: 12,
            backgroundColor: _green,
            child: _label(number, 9, color: Colors.white, bold: true)),
        const SizedBox(height: 4),
        FittedBox(child: _label(title, 7, color: _green, bold: true))
      ]));
  Widget _card(String title, List<Widget> children,
          {required VoidCallback edit}) =>
      Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 7),
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFECEFF1)),
              borderRadius: BorderRadius.circular(12)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: _label(title, 11, bold: true)),
              TextButton(
                  onPressed: edit,
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero, minimumSize: Size.zero),
                  child: _label('Edit', 10, color: _green, bold: true))
            ]),
            ...children
          ]));
  Widget _row(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label(label, 9, color: _muted),
        const SizedBox(height: 2),
        _label(value, 10, color: _ink)
      ]));
  Widget _documentRow() => Row(children: [
        _softIcon(Icons.description_outlined, size: 22),
        const SizedBox(width: 8),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label(widget.document, 10, bold: true),
          Text(widget.id.name,
              style: const TextStyle(fontSize: 10, color: _muted),
              overflow: TextOverflow.ellipsis)
        ])),
        const Icon(Icons.check, size: 16, color: _green)
      ]);
  Widget _certification() => InkWell(
      onTap: () => setState(() => certified = !certified),
      borderRadius: BorderRadius.circular(9),
      child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: const Color(0xFFDCE7E0)),
              borderRadius: BorderRadius.circular(9)),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                    color: certified ? _green : Colors.white,
                    border: Border.all(
                        color: certified ? _green : const Color(0xFFB7C5BD)),
                    borderRadius: BorderRadius.circular(3)),
                child: certified
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : null),
            const SizedBox(width: 8),
            Expanded(
                child: _label(
                    'I confirm that the information and document provided are accurate and belong to me.',
                    9,
                    color: _muted))
          ])));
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
