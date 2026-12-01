/// Registro histórico de peso corporal, gordura (%) e medidas antropométricas (Cápsula Hoi-Poi 2.0).
class MedidaCorporal {
  final int? id;
  final DateTime data;
  final double? pesoKg;
  final double? gorduraPct;
  final double? bracoCm;
  final double? cinturaCm;
  final double? coxaCm;
  final double? peitoCm;

  const MedidaCorporal({
    this.id,
    required this.data,
    this.pesoKg,
    this.gorduraPct,
    this.bracoCm,
    this.cinturaCm,
    this.coxaCm,
    this.peitoCm,
  });

  bool get temAlgumaMedida =>
      pesoKg != null ||
      gorduraPct != null ||
      bracoCm != null ||
      cinturaCm != null ||
      coxaCm != null ||
      peitoCm != null;

  bool get temMedidasExtras =>
      bracoCm != null ||
      cinturaCm != null ||
      coxaCm != null ||
      peitoCm != null;

  MedidaCorporal copyWith({
    int? id,
    DateTime? data,
    double? pesoKg,
    double? gorduraPct,
    double? bracoCm,
    double? cinturaCm,
    double? coxaCm,
    double? peitoCm,
  }) {
    return MedidaCorporal(
      id: id ?? this.id,
      data: data ?? this.data,
      pesoKg: pesoKg ?? this.pesoKg,
      gorduraPct: gorduraPct ?? this.gorduraPct,
      bracoCm: bracoCm ?? this.bracoCm,
      cinturaCm: cinturaCm ?? this.cinturaCm,
      coxaCm: coxaCm ?? this.coxaCm,
      peitoCm: peitoCm ?? this.peitoCm,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'data': data.toIso8601String(),
      if (pesoKg != null) 'pesoKg': pesoKg,
      if (gorduraPct != null) 'gorduraPct': gorduraPct,
      if (bracoCm != null) 'bracoCm': bracoCm,
      if (cinturaCm != null) 'cinturaCm': cinturaCm,
      if (coxaCm != null) 'coxaCm': coxaCm,
      if (peitoCm != null) 'peitoCm': peitoCm,
    };
  }

  factory MedidaCorporal.fromJson(Map<String, dynamic> json) {
    return MedidaCorporal(
      id: (json['id'] as num?)?.toInt(),
      data: DateTime.tryParse(json['data'] as String? ?? '') ?? DateTime.now(),
      pesoKg: (json['pesoKg'] as num?)?.toDouble(),
      gorduraPct: (json['gorduraPct'] as num?)?.toDouble(),
      bracoCm: (json['bracoCm'] as num?)?.toDouble(),
      cinturaCm: (json['cinturaCm'] as num?)?.toDouble(),
      coxaCm: (json['coxaCm'] as num?)?.toDouble(),
      peitoCm: (json['peitoCm'] as num?)?.toDouble(),
    );
  }
}
