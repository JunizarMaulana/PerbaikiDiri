import 'package:equatable/equatable.dart';
import '../models/curated_link.dart';

abstract class LinkEvent extends Equatable {
  const LinkEvent();

  @override
  List<Object?> get props => [];
}

class FetchPreviewEvent extends LinkEvent {
  final String url;
  const FetchPreviewEvent(this.url);

  @override
  List<Object?> get props => [url];
}

class SaveDraftEvent extends LinkEvent {
  final CuratedLink link;
  const SaveDraftEvent(this.link);

  @override
  List<Object?> get props => [link];
}

class PublishLinkEvent extends LinkEvent {
  final CuratedLink link;
  const PublishLinkEvent(this.link);

  @override
  List<Object?> get props => [link];
}

class DeleteLinkEvent extends LinkEvent {
  final int? localId;
  final String? firestoreId;
  const DeleteLinkEvent({this.localId, this.firestoreId});

  @override
  List<Object?> get props => [localId, firestoreId];
}
