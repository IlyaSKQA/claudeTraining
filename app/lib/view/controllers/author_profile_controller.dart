import 'package:flutter/foundation.dart';

import '../../core/view_state.dart';
import '../../domain/entities.dart';
import '../../domain/usecases.dart';

class AuthorProfileController extends ChangeNotifier {
  AuthorProfileController(this._getProfile);

  final GetAuthorProfile _getProfile;

  ViewState<AuthorProfile> state = ViewState.loading();

  Future<void> load(int ownerId) async {
    state = ViewState.loading();
    notifyListeners();
    try {
      state = ViewState.data(await _getProfile(ownerId));
    } catch (error) {
      state = ViewState.error('Не удалось загрузить профиль: $error');
    }
    notifyListeners();
  }
}
