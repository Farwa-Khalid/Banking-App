import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AdminDashboardScreen extends StatelessWidget {
  final String fullName;
  const AdminDashboardScreen({super.key, required this.fullName});

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF2D2F91),
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.popUntil(context, (route) => route.isFirst);
            },
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Welcome Admin, $fullName',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            // Stats Cards
            StreamBuilder<QuerySnapshot>(
              stream: firestore.collection('users').snapshots(),
              builder: (context, snapshot) {
                final totalUsers = snapshot.hasData ? snapshot.data!.docs.length : 0;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatCard(title: 'Total Users', value: totalUsers.toString()),
                    StreamBuilder<QuerySnapshot>(
                      stream: firestore.collectionGroup('transactions').snapshots(),
                      builder: (context, txSnapshot) {
                        final totalTx = txSnapshot.hasData ? txSnapshot.data!.docs.length : 0;
                        return _StatCard(title: 'Transactions', value: totalTx.toString());
                      },
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),

            // Manage Users Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ManageUsersScreen()),
                  );
                },
                icon: const Icon(Icons.group),
                label: const Text('Manage Users', style: TextStyle(fontSize: 18)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D2F91),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
            const SizedBox(height: 12),

            const Text('All Transactions', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),

            // All transactions list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: firestore.collectionGroup('transactions').snapshots(),
                builder: (context, snapshot) {
                  try {
                    if (snapshot.hasError) {
                      return Center(child: Text('Error loading transactions: ${snapshot.error}'));
                    }

                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = snapshot.data!.docs;
                    if (docs.isEmpty) return const Center(child: Text('No transactions found'));

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final tx = docs[index].data() as Map<String, dynamic>? ?? {};
                        final amount = (tx['amount'] is num) ? (tx['amount'] as num).toDouble() : 0.0;
                        final title = tx['title'] ?? 'No Title';
                        final type = tx['type'] ?? 'unknown';
                        final timestamp = (tx['timestamp'] is Timestamp)
                            ? (tx['timestamp'] as Timestamp).toDate()
                            : DateTime.now();
                        final isCredit = amount >= 0;

                        return Container(
                          margin: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF2D2F91), Color(0xFF5A5CFF)],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            title: Text(title, style: const TextStyle(color: Colors.white)),
                            subtitle: Text(
                              '${type.toUpperCase()} • ${timestamp.toLocal().toString().split('.')[0]}',
                              style: const TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            trailing: Text(
                              '${isCredit ? '+' : '-'} PKR ${amount.abs().toStringAsFixed(2)}',
                              style: TextStyle(
                                color: isCredit ? Colors.greenAccent : Colors.redAccent,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  } catch (e) {
                    return Center(child: Text('Error rendering transactions: $e'));
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================== STAT CARD ==================
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  const _StatCard({required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      width: 150,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2D2F91), Color(0xFF5A5CFF)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ================== MANAGE USERS SCREEN ==================
class ManageUsersScreen extends StatelessWidget {
  final firestore = FirebaseFirestore.instance;
  ManageUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Users'), backgroundColor: const Color(0xFF2D2F91)),
      body: StreamBuilder<QuerySnapshot>(
        stream: firestore.collection('users').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) return const Center(child: Text('No users found'));

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final user = docs[index];
              final data = user.data() as Map<String, dynamic>? ?? {};
              final fullName = data['fullName'] ?? '';
              final email = data['email'] ?? '';
              final balance = (data['balance'] ?? 0).toDouble();
              final isActive = data['isActive'] ?? true;

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2D2F91), Color(0xFF5A5CFF)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  title: Text(fullName, style: const TextStyle(color: Colors.white)),
                  subtitle: Text(
                    'Email: $email\nBalance: PKR ${balance.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  trailing: Switch(
                    value: isActive,
                    activeColor: Colors.greenAccent,
                    onChanged: (val) {
                      firestore.collection('users').doc(user.id).update({'isActive': val});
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
