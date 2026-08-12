import 'package:get/get.dart';
import 'package:prism_wallet/screens/auth/auth_view.dart';
import 'package:prism_wallet/screens/dashboard/dashboard_view.dart';



class AppRoutes {
  static const auth = '/auth';
  static const dashboard = '/dashboard';

  static final routes = [
    GetPage(
        name: auth,
        page: () => const AuthView(),
        transition: Transition.fadeIn),
    GetPage(
        name: dashboard,
        page: () => const DashboardView(),
        transition: Transition.fadeIn),
  ];
}
