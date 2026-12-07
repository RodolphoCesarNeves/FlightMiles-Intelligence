class FixedAwardQuote {
  const FixedAwardQuote(
      {required this.program,
      required this.miles,
      required this.cabin,
      required this.eligible,
      required this.explanation,
      required this.steps});
  final String program, cabin, explanation;
  final int miles;
  final bool eligible;
  final List<String> steps;
}

class FixedAwardEngine {
  static const _country = {
    'JPA': 'BR',
    'REC': 'BR',
    'GRU': 'BR',
    'GIG': 'BR',
    'LIS': 'PT',
    'MAD': 'ES',
    'MIA': 'US',
    'JFK': 'US',
    'PTY': 'PA',
    'LHR': 'GB',
    'CDG': 'FR'
  };
  static const _distanceBands = [
    (0, 1000, 12000),
    (1001, 2000, 18000),
    (2001, 3500, 26000),
    (3501, 5000, 38000),
    (5001, 7000, 52000),
    (7001, 9000, 68000),
    (9001, 12000, 85000),
  ];
  FixedAwardQuote quote(String origin, String destination, String cabin) {
    final international = _country[origin] != null &&
        _country[destination] != null &&
        _country[origin] != _country[destination];
    if (!international) {
      return FixedAwardQuote(
          program: 'Não aplicável',
          miles: 0,
          cabin: cabin,
          eligible: false,
          explanation:
              'A rota informada não foi identificada como internacional no catálogo local.',
          steps: const []);
    }
    final km = _distanceEstimate(origin, destination);
    if (km == null) {
      return FixedAwardQuote(
          program: 'Sem referência',
          miles: 0,
          cabin: cabin,
          eligible: false,
          explanation:
              'Não há distância cadastrada para esta rota. Consulte a tabela oficial do programa e a disponibilidade award.',
          steps: const []);
    }
    final band = _distanceBands.firstWhere((b) => km >= b.$1 && km <= b.$2,
        orElse: () => _distanceBands.last);
    final base = band.$3;
    final amount = cabin == 'Executiva' ? (base * 2.15).round() : base;
    return FixedAwardQuote(
        program: 'Referência Avios por distância',
        miles: amount,
        cabin: cabin,
        eligible: true,
        explanation:
            'Estimativa por faixa de distância (~$km km). Valores e elegibilidade variam conforme programa, parceiro, rota e inventário award.',
        steps: const [
          'Consulte o inventário de assentos-prêmio no programa emissor e no parceiro operador.',
          'Confirme a classe de resgate disponível (ex.: X para econômica ou classe award equivalente).',
          'Valide milhas, taxas, regras de alteração e disponibilidade para todos os passageiros.',
          'Transfira pontos somente após confirmar disponibilidade e prazo de crédito.',
          'Finalize a emissão diretamente no site, aplicativo ou canal oficial do programa.'
        ]);
  }

  int? _distanceEstimate(String a, String b) {
    final key = '$a-$b';
    const known = {
      'JPA-LIS': 5800,
      'REC-LIS': 5600,
      'GRU-LIS': 7950,
      'GRU-MAD': 8400,
      'GRU-MIA': 6570,
      'GRU-JFK': 7680,
      'REC-MAD': 6200,
      'JPA-MAD': 6500,
      'GRU-PTY': 5100
    };
    return known[key] ?? known['$b-$a'];
  }
}
