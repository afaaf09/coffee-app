import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// DEV ONLY. Deleted before submission.
class SeedScreen extends StatefulWidget {
  const SeedScreen({super.key});
  @override
  State<SeedScreen> createState() => _SeedScreenState();
}

class _SeedScreenState extends State<SeedScreen> {
  String _msg = 'Tap the button to seed sample branches';

  Future<void> _seed() async {
    try {
      const email = 'seed_owner@example.com';
      UserCredential cred;
      try {
        cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: 'test1234');
      } on FirebaseAuthException catch (e) {
        if (e.code != 'email-already-in-use') rethrow;
        cred = await FirebaseAuth.instance
            .signInWithEmailAndPassword(email: email, password: 'test1234');
      }
      final uid = cred.user!.uid;
      final db = FirebaseFirestore.instance;

      await db.collection('users').doc(uid).set(
          {'role': 'owner', 'name': 'Seed Owner', 'email': email},
          SetOptions(merge: true));

      final branches = <String, Map<String, dynamic>>{
        'seed-seef-1': {
          'cafeName': 'Bean There', 'branchName': 'Seef', 'area': 'Seef',
          'wifiTier': 'very_fast', 'outlets': 'many', 'noiseLevel': 'quiet',
          'seatingComfort': 4, 'parking': true, 'outdoorSeating': false,
          'studyFriendly': true, 'openLate': true,
          'categoryTags': ['best_for_study', 'open_late'],
          'prices': {'espresso': 1.2, 'spanishLatte': 1.8, 'v60': 2.2},
        },
        'seed-adliya-1': {
          'cafeName': 'V60 House', 'branchName': 'Adliya', 'area': 'Adliya',
          'wifiTier': 'fast', 'outlets': 'few', 'noiseLevel': 'lively',
          'seatingComfort': 3, 'parking': false, 'outdoorSeating': true,
          'studyFriendly': false, 'openLate': false,
          'categoryTags': ['specialty_v60'],
          'prices': {'espresso': 1.5, 'spanishLatte': 2.0, 'v60': 2.8},
        },
        'seed-saar-1': {
          'cafeName': 'Desert Roast', 'branchName': 'Saar', 'area': 'Saar',
          'wifiTier': 'basic', 'outlets': 'many', 'noiseLevel': 'moderate',
          'seatingComfort': 5, 'parking': true, 'outdoorSeating': true,
          'studyFriendly': true, 'openLate': false,
          'categoryTags': ['best_for_study'],
          'prices': {'espresso': 1.0, 'spanishLatte': 1.6, 'v60': 2.0},
        },
      };

      for (final e in branches.entries) {
        await db.collection('branches').doc(e.key).set({
          ...e.value,
          'ownerId': uid,
          'isActive': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
      setState(() => _msg = 'Seeded ${branches.length} branches (owner uid: $uid)');
    } catch (e) {
      setState(() => _msg = 'Seed FAILED: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Seed Data')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          ElevatedButton(onPressed: _seed, child: const Text('Seed branches')),
          const SizedBox(height: 16),
          Text(_msg),
        ]),
      ),
    );
  }
}
