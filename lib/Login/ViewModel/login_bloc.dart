import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vigo/Login/Model/login_reposiratory.dart';


// ---------- Events: what the user does ----------

sealed class LoginEvent {
  const LoginEvent();
}

final class LoginSubmitted extends LoginEvent {
  const LoginSubmitted({required this.email, required this.password});
  final String email;
  final String password;
}

// ---------- States: what the screen shows ----------

sealed class LoginState {
  const LoginState();
}

final class LoginInitial extends LoginState {
  const LoginInitial();
}

final class LoginLoading extends LoginState {
  const LoginLoading();
}

final class LoginSuccess extends LoginState {
  const LoginSuccess();
}

final class LoginFailure extends LoginState {
  const LoginFailure(this.message);
  final String message;
}

// ---------- Bloc: receives events, sends out states ----------

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc(this._repository) : super(const LoginInitial()) {
    on<LoginSubmitted>(_onSubmitted);
  }

  final LoginRepository _repository;

  Future<void> _onSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    if (state is LoginLoading) return; // Ignore double taps.

    emit(const LoginLoading());
    try {
      await _repository.login(event.email, event.password);
      emit(const LoginSuccess());
    } on LoginException catch (e) {
      emit(LoginFailure(e.message));
    } catch (e, stackTrace) {
      addError(e, stackTrace);
      emit(
        const LoginFailure(
          'Could not log in. Check your connection and try again.',
        ),
      );
    }
  }
}