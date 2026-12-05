import 'package:flutter/material.dart';
import 'languages.dart';
import 'home_tabs.dart';

void main() => runApp(const LooctabApp());

class LooctabApp extends StatelessWidget {
  const LooctabApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Looctab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(scaffoldBackgroundColor: kBg, colorScheme: ColorScheme.fromSeed(seedColor: kRed, primary: kRed), useMaterial3: true),
      home: const AccountScreen(),
    );
  }
}

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});
  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  final _name = TextEditingController();
  final _id = TextEditingController();
  String _lang = 'Hindi (हिन्दी)';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Looctab Account', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: kDark)),
              const SizedBox(height: 16),
              TextField(controller: _name, decoration: const InputDecoration(hintText: 'Aapka Naam', filled: true, fillColor: kCard)),
              const SizedBox(height: 12),
              TextField(controller: _id, decoration: const InputDecoration(hintText: 'Phone ya Username', filled: true, fillColor: kCard)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _lang,
                decoration: const InputDecoration(filled: true, fillColor: kCard),
                items: kLangs.keys.map((l) => DropdownMenuItem(value: l, child: Text(l))).toList(),
                onChanged: (v) => setState(() => _lang = v!),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (_name.text.trim().isEmpty) return;
                    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => HomeTabs(userName: _name.text.trim(), userId: _id.text.trim().isEmpty ? '@user' : _id.text.trim(), myLang: _lang)));
                  },
                  style: ElevatedButton.styleFrom(backgroundColor: kRed, foregroundColor: Colors.white),
                  child: const Text('Account Banayein', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
