import 'package:fl_mhis_hr/injector/injector.dart';
import 'package:fl_mhis_hr/models/v2/models.dart';
import 'package:fl_mhis_hr/pages/bottom_menu.dart';
import 'package:fl_mhis_hr/pages/login/screen/forgot_password_screen.dart';
import 'package:fl_mhis_hr/pages/login/screen/inactive_account_screen.dart';
import 'package:fl_mhis_hr/pages/pages.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

final NavigationService _nav = locator<NavigationService>();
final GlobalKey<NavigatorState> _dashboardNavigatorKey =
    GlobalKey<NavigatorState>(debugLabel: 'dashboard');

class RouteNavigation {
  static final GoRouter router = GoRouter(
    navigatorKey: _nav.navKey,
    initialLocation: '/splash',
    routes: [
      GoRoute(
        parentNavigatorKey: _nav.navKey,
        path: '/splash',
        pageBuilder: (context, state) => const NoTransitionPage(
          child: SplashScreen(),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _nav.navKey,
        path: '/auth',
        pageBuilder: (context, state) {
          return const NoTransitionPage(
            child: LoginScreen(),
          );
        },
      ),
      GoRoute(
        parentNavigatorKey: _nav.navKey,
        path: '/forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _nav.navKey,
        path: '/account-inactive',
        builder: (context, state) => const InactiveAccountScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _nav.navKey,
        path: '/finggerprint',
        pageBuilder: (context, state) {
          return const NoTransitionPage(
            child: FingerprintLoginScreen(),
          );
        },
      ),
      ShellRoute(
        restorationScopeId: "",
        navigatorKey: _dashboardNavigatorKey,
        builder: (BuildContext context, GoRouterState state, Widget child) {
          return BottomMenu(child: child);
        },
        routes: [
          GoRoute(
            parentNavigatorKey: _dashboardNavigatorKey,
            path: '/',
            pageBuilder: (context, state) {
              return const NoTransitionPage(
                child: HomeScreen(),
              );
            },
            routes: [
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'announcement',
                name: "announcement",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: NewsletterScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'sop',
                name: 'sop',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: SopScreen(),
                ),
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'visitor',
                name: 'visitor',
                pageBuilder: (context, state) {
                  final initialTab =
                      state.extra is int && state.extra == 1 ? 1 : 0;
                  return NoTransitionPage(
                    child: VisitorScreen(initialTab: initialTab),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'service-desk',
                name: 'service-desk',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: ServiceDeskScreen(),
                ),
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'school-calendar',
                name: "school-calendar",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: CalendarScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'general-announcement',
                name: "general-announcement",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: GeneralAnnouncementScreen(),
                  );
                },
                routes: [
                  GoRoute(
                    parentNavigatorKey: _nav.navKey,
                    path: 'form',
                    name: "general-announcement-form",
                    pageBuilder: (context, state) {
                      return const NoTransitionPage(
                        child: GeneralAnnouncementForm(),
                      );
                    },
                  ),
                  GoRoute(
                    parentNavigatorKey: _nav.navKey,
                    path: 'view',
                    name: "general-announcement-view",
                    pageBuilder: (context, state) {
                      var extra = state.extra as Map<String, dynamic>;
                      return NoTransitionPage(
                        child: GeneralAnnouncementView(
                          announcement: extra['announcement'],
                        ),
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'home/attendance',
                name: "attendance-screen",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: AttendanceScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'home/timeoff',
                name: "timeoff-approval",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: RequestScreen(),
                  );
                },
                routes: [
                  GoRoute(
                    parentNavigatorKey: _nav.navKey,
                    path: 'detail',
                    name: "timeoff-detail",
                    pageBuilder: (context, state) {
                      var extra = state.extra as Map<String, dynamic>;
                      final approvalId = extra['approvalId'];
                      return NoTransitionPage(
                        child: RequestDetailScreen(
                          requestId: extra['requestId'],
                          approvalId: approvalId is int ? approvalId : null,
                        ),
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'home/timeoff-requests',
                name: 'timeoff-requests',
                pageBuilder: (context, state) => const NoTransitionPage(
                  child: AllTimeoffScreen(),
                ),
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'payment-slip',
                name: "paymentsllip",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: PaymentslipScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'contact',
                name: "employee-contact",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: ContactScreen(),
                  );
                },
                routes: [
                  GoRoute(
                    parentNavigatorKey: _nav.navKey,
                    path: 'detail',
                    name: 'employee-detail',
                    pageBuilder: (context, state) {
                      final extra = state.extra as Map<String, dynamic>;
                      return NoTransitionPage(
                        child: EmployeeDetailScreen(
                          employee: extra['data'] as Employee,
                        ),
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'kpi',
                name: "kpi",
                pageBuilder: (context, state) {
                  return NoTransitionPage(
                    child: KpiScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'live-ashar',
                name: "live-ashar",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: ClockInAsharScreen(),
                  );
                },
                routes: [
                  GoRoute(
                    parentNavigatorKey: _nav.navKey,
                    path: 'tap-in',
                    name: "tap-in-ashar",
                    pageBuilder: (context, state) {
                      return const NoTransitionPage(
                        child: PrayMapScreen(),
                      );
                    },
                  ),
                ],
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'attendance-history',
                name: "attendance-history",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: AttendanceHistoryScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'attendance-all',
                name: "attendance-all",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: AllAttendanceScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'attendance/clockin',
                name: "clockin",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: ClockinClockoutScreen(
                      type: "clock_in",
                    ),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'attendance/checkout',
                name: "clockout",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: ClockinClockoutScreen(
                      type: "clock_out",
                    ),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'attendance-response',
                name: "attendance-response",
                pageBuilder: (context, state) {
                  var extra = state.extra as Map<String, dynamic>;
                  return NoTransitionPage(
                    child: AttendanceResponseScreen(
                      attendance: extra['data'],
                    ),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            parentNavigatorKey: _dashboardNavigatorKey,
            path: '/profile',
            pageBuilder: (context, state) {
              return const NoTransitionPage(
                child: ProfileScreen(),
              );
            },
            routes: [
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'setting',
                name: "setting",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: SettingScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'password/change',
                name: "change-password",
                pageBuilder: (context, state) {
                  return const NoTransitionPage(
                    child: ChangePasswordScreen(),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'personal/info',
                name: "personal-info",
                pageBuilder: (context, state) {
                  var extra = state.extra as Map<String, dynamic>;
                  Person person = extra['data'];
                  return NoTransitionPage(
                    child: PersonalInfo(
                      listForm: person.listForm(),
                      title: "Personal Info",
                    ),
                  );
                },
              ),
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'employment/info',
                name: "employment-info",
                pageBuilder: (context, state) {
                  var extra = state.extra as Map<String, dynamic>;
                  Employment employment = extra['data'];
                  return NoTransitionPage(
                    child: PersonalInfo(
                      listForm: employment.listForm(),
                      title: "Employment Info",
                    ),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            parentNavigatorKey: _dashboardNavigatorKey,
            path: '/academy',
            pageBuilder: (context, state) {
              return const NoTransitionPage(
                child: AcademyScreen(),
              );
            },
          ),
          GoRoute(
            parentNavigatorKey: _dashboardNavigatorKey,
            path: '/timeoff',
            pageBuilder: (context, state) {
              return const NoTransitionPage(
                child: TimeoffScreen(),
              );
            },
            routes: [
              GoRoute(
                parentNavigatorKey: _nav.navKey,
                path: 'create',
                name: "create-timeoff",
                pageBuilder: (context, state) {
                  var extra = state.extra as Map<String, dynamic>;
                  Timeoff timeoff = extra['data'];
                  return NoTransitionPage(
                    child: TimeoffFormScreen(timeoff: timeoff),
                  );
                },
              ),
            ],
          ),
          GoRoute(
            parentNavigatorKey: _dashboardNavigatorKey,
            path: '/employee',
            pageBuilder: (context, state) {
              return const NoTransitionPage(
                child: EmployeeScreenV2(),
              );
            },
          ),
        ],
      ),
    ],
  );
}
