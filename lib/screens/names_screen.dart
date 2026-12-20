import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';

class NamesScreen extends StatefulWidget {
  const NamesScreen({super.key});

  @override
  State<NamesScreen> createState() => _NamesScreenState();
}

class _NamesScreenState extends State<NamesScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final names = AppServices.of(context).repo.names;
    final c = context.appColors;
    final list = names.where((n) {
      if (_query.trim().isEmpty) return true;
      return n.name.contains(_query.trim()) ||
          n.meaning.contains(_query.trim());
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('أسماء الله الحسنى')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'ابحث في الأسماء أو المعاني…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                16,
                0,
                16,
                28 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final n = list[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: c.soft,
                      foregroundColor: c.main,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                    title: Text(
                      n.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        color: c.main,
                      ),
                    ),
                    subtitle: Text(
                      n.meaning,
                      style: TextStyle(color: c.text, height: 1.5),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
