import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/app_controller.dart';
import '../../domain/entities/travel_search.dart';
import '../widgets/common.dart';
import 'results_screen.dart';
import 'saved_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const airports = <({String code, String city, String region, String country})>[
    (code: 'JPA', city: 'João Pessoa', region: 'Paraíba', country: 'Brasil'),
    (code: 'REC', city: 'Recife', region: 'Pernambuco', country: 'Brasil'),
    (code: 'GRU', city: 'São Paulo', region: 'São Paulo', country: 'Brasil'),
    (code: 'CGH', city: 'São Paulo', region: 'São Paulo', country: 'Brasil'),
    (code: 'GIG', city: 'Rio de Janeiro', region: 'Rio de Janeiro', country: 'Brasil'),
    (code: 'SDU', city: 'Rio de Janeiro', region: 'Rio de Janeiro', country: 'Brasil'),
    (code: 'BSB', city: 'Brasília', region: 'Distrito Federal', country: 'Brasil'),
    (code: 'SSA', city: 'Salvador', region: 'Bahia', country: 'Brasil'),
    (code: 'FOR', city: 'Fortaleza', region: 'Ceará', country: 'Brasil'),
    (code: 'NAT', city: 'Natal', region: 'Rio Grande do Norte', country: 'Brasil'),
    (code: 'MCZ', city: 'Maceió', region: 'Alagoas', country: 'Brasil'),
    (code: 'MIA', city: 'Miami', region: 'Flórida', country: 'Estados Unidos'),
    (code: 'JFK', city: 'Nova York', region: 'Nova York', country: 'Estados Unidos'),
    (code: 'LIS', city: 'Lisboa', region: 'Lisboa', country: 'Portugal'),
    (code: 'MAD', city: 'Madri', region: 'Madri', country: 'Espanha'),
    (code: 'PTY', city: 'Cidade do Panamá', region: 'Panamá', country: 'Panamá'),
    (code: 'LHR', city: 'Londres', region: 'Inglaterra', country: 'Reino Unido'),
    (code: 'CDG', city: 'Paris', region: 'Île-de-France', country: 'França'),
  ];
  static const airlines = [
    'LATAM',
    'GOL',
    'Azul',
    'Iberia',
    'TAP Air Portugal',
    'Air France',
    'KLM',
    'American Airlines',
    'United',
    'Copa Airlines',
    'Lufthansa',
    'British Airways',
    'Qatar Airways',
    'Emirates'
  ];
  Future<void> _pickDate(bool departure) async {
    final c = context.read<AppController>();
    final today = DateTime.now();
    final current = DateTime.tryParse(
            departure ? c.search.departure : c.search.returnDate) ??
        today;
    final firstDate = DateTime(today.year, today.month, today.day);
    final d = await showDatePicker(
        context: context,
        locale: const Locale('pt', 'BR'),
        initialDate: current.isBefore(firstDate) ? firstDate : current,
        firstDate: firstDate,
        lastDate: DateTime(today.year + 6, 12, 31));
    if (d != null) {
      final v = d.toIso8601String().substring(0, 10);
      if (departure &&
          c.search.tripType == TripType.roundTrip &&
          (DateTime.tryParse(c.search.returnDate)?.isBefore(d) ?? false)) {
        c.update(c.search.copyWith(departure: v, returnDate: v));
      } else {
        c.update(departure
            ? c.search.copyWith(departure: v)
            : c.search.copyWith(returnDate: v));
      }
    }
  }

  Future<void> _save() async {
    final name = TextEditingController();
    var def = false;
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
            builder: (ctx, set) => AlertDialog(
                    title: const Text('Salvar busca'),
                    content: Column(mainAxisSize: MainAxisSize.min, children: [
                      TextField(
                          controller: name,
                          decoration: const InputDecoration(
                              labelText: 'Nome da busca',
                              hintText: 'Férias Europa 2027')),
                      CheckboxListTile(
                          value: def,
                          onChanged: (v) => set(() => def = v ?? false),
                          title: const Text('Definir como padrão'),
                          contentPadding: EdgeInsets.zero)
                    ]),
                    actions: [
                      TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Cancelar')),
                      FilledButton(
                          onPressed: () =>
                              Navigator.pop(ctx, name.text.trim().isNotEmpty),
                          child: const Text('Salvar'))
                    ])));
    if (ok == true && mounted) {
      final controller = context.read<AppController>();
      await controller.save(name.text.trim(), def);
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Busca salva localmente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final s = c.search;
    return Scaffold(
        appBar: AppBar(
            title: const Row(children: [
              Icon(Icons.flight_takeoff),
              SizedBox(width: 9),
              Text('FlightMiles')
            ]),
            actions: [
              IconButton(
                  tooltip: 'Tema claro/escuro',
                  onPressed: c.toggleTheme,
                  icon: Icon(c.darkMode ? Icons.light_mode : Icons.dark_mode)),
              IconButton(
                  tooltip: 'Buscas salvas',
                  onPressed: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const SavedScreen())),
                  icon: const Icon(Icons.bookmark_outline))
            ]),
        body: SafeArea(
            child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
              Text('Viaje mais. Gaste melhor.',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('Compare tarifas, milhas e oportunidades de tabela fixa.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 8),
              Card(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Icon(c.dataMode.startsWith('Consulta')
                            ? Icons.cloud_done
                            : Icons.info_outline),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(c.dataMode,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600))),
                      ]))),
              const SizedBox(height: 18),
              SectionCard(
                  title: 'O que você quer pesquisar?',
                  child: Column(children: [
                    SegmentedButton<SearchMode>(
                        segments: const [
                          ButtonSegment(
                              value: SearchMode.flight,
                              label: Text('Passagem'),
                              icon: Icon(Icons.flight)),
                          ButtonSegment(
                              value: SearchMode.package,
                              label: Text('Pacote'),
                              icon: Icon(Icons.luggage))
                        ],
                        selected: {
                          s.mode
                        },
                        onSelectionChanged: (v) =>
                            c.update(s.copyWith(mode: v.first))),
                    const SizedBox(height: 12),
                    SegmentedButton<TripType>(
                        segments: const [
                          ButtonSegment(
                              value: TripType.roundTrip,
                              label: Text('Ida e volta')),
                          ButtonSegment(
                              value: TripType.oneWay,
                              label: Text('Somente ida'))
                        ],
                        selected: {
                          s.tripType
                        },
                        onSelectionChanged: (v) =>
                            c.update(s.copyWith(tripType: v.first)))
                  ])),
              const SizedBox(height: 12),
              SectionCard(
                  title: 'Origem e destino',
                  child: Column(children: [
                    Row(children: [
                      Expanded(
                          child: _airport('Origem', s.origin,
                              (v) => c.update(s.copyWith(origin: v)))),
                      if (s.destination.isNotEmpty)
                        IconButton.filledTonal(
                            tooltip: 'Inverter origem e destino',
                            onPressed: () => c.update(s.copyWith(
                                origin: s.destination, destination: s.origin)),
                            icon: const Icon(Icons.swap_horiz)),
                      Expanded(
                          child: _airport('Destino (opcional)', s.destination,
                              (v) => c.update(s.copyWith(destination: v)))),
                      if (s.destination.isNotEmpty)
                        IconButton(
                            tooltip: 'Limpar destino e explorar',
                            onPressed: () => c.update(s.copyWith(destination: '')),
                            icon: const Icon(Icons.clear))
                    ]),
                    const SizedBox(height: 8),
                    Text(
                        s.destination.isEmpty
                            ? 'Deixe o destino vazio para explorar vários destinos e encontrar as menores tarifas reais a partir da origem.'
                            : 'Sugestões: JPA João Pessoa · REC Recife · GRU São Paulo · LIS Lisboa · MAD Madrid',
                        style: Theme.of(context).textTheme.bodySmall)
                  ])),
              const SizedBox(height: 12),
              SectionCard(
                  title: 'Passageiros',
                  child: Column(children: [
                    _counter('Adultos (12+)', s.adults,
                        (v) => c.update(s.copyWith(adults: v)),
                        min: 1),
                    _counter('Crianças (2–11)', s.children,
                        (v) => c.update(s.copyWith(children: v))),
                    _counter('Bebês de colo (0–2)', s.infants,
                        (v) => c.update(s.copyWith(infants: v)))
                  ])),
              const SizedBox(height: 12),
              SectionCard(
                  title: 'Quando deseja viajar?',
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SegmentedButton<DateMode>(
                            segments: const [
                              ButtonSegment(
                                  value: DateMode.specific,
                                  label: Text('Datas específicas')),
                              ButtonSegment(
                                  value: DateMode.wholeYear,
                                  label: Text('Todas as datas do ano'))
                            ],
                            selected: {
                              s.dateMode
                            },
                            onSelectionChanged: (v) =>
                                c.update(s.copyWith(dateMode: v.first))),
                        const SizedBox(height: 12),
                        if (s.dateMode == DateMode.specific)
                          Wrap(spacing: 8, runSpacing: 8, children: [
                            OutlinedButton.icon(
                                onPressed: () => _pickDate(true),
                                icon: const Icon(Icons.calendar_month),
                                label: Text('Ida: ${s.departure}')),
                            if (s.tripType == TripType.roundTrip)
                              OutlinedButton.icon(
                                  onPressed: () => _pickDate(false),
                                  icon: const Icon(Icons.event),
                                  label: Text('Volta: ${s.returnDate}'))
                          ])
                        else
                          DropdownButtonFormField<int>(
                              initialValue: s.year,
                              decoration: const InputDecoration(
                                  labelText: 'Ano da viagem'),
                              items: List.generate(
                                      7, (i) => DateTime.now().year + i)
                                  .map((y) => DropdownMenuItem(
                                      value: y, child: Text('$y')))
                                  .toList(),
                              onChanged: (v) =>
                                  c.update(s.copyWith(year: v ?? s.year))),
                        if (s.dateMode == DateMode.wholeYear)
                          const Padding(
                              padding: EdgeInsets.only(top: 8),
                              child: Text(
                                  'Busca anual depende do provedor conectado; somente ofertas reais retornadas serão exibidas.',
                                  style: TextStyle(fontSize: 12)))
                      ])),
              const SizedBox(height: 12),
              SectionCard(
                  title: 'Companhias aéreas',
                  trailing: TextButton(
                      onPressed: () => c.update(s.copyWith(airlines: s.airlines.length == airlines.length ? <String>[] : List<String>.from(airlines))),
                      child: Text(s.airlines.length == airlines.length ? 'Limpar seleção' : 'Selecionar todas')),
                  child: Wrap(
                      spacing: 7,
                      runSpacing: 4,
                      children: airlines.map((a) {
                        final selected = s.airlines.contains(a);
                        return FilterChip(
                            label: Text(a),
                            selected: selected,
                            onSelected: (v) {
                              final next = List<String>.from(s.airlines);
                              if (v) {
                                next.add(a);
                              } else {
                                next.remove(a);
                              }
                              c.update(s.copyWith(airlines: next));
                            });
                      }).toList())),
              const SizedBox(height: 12),
              SectionCard(
                  title: 'Inteligência de milhas',
                  child: Column(children: [
                    SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Possuo milhas ou pontos'),
                        value: s.hasMiles,
                        onChanged: (v) => c.update(s.copyWith(hasMiles: v))),
                    if (s.hasMiles) ...[
                      TextFormField(
                          initialValue: s.milesBalance == 0 ? '' : NumberFormat.decimalPattern('pt_BR').format(s.milesBalance),
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandsSeparatorInputFormatter()],
                          decoration: const InputDecoration(
                              labelText: 'Saldo disponível em pontos/milhas',
                              hintText: 'Ex.: 80.000',
                              prefixIcon: Icon(Icons.stars)),
                          onChanged: (v) => c.update(s.copyWith(
                              milesBalance: int.tryParse(v.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0))),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                          initialValue: s.program,
                          decoration: const InputDecoration(
                              labelText: 'Programa de fidelidade'),
                          items: [
                            'LATAM Pass',
                            'Smiles',
                            'TudoAzul',
                            'Iberia Plus',
                            'TAP Miles&Go',
                            'Livelo',
                            'Esfera'
                          ]
                              .map((p) =>
                                  DropdownMenuItem(value: p, child: Text(p)))
                              .toList(),
                          onChanged: (v) =>
                              c.update(s.copyWith(program: v ?? s.program))),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<int>(
                          initialValue: s.transferBonus,
                          decoration: const InputDecoration(
                              labelText: 'Bônus de transferência'),
                          items: [0, 10, 20, 25, 30, 50, 80, 100]
                              .map((v) => DropdownMenuItem(
                                  value: v, child: Text('$v%')))
                              .toList(),
                          onChanged: (v) =>
                              c.update(s.copyWith(transferBonus: v ?? 0))),
                      if (s.transferBonus > 0)
                        Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                    'Saldo após bônus: ${NumberFormat.decimalPattern('pt_BR').format(((s.milesBalance * (100 + s.transferBonus)) / 100).floor())} pontos/milhas',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall))),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                          initialValue: s.cabin,
                          decoration: const InputDecoration(
                              labelText: 'Cabine desejada'),
                          items: ['Econômica', 'Executiva', 'Primeira classe']
                              .map((v) =>
                                  DropdownMenuItem(value: v, child: Text(v)))
                              .toList(),
                          onChanged: (v) =>
                              c.update(s.copyWith(cabin: v ?? s.cabin)))
                    ]
                  ])),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.bookmark_add_outlined),
                  label: const Text('Salvar este filtro')),
              const SizedBox(height: 10),
              if (c.error != null)
                Text(c.error!,
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              FilledButton.icon(
                  onPressed: c.loading
                      ? null
                      : () async {
                          await c.runSearch();
                          if (context.mounted && c.offers.isNotEmpty) {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const ResultsScreen()));
                          }
                        },
                  icon: c.loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.search),
                  label: Text(c.loading
                      ? 'Pesquisando...'
                      : 'Buscar melhores oportunidades'),
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(54)))
            ])));
  }

  Widget _airport(String label, String value, ValueChanged<String> change) =>
      Autocomplete<({String code, String city, String region, String country})>(
        key: ValueKey('$label-$value'),
        initialValue: TextEditingValue(
          text: value.isEmpty
              ? ''
              : (() {
                  final a = airports.firstWhere((a) => a.code == value,
                      orElse: () => airports.first);
                  return '${a.city} – ${a.region} (${a.code})';
                })(),
        ),
        displayStringForOption: (a) => '${a.city} – ${a.region} (${a.code})',
        optionsBuilder: (text) {
          final query = text.text.trim().toLowerCase();
          if (query.isEmpty) return const Iterable.empty();
          return airports.where((a) =>
              a.code.toLowerCase().contains(query) ||
              a.city.toLowerCase().contains(query) ||
              a.region.toLowerCase().contains(query) ||
              a.country.toLowerCase().contains(query));
        },
        onSelected: (a) => change(a.code),
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: label,
              hintText: 'Cidade, estado ou código do aeroporto',
              suffixIcon: const Icon(Icons.search),
            ),
          );
        },
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 260),
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: options.map((a) => ListTile(
                  title: Text(a.city),
                  subtitle: Text('${a.region} • ${a.country} • ${a.code}'),
                  onTap: () => onSelected(a),
                )).toList(),
              ),
            ),
          ),
        ),
      );

  Widget _counter(String label, int value, ValueChanged<int> onChanged,
          {int min = 0}) =>
      Row(children: [
        Expanded(child: Text(label)),
        IconButton(
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline)),
        Text('$value', style: const TextStyle(fontWeight: FontWeight.bold)),
        IconButton(
            onPressed: value < 9 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_outline))
      ]);
}

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  static final _formatter = NumberFormat.decimalPattern('pt_BR');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final formatted = _formatter.format(int.parse(digits));
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
