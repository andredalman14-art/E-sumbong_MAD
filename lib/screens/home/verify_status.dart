part of 'dashboard.dart';

class _VerifyStatus extends StatelessWidget {
  const _VerifyStatus({required this.onHome, required this.document});
  final VoidCallback onHome;
  final String document;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 38, 16, 24),
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3E8FF),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: _green.withValues(alpha: .18),
                          blurRadius: 18,
                          spreadRadius: 5,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: CircleAvatar(
                        radius: 23,
                        backgroundColor: Color(0xFF7C3AED),
                        child: Icon(Icons.check, color: Colors.white, size: 30),
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  _label('REQUEST SUBMITTED', 9, color: _green, bold: true),
                  const SizedBox(height: 8),
                  _label('Pending Barangay Review', 21, bold: true),
                  const SizedBox(height: 8),
                  const SizedBox(
                    width: 290,
                    child: Text(
                      'Your ID and residential information have been submitted. Barangay personnel will review your request to confirm your residency.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 10, height: 1.4, color: _muted),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFDCE7E0)),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        _softIcon(Icons.hourglass_top),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _label('Verification Pending', 10, bold: true),
                              const SizedBox(height: 3),
                              _label('Barangay Poblacion - Valencia City', 8,
                                  color: _muted),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: onHome,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9)),
                      ),
                      child: const Text('Continue to Home',
                          style: TextStyle(
                              fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _softIcon(IconData icon) => Container(
      width: 30,
      height: 30,
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: const Color(0xFFF3E8FF),
          borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 16, color: _green));
}
