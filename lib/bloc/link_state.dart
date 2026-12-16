import 'package:equatable/equatable.dart';

abstract class LinkState extends Equatable {
  const LinkState();

  @override
  List<Object?> get props => [];
}

class LinkInitial extends LinkState {}

class LinkLoading extends LinkState {}

class PreviewSuccess extends LinkState {
  final Map<String, String> metadata;
  const PreviewSuccess(this.metadata);

  @override
  List<Object?> get props => [metadata];
}

class LinkActionSuccess extends LinkState {
  final String message;
  const LinkActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class LinkError extends LinkState {
  final String message;
  const LinkError(this.message);

  @override
  List<Object?> get props => [message];
}
