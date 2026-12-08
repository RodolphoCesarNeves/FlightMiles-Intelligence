import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import '../../core/app_controller.dart';
import '../../domain/entities/flight_offer.dart';
import '../../domain/entities/travel_search.dart';
import '../../domain/services/fixed_award_engine.dart';
import '../../domain/services/miles_calculator.dart';
import '../widgets/common.dart';

class OfferDetailScreen extends StatelessWidget {
  const OfferDetailScreen({super.key, required this.offer});
  final FlightOffer offer;
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppController>().search;
    final pax = s.payingPassengers;
    final cash = offer.cashTotal(pax);
    final exactCash = offer.cashTotalCents(pax) / 100;
    final calc = MilesCalculator.calculate(
        cashTotal: cash,
        milesPerPerson: offer.milesPerPerson,
        fixedMilesPerPerson: offer.fixedMilesPerPerson,
        passengers: pax,
        balance: s.hasMiles
            ? MilesCalculator.applyTransferBonus(
                s.milesBalance, s.transferBonus)
            : 0,
        taxesTotal: offer.taxesPerPerson * pax);
    final award = FixedAwardEngine().quote(s.origin, s.destination, s.cabin);
    return Scaffold(
        appBar: AppBar(title: const Text('Detalhes da oferta')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(offer.airline,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        Text(
                            '${offer.flightNumber} · ${offer.origin} → ${offer.destination}'),
                        const SizedBox(height: 14),
                        Text('${offer.departure}  ${offer.arrival}'),
                        if (s.tripType == TripType.roundTrip)
                          Text(
                              'Retorno: ${offer.returnDeparture}  ${offer.returnArrival}'),
                        Text(offer.stops == 0
                            ? 'Voo direto'
                            : '${offer.stops} escala(s)'),
                        Text('Bagagem: ${offer.baggage}'),
                        if (offer.isPackage)
                          Text(
                              'Hospedagem: ${offer.hotelName} · ${offer.hotelNights} noites')
                      ]))),
          const SizedBox(height: 12),
          _section(context, 'Comparativo de pagamento', [
            _line('Dinheiro · por pessoa',
                brlDecimal((offer.exactCashPerPersonCents + offer.exactTaxesPerPersonCents) / 100)),
            _line('Dinheiro · total do grupo', brlDecimal(exactCash)),
            _line(
                'Milhas · total estimado', '${miles(calc.milesTotal)} milhas'),
            _line(
                'Taxas',
                offer.taxesIncludedInTotal
                    ? 'Incluídas no total; não discriminadas'
                    : brlDecimal(offer.exactTaxesPerPersonCents * pax / 100)),
            _line(
                'Custo efetivo por milheiro',
                calc.effectiveCostPerThousand == null
                    ? 'Sem milhas utilizadas'
                    : brlDecimal(calc.effectiveCostPerThousand!)),
            _line('Dinheiro + milhas',
                '${miles(calc.milesUsed)} milhas + ${brl(calc.cashPlusMilesCash)}'),
            if (s.hasMiles)
              _line('Saldo considerado com bônus',
                  '${miles(MilesCalculator.applyTransferBonus(s.milesBalance, s.transferBonus))} milhas'),
            if (s.hasMiles)
              _line('Saldo após uso estimado',
                  '${miles(calc.balanceAfter)} milhas'),
            _line('Passageiros pagantes', '$pax (adultos + crianças)')
          ]),
          const SizedBox(height: 12),
          _section(context, 'Tabela fixa internacional', [
            _line(
                'Elegibilidade',
                award.eligible
                    ? 'Rota internacional detectada'
                    : 'Não identificada'),
            if (award.eligible) ...[
              _line('Programa de referência', award.program),
              _line('Cabine', award.cabin),
              _line('Milhas estimadas',
                  '${miles(award.miles * pax)} para o grupo'),
              Text(award.explanation,
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              ...award.steps.asMap().entries.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('${e.key + 1}. ${e.value}')))
            ],
            if (!award.eligible)
              const Text(
                  'A tabela fixa internacional não foi aplicada a esta rota.')
          ]),
          const SizedBox(height: 12),
          _section(context, 'Transparência da oferta', [
            Text(
                offer.isLive
                    ? 'Fonte: ${offer.source}. Cotação recebida de uma integração identificada como dados reais. O preço e a disponibilidade ainda precisam ser revalidados no fornecedor antes da compra.'
                    : 'Fonte: ${offer.source}. Esta oferta é uma simulação local e não representa disponibilidade, preço ou inventário confirmado pela companhia.',
                style: Theme.of(context).textTheme.bodySmall),
            if (offer.isLive)
              Text(offer.evidenceType == 'LIVE_BOOKABLE'
                  ? 'Evidência: fornecedor disponibilizou um canal de compra.'
                  : 'Evidência: cotação descoberta; compra e disponibilidade exigem confirmação no site da companhia.',
                  style: Theme.of(context).textTheme.bodySmall),
            if (offer.isLive && offer.fetchedAt != null) ...[
              const SizedBox(height: 8),
              Text('Consultado em: ${offer.fetchedAt!.toLocal()}',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            if (offer.isLive && offer.expiresAt != null) ...[
              const SizedBox(height: 8),
              Text('Validade informada: ${offer.expiresAt!.toLocal()}',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            Text(
                offer.isLive
                    ? 'Confirme o valor final, impostos, bagagem e regras tarifárias no fornecedor. Uma cotação não garante emissão.'
                    : 'Use o endereço apenas para consultar opções externas; valide preço, bagagem, regras tarifárias e disponibilidade.',
                style: Theme.of(context).textTheme.bodySmall)
          ]),
          const SizedBox(height: 16),
          if (offer.isLive && !offer.id.startsWith('ignav_'))
            FilledButton.icon(
              onPressed: offer.isExpired ? null : () async {
                try {
                  final result = await context.read<AppController>().revalidateOffer(offer.id);
                  if (!context.mounted) return;
                  final amount = result['totalAmountBrl'];
                  final expiry = result['expiresAt'];
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    duration: const Duration(seconds: 8),
                    content: Text('Preço reconsultado: ${brlDecimal((amount as num).toDouble())}. Validade informada: ${expiry ?? 'não informada'}. Confirme novamente antes da emissão.'),
                  ));
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(error.toString().replaceFirst('Bad state: ', '')),
                  ));
                }
              },
              icon: const Icon(Icons.refresh),
              label: Text(offer.isExpired
                  ? 'Cotação expirada — pesquise novamente'
                  : 'Revalidar preço no fornecedor'),
            ),
          if (offer.isLive && offer.id.startsWith('ignav_'))
            FilledButton.icon(
              onPressed: offer.isExpired ? null : () => _showBookingLinks(context),
              icon: const Icon(Icons.shopping_cart_outlined),
              label: const Text('Consultar canais de compra'),
            ),
          if (offer.bookingUrl.isNotEmpty)
            OutlinedButton.icon(
              onPressed: offer.isExpired ? null : () => _open(context),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Abrir canal de compra'),
            )
        ]));
  }

  Widget _section(BuildContext c, String title, List<Widget> children) => Card(
      child: Padding(
          padding: const EdgeInsets.all(16),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: Theme.of(c)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            ...children
          ])));
  Widget _line(String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(children: [
        Expanded(child: Text(label)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600))
      ]));
  Future<void> _showBookingLinks(BuildContext context) async {
    try {
      final result = await context.read<AppController>().getBookingLinks(offer.id);
      if (!context.mounted) return;
      final links = (result['links'] as List? ?? [])
          .whereType<Map>()
          .toList();
      if (links.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('A Ignav não retornou um canal de compra para este itinerário.'),
        ));
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Canais de compra encontrados'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView(
              shrinkWrap: true,
              children: links.map((link) {
                final provider = link['provider']?.toString() ?? 'Vendedor';
                final specificity = link['specificity'] == 'exact_flight'
                    ? 'Voo selecionado'
                    : 'Resultados de pesquisa';
                return ListTile(
                  title: Text(provider),
                  subtitle: Text(specificity),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: () async {
                    final uri = Uri.tryParse(link['url']?.toString() ?? '');
                    if (uri != null && uri.scheme == 'https' && uri.host.isNotEmpty) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    }
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Fechar'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(error.toString().replaceFirst('Bad state: ', '')),
      ));
    }
  }

  Future<void> _open(BuildContext context) async {
    final uri = Uri.parse(offer.bookingUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
        context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Não foi possível abrir o endereço de consulta.')));
    }
  }
}
