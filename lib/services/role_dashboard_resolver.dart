import 'package:flutter/widgets.dart';

import '../models/user_model.dart';
import '../screens/home_screen.dart';
import '../screens/panitia/ketua/ketua_portal_screen.dart';
import '../screens/panitia/wakil/wakil_portal_screen.dart';
import '../screens/panitia/bendahara/bendahara_portal_screen.dart';
import '../screens/panitia/sekretaris/sekretaris_portal_screen.dart';

/// Single role-to-portal mapping used after auth and live profile updates.
class RoleDashboardResolver {
  RoleDashboardResolver._();

  static Widget screenFor(UserRole role) {
    switch (role) {
      case UserRole.member:
        return const HomeScreen();
      case UserRole.president:
        return const KetuaPortalScreen();
      case UserRole.vicePresident:
        return const WakilPortalScreen();
      case UserRole.secretary:
        return const SekretarisPortalScreen();
      case UserRole.treasurer:
        return const BendaharaPortalScreen();
    }
  }
}
