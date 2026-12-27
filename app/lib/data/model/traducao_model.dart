import 'dart:convert';

List<TraducaoModel> traducaoModelFromJson(String str) =>
    List<TraducaoModel>.from(json.decode(str).map((x) => TraducaoModel.fromJson(x)));

class TraducaoModel {
  final String tradChave;
  final String tradPtBr;
  final String tradEsEs;
  final String tradEnUs;

  TraducaoModel({required this.tradChave, required this.tradPtBr, required this.tradEsEs, required this.tradEnUs});

  factory TraducaoModel.fromJson(Map<String, dynamic> json) => TraducaoModel(
    tradChave: json['tradChave'],
    tradPtBr: json['tradPtBr'],
    tradEsEs: json['tradEsEs'],
    tradEnUs: json['tradEnUs'],
  );

  Map<String, dynamic> toJson() => {
    'tradChave': tradChave,
    'tradPtBr': tradPtBr,
    'tradEsEs': tradEsEs,
    'tradEnUs': tradEnUs,
  };
}
