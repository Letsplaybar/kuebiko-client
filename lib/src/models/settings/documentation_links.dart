
/// Links to the manual (German / English) and the API documentation (Swagger UI) of a server.
class DocumentationLinks {
  final Uri de;
  final Uri en;
  final Uri api;

  DocumentationLinks({required this.de, required this.en, required this.api});

  factory DocumentationLinks.fromJson(Map json) => DocumentationLinks(
      de: Uri.parse(json['de'].toString()),
      en: Uri.parse(json['en'].toString()),
      api: Uri.parse(json['api'].toString())
  );
}
