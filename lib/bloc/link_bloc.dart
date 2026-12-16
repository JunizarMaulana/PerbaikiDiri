import 'package:flutter_bloc/flutter_bloc.dart';
import '../repositories/link_repository.dart';
import 'link_event.dart';
import 'link_state.dart';

class LinkBloc extends Bloc<LinkEvent, LinkState> {
  final LinkRepository linkRepository;

  LinkBloc({required this.linkRepository}) : super(LinkInitial()) {
    on<FetchPreviewEvent>(_onFetchPreview);
    on<SaveDraftEvent>(_onSaveDraft);
    on<PublishLinkEvent>(_onPublishLink);
    on<DeleteLinkEvent>(_onDeleteLink);
  }

  Future<void> _onFetchPreview(
      FetchPreviewEvent event, Emitter<LinkState> emit) async {
    emit(LinkLoading());
    try {
      final metadata = await linkRepository.fetchMetadata(event.url);
      emit(PreviewSuccess(metadata));
    } catch (e) {
      emit(LinkError(e.toString()));
    }
  }

  Future<void> _onSaveDraft(
      SaveDraftEvent event, Emitter<LinkState> emit) async {
    emit(LinkLoading());
    try {
      await linkRepository.saveLocalDraft(event.link);
      emit(const LinkActionSuccess('Berhasil menyimpan draf ke SQLite!'));
    } catch (e) {
      emit(LinkError(e.toString()));
    }
  }

  Future<void> _onPublishLink(
      PublishLinkEvent event, Emitter<LinkState> emit) async {
    emit(LinkLoading());
    try {
      await linkRepository.publishToCloud(event.link);
      emit(const LinkActionSuccess('Berhasil menerbitkan link ke Cloud Firestore!'));
    } catch (e) {
      emit(LinkError(e.toString()));
    }
  }

  Future<void> _onDeleteLink(
      DeleteLinkEvent event, Emitter<LinkState> emit) async {
    emit(LinkLoading());
    try {
      if (event.localId != null) {
        await linkRepository.deleteLocalDraft(event.localId!);
      }
      if (event.firestoreId != null) {
        await linkRepository.deleteCloudLink(event.firestoreId!);
      }
      emit(const LinkActionSuccess('Berhasil menghapus link!'));
    } catch (e) {
      emit(LinkError(e.toString()));
    }
  }
}
