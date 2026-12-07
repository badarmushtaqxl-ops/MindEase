import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/appointments_api.dart';

final counselorsProvider = FutureProvider.autoDispose<List<Counselor>>(
  (ref) => ref.watch(appointmentsApiProvider).counselors(),
);

final myAppointmentsProvider = FutureProvider.autoDispose<List<Appointment>>(
  (ref) => ref.watch(appointmentsApiProvider).mine(),
);

final consentsProvider = FutureProvider.autoDispose<List<Consent>>(
  (ref) => ref.watch(appointmentsApiProvider).consents(),
);
