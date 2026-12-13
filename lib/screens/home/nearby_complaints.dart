import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import '../../widgets/location_picker.dart';

class NearbyComplaints extends StatefulWidget {
  const NearbyComplaints({super.key});
  @override
  State<NearbyComplaints> createState() => _NearbyComplaintsState();
}

class _NearbyComplaintsState extends State<NearbyComplaints> {
  IncidentLocation? location;
  final busy = <String>{};
  final collection = FirebaseFirestore.instance.collection('communityComplaints');

  Future<void> chooseLocation() async {
    final selected = await showDialog<IncidentLocation>(context: context,
      builder: (_) => LocationPicker(initial: location));
    if (mounted && selected != null) setState(() => location = selected);
  }

  Future<void> vote(DocumentSnapshot<Map<String, dynamic>> post) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || busy.contains(post.id)) return;
    setState(() => busy.add(post.id));
    try {
      final support = post.reference.collection('supporters').doc(uid);
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final current = await transaction.get(post.reference);
        final existing = await transaction.get(support);
        if (existing.exists) return;
        transaction.set(support, {'createdAt': FieldValue.serverTimestamp()});
        transaction.update(post.reference, {'petitionCount': (current.data()?['petitionCount'] as num? ?? 0).toInt() + 1});
      });
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not add your support. Check your connection and try again.')));
    } finally {
      if (mounted) setState(() => busy.remove(post.id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Nearby complaints')),
    body: Column(children: [
      ListTile(title: Text(location?.address ?? 'Choose your area'),
        subtitle: const Text('Public complaints within 5 km. Each resident can support once.'),
        trailing: const Icon(Icons.map_outlined), onTap: chooseLocation),
      Expanded(child: location == null ? const Center(child: Text('Choose an area using the map or GPS.')) :
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: collection.orderBy('createdAt', descending: true).limit(200).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('Could not load public complaints. Please try again.'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final posts = snapshot.data!.docs.where((doc) {
              final d = doc.data();
              return Geolocator.distanceBetween(location!.latitude, location!.longitude,
                (d['latitude'] as num).toDouble(), (d['longitude'] as num).toDouble()) <= 5000;
            }).toList();
            if (posts.isEmpty) return const Center(child: Text('No shared complaints nearby.'));
            return ListView.builder(itemCount: posts.length, itemBuilder: (context, index) {
              final post = posts[index], data = post.data();
              return Card(child: ListTile(
                leading: IconButton(tooltip: 'Support this complaint once',
                  onPressed: busy.contains(post.id) ? null : () => vote(post), icon: const Icon(Icons.arrow_upward)),
                title: Text(data['title'] as String),
                subtitle: Text('${data['petitionCount']} supporters · ${data['area']}'),
                onTap: () => showDialog<void>(context: context, builder: (_) => AlertDialog(
                  title: Text(data['title'] as String),
                  content: SingleChildScrollView(child: Text(data['description'] as String)),
                  actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))])),
              ));
            });
          })),
    ]),
  );
}
