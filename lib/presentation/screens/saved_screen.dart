import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/app_controller.dart';
import 'results_screen.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    return Scaffold(
        appBar: AppBar(title: const Text('Filtros salvos')),
        body: c.saved.isEmpty
            ? const Center(child: Text('Nenhuma busca salva ainda.'))
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: c.saved.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final item = c.saved[i];
                  return Card(
                      child: ListTile(
                          leading: const Icon(Icons.bookmark),
                          title: Text(item.name),
                          subtitle: Text(
                              '${item.search.origin} → ${item.search.destination} · ${item.search.payingPassengers} passageiros${item.isDefault ? ' · Padrão' : ''}'),
                          onTap: () async {
                            c.load(item);
                            await c.runSearch();
                            if (context.mounted && c.offers.isNotEmpty) {
                              Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) => const ResultsScreen()));
                            }
                          },
                          trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () => c.delete(item.name))));
                }));
  }
}
