class HashTag {
  int? pk;
  String name;
  HashTag({this.pk, required this.name});

  factory HashTag.fromJson(Map<String, dynamic> json) {
    return HashTag(
      pk: json['pk'] as int?,
      name: json['name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pk': pk,
      'name': name,
    };
  }

  @override
  String toString() {
    return 'HashTag(pk: $pk, name: $name)';
  }
}
