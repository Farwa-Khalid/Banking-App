import 'package:bank/screens/auth_choice_screen.dart';
import 'package:bank/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home_screen.dart';

class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({super.key});

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen>
    with TickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final String uid = FirebaseAuth.instance.currentUser!.uid;

  late AnimationController _fadeController;
  late List<Animation<double>> _fadeAnimations;

  @override
  void initState() {
    super.initState();

    _fadeController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2));

    _fadeAnimations = List.generate(5, (index) {
      final start = index * 0.1;
      final end = start + 0.4;
      return Tween<double>(begin: 0, end: 1).animate(CurvedAnimation(
        parent: _fadeController,
        curve: Interval(start > 1.0 ? 1.0 : start, end > 1.0 ? 1.0 : end,
            curve: Curves.easeIn),
      ));
    });

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Widget fadeAnimated(Widget child, int index) {
    return FadeTransition(opacity: _fadeAnimations[index], child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D2F91),
        title: const Text('Customer Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const SplashScreen()),
                    (route) => false,
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('users').doc(uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('User data not found'));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>? ?? {};
          final String fullName = data['fullName']?.toString() ?? 'Customer';
          final double balance =
          (data['balance'] is num) ? (data['balance'] as num).toDouble() : 0.0;

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fadeAnimated(Text(
                  'Welcome Back, $fullName',
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold),
                ), 0),
                const SizedBox(height: 20),
                fadeAnimated(Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2D2F91), Color(0xFF5A5CFF)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Current Balance',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 10),
                      Text('PKR ${balance.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ), 1),
                const SizedBox(height: 30),
                fadeAnimated(Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _ActionButton(
                        icon: Icons.send,
                        label: 'Send',
                        onTap: _showSendDialog),
                    _ActionButton(
                        icon: Icons.call_received,
                        label: 'Receive',
                        onTap: _openReceiveScreen),
                    _ActionButton(
                        icon: Icons.history,
                        label: 'History',
                        onTap: _openTransactionHistory),
                  ],
                ), 2),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showSendDialog() {
    final recipientController = TextEditingController();
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Money'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: recipientController,
              decoration: const InputDecoration(labelText: 'Recipient Email'),
            ),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final recipientEmail = recipientController.text.trim();
              final amount = double.tryParse(amountController.text.trim()) ?? 0;
              final success = await _sendMoney(recipientEmail, amount);
              if (success) Navigator.pop(context);
            },
            child: const Text('Send'),
          ),
        ],
      ),
    );
  }

  Future<bool> _sendMoney(String recipientEmail, double amount) async {
    if (recipientEmail.isEmpty || amount <= 0) {
      _showMessage('Enter valid email and amount');
      return false;
    }

    try {
      final senderDoc = await _firestore.collection('users').doc(uid).get();
      double senderBalance =
      (senderDoc['balance'] is num) ? (senderDoc['balance'] as num).toDouble() : 0.0;
      final senderEmail = senderDoc['email']?.toString() ?? '';

      final recipientQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: recipientEmail)
          .get();
      if (recipientQuery.docs.isEmpty) {
        _showMessage('Recipient not found');
        return false;
      }

      final recipientDoc = recipientQuery.docs.first;
      final recipientId = recipientDoc.id;
      double recipientBalance =
      (recipientDoc['balance'] is num) ? (recipientDoc['balance'] as num).toDouble() : 0.0;

      if (senderBalance < amount) {
        _showMessage('Insufficient balance');
        return false;
      }

      await _firestore.collection('users').doc(uid).update({'balance': senderBalance - amount});
      await _firestore.collection('users').doc(recipientId).update({'balance': recipientBalance + amount});

      await _firestore.collection('users').doc(uid).collection('transactions').add({
        'title': 'Sent to $recipientEmail',
        'amount': -amount,
        'type': 'sent',
        'timestamp': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('users').doc(recipientId).collection('transactions').add({
        'title': 'Received from $senderEmail',
        'amount': amount,
        'type': 'received',
        'timestamp': FieldValue.serverTimestamp(),
      });

      _showMessage('Money sent successfully');
      return true;
    } catch (e) {
      debugPrint('Send Error: $e');
      _showMessage('Failed to send money');
      return false;
    }
  }

  void _openReceiveScreen() {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => ReceiveScreen(uid: uid)));
  }

  void _openTransactionHistory() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => TransactionHistoryScreen(uid: uid)));
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionButton(
      {required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          TweenAnimationBuilder(
            tween: Tween<double>(begin: 0.8, end: 1),
            duration: const Duration(milliseconds: 400),
            curve: Curves.bounceOut,
            builder: (context, double scale, child) => Transform.scale(
              scale: scale,
              child: child,
            ),
            child: CircleAvatar(
              radius: 28,
              backgroundColor: const Color(0xFF2D2F91),
              child: Icon(icon, color: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// Keep ReceiveScreen and TransactionHistoryScreen unchanged for functionality

// ==================== RECEIVE SCREEN ====================
class ReceiveScreen extends StatelessWidget {
  final String uid;
  const ReceiveScreen({required this.uid, super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Received Transactions'), backgroundColor: const Color(0xFF2D2F91)),
      body: StreamBuilder<QuerySnapshot>(
        stream: firestore
            .collection('users')
            .doc(uid)
            .collection('transactions')
            .where('type', isEqualTo: 'received')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No received transactions'));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final tx = docs[index].data() as Map<String, dynamic>? ?? {};
              final amount = (tx['amount'] is num) ? (tx['amount'] as num).toDouble() : 0.0;
              final title = tx['title']?.toString() ?? '';
              final status = tx['status']?.toString() ?? 'done';
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(title),
                  trailing: ElevatedButton(
                    child: Text('Accept PKR ${amount.toStringAsFixed(2)}'),
                    onPressed: status == 'done'
                        ? null
                        : () async {
                      final userDoc = await firestore.collection('users').doc(uid).get();
                      double balance = (userDoc['balance'] is num) ? (userDoc['balance'] as num).toDouble() : 0.0;
                      await firestore.collection('users').doc(uid).update({'balance': balance + amount});
                      await docs[index].reference.update({'status': 'done'});
                    },
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ==================== TRANSACTION HISTORY SCREEN ====================
class TransactionHistoryScreen extends StatelessWidget {
  final String uid;
  const TransactionHistoryScreen({required this.uid, super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('Transaction History'), backgroundColor: const Color(0xFF2D2F91)),
      body: StreamBuilder<QuerySnapshot>(
        stream: firestore
            .collection('users')
            .doc(uid)
            .collection('transactions')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No transactions yet'));
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final tx = docs[index].data() as Map<String, dynamic>? ?? {};
              final amount = (tx['amount'] is num) ? (tx['amount'] as num).toDouble() : 0.0;
              final title = tx['title']?.toString() ?? '';
              final type = tx['type']?.toString() ?? '';
              final status = tx['status']?.toString() ?? 'done';
              final isCredit = amount >= 0;
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(title),
                  subtitle: Text('Type: $type | Status: $status'),
                  trailing: Text(
                    '${isCredit ? '+' : '-'} PKR ${amount.abs().toStringAsFixed(2)}',
                    style: TextStyle(color: isCredit ? Colors.green : Colors.red, fontWeight: FontWeight.bold),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
