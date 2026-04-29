import 'package:equatable/equatable.dart';

class SpecializationOption extends Equatable {
  const SpecializationOption({
    required this.id,
    required this.name,
    this.imageUrl,
  });

  final String id;
  final String name;
  final String? imageUrl;

  @override
  List<Object?> get props => [id, name, imageUrl];
}
