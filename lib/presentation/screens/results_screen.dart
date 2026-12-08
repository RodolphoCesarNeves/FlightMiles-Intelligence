import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/app_controller.dart';
import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import '../../domain/services/miles_calculator.dart';
import '../widgets/common.dart';
import 'offer_detail_screen.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});
  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final s = c.search;
    final offers = List<FlightOffer>.from(c.offers)
      ..sort((a, b) => _price(a).compareTo(_price(b)));
    return Scaffold(
        appBar: AppBar(title: const Text('Resultados encontrados')),
        body: Column(children: [
          Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                  '${s.origin} → ${s.destination.isEmpty ? 'Vários destinos' : s.destination}  ·  ${s.payingPassengers} passageiros  ·  ${s.dateMode.name == 'wholeYear' ? s.year : s.departure}',
                  style: Theme.of(context).textTheme.titleSmall)),
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                _tab('Dinheiro', 0),
                if (offers.any((o) => !o.isLive)) ...[
                  _tab('Milhas (simulação)', 1),
                  _tab('Dinheiro + milhas', 2),
                  _tab('Tabela fixa (referência)', 3),
                ]
              ])),
          const SizedBox(height: 8),
          Expanded(
              child: offers.isEmpty
                  ? const Center(
                      child:
                          Text('Nenhuma oferta para os filtros selecionados.'))
                  : ListView.separated(
                      padding: const EdgeInsets.all(14),
                      itemCount: offers.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (ctx, i) => _offerCard(offers[i], i + 1)))
        ]));
  }

  PaymentScenario _scenario(FlightOffer offer) {
    final search = context.read<AppController>().search;
    final passengers = search.payingPassengers;
    return MilesCalculator.calculate(
      cashTotal: offer.cashTotal(passengers),
      milesPerPerson: offer.milesPerPerson,
      fixedMilesPerPerson: offer.fixedMilesPerPerson,
      passengers: passengers,
      balance: search.hasMiles
          ? MilesCalculator.applyTransferBonus(
              search.milesBalance, search.transferBonus)
          : 0,
      taxesTotal: offer.taxesPerPerson * passengers,
    );
  }

  int _price(FlightOffer offer) {
    final passengers = context.read<AppController>().search.payingPassengers;
    final scenario = _scenario(offer);
    switch (tab) {
      case 1:
        return scenario.milesTotal;
      case 2:
        return scenario.cashPlusMilesCash;
      case 3:
        return scenario.fixedMilesTotal == 0
            ? 0x7fffffffffffffff
            : scenario.fixedMilesTotal;
      default:
        return offer.cashTotalCents(passengers);
    }
  }

  Widget _tab(String label, int index) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
          label: Text(label),
          selected: tab == index,
          onSelected: (_) => setState(() => tab = index)));
  Widget _offerCard(FlightOffer o, int rank) {
    final s = context.read<AppController>().search;
    final pax = s.payingPassengers;
    final cash = o.cashTotal(pax);
    final calc = _scenario(o);
    final destinationDate =
        s.tripType == TripType.oneWay ? o.departure : o.returnDeparture;
    final destinationTime =
        s.tripType == TripType.oneWay ? o.arrival : o.returnArrival;
    final title = tab == 0
        ? brl(cash)
        : tab == 1
            ? '${miles(calc.milesTotal)} milhas'
            : tab == 2
                ? brl(calc.cashPlusMilesCash)
                : calc.fixedMilesTotal > 0
                    ? '${miles(calc.fixedMilesTotal)} milhas'
                    : 'Não elegível';
    return Card(
        child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => OfferDetailScreen(offer: o))),
            child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        CircleAvatar(child: Text(o.airline.substring(0, 1))),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(o.airline,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(
                                  '${o.flightNumber} · ${o.stops == 0 ? 'Direto' : '${o.stops} escala(s)'}',
                                  style: Theme.of(context).textTheme.bodySmall),
                              Text(
                                  o.isLive
                                      ? 'Fonte: ${o.source} · Cotação real'
                                      : 'Demonstração: preço fictício',
                                  style: Theme.of(context).textTheme.bodySmall)
                            ])),
                        if (rank <= 3) Chip(label: Text('#$rank'))
                      ]),
                      const SizedBox(height: 14),
                      Row(children: [
                        Expanded(
                            child: _time(o.origin, o.departure, o.arrival)),
                        const Icon(Icons.flight, size: 18),
                        Expanded(
                            child: _time(
                                o.destination, destinationDate, destinationTime,
                                align: CrossAxisAlignment.end))
                      ]),
                      const Divider(height: 24),
                      Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(
                                      tab == 0
                                          ? 'Total do grupo'
                                          : tab == 1
                                              ? 'Resgate integral estimado'
                                              : tab == 2
                                                  ? 'Saldo + complemento'
                                                  : 'Tabela fixa',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                  Text(title,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleLarge
                                          ?.copyWith(
                                              fontWeight: FontWeight.bold)),
                                  Text(
                                      o.taxesIncludedInTotal
                                          ? 'Média por passageiro · taxas incluídas no total'
                                          : '${brl(o.cashPerPerson)} por pessoa + taxas',
                                      style:
                                          Theme.of(context).textTheme.bodySmall)
                                ])),
                            TextButton.icon(
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            OfferDetailScreen(offer: o))),
                                icon: const Icon(Icons.arrow_forward),
                                label: const Text('Detalhes'))
                          ]),
                      if (tab != 0 && calc.effectiveCostPerThousand != null)
                        Text(
                          'Custo efetivo: ${brlDecimal(calc.effectiveCostPerThousand!)}/milheiro',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if (s.hasMiles && tab == 2)
                        Text(
                            'Usando ${miles(calc.milesUsed)} milhas · restante ${brl(calc.cashPlusMilesCash)}',
                            style: Theme.of(context).textTheme.bodySmall),
                      if (tab == 3)
                        Text(
                            'Tabela fixa requer confirmação de parceiro e assento-prêmio.',
                            style: Theme.of(context).textTheme.bodySmall)
                    ]))));
  }

  Widget _time(String code, String date, String time,
          {CrossAxisAlignment align = CrossAxisAlignment.start}) =>
      Column(crossAxisAlignment: align, children: [
        Text(code,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        Text(date),
        Text(time, style: Theme.of(context).textTheme.bodySmall)
      ]);
}
