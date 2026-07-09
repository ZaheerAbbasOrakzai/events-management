import 'package:flutter/material.dart';

class ManagerDashboard extends StatelessWidget {
  const ManagerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Manager Dashboard"), backgroundColor: Colors.deepPurple),
      body: Center(child: Text("Manage Events Here")),
    );
  }
}