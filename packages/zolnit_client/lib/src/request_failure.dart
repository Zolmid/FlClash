class RequestNotSent implements Exception {
  const RequestNotSent();
}

class OriginEnrollmentRequired implements Exception {
  const OriginEnrollmentRequired({this.allowSystemDnsFallback = false});

  final bool allowSystemDnsFallback;
}
