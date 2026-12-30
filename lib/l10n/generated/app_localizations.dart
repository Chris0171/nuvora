import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In es, this message translates to:
  /// **'Te damos la bienvenida a Nuvora'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingWelcomeDescription.
  ///
  /// In es, this message translates to:
  /// **'Avanza con calma cada día con un espacio de trabajo diseñado para ayudarte a concentrarte, ganar claridad y progresar.'**
  String get onboardingWelcomeDescription;

  /// No description provided for @onboardingOrganizeTitle.
  ///
  /// In es, this message translates to:
  /// **'Organiza tu vida'**
  String get onboardingOrganizeTitle;

  /// No description provided for @onboardingOrganizeDescription.
  ///
  /// In es, this message translates to:
  /// **'Gestiona tareas y guarda notas en un solo lugar para mantener tus prioridades claras y listas para pasar a la acción.'**
  String get onboardingOrganizeDescription;

  /// No description provided for @onboardingInsightsTitle.
  ///
  /// In es, this message translates to:
  /// **'Sigue tu productividad'**
  String get onboardingInsightsTitle;

  /// No description provided for @onboardingInsightsDescription.
  ///
  /// In es, this message translates to:
  /// **'Consulta tus tendencias de concentración, ritmo de finalización y señales de progreso en un panel prémium despejado.'**
  String get onboardingInsightsDescription;

  /// No description provided for @onboardingTasksDescription.
  ///
  /// In es, this message translates to:
  /// **'Prioriza tu día con claridad y ritmo.'**
  String get onboardingTasksDescription;

  /// No description provided for @onboardingNotesDescription.
  ///
  /// In es, this message translates to:
  /// **'Guarda tus ideas antes de que desaparezcan.'**
  String get onboardingNotesDescription;

  /// No description provided for @onboardingSkip.
  ///
  /// In es, this message translates to:
  /// **'Omitir'**
  String get onboardingSkip;

  /// No description provided for @onboardingContinue.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get onboardingContinue;

  /// No description provided for @onboardingStart.
  ///
  /// In es, this message translates to:
  /// **'Comenzar'**
  String get onboardingStart;

  /// No description provided for @onboardingPageProgress.
  ///
  /// In es, this message translates to:
  /// **'Página {page} de {total}'**
  String onboardingPageProgress(int page, int total);

  /// No description provided for @onboardingGoalTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu objetivo'**
  String get onboardingGoalTitle;

  /// No description provided for @onboardingGoalOptional.
  ///
  /// In es, this message translates to:
  /// **'Opcional. Elige lo que te gustaría conseguir.'**
  String get onboardingGoalOptional;

  /// No description provided for @onboardingGoalOrganizeTasks.
  ///
  /// In es, this message translates to:
  /// **'Organizar mis tareas'**
  String get onboardingGoalOrganizeTasks;

  /// No description provided for @onboardingGoalProductivity.
  ///
  /// In es, this message translates to:
  /// **'Mejorar mi productividad'**
  String get onboardingGoalProductivity;

  /// No description provided for @onboardingGoalHabits.
  ///
  /// In es, this message translates to:
  /// **'Crear hábitos de organización'**
  String get onboardingGoalHabits;

  /// No description provided for @onboardingGoalReminders.
  ///
  /// In es, this message translates to:
  /// **'Gestionar mis recordatorios'**
  String get onboardingGoalReminders;

  /// No description provided for @onboardingGoalWorkStudy.
  ///
  /// In es, this message translates to:
  /// **'Organizar el trabajo o los estudios'**
  String get onboardingGoalWorkStudy;

  /// No description provided for @onboardingGoalOverview.
  ///
  /// In es, this message translates to:
  /// **'Ver un resumen de mis actividades'**
  String get onboardingGoalOverview;

  /// No description provided for @onboardingGoalOther.
  ///
  /// In es, this message translates to:
  /// **'Otro'**
  String get onboardingGoalOther;

  /// No description provided for @onboardingGoalDescription.
  ///
  /// In es, this message translates to:
  /// **'Describe tu objetivo (opcional)'**
  String get onboardingGoalDescription;

  /// No description provided for @onboardingGoalSaveDescription.
  ///
  /// In es, this message translates to:
  /// **'Guardar descripción del objetivo'**
  String get onboardingGoalSaveDescription;

  /// No description provided for @onboardingGoalTooLong.
  ///
  /// In es, this message translates to:
  /// **'Usa como máximo {count, plural, one{{count} carácter} other{{count} caracteres}}.'**
  String onboardingGoalTooLong(int count);

  /// No description provided for @onboardingGoalLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando objetivo'**
  String get onboardingGoalLoading;

  /// No description provided for @onboardingGoalLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cargar tu objetivo.'**
  String get onboardingGoalLoadError;

  /// No description provided for @onboardingGoalSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar tu objetivo.'**
  String get onboardingGoalSaveError;

  /// No description provided for @onboardingFirstTaskTitle.
  ///
  /// In es, this message translates to:
  /// **'Empieza con una tarea'**
  String get onboardingFirstTaskTitle;

  /// No description provided for @onboardingFirstTaskDescription.
  ///
  /// In es, this message translates to:
  /// **'Te damos la bienvenida a Nuvora. Añade una tarea para tener claro tu siguiente paso y encontrarlo fácilmente.'**
  String get onboardingFirstTaskDescription;

  /// No description provided for @onboardingCreateFirstTask.
  ///
  /// In es, this message translates to:
  /// **'Crear mi primera tarea'**
  String get onboardingCreateFirstTask;

  /// No description provided for @onboardingSkipForNow.
  ///
  /// In es, this message translates to:
  /// **'Omitir por ahora'**
  String get onboardingSkipForNow;

  /// No description provided for @onboardingTaskRecoveryError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo recuperar la tarea. Inténtalo de nuevo.'**
  String get onboardingTaskRecoveryError;

  /// No description provided for @onboardingFirstReminderBack.
  ///
  /// In es, this message translates to:
  /// **'Volver a la primera tarea'**
  String get onboardingFirstReminderBack;

  /// No description provided for @onboardingReminderReady.
  ///
  /// In es, this message translates to:
  /// **'Tu recordatorio está listo'**
  String get onboardingReminderReady;

  /// No description provided for @onboardingReminderTitle.
  ///
  /// In es, this message translates to:
  /// **'Recuerda lo importante'**
  String get onboardingReminderTitle;

  /// No description provided for @onboardingReminderReadyDescription.
  ///
  /// In es, this message translates to:
  /// **'Tu recordatorio está guardado. Termina la configuración para continuar.'**
  String get onboardingReminderReadyDescription;

  /// No description provided for @onboardingReminderDescription.
  ///
  /// In es, this message translates to:
  /// **'Crea un recordatorio para una tarea o actividad. Las notificaciones pueden ayudarte a recordarla en el momento oportuno.'**
  String get onboardingReminderDescription;

  /// No description provided for @onboardingNotificationsDisabled.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones están desactivadas en Ajustes. Aun así, puedes guardar recordatorios.'**
  String get onboardingNotificationsDisabled;

  /// No description provided for @onboardingPermissionChecking.
  ///
  /// In es, this message translates to:
  /// **'Comprobando el permiso de notificaciones...'**
  String get onboardingPermissionChecking;

  /// No description provided for @onboardingPermissionCheckError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo comprobar el permiso de notificaciones. Aun así, puedes guardar recordatorios.'**
  String get onboardingPermissionCheckError;

  /// No description provided for @onboardingPermissionRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar comprobación del permiso'**
  String get onboardingPermissionRetry;

  /// No description provided for @onboardingPermissionGranted.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones del dispositivo están permitidas.'**
  String get onboardingPermissionGranted;

  /// No description provided for @onboardingPermissionUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones no están disponibles en este dispositivo.'**
  String get onboardingPermissionUnsupported;

  /// No description provided for @onboardingPermissionBlocked.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones del dispositivo están bloqueadas. Revisa los ajustes del dispositivo para activarlas.'**
  String get onboardingPermissionBlocked;

  /// No description provided for @onboardingPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'El permiso de notificaciones del dispositivo está denegado. Aun así, puedes guardar recordatorios.'**
  String get onboardingPermissionDenied;

  /// No description provided for @onboardingPermissionPrompt.
  ///
  /// In es, this message translates to:
  /// **'Permite las notificaciones del dispositivo para recibir avisos de recordatorios. Puedes guardar recordatorios sin conceder el permiso.'**
  String get onboardingPermissionPrompt;

  /// No description provided for @onboardingPermissionAllow.
  ///
  /// In es, this message translates to:
  /// **'Permitir notificaciones'**
  String get onboardingPermissionAllow;

  /// No description provided for @onboardingPermissionNotGranted.
  ///
  /// In es, this message translates to:
  /// **'No se ha concedido el permiso. Aun así, puedes guardar recordatorios.'**
  String get onboardingPermissionNotGranted;

  /// No description provided for @onboardingPermissionRequestError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo solicitar el permiso. Aun así, puedes guardar recordatorios.'**
  String get onboardingPermissionRequestError;

  /// No description provided for @onboardingFutureRemindersOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo los recordatorios activos programados para una fecha futura pueden enviar avisos.'**
  String get onboardingFutureRemindersOnly;

  /// No description provided for @onboardingTasksLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando tareas...'**
  String get onboardingTasksLoading;

  /// No description provided for @onboardingTasksLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las tareas. Puedes crear un recordatorio independiente.'**
  String get onboardingTasksLoadError;

  /// No description provided for @onboardingTasksRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar carga de tareas'**
  String get onboardingTasksRetry;

  /// No description provided for @onboardingNoTaskNeeded.
  ///
  /// In es, this message translates to:
  /// **'No hace falta una tarea: crea un recordatorio independiente.'**
  String get onboardingNoTaskNeeded;

  /// No description provided for @onboardingLinkTask.
  ///
  /// In es, this message translates to:
  /// **'Vincular una tarea (opcional)'**
  String get onboardingLinkTask;

  /// No description provided for @onboardingLinkTaskHint.
  ///
  /// In es, this message translates to:
  /// **'Para vincular una tarea, selecciona Tarea como tipo de recordatorio.'**
  String get onboardingLinkTaskHint;

  /// No description provided for @onboardingNoLinkedTask.
  ///
  /// In es, this message translates to:
  /// **'Sin tarea vinculada'**
  String get onboardingNoLinkedTask;

  /// No description provided for @onboardingCreateFirstReminder.
  ///
  /// In es, this message translates to:
  /// **'Crear mi primer recordatorio'**
  String get onboardingCreateFirstReminder;

  /// No description provided for @onboardingSkipReminder.
  ///
  /// In es, this message translates to:
  /// **'Omitir recordatorio'**
  String get onboardingSkipReminder;

  /// No description provided for @onboardingFinishSetup.
  ///
  /// In es, this message translates to:
  /// **'Terminar configuración'**
  String get onboardingFinishSetup;

  /// No description provided for @onboardingReminderScheduleError.
  ///
  /// In es, this message translates to:
  /// **'El recordatorio se guardó, pero no se pudieron programar algunas notificaciones. Inténtalo de nuevo más tarde.'**
  String get onboardingReminderScheduleError;

  /// No description provided for @onboardingReminderRecoveryError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo recuperar el recordatorio. Inténtalo de nuevo.'**
  String get onboardingReminderRecoveryError;

  /// No description provided for @onboardingProgressSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el progreso. Inténtalo de nuevo.'**
  String get onboardingProgressSaveError;

  /// No description provided for @onboardingRecoveryLoading.
  ///
  /// In es, this message translates to:
  /// **'Recuperando la configuración inicial'**
  String get onboardingRecoveryLoading;

  /// No description provided for @onboardingRecoveryError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo recuperar la configuración inicial.'**
  String get onboardingRecoveryError;

  /// No description provided for @insightsRecPendingTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisa tus tareas pendientes'**
  String get insightsRecPendingTitle;

  /// No description provided for @insightsRecPendingExplanation.
  ///
  /// In es, this message translates to:
  /// **'Tienes {count, plural, one{{count} tarea activa pendiente} other{{count} tareas activas pendientes}}. Considera revisar y priorizar la lista.'**
  String insightsRecPendingExplanation(int count);

  /// No description provided for @insightsRecPendingEvidence.
  ///
  /// In es, this message translates to:
  /// **'Tareas activas pendientes'**
  String get insightsRecPendingEvidence;

  /// No description provided for @insightsRecCurrentTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas activas actuales'**
  String get insightsRecCurrentTasks;

  /// No description provided for @insightsRecOfTotal.
  ///
  /// In es, this message translates to:
  /// **'{count} de {total}'**
  String insightsRecOfTotal(int count, int total);

  /// No description provided for @insightsRecOpenTasks.
  ///
  /// In es, this message translates to:
  /// **'Abrir tareas'**
  String get insightsRecOpenTasks;

  /// No description provided for @insightsRecOverdueTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisa las tareas vencidas'**
  String get insightsRecOverdueTitle;

  /// No description provided for @insightsRecOverdueExplanation.
  ///
  /// In es, this message translates to:
  /// **'Tienes {count, plural, one{{count} tarea activa vencida} other{{count} tareas activas vencidas}}. Revisa si sus fechas siguen encajando en tus planes.'**
  String insightsRecOverdueExplanation(int count);

  /// No description provided for @insightsRecOverdueEvidence.
  ///
  /// In es, this message translates to:
  /// **'Tareas activas vencidas'**
  String get insightsRecOverdueEvidence;

  /// No description provided for @insightsRecTasksDueDates.
  ///
  /// In es, this message translates to:
  /// **'Tareas activas actuales y fechas de vencimiento'**
  String get insightsRecTasksDueDates;

  /// No description provided for @insightsRecReviewTasks.
  ///
  /// In es, this message translates to:
  /// **'Revisar tareas'**
  String get insightsRecReviewTasks;

  /// No description provided for @insightsRecHighTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisa tu lista de tareas prioritarias'**
  String get insightsRecHighTitle;

  /// No description provided for @insightsRecHighExplanation.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} tarea activa pendiente está marcada} other{{count} tareas activas pendientes están marcadas}} como de prioridad alta o urgente. Revisa si sus prioridades reflejan lo que más importa.'**
  String insightsRecHighExplanation(int count);

  /// No description provided for @insightsRecHighEvidence.
  ///
  /// In es, this message translates to:
  /// **'Tareas pendientes de prioridad alta o urgente'**
  String get insightsRecHighEvidence;

  /// No description provided for @insightsRecFocusTitle.
  ///
  /// In es, this message translates to:
  /// **'Tus tareas completadas se concentran en una categoría'**
  String get insightsRecFocusTitle;

  /// No description provided for @insightsRecFocusExplanation.
  ///
  /// In es, this message translates to:
  /// **'El {share}% de tus {count} tareas activas actualmente completadas está en {category}. Esto describe la distribución de tareas, no el tiempo dedicado ni la productividad.'**
  String insightsRecFocusExplanation(int share, int count, String category);

  /// No description provided for @insightsRecFocusValue.
  ///
  /// In es, this message translates to:
  /// **'{count} de {total} ({share}%)'**
  String insightsRecFocusValue(int count, int total, int share);

  /// No description provided for @insightsRecCompletedTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas activas completadas actualmente'**
  String get insightsRecCompletedTasks;

  /// No description provided for @insightsRecCategoryTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisa las tareas pendientes en {category}'**
  String insightsRecCategoryTitle(String category);

  /// No description provided for @insightsRecCategoryExplanation.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} tarea activa pendiente está} other{{count} tareas activas pendientes están}} en {category}. Considera revisar esta categoría en conjunto.'**
  String insightsRecCategoryExplanation(int count, String category);

  /// No description provided for @insightsRecCategoryEvidence.
  ///
  /// In es, this message translates to:
  /// **'Tareas pendientes en {category}'**
  String insightsRecCategoryEvidence(String category);

  /// No description provided for @insightsRecTasksByCategory.
  ///
  /// In es, this message translates to:
  /// **'Tareas activas actuales por categoría'**
  String get insightsRecTasksByCategory;

  /// No description provided for @insightsRecReminderOverdueTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisa los recordatorios vencidos'**
  String get insightsRecReminderOverdueTitle;

  /// No description provided for @insightsRecReminderOverdueExplanation.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} recordatorio activo está programado} other{{count} recordatorios activos están programados}} en el pasado. Comprueba si siguen siendo necesarios; una fecha pasada no indica si se atendió el recordatorio.'**
  String insightsRecReminderOverdueExplanation(int count);

  /// No description provided for @insightsRecReminderOverdueEvidence.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios activos programados en el pasado'**
  String get insightsRecReminderOverdueEvidence;

  /// No description provided for @insightsRecCurrentReminders.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios activos actuales'**
  String get insightsRecCurrentReminders;

  /// No description provided for @insightsRecOpenCalendar.
  ///
  /// In es, this message translates to:
  /// **'Abrir calendario'**
  String get insightsRecOpenCalendar;

  /// No description provided for @insightsRecUpcomingTitle.
  ///
  /// In es, this message translates to:
  /// **'Hay varios recordatorios próximos'**
  String get insightsRecUpcomingTitle;

  /// No description provided for @insightsRecUpcomingExplanation.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} recordatorio activo está programado} other{{count} recordatorios activos están programados}} en los próximos siete días. Consulta el calendario para revisarlos.'**
  String insightsRecUpcomingExplanation(int count);

  /// No description provided for @insightsRecUpcomingEvidence.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios activos en los próximos siete días'**
  String get insightsRecUpcomingEvidence;

  /// No description provided for @insightsRecReminderDates.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios activos actuales y fechas programadas'**
  String get insightsRecReminderDates;

  /// No description provided for @insightsRecRateRise.
  ///
  /// In es, this message translates to:
  /// **'La tasa de finalización registrada subió {value} puntos porcentuales.'**
  String insightsRecRateRise(String value);

  /// No description provided for @insightsRecRateFall.
  ///
  /// In es, this message translates to:
  /// **'La tasa de finalización registrada bajó {value} puntos porcentuales.'**
  String insightsRecRateFall(String value);

  /// No description provided for @insightsRecPendingRise.
  ///
  /// In es, this message translates to:
  /// **'El número registrado de tareas pendientes aumentó en {count}.'**
  String insightsRecPendingRise(int count);

  /// No description provided for @insightsRecPendingFall.
  ///
  /// In es, this message translates to:
  /// **'El número registrado de tareas pendientes disminuyó en {count}.'**
  String insightsRecPendingFall(int count);

  /// No description provided for @insightsRecRecordedRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa de finalización registrada'**
  String get insightsRecRecordedRate;

  /// No description provided for @insightsRecRecordedPending.
  ///
  /// In es, this message translates to:
  /// **'Número registrado de tareas pendientes'**
  String get insightsRecRecordedPending;

  /// No description provided for @insightsRecLatestStates.
  ///
  /// In es, this message translates to:
  /// **'Últimas instantáneas guardadas de estados de tareas'**
  String get insightsRecLatestStates;

  /// No description provided for @insightsRecVersus.
  ///
  /// In es, this message translates to:
  /// **'{current} frente a {previous}'**
  String insightsRecVersus(String current, String previous);

  /// No description provided for @insightsRecSnapshotDates.
  ///
  /// In es, this message translates to:
  /// **'Fechas de las instantáneas'**
  String get insightsRecSnapshotDates;

  /// No description provided for @insightsRecEquivalentPeriods.
  ///
  /// In es, this message translates to:
  /// **'Periodos seleccionado y equivalente anterior'**
  String get insightsRecEquivalentPeriods;

  /// No description provided for @insightsRecCoverage.
  ///
  /// In es, this message translates to:
  /// **'Cobertura'**
  String get insightsRecCoverage;

  /// No description provided for @insightsRecCoverageValue.
  ///
  /// In es, this message translates to:
  /// **'{current} frente a {previous} días'**
  String insightsRecCoverageValue(String current, String previous);

  /// No description provided for @insightsRecDailySnapshots.
  ///
  /// In es, this message translates to:
  /// **'Instantáneas diarias'**
  String get insightsRecDailySnapshots;

  /// No description provided for @insightsRecTrendNegativeTitle.
  ///
  /// In es, this message translates to:
  /// **'Revisa el cambio registrado en el estado de las tareas'**
  String get insightsRecTrendNegativeTitle;

  /// No description provided for @insightsRecTrendTitle.
  ///
  /// In es, this message translates to:
  /// **'Han cambiado las instantáneas del estado de las tareas'**
  String get insightsRecTrendTitle;

  /// No description provided for @insightsRecTrendExplanation.
  ///
  /// In es, this message translates to:
  /// **'{observations} Son diferencias entre estados guardados, no eventos de finalización de tareas; los totales históricos incluyen tareas archivadas.'**
  String insightsRecTrendExplanation(String observations);

  /// No description provided for @insightsCharts.
  ///
  /// In es, this message translates to:
  /// **'Gráficos de análisis'**
  String get insightsCharts;

  /// No description provided for @insightsChartNoSnapshots.
  ///
  /// In es, this message translates to:
  /// **'No hay instantáneas registradas para este periodo.'**
  String get insightsChartNoSnapshots;

  /// No description provided for @insightsChartsIntro.
  ///
  /// In es, this message translates to:
  /// **'Los gráficos utilizan instantáneas registradas y distribuciones actuales de tareas. Las instantáneas ausentes se omiten, no se consideran actividad nula.'**
  String get insightsChartsIntro;

  /// No description provided for @insightsChartsLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando gráficos de análisis'**
  String get insightsChartsLoading;

  /// No description provided for @insightsChartsError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los datos de los gráficos.'**
  String get insightsChartsError;

  /// No description provided for @insightsChartCompletionTitle.
  ///
  /// In es, this message translates to:
  /// **'Estado de finalización registrado · {period}'**
  String insightsChartCompletionTitle(String period);

  /// No description provided for @insightsChartNoTasks.
  ///
  /// In es, this message translates to:
  /// **'Las instantáneas no contienen tareas; no se pueden representar porcentajes de finalización.'**
  String get insightsChartNoTasks;

  /// No description provided for @insightsChartRateScale.
  ///
  /// In es, this message translates to:
  /// **'Tasa de finalización · 0–100%'**
  String get insightsChartRateScale;

  /// No description provided for @insightsChartSnapshotDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Cada barra representa un estado guardado de tareas, no las tareas completadas en esa fecha. Los totales incluyen tareas archivadas; se omiten los días sin instantánea.'**
  String get insightsChartSnapshotDisclaimer;

  /// No description provided for @insightsChartSnapshotDetails.
  ///
  /// In es, this message translates to:
  /// **'{date}: {completed} completadas, {pending} pendientes, {total} en total; {rate}'**
  String insightsChartSnapshotDetails(
    String date,
    int completed,
    int pending,
    int total,
    String rate,
  );

  /// No description provided for @insightsChartRateUnavailable.
  ///
  /// In es, this message translates to:
  /// **'tasa no disponible'**
  String get insightsChartRateUnavailable;

  /// No description provided for @insightsChartRateValue.
  ///
  /// In es, this message translates to:
  /// **'tasa de finalización del {percent}%'**
  String insightsChartRateValue(int percent);

  /// No description provided for @insightsChartRateShort.
  ///
  /// In es, this message translates to:
  /// **'Tasa n/d'**
  String get insightsChartRateShort;

  /// No description provided for @insightsChartNoDenominator.
  ///
  /// In es, this message translates to:
  /// **'Sin tareas como denominador; no se representa la tasa.'**
  String get insightsChartNoDenominator;

  /// No description provided for @insightsChartTaskCounts.
  ///
  /// In es, this message translates to:
  /// **'Completadas {completed} · Pendientes {pending} · Total {total}'**
  String insightsChartTaskCounts(int completed, int pending, int total);

  /// No description provided for @insightsChartFocus.
  ///
  /// In es, this message translates to:
  /// **'Distribución del enfoque · tareas completadas actuales'**
  String get insightsChartFocus;

  /// No description provided for @insightsChartFocusDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Las barras muestran la proporción de tareas, no el tiempo dedicado. No se guardan datos históricos de categorías y prioridades.'**
  String get insightsChartFocusDisclaimer;

  /// No description provided for @insightsChartDistributionDetails.
  ///
  /// In es, this message translates to:
  /// **'{label}: {count, plural, one{{count} tarea completada} other{{count} tareas completadas}}, {percent}%'**
  String insightsChartDistributionDetails(String label, int count, int percent);

  /// No description provided for @insightsChartComparison.
  ///
  /// In es, this message translates to:
  /// **'Comparación de tasas de finalización registradas'**
  String get insightsChartComparison;

  /// No description provided for @insightsChartPreviousCoverage.
  ///
  /// In es, this message translates to:
  /// **'Instantáneas del periodo anterior: {available}/{expected}.'**
  String insightsChartPreviousCoverage(int available, int expected);

  /// No description provided for @insightsChartEmptyComparison.
  ///
  /// In es, this message translates to:
  /// **'La comparación de tasas de finalización no está disponible porque al menos una instantánea no tiene tareas como denominador.'**
  String get insightsChartEmptyComparison;

  /// No description provided for @insightsChartComparisonScale.
  ///
  /// In es, this message translates to:
  /// **'Misma escala de 0–100% · última instantánea de cada periodo'**
  String get insightsChartComparisonScale;

  /// No description provided for @insightsChartSelectedPeriod.
  ///
  /// In es, this message translates to:
  /// **'Seleccionado · {period}'**
  String insightsChartSelectedPeriod(String period);

  /// No description provided for @insightsChartPreviousPeriod.
  ///
  /// In es, this message translates to:
  /// **'Anterior · {period}'**
  String insightsChartPreviousPeriod(String period);

  /// No description provided for @insightsChartComparisonDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Esto compara estados de tareas registrados, no finalizaciones durante cada periodo. Los totales incluyen tareas archivadas.'**
  String get insightsChartComparisonDisclaimer;

  /// No description provided for @insightsChartTrendDetails.
  ///
  /// In es, this message translates to:
  /// **'{label}, última instantánea {date}: {completed} de {total} tareas, {percent}%'**
  String insightsChartTrendDetails(
    String label,
    String date,
    int completed,
    int total,
    int percent,
  );

  /// No description provided for @insightsChartConsistencyStreaks.
  ///
  /// In es, this message translates to:
  /// **'Constancia y rachas'**
  String get insightsChartConsistencyStreaks;

  /// No description provided for @insightsChartSelectedCoverage.
  ///
  /// In es, this message translates to:
  /// **'Instantáneas del periodo seleccionado: {available}/{expected}. La cobertura no confirma actividad.'**
  String insightsChartSelectedCoverage(int available, int expected);

  /// No description provided for @insightsChartNoActivity.
  ///
  /// In es, this message translates to:
  /// **'No se muestra un gráfico de actividad hasta que se registren fechas de finalización fiables.'**
  String get insightsChartNoActivity;

  /// No description provided for @insightsChartNotCharted.
  ///
  /// In es, this message translates to:
  /// **'{title} · sin gráfico'**
  String insightsChartNotCharted(String title);

  /// No description provided for @insightsChartCoverage.
  ///
  /// In es, this message translates to:
  /// **'{start} – {end} · {available}/{expected} instantáneas.'**
  String insightsChartCoverage(
    String start,
    String end,
    int available,
    int expected,
  );

  /// No description provided for @insightsMetrics.
  ///
  /// In es, this message translates to:
  /// **'Métricas de productividad'**
  String get insightsMetrics;

  /// No description provided for @insightsMetricsIntro.
  ///
  /// In es, this message translates to:
  /// **'Las métricas actuales utilizan tareas activas. Las tendencias comparan estados guardados, no eventos de actividad. Las notas y los recordatorios no se consideran prueba de trabajo completado.'**
  String get insightsMetricsIntro;

  /// No description provided for @insightsMetricsLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando métricas de productividad'**
  String get insightsMetricsLoading;

  /// No description provided for @insightsMetricsError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las métricas de productividad.'**
  String get insightsMetricsError;

  /// No description provided for @insightsConsistency.
  ///
  /// In es, this message translates to:
  /// **'Constancia'**
  String get insightsConsistency;

  /// No description provided for @insightsStreak.
  ///
  /// In es, this message translates to:
  /// **'Racha'**
  String get insightsStreak;

  /// No description provided for @insightsStreaks.
  ///
  /// In es, this message translates to:
  /// **'Rachas'**
  String get insightsStreaks;

  /// No description provided for @insightsConsistencyExplanation.
  ///
  /// In es, this message translates to:
  /// **'No disponible: las tareas no tienen una fecha de finalización fiable ni eventos diarios de finalización. La fecha de actualización también cambia al editar una tarea; la cobertura de instantáneas no demuestra actividad.'**
  String get insightsConsistencyExplanation;

  /// No description provided for @insightsStreakExplanation.
  ///
  /// In es, this message translates to:
  /// **'No disponible: las instantáneas registran el estado de las tareas, no fechas de finalización confirmadas. Una instantánea ausente no confirma un día sin actividad ni permite ampliar una racha con seguridad.'**
  String get insightsStreakExplanation;

  /// No description provided for @insightsCompletionTitle.
  ///
  /// In es, this message translates to:
  /// **'Finalización · tareas activas actuales'**
  String get insightsCompletionTitle;

  /// No description provided for @insightsCompletionExplanation.
  ///
  /// In es, this message translates to:
  /// **'Tasa = tareas activas completadas / todas las tareas activas. Se excluyen las tareas archivadas y eliminadas; cada tarea recurrente se cuenta una vez.'**
  String get insightsCompletionExplanation;

  /// No description provided for @insightsCompletionEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas activas para calcular una tasa.'**
  String get insightsCompletionEmpty;

  /// No description provided for @insightsCompletedTotal.
  ///
  /// In es, this message translates to:
  /// **'Completadas / total'**
  String get insightsCompletedTotal;

  /// No description provided for @insightsPendingOverdue.
  ///
  /// In es, this message translates to:
  /// **'Pendientes · vencidas'**
  String get insightsPendingOverdue;

  /// No description provided for @insightsRecordedCoverage.
  ///
  /// In es, this message translates to:
  /// **'Instantáneas registradas: {recorded} de {expected, plural, one{{expected} día} other{{expected} días}}. Esto representa cobertura, no actividad.'**
  String insightsRecordedCoverage(int recorded, int expected);

  /// No description provided for @insightsFocusTitle.
  ///
  /// In es, this message translates to:
  /// **'Enfoque · distribución actual'**
  String get insightsFocusTitle;

  /// No description provided for @insightsFocusEmpty.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas activas completadas para distribuir.'**
  String get insightsFocusEmpty;

  /// No description provided for @insightsFocusExplanation.
  ///
  /// In es, this message translates to:
  /// **'Distribución de las tareas activas actualmente completadas. No se registran datos históricos de categorías y prioridades ni el tiempo dedicado.'**
  String get insightsFocusExplanation;

  /// No description provided for @insightsCompletedActiveCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} tarea activa completada} other{{count} tareas activas completadas}}'**
  String insightsCompletedActiveCount(int count);

  /// No description provided for @insightsByCategory.
  ///
  /// In es, this message translates to:
  /// **'Por categoría'**
  String get insightsByCategory;

  /// No description provided for @insightsByPriority.
  ///
  /// In es, this message translates to:
  /// **'Por prioridad'**
  String get insightsByPriority;

  /// No description provided for @insightsUncategorized.
  ///
  /// In es, this message translates to:
  /// **'Sin categoría'**
  String get insightsUncategorized;

  /// No description provided for @insightsUnknownCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría desconocida'**
  String get insightsUnknownCategory;

  /// No description provided for @insightsTrendsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tendencias · {period}'**
  String insightsTrendsTitle(String period);

  /// No description provided for @insightsDaily.
  ///
  /// In es, this message translates to:
  /// **'diarias'**
  String get insightsDaily;

  /// No description provided for @insightsWeekly.
  ///
  /// In es, this message translates to:
  /// **'semanales'**
  String get insightsWeekly;

  /// No description provided for @insightsMonthly.
  ///
  /// In es, this message translates to:
  /// **'mensuales'**
  String get insightsMonthly;

  /// No description provided for @insightsYearly.
  ///
  /// In es, this message translates to:
  /// **'anuales'**
  String get insightsYearly;

  /// No description provided for @insightsTaskTotalsComparison.
  ///
  /// In es, this message translates to:
  /// **'Total de tareas (actual · anterior)'**
  String get insightsTaskTotalsComparison;

  /// No description provided for @insightsCompletedStateChange.
  ///
  /// In es, this message translates to:
  /// **'Cambio de estado de tareas completadas'**
  String get insightsCompletedStateChange;

  /// No description provided for @insightsRateChange.
  ///
  /// In es, this message translates to:
  /// **'Cambio de tasa de finalización'**
  String get insightsRateChange;

  /// No description provided for @insightsEmptySnapshotRate.
  ///
  /// In es, this message translates to:
  /// **'No disponible (instantánea sin tareas)'**
  String get insightsEmptySnapshotRate;

  /// No description provided for @insightsPercentagePoints.
  ///
  /// In es, this message translates to:
  /// **'{value} pp'**
  String insightsPercentagePoints(String value);

  /// No description provided for @insightsLatestSnapshots.
  ///
  /// In es, this message translates to:
  /// **'Últimas instantáneas: {current} frente a {previous}.'**
  String insightsLatestSnapshots(String current, String previous);

  /// No description provided for @insightsComparisonCoverage.
  ///
  /// In es, this message translates to:
  /// **'Cobertura: {current} frente a {previous} días.'**
  String insightsComparisonCoverage(String current, String previous);

  /// No description provided for @insightsTrendDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Las diferencias de estado no son eventos de finalización. Las instantáneas históricas incluyen tareas archivadas; el cambio relativo no está disponible cuando el valor anterior es cero. Las notas y los recordatorios no se consideran trabajo completado.'**
  String get insightsTrendDisclaimer;

  /// No description provided for @insightsTrendMissingSnapshot.
  ///
  /// In es, this message translates to:
  /// **'Se necesita una instantánea tanto en el periodo seleccionado como en el periodo equivalente anterior.'**
  String get insightsTrendMissingSnapshot;

  /// No description provided for @insightsTrendSchemaMismatch.
  ///
  /// In es, this message translates to:
  /// **'Las instantáneas seleccionada y de comparación usan versiones diferentes del esquema de métricas y no se pueden comparar con seguridad.'**
  String get insightsTrendSchemaMismatch;

  /// No description provided for @insightsTrendUnavailable.
  ///
  /// In es, this message translates to:
  /// **'No hay disponible una comparación segura.'**
  String get insightsTrendUnavailable;

  /// No description provided for @insightsShortUnavailable.
  ///
  /// In es, this message translates to:
  /// **'n/d'**
  String get insightsShortUnavailable;

  /// No description provided for @insightsRecommendations.
  ///
  /// In es, this message translates to:
  /// **'Recomendaciones'**
  String get insightsRecommendations;

  /// No description provided for @insightsRecommendationsIntro.
  ///
  /// In es, this message translates to:
  /// **'Se utilizan las tareas y los recordatorios actuales cuando el periodo seleccionado incluye hoy. Las comparaciones históricas utilizan instantáneas guardadas.'**
  String get insightsRecommendationsIntro;

  /// No description provided for @insightsRecommendationsLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando recomendaciones'**
  String get insightsRecommendationsLoading;

  /// No description provided for @insightsRecommendationsThresholds.
  ///
  /// In es, this message translates to:
  /// **'Las reglas requieren evidencia mínima: {pending} tareas pendientes, {overdue} tareas vencidas, {high} tareas de prioridad alta o urgente, {category} tareas en una categoría, {pastReminders} recordatorios vencidos o {upcoming} próximos, o el {share}% de {completed} tareas completadas en una categoría. Las tendencias requieren una cobertura completa de instantáneas y cambios de al menos {points} puntos porcentuales o {change} tareas pendientes. La constancia y las rachas no se muestran porque no se registran fechas de finalización; las marcas de tiempo de las notas no se consideran prueba de trabajo.'**
  String insightsRecommendationsThresholds(
    int pending,
    int overdue,
    int high,
    int category,
    int pastReminders,
    int upcoming,
    int share,
    int completed,
    int points,
    int change,
  );

  /// No description provided for @insightsRecommendationsInsufficientCurrent.
  ///
  /// In es, this message translates to:
  /// **'No hay suficientes datos actuales de tareas o recordatorios para sugerir una acción.'**
  String get insightsRecommendationsInsufficientCurrent;

  /// No description provided for @insightsRecommendationsInsufficientHistory.
  ///
  /// In es, this message translates to:
  /// **'Las instantáneas históricas no tienen una cobertura completa para una comparación fiable.'**
  String get insightsRecommendationsInsufficientHistory;

  /// No description provided for @insightsRecommendationsNone.
  ///
  /// In es, this message translates to:
  /// **'Ningún patrón alcanzó los umbrales de recomendación en este periodo.'**
  String get insightsRecommendationsNone;

  /// No description provided for @insightsRecommendationsError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las recomendaciones.'**
  String get insightsRecommendationsError;

  /// No description provided for @insightsRecommendationTaskManagement.
  ///
  /// In es, this message translates to:
  /// **'Gestión de tareas'**
  String get insightsRecommendationTaskManagement;

  /// No description provided for @insightsRecommendationConsistency.
  ///
  /// In es, this message translates to:
  /// **'Constancia'**
  String get insightsRecommendationConsistency;

  /// No description provided for @insightsRecommendationFocus.
  ///
  /// In es, this message translates to:
  /// **'Enfoque'**
  String get insightsRecommendationFocus;

  /// No description provided for @insightsRecommendationReminders.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get insightsRecommendationReminders;

  /// No description provided for @insightsRecommendationTrends.
  ///
  /// In es, this message translates to:
  /// **'Tendencias de productividad'**
  String get insightsRecommendationTrends;

  /// No description provided for @insightsRecommendationAttention.
  ///
  /// In es, this message translates to:
  /// **'Atención'**
  String get insightsRecommendationAttention;

  /// No description provided for @insightsRecommendationSuggested.
  ///
  /// In es, this message translates to:
  /// **'Sugerencia'**
  String get insightsRecommendationSuggested;

  /// No description provided for @insightsRecommendationInformational.
  ///
  /// In es, this message translates to:
  /// **'Información'**
  String get insightsRecommendationInformational;

  /// No description provided for @calendarPlanning.
  ///
  /// In es, this message translates to:
  /// **'Planificación'**
  String get calendarPlanning;

  /// No description provided for @calendarPrevious.
  ///
  /// In es, this message translates to:
  /// **'Periodo anterior'**
  String get calendarPrevious;

  /// No description provided for @calendarNext.
  ///
  /// In es, this message translates to:
  /// **'Periodo siguiente'**
  String get calendarNext;

  /// No description provided for @calendarDay.
  ///
  /// In es, this message translates to:
  /// **'Día'**
  String get calendarDay;

  /// No description provided for @calendarWeek.
  ///
  /// In es, this message translates to:
  /// **'Semana'**
  String get calendarWeek;

  /// No description provided for @calendarMonth.
  ///
  /// In es, this message translates to:
  /// **'Mes'**
  String get calendarMonth;

  /// No description provided for @calendarTasksFor.
  ///
  /// In es, this message translates to:
  /// **'Tareas para el {date}'**
  String calendarTasksFor(String date);

  /// No description provided for @calendarRemindersFor.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios del {date}'**
  String calendarRemindersFor(String date);

  /// No description provided for @calendarNoTasksDay.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas con vencimiento este día'**
  String get calendarNoTasksDay;

  /// No description provided for @calendarNoRemindersDay.
  ///
  /// In es, this message translates to:
  /// **'No hay recordatorios programados este día'**
  String get calendarNoRemindersDay;

  /// No description provided for @calendarTasksWeek.
  ///
  /// In es, this message translates to:
  /// **'Tareas de esta semana'**
  String get calendarTasksWeek;

  /// No description provided for @calendarNoTasksWeek.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas con vencimiento esta semana'**
  String get calendarNoTasksWeek;

  /// No description provided for @calendarRemindersWeek.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios de esta semana'**
  String get calendarRemindersWeek;

  /// No description provided for @calendarNoRemindersWeek.
  ///
  /// In es, this message translates to:
  /// **'No hay recordatorios programados esta semana'**
  String get calendarNoRemindersWeek;

  /// No description provided for @calendarTaskCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} tarea} other{{count} tareas}}'**
  String calendarTaskCount(int count);

  /// No description provided for @calendarReminderCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} recordatorio} other{{count} recordatorios}}'**
  String calendarReminderCount(int count);

  /// No description provided for @calendarDailyPlan.
  ///
  /// In es, this message translates to:
  /// **'Plan diario'**
  String get calendarDailyPlan;

  /// No description provided for @calendarAddTask.
  ///
  /// In es, this message translates to:
  /// **'Añadir tarea'**
  String get calendarAddTask;

  /// No description provided for @calendarAddReminder.
  ///
  /// In es, this message translates to:
  /// **'Añadir recordatorio'**
  String get calendarAddReminder;

  /// No description provided for @calendarEmptyDay.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay nada planificado para este día'**
  String get calendarEmptyDay;

  /// No description provided for @calendarReminderSemantics.
  ///
  /// In es, this message translates to:
  /// **'Recordatorio: {title}, {time}, {status}'**
  String calendarReminderSemantics(String title, String time, String status);

  /// No description provided for @calendarDeactivate.
  ///
  /// In es, this message translates to:
  /// **'Desactivar {title}'**
  String calendarDeactivate(String title);

  /// No description provided for @calendarActivate.
  ///
  /// In es, this message translates to:
  /// **'Activar {title}'**
  String calendarActivate(String title);

  /// No description provided for @calendarMarkPending.
  ///
  /// In es, this message translates to:
  /// **'Marcar {title} como pendiente'**
  String calendarMarkPending(String title);

  /// No description provided for @calendarLoadTasksError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las tareas.'**
  String get calendarLoadTasksError;

  /// No description provided for @calendarLoadRemindersError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los recordatorios.'**
  String get calendarLoadRemindersError;

  /// No description provided for @calendarTryAgain.
  ///
  /// In es, this message translates to:
  /// **'Inténtalo de nuevo'**
  String get calendarTryAgain;

  /// No description provided for @insightsHistorical.
  ///
  /// In es, this message translates to:
  /// **'Instantáneas históricas'**
  String get insightsHistorical;

  /// No description provided for @insightsYear.
  ///
  /// In es, this message translates to:
  /// **'Año'**
  String get insightsYear;

  /// No description provided for @insightsPreviousPeriod.
  ///
  /// In es, this message translates to:
  /// **'{period} anterior'**
  String insightsPreviousPeriod(String period);

  /// No description provided for @insightsNextPeriod.
  ///
  /// In es, this message translates to:
  /// **'{period} siguiente'**
  String insightsNextPeriod(String period);

  /// No description provided for @insightsCurrentPeriod.
  ///
  /// In es, this message translates to:
  /// **'{period} actual'**
  String insightsCurrentPeriod(String period);

  /// No description provided for @insightsLoadingHistory.
  ///
  /// In es, this message translates to:
  /// **'Cargando análisis históricos'**
  String get insightsLoadingHistory;

  /// No description provided for @insightsNoSnapshots.
  ///
  /// In es, this message translates to:
  /// **'No hay instantáneas registradas para este periodo.'**
  String get insightsNoSnapshots;

  /// No description provided for @insightsPartialData.
  ///
  /// In es, this message translates to:
  /// **'Datos parciales'**
  String get insightsPartialData;

  /// No description provided for @insightsCompleteCoverage.
  ///
  /// In es, this message translates to:
  /// **'Cobertura diaria completa'**
  String get insightsCompleteCoverage;

  /// No description provided for @insightsSnapshotCoverage.
  ///
  /// In es, this message translates to:
  /// **'{expected, plural, one{{available} de {expected} día con instantáneas.} other{{available} de {expected} días con instantáneas.}}'**
  String insightsSnapshotCoverage(int expected, int available);

  /// No description provided for @insightsLatestState.
  ///
  /// In es, this message translates to:
  /// **'Último estado registrado · {date}'**
  String insightsLatestState(String date);

  /// No description provided for @insightsCompletedTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas completadas'**
  String get insightsCompletedTasks;

  /// No description provided for @insightsPendingTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas pendientes'**
  String get insightsPendingTasks;

  /// No description provided for @insightsCompletionRate.
  ///
  /// In es, this message translates to:
  /// **'Tasa de finalización'**
  String get insightsCompletionRate;

  /// No description provided for @insightsNotAvailable.
  ///
  /// In es, this message translates to:
  /// **'No disponible'**
  String get insightsNotAvailable;

  /// No description provided for @insightsProductivityScore.
  ///
  /// In es, this message translates to:
  /// **'Puntuación de productividad'**
  String get insightsProductivityScore;

  /// No description provided for @insightsActiveReminders.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios activos'**
  String get insightsActiveReminders;

  /// No description provided for @insightsLatestOnly.
  ///
  /// In es, this message translates to:
  /// **'Se muestra la última instantánea de este periodo; las métricas no se suman.'**
  String get insightsLatestOnly;

  /// No description provided for @insightsTaskStateDisclaimer.
  ///
  /// In es, this message translates to:
  /// **'Los totales incluyen tareas archivadas y describen estados guardados, no tareas completadas durante este periodo.'**
  String get insightsTaskStateDisclaimer;

  /// No description provided for @insightsSnapshotsError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las instantáneas de este periodo.'**
  String get insightsSnapshotsError;

  /// No description provided for @insightsLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los análisis'**
  String get insightsLoadError;

  /// No description provided for @insightsLoadSources.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar: {sources}.'**
  String insightsLoadSources(String sources);

  /// No description provided for @insightsSourcesAnd.
  ///
  /// In es, this message translates to:
  /// **'{first} y {last}'**
  String insightsSourcesAnd(String first, String last);

  /// No description provided for @insightsSourceTasks.
  ///
  /// In es, this message translates to:
  /// **'tareas'**
  String get insightsSourceTasks;

  /// No description provided for @insightsSourceNotes.
  ///
  /// In es, this message translates to:
  /// **'notas'**
  String get insightsSourceNotes;

  /// No description provided for @insightsSourceReminders.
  ///
  /// In es, this message translates to:
  /// **'recordatorios'**
  String get insightsSourceReminders;

  /// No description provided for @insightsSourceAnalytics.
  ///
  /// In es, this message translates to:
  /// **'datos de análisis'**
  String get insightsSourceAnalytics;

  /// No description provided for @insightsLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando análisis...'**
  String get insightsLoading;

  /// No description provided for @insightsIntro.
  ///
  /// In es, this message translates to:
  /// **'Un resumen de tu ritmo de trabajo y de tus ideas.'**
  String get insightsIntro;

  /// No description provided for @insightsSignals.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} señal registrada} other{{count} señales registradas}}'**
  String insightsSignals(int count);

  /// No description provided for @insightsCurrentOverview.
  ///
  /// In es, this message translates to:
  /// **'Resumen actual'**
  String get insightsCurrentOverview;

  /// No description provided for @insightsJourneyStart.
  ///
  /// In es, this message translates to:
  /// **'Tu camino hacia la productividad comienza aquí'**
  String get insightsJourneyStart;

  /// No description provided for @insightsJourneyHint.
  ///
  /// In es, this message translates to:
  /// **'Crea tareas y notas para acceder a análisis de progreso prémium.'**
  String get insightsJourneyHint;

  /// No description provided for @insightsGenerateFirst.
  ///
  /// In es, this message translates to:
  /// **'Generar primeros análisis'**
  String get insightsGenerateFirst;

  /// No description provided for @insightsScoreBasis.
  ///
  /// In es, this message translates to:
  /// **'Basado en los totales guardados de tareas (incluidas las archivadas) y notas.'**
  String get insightsScoreBasis;

  /// No description provided for @insightsScoreEmpty.
  ///
  /// In es, this message translates to:
  /// **'Completa algunas tareas para desbloquear la tendencia de puntuación.'**
  String get insightsScoreEmpty;

  /// No description provided for @insightsCurrentTotals.
  ///
  /// In es, this message translates to:
  /// **'Totales actuales · incluyen tareas archivadas'**
  String get insightsCurrentTotals;

  /// No description provided for @insightsSummary.
  ///
  /// In es, this message translates to:
  /// **'Resumen de análisis'**
  String get insightsSummary;

  /// No description provided for @insightsCompletionArchived.
  ///
  /// In es, this message translates to:
  /// **'Tasa de finalización (incluye tareas archivadas)'**
  String get insightsCompletionArchived;

  /// No description provided for @insightsNotesThisWeek.
  ///
  /// In es, this message translates to:
  /// **'Notas creadas esta semana'**
  String get insightsNotesThisWeek;

  /// No description provided for @insightsNoCompletionDates.
  ///
  /// In es, this message translates to:
  /// **'No se registran fechas de finalización, por lo que los cambios históricos de estado no se consideran tareas completadas.'**
  String get insightsNoCompletionDates;

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsTitle;

  /// No description provided for @language.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @spanish.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get spanish;

  /// No description provided for @english.
  ///
  /// In es, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @languageTranslationNote.
  ///
  /// In es, this message translates to:
  /// **'La traducción de otras pantallas está pendiente.'**
  String get languageTranslationNote;

  /// No description provided for @languageSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el idioma. Inténtalo de nuevo.'**
  String get languageSaveError;

  /// No description provided for @appearanceTitle.
  ///
  /// In es, this message translates to:
  /// **'Apariencia'**
  String get appearanceTitle;

  /// No description provided for @appearanceSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Elige un tema y un color de acento para Nuvora.'**
  String get appearanceSubtitle;

  /// No description provided for @appearanceTheme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get appearanceTheme;

  /// No description provided for @appearanceThemeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get appearanceThemeSystem;

  /// No description provided for @appearanceThemeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get appearanceThemeLight;

  /// No description provided for @appearanceThemeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get appearanceThemeDark;

  /// No description provided for @appearanceThemeUnavailable.
  ///
  /// In es, this message translates to:
  /// **'La preferencia de tema no está disponible.'**
  String get appearanceThemeUnavailable;

  /// No description provided for @appearanceThemeRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar tema'**
  String get appearanceThemeRetry;

  /// No description provided for @appearanceThemeSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la preferencia de tema.'**
  String get appearanceThemeSaveError;

  /// No description provided for @appearanceAccent.
  ///
  /// In es, this message translates to:
  /// **'Color de acento'**
  String get appearanceAccent;

  /// No description provided for @appearanceAccentIndigo.
  ///
  /// In es, this message translates to:
  /// **'Índigo'**
  String get appearanceAccentIndigo;

  /// No description provided for @appearanceAccentBlue.
  ///
  /// In es, this message translates to:
  /// **'Azul'**
  String get appearanceAccentBlue;

  /// No description provided for @appearanceAccentTeal.
  ///
  /// In es, this message translates to:
  /// **'Verde azulado'**
  String get appearanceAccentTeal;

  /// No description provided for @appearanceAccentViolet.
  ///
  /// In es, this message translates to:
  /// **'Violeta'**
  String get appearanceAccentViolet;

  /// No description provided for @appearanceAccentRose.
  ///
  /// In es, this message translates to:
  /// **'Rosa'**
  String get appearanceAccentRose;

  /// No description provided for @appearanceAccentUnavailable.
  ///
  /// In es, this message translates to:
  /// **'El color de acento no está disponible.'**
  String get appearanceAccentUnavailable;

  /// No description provided for @appearanceAccentRetry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar color de acento'**
  String get appearanceAccentRetry;

  /// No description provided for @appearanceAccentSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el color de acento.'**
  String get appearanceAccentSaveError;

  /// No description provided for @appearanceThemePreference.
  ///
  /// In es, this message translates to:
  /// **'Preferencia de tema'**
  String get appearanceThemePreference;

  /// No description provided for @taskNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva tarea'**
  String get taskNew;

  /// No description provided for @taskTitleHint.
  ///
  /// In es, this message translates to:
  /// **'Introduce el título de la tarea'**
  String get taskTitleHint;

  /// No description provided for @taskDescriptionHint.
  ///
  /// In es, this message translates to:
  /// **'Añade detalles de la tarea'**
  String get taskDescriptionHint;

  /// No description provided for @taskRepeat.
  ///
  /// In es, this message translates to:
  /// **'Repetir'**
  String get taskRepeat;

  /// No description provided for @taskRepeatNone.
  ///
  /// In es, this message translates to:
  /// **'Sin repetición'**
  String get taskRepeatNone;

  /// No description provided for @taskRepeatDaily.
  ///
  /// In es, this message translates to:
  /// **'Diariamente'**
  String get taskRepeatDaily;

  /// No description provided for @taskRepeatWeekly.
  ///
  /// In es, this message translates to:
  /// **'Semanalmente'**
  String get taskRepeatWeekly;

  /// No description provided for @taskRepeatMonthly.
  ///
  /// In es, this message translates to:
  /// **'Mensualmente'**
  String get taskRepeatMonthly;

  /// No description provided for @taskCategory.
  ///
  /// In es, this message translates to:
  /// **'Categoría'**
  String get taskCategory;

  /// No description provided for @taskNoCategory.
  ///
  /// In es, this message translates to:
  /// **'Sin categoría'**
  String get taskNoCategory;

  /// No description provided for @taskCreateCategory.
  ///
  /// In es, this message translates to:
  /// **'Crear categoría'**
  String get taskCreateCategory;

  /// No description provided for @taskCategoryName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la categoría'**
  String get taskCategoryName;

  /// No description provided for @taskCategoryNameRequired.
  ///
  /// In es, this message translates to:
  /// **'El nombre de la categoría es obligatorio'**
  String get taskCategoryNameRequired;

  /// No description provided for @taskCreateCategoryError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo crear la categoría'**
  String get taskCreateCategoryError;

  /// No description provided for @taskDueDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha de vencimiento'**
  String get taskDueDate;

  /// No description provided for @taskSelectDueDate.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la fecha de vencimiento'**
  String get taskSelectDueDate;

  /// No description provided for @taskSelectDate.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar fecha'**
  String get taskSelectDate;

  /// No description provided for @taskChangeDate.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get taskChangeDate;

  /// No description provided for @taskRemoveDueDate.
  ///
  /// In es, this message translates to:
  /// **'Quitar fecha de vencimiento'**
  String get taskRemoveDueDate;

  /// No description provided for @taskStaleCategory.
  ///
  /// In es, this message translates to:
  /// **'Los datos han cambiado. Selecciona la categoría de nuevo.'**
  String get taskStaleCategory;

  /// No description provided for @taskSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la tarea'**
  String get taskSaveError;

  /// No description provided for @taskPriority.
  ///
  /// In es, this message translates to:
  /// **'Prioridad'**
  String get taskPriority;

  /// No description provided for @taskPriorityValue.
  ///
  /// In es, this message translates to:
  /// **'Prioridad: {priority}'**
  String taskPriorityValue(String priority);

  /// No description provided for @taskCreatedAt.
  ///
  /// In es, this message translates to:
  /// **'Creada: {date}'**
  String taskCreatedAt(String date);

  /// No description provided for @taskUpdatedAt.
  ///
  /// In es, this message translates to:
  /// **'Actualizada: {date}'**
  String taskUpdatedAt(String date);

  /// No description provided for @taskStale.
  ///
  /// In es, this message translates to:
  /// **'Los datos han cambiado. Abre la tarea de nuevo.'**
  String get taskStale;

  /// No description provided for @taskUpdateError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar la tarea'**
  String get taskUpdateError;

  /// No description provided for @taskUpdated.
  ///
  /// In es, this message translates to:
  /// **'Tarea actualizada'**
  String get taskUpdated;

  /// No description provided for @taskArchived.
  ///
  /// In es, this message translates to:
  /// **'Tarea archivada'**
  String get taskArchived;

  /// No description provided for @taskUnarchived.
  ///
  /// In es, this message translates to:
  /// **'Tarea desarchivada'**
  String get taskUnarchived;

  /// No description provided for @taskArchiveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo archivar la tarea'**
  String get taskArchiveError;

  /// No description provided for @taskUnarchiveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo desarchivar la tarea'**
  String get taskUnarchiveError;

  /// No description provided for @taskEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar tarea'**
  String get taskEdit;

  /// No description provided for @taskDetail.
  ///
  /// In es, this message translates to:
  /// **'Detalle de tarea'**
  String get taskDetail;

  /// No description provided for @taskArchivedStatus.
  ///
  /// In es, this message translates to:
  /// **'Tarea archivada'**
  String get taskArchivedStatus;

  /// No description provided for @taskNoDescription.
  ///
  /// In es, this message translates to:
  /// **'Sin descripción'**
  String get taskNoDescription;

  /// No description provided for @taskReminder.
  ///
  /// In es, this message translates to:
  /// **'Recordatorio'**
  String get taskReminder;

  /// No description provided for @taskArchive.
  ///
  /// In es, this message translates to:
  /// **'Archivar'**
  String get taskArchive;

  /// No description provided for @taskUnarchive.
  ///
  /// In es, this message translates to:
  /// **'Desarchivar'**
  String get taskUnarchive;

  /// No description provided for @taskEditAction.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get taskEditAction;

  /// No description provided for @taskSaveChanges.
  ///
  /// In es, this message translates to:
  /// **'Guardar cambios'**
  String get taskSaveChanges;

  /// No description provided for @taskNoneArchived.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas archivadas'**
  String get taskNoneArchived;

  /// No description provided for @taskStartPlanning.
  ///
  /// In es, this message translates to:
  /// **'Empieza a planificar tu día'**
  String get taskStartPlanning;

  /// No description provided for @taskArchiveHint.
  ///
  /// In es, this message translates to:
  /// **'Archiva tareas para verlas aquí'**
  String get taskArchiveHint;

  /// No description provided for @taskNoneYet.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay tareas'**
  String get taskNoneYet;

  /// No description provided for @taskArchiveReference.
  ///
  /// In es, this message translates to:
  /// **'Las tareas archivadas siguen disponibles para consultarlas'**
  String get taskArchiveReference;

  /// No description provided for @taskCreateFirstDescription.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera tarea para empezar'**
  String get taskCreateFirstDescription;

  /// No description provided for @taskCreateFirst.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera tarea'**
  String get taskCreateFirst;

  /// No description provided for @taskNoMatch.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas coincidentes'**
  String get taskNoMatch;

  /// No description provided for @taskNoMatchDetail.
  ///
  /// In es, this message translates to:
  /// **'Ninguna tarea coincide con los filtros seleccionados'**
  String get taskNoMatchDetail;

  /// No description provided for @taskAdjustFilters.
  ///
  /// In es, this message translates to:
  /// **'Ajusta o borra los filtros para ver tareas.'**
  String get taskAdjustFilters;

  /// No description provided for @taskCompletionToday.
  ///
  /// In es, this message translates to:
  /// **'{percent}% completado hoy'**
  String taskCompletionToday(int percent);

  /// No description provided for @taskDailyScore.
  ///
  /// In es, this message translates to:
  /// **'Progreso diario'**
  String get taskDailyScore;

  /// No description provided for @taskMustDo.
  ///
  /// In es, this message translates to:
  /// **'Para hacer ahora'**
  String get taskMustDo;

  /// No description provided for @taskNoUrgent.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas urgentes ahora'**
  String get taskNoUrgent;

  /// No description provided for @taskNoUpcoming.
  ///
  /// In es, this message translates to:
  /// **'No hay próximas tareas'**
  String get taskNoUpcoming;

  /// No description provided for @taskCompletedToday.
  ///
  /// In es, this message translates to:
  /// **'Completadas hoy'**
  String get taskCompletedToday;

  /// No description provided for @taskNoneCompleted.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay tareas completadas'**
  String get taskNoneCompleted;

  /// No description provided for @taskLoadingArchived.
  ///
  /// In es, this message translates to:
  /// **'Cargando tareas archivadas...'**
  String get taskLoadingArchived;

  /// No description provided for @taskLoadArchivedError.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar tareas archivadas'**
  String get taskLoadArchivedError;

  /// No description provided for @taskLoadError.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar tareas'**
  String get taskLoadError;

  /// No description provided for @taskActiveTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas activas'**
  String get taskActiveTasks;

  /// No description provided for @taskDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar tarea?'**
  String get taskDeleteTitle;

  /// No description provided for @taskDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'Esta tarea se eliminará de tu lista. Esta acción no se puede deshacer en la aplicación.'**
  String get taskDeleteMessage;

  /// No description provided for @taskDeleteError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo eliminar la tarea'**
  String get taskDeleteError;

  /// No description provided for @taskFilterTitle.
  ///
  /// In es, this message translates to:
  /// **'Filtrar tareas'**
  String get taskFilterTitle;

  /// No description provided for @taskAllPriorities.
  ///
  /// In es, this message translates to:
  /// **'Todas las prioridades'**
  String get taskAllPriorities;

  /// No description provided for @taskAllCategories.
  ///
  /// In es, this message translates to:
  /// **'Todas las categorías'**
  String get taskAllCategories;

  /// No description provided for @taskUncategorized.
  ///
  /// In es, this message translates to:
  /// **'Sin categoría'**
  String get taskUncategorized;

  /// No description provided for @taskCategoriesLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando categorías...'**
  String get taskCategoriesLoading;

  /// No description provided for @taskCategoriesError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las categorías'**
  String get taskCategoriesError;

  /// No description provided for @taskPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get taskPending;

  /// No description provided for @taskOverviewEmpty.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay tareas. Empieza a planificar tu día.'**
  String get taskOverviewEmpty;

  /// No description provided for @taskOverviewCounts.
  ///
  /// In es, this message translates to:
  /// **'{active} activas • {completed} completadas'**
  String taskOverviewCounts(int active, int completed);

  /// No description provided for @taskFocusPlan.
  ///
  /// In es, this message translates to:
  /// **'Plan de enfoque'**
  String get taskFocusPlan;

  /// No description provided for @loadDataRetry.
  ///
  /// In es, this message translates to:
  /// **'Inténtalo de nuevo.'**
  String get loadDataRetry;

  /// No description provided for @settingsIntro.
  ///
  /// In es, this message translates to:
  /// **'Controles sencillos para adaptar Nuvora a tu día a día.'**
  String get settingsIntro;

  /// No description provided for @settingsWorkspaceProfile.
  ///
  /// In es, this message translates to:
  /// **'Perfil del espacio de trabajo'**
  String get settingsWorkspaceProfile;

  /// No description provided for @settingsProfileName.
  ///
  /// In es, this message translates to:
  /// **'Usuario de Nuvora'**
  String get settingsProfileName;

  /// No description provided for @settingsProfileDescription.
  ///
  /// In es, this message translates to:
  /// **'Centrado en la claridad, la planificación y el progreso constante.'**
  String get settingsProfileDescription;

  /// No description provided for @settingsAbout.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get settingsAbout;

  /// No description provided for @settingsAboutDescription.
  ///
  /// In es, this message translates to:
  /// **'Detalles del producto e información pública provisional.'**
  String get settingsAboutDescription;

  /// No description provided for @settingsVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión'**
  String get settingsVersion;

  /// No description provided for @settingsLicense.
  ///
  /// In es, this message translates to:
  /// **'Licencia'**
  String get settingsLicense;

  /// No description provided for @settingsPlaceholder.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get settingsPlaceholder;

  /// No description provided for @settingsDeveloper.
  ///
  /// In es, this message translates to:
  /// **'Desarrollador'**
  String get settingsDeveloper;

  /// No description provided for @settingsFocus.
  ///
  /// In es, this message translates to:
  /// **'Enfoque'**
  String get settingsFocus;

  /// No description provided for @settingsProDescription.
  ///
  /// In es, this message translates to:
  /// **'Herramientas prémium para planificar con más claridad y avanzar.'**
  String get settingsProDescription;

  /// No description provided for @settingsProInsights.
  ///
  /// In es, this message translates to:
  /// **'Análisis avanzados'**
  String get settingsProInsights;

  /// No description provided for @settingsProStatistics.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas ilimitadas'**
  String get settingsProStatistics;

  /// No description provided for @settingsProPlanning.
  ///
  /// In es, this message translates to:
  /// **'Planificación inteligente'**
  String get settingsProPlanning;

  /// No description provided for @settingsProCloud.
  ///
  /// In es, this message translates to:
  /// **'Sincronización en la nube'**
  String get settingsProCloud;

  /// No description provided for @settingsProAssistant.
  ///
  /// In es, this message translates to:
  /// **'Asistente de IA'**
  String get settingsProAssistant;

  /// No description provided for @settingsSavedPreferences.
  ///
  /// In es, this message translates to:
  /// **'Preferencias guardadas'**
  String get settingsSavedPreferences;

  /// No description provided for @settingsSavedPreferencesDescription.
  ///
  /// In es, this message translates to:
  /// **'Guardadas en este dispositivo. Puedes cambiar la apariencia arriba.'**
  String get settingsSavedPreferencesDescription;

  /// No description provided for @settingsPreferencesLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando preferencias de este dispositivo.'**
  String get settingsPreferencesLoading;

  /// No description provided for @settingsPreferences.
  ///
  /// In es, this message translates to:
  /// **'Preferencias'**
  String get settingsPreferences;

  /// No description provided for @settingsLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando'**
  String get settingsLoading;

  /// No description provided for @settingsPreferencesError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las preferencias de este dispositivo.'**
  String get settingsPreferencesError;

  /// No description provided for @settingsDataManagement.
  ///
  /// In es, this message translates to:
  /// **'Gestión de datos'**
  String get settingsDataManagement;

  /// No description provided for @settingsDataDescription.
  ///
  /// In es, this message translates to:
  /// **'Exporta tareas, categorías, notas, recordatorios, preferencias y análisis en JSON. Incluye elementos archivados y eliminados de forma lógica. Se pueden restaurar copias de versión 2.'**
  String get settingsDataDescription;

  /// No description provided for @settingsExportReady.
  ///
  /// In es, this message translates to:
  /// **'La exportación está lista. Elige dónde guardarla o compartirla.'**
  String get settingsExportReady;

  /// No description provided for @settingsExportCanceled.
  ///
  /// In es, this message translates to:
  /// **'Exportación cancelada. Tus datos no han cambiado.'**
  String get settingsExportCanceled;

  /// No description provided for @settingsExportUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Este dispositivo no permite compartir archivos.'**
  String get settingsExportUnsupported;

  /// No description provided for @settingsExportError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron exportar tus datos. Inténtalo de nuevo.'**
  String get settingsExportError;

  /// No description provided for @settingsExportPreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando exportación...'**
  String get settingsExportPreparing;

  /// No description provided for @settingsExport.
  ///
  /// In es, this message translates to:
  /// **'Exportar datos'**
  String get settingsExport;

  /// No description provided for @settingsRestorePreparing.
  ///
  /// In es, this message translates to:
  /// **'Preparando restauración...'**
  String get settingsRestorePreparing;

  /// No description provided for @settingsRestore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar copia'**
  String get settingsRestore;

  /// No description provided for @settingsRestoreVersion.
  ///
  /// In es, this message translates to:
  /// **'Solo se pueden restaurar copias de versión 2.'**
  String get settingsRestoreVersion;

  /// No description provided for @settingsBackupInvalid.
  ///
  /// In es, this message translates to:
  /// **'Copia no válida o incompatible. Ubicación: {path}'**
  String settingsBackupInvalid(String path);

  /// No description provided for @settingsRestoreTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Restaurar copia?'**
  String get settingsRestoreTitle;

  /// No description provided for @settingsRestoreWarning.
  ///
  /// In es, this message translates to:
  /// **'Esto reemplaza tus datos actuales y no se puede deshacer.'**
  String get settingsRestoreWarning;

  /// No description provided for @settingsBackupExported.
  ///
  /// In es, this message translates to:
  /// **'Exportada: {date}'**
  String settingsBackupExported(String date);

  /// No description provided for @settingsBackupCount.
  ///
  /// In es, this message translates to:
  /// **'{dataset}: {count}'**
  String settingsBackupCount(String dataset, int count);

  /// No description provided for @settingsDatasetTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas'**
  String get settingsDatasetTasks;

  /// No description provided for @settingsDatasetCategories.
  ///
  /// In es, this message translates to:
  /// **'Categorías'**
  String get settingsDatasetCategories;

  /// No description provided for @settingsDatasetNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get settingsDatasetNotes;

  /// No description provided for @settingsDatasetReminders.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get settingsDatasetReminders;

  /// No description provided for @settingsDatasetSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settingsDatasetSettings;

  /// No description provided for @settingsDatasetAnalytics.
  ///
  /// In es, this message translates to:
  /// **'Análisis'**
  String get settingsDatasetAnalytics;

  /// No description provided for @settingsRestoreDetails.
  ///
  /// In es, this message translates to:
  /// **'La sincronización de notificaciones puede quedar pendiente. No se podrá restaurar otra copia hasta verificarla. Las copias no incluyen una suma de verificación de autenticidad.'**
  String get settingsRestoreDetails;

  /// No description provided for @settingsReplaceData.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar datos'**
  String get settingsReplaceData;

  /// No description provided for @settingsBackupReadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer la copia. Comprueba que sea un archivo JSON UTF-8 válido.'**
  String get settingsBackupReadError;

  /// No description provided for @settingsRestoreComplete.
  ///
  /// In es, this message translates to:
  /// **'Datos restaurados correctamente.'**
  String get settingsRestoreComplete;

  /// No description provided for @settingsRestoreRefreshFailed.
  ///
  /// In es, this message translates to:
  /// **'Los datos se han restaurado, pero no se pudo actualizar la aplicación. Reinicia Nuvora; la sincronización de notificaciones está pendiente.'**
  String get settingsRestoreRefreshFailed;

  /// No description provided for @settingsRestorePending.
  ///
  /// In es, this message translates to:
  /// **'Datos restaurados. La sincronización de notificaciones está pendiente; no se podrá restaurar otra copia hasta verificarla.'**
  String get settingsRestorePending;

  /// No description provided for @settingsRestoreFailed.
  ///
  /// In es, this message translates to:
  /// **'Falló la restauración. Tus datos anteriores no se han reemplazado.'**
  String get settingsRestoreFailed;

  /// No description provided for @settingsRestoreUncertain.
  ///
  /// In es, this message translates to:
  /// **'El resultado de la restauración es incierto. Reinicia Nuvora antes de usar tus datos.'**
  String get settingsRestoreUncertain;

  /// No description provided for @settingsRestoreCleanupFailed.
  ///
  /// In es, this message translates to:
  /// **'{message} No se pudo limpiar la copia temporal.'**
  String settingsRestoreCleanupFailed(String message);

  /// No description provided for @settingsRestoreNeedsAttention.
  ///
  /// In es, this message translates to:
  /// **'La restauración requiere atención. Reinicia Nuvora.'**
  String get settingsRestoreNeedsAttention;

  /// No description provided for @settingsRestoring.
  ///
  /// In es, this message translates to:
  /// **'Restaurando datos'**
  String get settingsRestoring;

  /// No description provided for @settingsLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los ajustes.'**
  String get settingsLoadError;

  /// No description provided for @settingsLoadingLabel.
  ///
  /// In es, this message translates to:
  /// **'Cargando ajustes'**
  String get settingsLoadingLabel;

  /// No description provided for @taskPrioritySoon.
  ///
  /// In es, this message translates to:
  /// **'Requiere atención pronto'**
  String get taskPrioritySoon;

  /// No description provided for @taskPriorityLater.
  ///
  /// In es, this message translates to:
  /// **'Se puede hacer más tarde'**
  String get taskPriorityLater;

  /// No description provided for @taskPriorityFlexible.
  ///
  /// In es, this message translates to:
  /// **'Flexible'**
  String get taskPriorityFlexible;

  /// No description provided for @taskCompleteAction.
  ///
  /// In es, this message translates to:
  /// **'Completar'**
  String get taskCompleteAction;

  /// No description provided for @taskMarkIncompleteNamed.
  ///
  /// In es, this message translates to:
  /// **'Marcar {title} como pendiente'**
  String taskMarkIncompleteNamed(String title);

  /// No description provided for @taskMarkCompletedNamed.
  ///
  /// In es, this message translates to:
  /// **'Marcar {title} como completada'**
  String taskMarkCompletedNamed(String title);

  /// No description provided for @taskArchiveNamed.
  ///
  /// In es, this message translates to:
  /// **'Archivar tarea {title}'**
  String taskArchiveNamed(String title);

  /// No description provided for @taskUnarchiveNamed.
  ///
  /// In es, this message translates to:
  /// **'Desarchivar tarea {title}'**
  String taskUnarchiveNamed(String title);

  /// No description provided for @taskDeleteNamed.
  ///
  /// In es, this message translates to:
  /// **'Eliminar tarea {title}'**
  String taskDeleteNamed(String title);

  /// No description provided for @settingsNotifications.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones'**
  String get settingsNotifications;

  /// No description provided for @notificationChannelDescription.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones de recordatorios y tareas de Nuvora'**
  String get notificationChannelDescription;

  /// No description provided for @settingsNotificationsDescription.
  ///
  /// In es, this message translates to:
  /// **'Controla las notificaciones de Nuvora independientemente de los permisos del dispositivo.'**
  String get settingsNotificationsDescription;

  /// No description provided for @settingsNotificationsLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las preferencias de notificaciones.'**
  String get settingsNotificationsLoadError;

  /// No description provided for @settingsNotificationsInApp.
  ///
  /// In es, this message translates to:
  /// **'Notificaciones en Nuvora'**
  String get settingsNotificationsInApp;

  /// No description provided for @settingsNotificationsAllowed.
  ///
  /// In es, this message translates to:
  /// **'Los recordatorios programados están permitidos.'**
  String get settingsNotificationsAllowed;

  /// No description provided for @settingsNotificationsPaused.
  ///
  /// In es, this message translates to:
  /// **'Los recordatorios programados están pausados.'**
  String get settingsNotificationsPaused;

  /// No description provided for @settingsPermission.
  ///
  /// In es, this message translates to:
  /// **'Permiso del dispositivo'**
  String get settingsPermission;

  /// No description provided for @settingsPermissionChecking.
  ///
  /// In es, this message translates to:
  /// **'Comprobando permiso...'**
  String get settingsPermissionChecking;

  /// No description provided for @settingsPermissionCheckError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo comprobar el permiso de notificaciones.'**
  String get settingsPermissionCheckError;

  /// No description provided for @settingsPermissionGranted.
  ///
  /// In es, this message translates to:
  /// **'Concedido'**
  String get settingsPermissionGranted;

  /// No description provided for @settingsPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'Denegado'**
  String get settingsPermissionDenied;

  /// No description provided for @settingsPermissionBlocked.
  ///
  /// In es, this message translates to:
  /// **'Bloqueado'**
  String get settingsPermissionBlocked;

  /// No description provided for @settingsPermissionNotRequested.
  ///
  /// In es, this message translates to:
  /// **'No solicitado'**
  String get settingsPermissionNotRequested;

  /// No description provided for @settingsPermissionUnknown.
  ///
  /// In es, this message translates to:
  /// **'Desconocido'**
  String get settingsPermissionUnknown;

  /// No description provided for @settingsPermissionRestricted.
  ///
  /// In es, this message translates to:
  /// **'Restringido'**
  String get settingsPermissionRestricted;

  /// No description provided for @settingsPermissionUnsupported.
  ///
  /// In es, this message translates to:
  /// **'No disponible en este dispositivo'**
  String get settingsPermissionUnsupported;

  /// No description provided for @settingsPermissionEnable.
  ///
  /// In es, this message translates to:
  /// **'Activar'**
  String get settingsPermissionEnable;

  /// No description provided for @settingsPermissionRequest.
  ///
  /// In es, this message translates to:
  /// **'Solicitar permiso'**
  String get settingsPermissionRequest;

  /// No description provided for @settingsOpenDeviceSettings.
  ///
  /// In es, this message translates to:
  /// **'Abrir ajustes'**
  String get settingsOpenDeviceSettings;

  /// No description provided for @settingsNotificationsRestricted.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones están restringidas por el dispositivo.'**
  String get settingsNotificationsRestricted;

  /// No description provided for @settingsPermissionPromptTitle.
  ///
  /// In es, this message translates to:
  /// **'No te pierdas un recordatorio importante'**
  String get settingsPermissionPromptTitle;

  /// No description provided for @settingsPermissionPromptBody.
  ///
  /// In es, this message translates to:
  /// **'Permite que Nuvora envíe notificaciones para estar al tanto de tus tareas y recordatorios.'**
  String get settingsPermissionPromptBody;

  /// No description provided for @settingsNotNow.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get settingsNotNow;

  /// No description provided for @settingsEnableNotifications.
  ///
  /// In es, this message translates to:
  /// **'Activar notificaciones'**
  String get settingsEnableNotifications;

  /// No description provided for @settingsPermissionGrantedMessage.
  ///
  /// In es, this message translates to:
  /// **'Permiso del dispositivo concedido.'**
  String get settingsPermissionGrantedMessage;

  /// No description provided for @settingsPermissionDeniedMessage.
  ///
  /// In es, this message translates to:
  /// **'No se concedió el permiso del dispositivo. Puedes volver a intentarlo más tarde.'**
  String get settingsPermissionDeniedMessage;

  /// No description provided for @settingsPermissionRequestError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo solicitar el permiso de notificaciones. Inténtalo de nuevo.'**
  String get settingsPermissionRequestError;

  /// No description provided for @settingsPermissionBlockedTitle.
  ///
  /// In es, this message translates to:
  /// **'Las notificaciones del dispositivo están bloqueadas'**
  String get settingsPermissionBlockedTitle;

  /// No description provided for @settingsPermissionBlockedBody.
  ///
  /// In es, this message translates to:
  /// **'Puedes activar las notificaciones en los ajustes del dispositivo para recibir tus recordatorios.'**
  String get settingsPermissionBlockedBody;

  /// No description provided for @settingsMaybeLater.
  ///
  /// In es, this message translates to:
  /// **'Quizá más tarde'**
  String get settingsMaybeLater;

  /// No description provided for @settingsOpenDeviceSettingsError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron abrir los ajustes del dispositivo.'**
  String get settingsOpenDeviceSettingsError;

  /// No description provided for @settingsNotificationSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar la preferencia de notificaciones.'**
  String get settingsNotificationSaveError;

  /// No description provided for @unsupportedLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma no compatible: {language}'**
  String unsupportedLanguage(String language);

  /// No description provided for @homeGoodMorning.
  ///
  /// In es, this message translates to:
  /// **'Buenos días'**
  String get homeGoodMorning;

  /// No description provided for @homeGoodAfternoon.
  ///
  /// In es, this message translates to:
  /// **'Buenas tardes'**
  String get homeGoodAfternoon;

  /// No description provided for @homeGoodEvening.
  ///
  /// In es, this message translates to:
  /// **'Buenas noches'**
  String get homeGoodEvening;

  /// No description provided for @homeMotto.
  ///
  /// In es, this message translates to:
  /// **'Un pequeño avance, paso a paso.'**
  String get homeMotto;

  /// No description provided for @homeQuickActions.
  ///
  /// In es, this message translates to:
  /// **'Accesos rápidos'**
  String get homeQuickActions;

  /// No description provided for @homeQuickActionsSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Haz espacio para lo que importa'**
  String get homeQuickActionsSubtitle;

  /// No description provided for @homeCreateTask.
  ///
  /// In es, this message translates to:
  /// **'Crear tarea'**
  String get homeCreateTask;

  /// No description provided for @homeCreateNote.
  ///
  /// In es, this message translates to:
  /// **'Crear nota'**
  String get homeCreateNote;

  /// No description provided for @homeCreateReminder.
  ///
  /// In es, this message translates to:
  /// **'Crear recordatorio'**
  String get homeCreateReminder;

  /// No description provided for @homeFocus.
  ///
  /// In es, this message translates to:
  /// **'Objetivo de hoy'**
  String get homeFocus;

  /// No description provided for @homeProgressTitle.
  ///
  /// In es, this message translates to:
  /// **'TU PROGRESO DE HOY'**
  String get homeProgressTitle;

  /// No description provided for @homeTasksTitle.
  ///
  /// In es, this message translates to:
  /// **'Tus tareas'**
  String get homeTasksTitle;

  /// No description provided for @homeTaskLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar las tareas.'**
  String get homeTaskLoadError;

  /// No description provided for @homeDashboardLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando tu inicio...'**
  String get homeDashboardLoading;

  /// No description provided for @homeFreshStart.
  ///
  /// In es, this message translates to:
  /// **'Un nuevo comienzo'**
  String get homeFreshStart;

  /// No description provided for @homeProgress.
  ///
  /// In es, this message translates to:
  /// **'{percent} completado'**
  String homeProgress(String percent);

  /// No description provided for @homeNoTasksToday.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas para hoy.'**
  String get homeNoTasksToday;

  /// No description provided for @homeTodayCompleted.
  ///
  /// In es, this message translates to:
  /// **'{total, plural, one{{completed} de {total} tarea de hoy completada} other{{completed} de {total} tareas de hoy completadas}}'**
  String homeTodayCompleted(int total, int completed);

  /// No description provided for @homeTodayPending.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} tarea pendiente de hoy} other{{count} tareas pendientes de hoy}}'**
  String homeTodayPending(int count);

  /// No description provided for @homeTodayCompletedCompact.
  ///
  /// In es, this message translates to:
  /// **'{total, plural, one{{completed} de {total} tarea completada} other{{completed} de {total} tareas completadas}}'**
  String homeTodayCompletedCompact(int total, int completed);

  /// No description provided for @homeTodayPendingCompact.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} tarea pendiente} other{{count} tareas pendientes}}'**
  String homeTodayPendingCompact(int count);

  /// No description provided for @homeProgressSemantics.
  ///
  /// In es, this message translates to:
  /// **'Tareas de hoy completadas'**
  String get homeProgressSemantics;

  /// No description provided for @homeYourDay.
  ///
  /// In es, this message translates to:
  /// **'Tu día'**
  String get homeYourDay;

  /// No description provided for @homeYourDaySubtitle.
  ///
  /// In es, this message translates to:
  /// **'Para hoy, pendientes y sin fecha'**
  String get homeYourDaySubtitle;

  /// No description provided for @homeTasksLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando tareas...'**
  String get homeTasksLoading;

  /// No description provided for @homeEmptyTasks.
  ///
  /// In es, this message translates to:
  /// **'Tu lista está vacía'**
  String get homeEmptyTasks;

  /// No description provided for @homeEmptyTasksDetail.
  ///
  /// In es, this message translates to:
  /// **'Aquí aparecerán las tareas para hoy y las que no tienen fecha.'**
  String get homeEmptyTasksDetail;

  /// No description provided for @homeMoreTasks.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Hay {count} tarea más en tu lista} other{Hay {count} tareas más en tu lista}}'**
  String homeMoreTasks(int count);

  /// No description provided for @homeSeeAllTasks.
  ///
  /// In es, this message translates to:
  /// **'Ver todas las tareas ({count})'**
  String homeSeeAllTasks(int count);

  /// No description provided for @homeCompleted.
  ///
  /// In es, this message translates to:
  /// **'Completada'**
  String get homeCompleted;

  /// No description provided for @homeOverdue.
  ///
  /// In es, this message translates to:
  /// **'Atrasada'**
  String get homeOverdue;

  /// No description provided for @homeNoDueDate.
  ///
  /// In es, this message translates to:
  /// **'Sin fecha'**
  String get homeNoDueDate;

  /// No description provided for @homeDueToday.
  ///
  /// In es, this message translates to:
  /// **'Para hoy'**
  String get homeDueToday;

  /// No description provided for @homeMarkIncomplete.
  ///
  /// In es, this message translates to:
  /// **'Marcar {title} como pendiente'**
  String homeMarkIncomplete(String title);

  /// No description provided for @homeMarkComplete.
  ///
  /// In es, this message translates to:
  /// **'Completar {title}'**
  String homeMarkComplete(String title);

  /// No description provided for @homeStaleTasks.
  ///
  /// In es, this message translates to:
  /// **'Tus datos han cambiado. Se han actualizado las tareas.'**
  String get homeStaleTasks;

  /// No description provided for @homeUpdateTaskError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar la tarea. Inténtalo de nuevo.'**
  String get homeUpdateTaskError;

  /// No description provided for @homeUpcomingReminders.
  ///
  /// In es, this message translates to:
  /// **'Próximos recordatorios'**
  String get homeUpcomingReminders;

  /// No description provided for @homeUpcomingSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Un aviso para lo que está por llegar'**
  String get homeUpcomingSubtitle;

  /// No description provided for @homeReminderLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los recordatorios.'**
  String get homeReminderLoadError;

  /// No description provided for @homeRemindersLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando recordatorios...'**
  String get homeRemindersLoading;

  /// No description provided for @homeRetryReminders.
  ///
  /// In es, this message translates to:
  /// **'Reintentar recordatorios'**
  String get homeRetryReminders;

  /// No description provided for @homeEmptyReminders.
  ///
  /// In es, this message translates to:
  /// **'No hay próximos recordatorios'**
  String get homeEmptyReminders;

  /// No description provided for @homeEmptyRemindersDetail.
  ///
  /// In es, this message translates to:
  /// **'Aquí aparecerán tus próximos recordatorios.'**
  String get homeEmptyRemindersDetail;

  /// No description provided for @navigationHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navigationHome;

  /// No description provided for @navigationTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas'**
  String get navigationTasks;

  /// No description provided for @navigationNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get navigationNotes;

  /// No description provided for @navigationInsights.
  ///
  /// In es, this message translates to:
  /// **'Insights'**
  String get navigationInsights;

  /// No description provided for @navigationCalendar.
  ///
  /// In es, this message translates to:
  /// **'Calendario'**
  String get navigationCalendar;

  /// No description provided for @navigationSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navigationSettings;

  /// No description provided for @navigationSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar'**
  String get navigationSearch;

  /// No description provided for @navigationMore.
  ///
  /// In es, this message translates to:
  /// **'Más'**
  String get navigationMore;

  /// No description provided for @navigationMoreSections.
  ///
  /// In es, this message translates to:
  /// **'Más secciones'**
  String get navigationMoreSections;

  /// No description provided for @navigationCloseSections.
  ///
  /// In es, this message translates to:
  /// **'Cerrar secciones'**
  String get navigationCloseSections;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// No description provided for @firstWeekTitle.
  ///
  /// In es, this message translates to:
  /// **'Tu primera semana · Día {day} de 7'**
  String firstWeekTitle(int day);

  /// No description provided for @firstWeekHeading.
  ///
  /// In es, this message translates to:
  /// **'Tu primera semana'**
  String get firstWeekHeading;

  /// No description provided for @firstWeekDayLabel.
  ///
  /// In es, this message translates to:
  /// **'Día {day} de 7'**
  String firstWeekDayLabel(int day);

  /// No description provided for @firstWeekSinceSetup.
  ///
  /// In es, this message translates to:
  /// **'Tu progreso desde que comenzaste con Nuvora'**
  String get firstWeekSinceSetup;

  /// No description provided for @firstWeekTimelineLegend.
  ///
  /// In es, this message translates to:
  /// **'Días transcurridos · Hoy · Próximos días'**
  String get firstWeekTimelineLegend;

  /// No description provided for @firstWeekDayElapsed.
  ///
  /// In es, this message translates to:
  /// **'Día {day}: transcurrido desde la configuración'**
  String firstWeekDayElapsed(int day);

  /// No description provided for @firstWeekDayCurrent.
  ///
  /// In es, this message translates to:
  /// **'Día {day}: día actual'**
  String firstWeekDayCurrent(int day);

  /// No description provided for @firstWeekDayUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Día {day}: próximo'**
  String firstWeekDayUpcoming(int day);

  /// No description provided for @firstWeekTaskCounts.
  ///
  /// In es, this message translates to:
  /// **'Hoy: {due} pendientes · {pending} pendientes en total · {completed} completadas'**
  String firstWeekTaskCounts(int due, int pending, int completed);

  /// No description provided for @firstWeekDueTasks.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Hoy: {count} tarea pendiente} other{Hoy: {count} tareas pendientes}}'**
  String firstWeekDueTasks(int count);

  /// No description provided for @firstWeekPendingTasks.
  ///
  /// In es, this message translates to:
  /// **'Total pendientes: {count}'**
  String firstWeekPendingTasks(int count);

  /// No description provided for @firstWeekCompletedTasks.
  ///
  /// In es, this message translates to:
  /// **'Total completadas: {count}'**
  String firstWeekCompletedTasks(int count);

  /// No description provided for @firstWeekCompletedMetric.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Tarea completada} other{Tareas completadas}}'**
  String firstWeekCompletedMetric(int count);

  /// No description provided for @firstWeekPendingMetric.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Tarea pendiente} other{Tareas pendientes}}'**
  String firstWeekPendingMetric(int count);

  /// No description provided for @firstWeekReminderMetric.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Recordatorio activo hoy} other{Recordatorios activos hoy}}'**
  String firstWeekReminderMetric(int count);

  /// No description provided for @firstWeekReminderMetricLabel.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios activos hoy'**
  String get firstWeekReminderMetricLabel;

  /// No description provided for @firstWeekTaskPriority.
  ///
  /// In es, this message translates to:
  /// **'{title} · prioridad {priority}'**
  String firstWeekTaskPriority(String title, String priority);

  /// No description provided for @priorityLow.
  ///
  /// In es, this message translates to:
  /// **'baja'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In es, this message translates to:
  /// **'media'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In es, this message translates to:
  /// **'alta'**
  String get priorityHigh;

  /// No description provided for @priorityUrgent.
  ///
  /// In es, this message translates to:
  /// **'urgente'**
  String get priorityUrgent;

  /// No description provided for @firstWeekLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando recordatorios y actividad registrada...'**
  String get firstWeekLoading;

  /// No description provided for @firstWeekLoadError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron cargar los recordatorios ni la actividad registrada.'**
  String get firstWeekLoadError;

  /// No description provided for @firstWeekReminders.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Hoy: {count} recordatorio activo} other{Hoy: {count} recordatorios activos}}'**
  String firstWeekReminders(int count);

  /// No description provided for @firstWeekActivity.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Al menos {count} día creando tareas o recordatorios.} other{Al menos {count} días creando tareas o recordatorios.}}'**
  String firstWeekActivity(int count);

  /// No description provided for @firstWeekActivityUnknown.
  ///
  /// In es, this message translates to:
  /// **'Se desconoce la actividad de los demás días.'**
  String get firstWeekActivityUnknown;

  /// No description provided for @firstWeekActivitySummary.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Al menos {count} día con tareas o recordatorios creados; la actividad de los demás días es desconocida.} other{Al menos {count} días con tareas o recordatorios creados; la actividad de los demás días es desconocida.}}'**
  String firstWeekActivitySummary(int count);

  /// No description provided for @firstWeekDismiss.
  ///
  /// In es, this message translates to:
  /// **'Descartar sugerencia'**
  String get firstWeekDismiss;

  /// No description provided for @firstWeekOpenTasks.
  ///
  /// In es, this message translates to:
  /// **'Abrir tareas'**
  String get firstWeekOpenTasks;

  /// No description provided for @firstWeekOpenCalendar.
  ///
  /// In es, this message translates to:
  /// **'Abrir calendario'**
  String get firstWeekOpenCalendar;

  /// No description provided for @firstWeekPlanTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Planificar mañana'**
  String get firstWeekPlanTomorrow;

  /// No description provided for @firstWeekTasksSuggestion.
  ///
  /// In es, this message translates to:
  /// **'Empieza añadiendo una tarea que quieras hacer.'**
  String get firstWeekTasksSuggestion;

  /// No description provided for @firstWeekRemindersSuggestion.
  ///
  /// In es, this message translates to:
  /// **'Un recordatorio puede ayudarte a no olvidar una tarea o actividad.'**
  String get firstWeekRemindersSuggestion;

  /// No description provided for @firstWeekPlanningSuggestion.
  ///
  /// In es, this message translates to:
  /// **'Añade fechas o prioridades a las tareas y usa el calendario para planificar.'**
  String get firstWeekPlanningSuggestion;

  /// No description provided for @firstWeekInsightsSuggestion.
  ///
  /// In es, this message translates to:
  /// **'Insights: tareas completadas e historial que crece con los datos.'**
  String get firstWeekInsightsSuggestion;

  /// No description provided for @firstWeekInsightsTitle.
  ///
  /// In es, this message translates to:
  /// **'Tus Insights'**
  String get firstWeekInsightsTitle;

  /// No description provided for @firstWeekExploreTasks.
  ///
  /// In es, this message translates to:
  /// **'Explorar tareas'**
  String get firstWeekExploreTasks;

  /// No description provided for @firstWeekExploreReminders.
  ///
  /// In es, this message translates to:
  /// **'Explorar recordatorios'**
  String get firstWeekExploreReminders;

  /// No description provided for @firstWeekExplorePlanning.
  ///
  /// In es, this message translates to:
  /// **'Explorar planificación'**
  String get firstWeekExplorePlanning;

  /// No description provided for @firstWeekExploreInsights.
  ///
  /// In es, this message translates to:
  /// **'Explorar insights'**
  String get firstWeekExploreInsights;

  /// No description provided for @firstWeekSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar tu elección. Inténtalo de nuevo.'**
  String get firstWeekSaveError;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get delete;

  /// No description provided for @notesAll.
  ///
  /// In es, this message translates to:
  /// **'Todas las notas'**
  String get notesAll;

  /// No description provided for @notesActive.
  ///
  /// In es, this message translates to:
  /// **'Notas activas'**
  String get notesActive;

  /// No description provided for @notesActiveSection.
  ///
  /// In es, this message translates to:
  /// **'Notas activas'**
  String get notesActiveSection;

  /// No description provided for @notesArchivedSection.
  ///
  /// In es, this message translates to:
  /// **'Notas archivadas'**
  String get notesArchivedSection;

  /// No description provided for @notesArchived.
  ///
  /// In es, this message translates to:
  /// **'Archivadas'**
  String get notesArchived;

  /// No description provided for @notesArchivedTitle.
  ///
  /// In es, this message translates to:
  /// **'Notas archivadas'**
  String get notesArchivedTitle;

  /// No description provided for @notesLoading.
  ///
  /// In es, this message translates to:
  /// **'Cargando notas...'**
  String get notesLoading;

  /// No description provided for @notesLoadingArchived.
  ///
  /// In es, this message translates to:
  /// **'Cargando notas archivadas...'**
  String get notesLoadingArchived;

  /// No description provided for @notesError.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar las notas'**
  String get notesError;

  /// No description provided for @notesErrorArchived.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar las notas archivadas'**
  String get notesErrorArchived;

  /// No description provided for @notesFilters.
  ///
  /// In es, this message translates to:
  /// **'Filtros'**
  String get notesFilters;

  /// No description provided for @notesFilterCount.
  ///
  /// In es, this message translates to:
  /// **'Filtros ({count})'**
  String notesFilterCount(int count);

  /// No description provided for @notesResults.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} resultado} other{{count} resultados}}'**
  String notesResults(int count);

  /// No description provided for @notesCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} nota} other{{count} notas}}'**
  String notesCount(int count);

  /// No description provided for @notesArchivedCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{{count} archivada} other{{count} archivadas}}'**
  String notesArchivedCount(int count);

  /// No description provided for @clearAll.
  ///
  /// In es, this message translates to:
  /// **'Borrar todo'**
  String get clearAll;

  /// No description provided for @clearFilters.
  ///
  /// In es, this message translates to:
  /// **'Borrar filtros'**
  String get clearFilters;

  /// No description provided for @clearSearch.
  ///
  /// In es, this message translates to:
  /// **'Borrar búsqueda'**
  String get clearSearch;

  /// No description provided for @notesArchivedSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Consulta y restaura tus ideas archivadas.'**
  String get notesArchivedSubtitle;

  /// No description provided for @notesAllSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Explora tus ideas activas y archivadas.'**
  String get notesAllSubtitle;

  /// No description provided for @notesSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Guarda, conecta y revisa tus ideas.'**
  String get notesSubtitle;

  /// No description provided for @notesSearch.
  ///
  /// In es, this message translates to:
  /// **'Buscar notas...'**
  String get notesSearch;

  /// No description provided for @notesNew.
  ///
  /// In es, this message translates to:
  /// **'Nueva nota'**
  String get notesNew;

  /// No description provided for @notesEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar nota'**
  String get notesEdit;

  /// No description provided for @notesNoMatch.
  ///
  /// In es, this message translates to:
  /// **'No hay notas coincidentes'**
  String get notesNoMatch;

  /// No description provided for @notesNoMatchDetail.
  ///
  /// In es, this message translates to:
  /// **'Ninguna nota coincide con los filtros seleccionados'**
  String get notesNoMatchDetail;

  /// No description provided for @notesAdjustFilters.
  ///
  /// In es, this message translates to:
  /// **'Ajusta o borra los filtros para ver notas.'**
  String get notesAdjustFilters;

  /// No description provided for @notesNoArchived.
  ///
  /// In es, this message translates to:
  /// **'No hay notas archivadas'**
  String get notesNoArchived;

  /// No description provided for @notesNoArchivedYet.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay notas archivadas'**
  String get notesNoArchivedYet;

  /// No description provided for @notesArchivedReference.
  ///
  /// In es, this message translates to:
  /// **'Las notas archivadas siguen disponibles para consultarlas'**
  String get notesArchivedReference;

  /// No description provided for @notesNotFound.
  ///
  /// In es, this message translates to:
  /// **'No se encontraron notas'**
  String get notesNotFound;

  /// No description provided for @notesAdjustSearch.
  ///
  /// In es, this message translates to:
  /// **'Prueba a ajustar la búsqueda'**
  String get notesAdjustSearch;

  /// No description provided for @notesFirstIdea.
  ///
  /// In es, this message translates to:
  /// **'Guarda tu primera idea'**
  String get notesFirstIdea;

  /// No description provided for @notesNoneYet.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay notas'**
  String get notesNoneYet;

  /// No description provided for @notesCreateFirst.
  ///
  /// In es, this message translates to:
  /// **'Crea tu primera nota'**
  String get notesCreateFirst;

  /// No description provided for @notesPinnedArchived.
  ///
  /// In es, this message translates to:
  /// **'Notas archivadas fijadas'**
  String get notesPinnedArchived;

  /// No description provided for @notesOtherArchived.
  ///
  /// In es, this message translates to:
  /// **'Otras notas archivadas'**
  String get notesOtherArchived;

  /// No description provided for @notesSummary.
  ///
  /// In es, this message translates to:
  /// **'Resumen de conocimiento'**
  String get notesSummary;

  /// No description provided for @notesYouHave.
  ///
  /// In es, this message translates to:
  /// **'Tus notas'**
  String get notesYouHave;

  /// No description provided for @notesPinnedIdeas.
  ///
  /// In es, this message translates to:
  /// **'Ideas fijadas'**
  String get notesPinnedIdeas;

  /// No description provided for @notesCreatedRecently.
  ///
  /// In es, this message translates to:
  /// **'Creadas recientemente'**
  String get notesCreatedRecently;

  /// No description provided for @notesPinned.
  ///
  /// In es, this message translates to:
  /// **'Notas fijadas'**
  String get notesPinned;

  /// No description provided for @notesRecent.
  ///
  /// In es, this message translates to:
  /// **'Notas recientes'**
  String get notesRecent;

  /// No description provided for @notesReview.
  ///
  /// In es, this message translates to:
  /// **'Revisión sugerida'**
  String get notesReview;

  /// No description provided for @notesReviewCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Revisa {count} nota reciente para mantener tus ideas frescas.} other{Revisa {count} notas recientes para mantener tus ideas frescas.}}'**
  String notesReviewCount(int count);

  /// No description provided for @notesDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar nota?'**
  String get notesDeleteTitle;

  /// No description provided for @notesDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'Esta nota se eliminará de tus notas. Esta acción no se puede deshacer en la aplicación.'**
  String get notesDeleteMessage;

  /// No description provided for @notesDeleteError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo eliminar la nota'**
  String get notesDeleteError;

  /// No description provided for @notesUnpinError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo desfijar la nota'**
  String get notesUnpinError;

  /// No description provided for @notesPinError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo fijar la nota'**
  String get notesPinError;

  /// No description provided for @notesArchiveSuccess.
  ///
  /// In es, this message translates to:
  /// **'Nota archivada'**
  String get notesArchiveSuccess;

  /// No description provided for @notesUnarchiveSuccess.
  ///
  /// In es, this message translates to:
  /// **'Nota desarchivada'**
  String get notesUnarchiveSuccess;

  /// No description provided for @notesArchiveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo archivar la nota'**
  String get notesArchiveError;

  /// No description provided for @notesUnarchiveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo desarchivar la nota'**
  String get notesUnarchiveError;

  /// No description provided for @notesStale.
  ///
  /// In es, this message translates to:
  /// **'Los datos han cambiado. Abre la nota de nuevo.'**
  String get notesStale;

  /// No description provided for @notesUpdateError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar la nota'**
  String get notesUpdateError;

  /// No description provided for @notesSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la nota'**
  String get notesSaveError;

  /// No description provided for @notesUnarchive.
  ///
  /// In es, this message translates to:
  /// **'Desarchivar nota'**
  String get notesUnarchive;

  /// No description provided for @notesArchive.
  ///
  /// In es, this message translates to:
  /// **'Archivar nota'**
  String get notesArchive;

  /// No description provided for @notesUnpin.
  ///
  /// In es, this message translates to:
  /// **'Desfijar nota'**
  String get notesUnpin;

  /// No description provided for @notesPin.
  ///
  /// In es, this message translates to:
  /// **'Fijar nota'**
  String get notesPin;

  /// No description provided for @notesTitleField.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get notesTitleField;

  /// No description provided for @notesTitleHint.
  ///
  /// In es, this message translates to:
  /// **'Introduce el título de la nota'**
  String get notesTitleHint;

  /// No description provided for @notesTitleRequired.
  ///
  /// In es, this message translates to:
  /// **'El título es obligatorio'**
  String get notesTitleRequired;

  /// No description provided for @notesContentField.
  ///
  /// In es, this message translates to:
  /// **'Contenido'**
  String get notesContentField;

  /// No description provided for @notesContentHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe tu nota...'**
  String get notesContentHint;

  /// No description provided for @notesContentRequired.
  ///
  /// In es, this message translates to:
  /// **'El contenido es obligatorio'**
  String get notesContentRequired;

  /// No description provided for @notesUpdate.
  ///
  /// In es, this message translates to:
  /// **'Actualizar nota'**
  String get notesUpdate;

  /// No description provided for @notesCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear nota'**
  String get notesCreate;

  /// No description provided for @notesFilterTitle.
  ///
  /// In es, this message translates to:
  /// **'Filtrar notas'**
  String get notesFilterTitle;

  /// No description provided for @notesCloseFilters.
  ///
  /// In es, this message translates to:
  /// **'Cerrar filtros'**
  String get notesCloseFilters;

  /// No description provided for @notesFilterPinned.
  ///
  /// In es, this message translates to:
  /// **'Fijadas'**
  String get notesFilterPinned;

  /// No description provided for @notesFilterUpdated.
  ///
  /// In es, this message translates to:
  /// **'Actualizadas'**
  String get notesFilterUpdated;

  /// No description provided for @showResults.
  ///
  /// In es, this message translates to:
  /// **'Mostrar resultados'**
  String get showResults;

  /// No description provided for @chooseDateRange.
  ///
  /// In es, this message translates to:
  /// **'Elegir intervalo de fechas'**
  String get chooseDateRange;

  /// No description provided for @notesAllLower.
  ///
  /// In es, this message translates to:
  /// **'Todas las notas'**
  String get notesAllLower;

  /// No description provided for @notesPinnedFilter.
  ///
  /// In es, this message translates to:
  /// **'Fijadas'**
  String get notesPinnedFilter;

  /// No description provided for @notesUnpinnedFilter.
  ///
  /// In es, this message translates to:
  /// **'Sin fijar'**
  String get notesUnpinnedFilter;

  /// No description provided for @notesActiveFilter.
  ///
  /// In es, this message translates to:
  /// **'Activas'**
  String get notesActiveFilter;

  /// No description provided for @notesAnyDate.
  ///
  /// In es, this message translates to:
  /// **'Cualquier fecha'**
  String get notesAnyDate;

  /// No description provided for @notesToday.
  ///
  /// In es, this message translates to:
  /// **'Hoy'**
  String get notesToday;

  /// No description provided for @notesYesterday.
  ///
  /// In es, this message translates to:
  /// **'Ayer'**
  String get notesYesterday;

  /// No description provided for @notesLast7Days.
  ///
  /// In es, this message translates to:
  /// **'Últimos 7 días'**
  String get notesLast7Days;

  /// No description provided for @notesLast30Days.
  ///
  /// In es, this message translates to:
  /// **'Últimos 30 días'**
  String get notesLast30Days;

  /// No description provided for @notesThisMonth.
  ///
  /// In es, this message translates to:
  /// **'Este mes'**
  String get notesThisMonth;

  /// No description provided for @notesCustomRange.
  ///
  /// In es, this message translates to:
  /// **'Intervalo personalizado'**
  String get notesCustomRange;

  /// No description provided for @notesDaysAgo.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Hace {count} día} other{Hace {count} días}}'**
  String notesDaysAgo(int count);

  /// No description provided for @notesWeeksAgo.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one{Hace {count} semana} other{Hace {count} semanas}}'**
  String notesWeeksAgo(int count);

  /// No description provided for @notesAddReminderFor.
  ///
  /// In es, this message translates to:
  /// **'Añadir recordatorio para {title}'**
  String notesAddReminderFor(String title);

  /// No description provided for @notesPinNamed.
  ///
  /// In es, this message translates to:
  /// **'Fijar nota {title}'**
  String notesPinNamed(String title);

  /// No description provided for @notesUnpinNamed.
  ///
  /// In es, this message translates to:
  /// **'Desfijar nota {title}'**
  String notesUnpinNamed(String title);

  /// No description provided for @notesArchiveNamed.
  ///
  /// In es, this message translates to:
  /// **'Archivar nota {title}'**
  String notesArchiveNamed(String title);

  /// No description provided for @notesUnarchiveNamed.
  ///
  /// In es, this message translates to:
  /// **'Desarchivar nota {title}'**
  String notesUnarchiveNamed(String title);

  /// No description provided for @notesDeleteNamed.
  ///
  /// In es, this message translates to:
  /// **'Eliminar nota {title}'**
  String notesDeleteNamed(String title);

  /// No description provided for @notesDeletePinnedNamed.
  ///
  /// In es, this message translates to:
  /// **'Eliminar nota fijada {title}'**
  String notesDeletePinnedNamed(String title);

  /// No description provided for @remindersTitle.
  ///
  /// In es, this message translates to:
  /// **'Recordatorios'**
  String get remindersTitle;

  /// No description provided for @remindersSubtitle.
  ///
  /// In es, this message translates to:
  /// **'Programa y gestiona tus avisos.'**
  String get remindersSubtitle;

  /// No description provided for @remindersEmpty.
  ///
  /// In es, this message translates to:
  /// **'Todavía no hay recordatorios'**
  String get remindersEmpty;

  /// No description provided for @remindersNoneScheduled.
  ///
  /// In es, this message translates to:
  /// **'No hay recordatorios programados'**
  String get remindersNoneScheduled;

  /// No description provided for @remindersEmptyDescription.
  ///
  /// In es, this message translates to:
  /// **'Los recordatorios te avisarán cuando tus tareas o notas necesiten atención.'**
  String get remindersEmptyDescription;

  /// No description provided for @remindersNoMatch.
  ///
  /// In es, this message translates to:
  /// **'No hay recordatorios coincidentes'**
  String get remindersNoMatch;

  /// No description provided for @remindersNoMatchDetail.
  ///
  /// In es, this message translates to:
  /// **'Ningún recordatorio coincide con los filtros seleccionados'**
  String get remindersNoMatchDetail;

  /// No description provided for @remindersAdjustFilters.
  ///
  /// In es, this message translates to:
  /// **'Ajusta o borra los filtros para ver recordatorios.'**
  String get remindersAdjustFilters;

  /// No description provided for @remindersUpcoming.
  ///
  /// In es, this message translates to:
  /// **'Próximos'**
  String get remindersUpcoming;

  /// No description provided for @remindersInactive.
  ///
  /// In es, this message translates to:
  /// **'Inactivos'**
  String get remindersInactive;

  /// No description provided for @remindersCreate.
  ///
  /// In es, this message translates to:
  /// **'Crear'**
  String get remindersCreate;

  /// No description provided for @remindersTotal.
  ///
  /// In es, this message translates to:
  /// **'{count} en total'**
  String remindersTotal(int count);

  /// No description provided for @remindersUpdateError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar el recordatorio'**
  String get remindersUpdateError;

  /// No description provided for @remindersDeleteError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo eliminar el recordatorio'**
  String get remindersDeleteError;

  /// No description provided for @remindersNoRelated.
  ///
  /// In es, this message translates to:
  /// **'No hay elemento relacionado'**
  String get remindersNoRelated;

  /// No description provided for @remindersRelatedNotFound.
  ///
  /// In es, this message translates to:
  /// **'No se encontró el elemento relacionado'**
  String get remindersRelatedNotFound;

  /// No description provided for @remindersDeleteTitle.
  ///
  /// In es, this message translates to:
  /// **'¿Eliminar recordatorio?'**
  String get remindersDeleteTitle;

  /// No description provided for @remindersDeleteMessage.
  ///
  /// In es, this message translates to:
  /// **'Este recordatorio se eliminará de tus recordatorios. Esta acción no se puede deshacer en la aplicación.'**
  String get remindersDeleteMessage;

  /// No description provided for @remindersError.
  ///
  /// In es, this message translates to:
  /// **'Error al cargar los recordatorios'**
  String get remindersError;

  /// No description provided for @remindersFilterTitle.
  ///
  /// In es, this message translates to:
  /// **'Filtrar recordatorios'**
  String get remindersFilterTitle;

  /// No description provided for @remindersStatus.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get remindersStatus;

  /// No description provided for @remindersDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get remindersDate;

  /// No description provided for @remindersTime.
  ///
  /// In es, this message translates to:
  /// **'Hora'**
  String get remindersTime;

  /// No description provided for @remindersType.
  ///
  /// In es, this message translates to:
  /// **'Tipo'**
  String get remindersType;

  /// No description provided for @remindersAllTypes.
  ///
  /// In es, this message translates to:
  /// **'Todos los tipos'**
  String get remindersAllTypes;

  /// No description provided for @remindersAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get remindersAll;

  /// No description provided for @remindersActive.
  ///
  /// In es, this message translates to:
  /// **'Activo'**
  String get remindersActive;

  /// No description provided for @remindersInactiveFilter.
  ///
  /// In es, this message translates to:
  /// **'Inactivo'**
  String get remindersInactiveFilter;

  /// No description provided for @remindersTomorrow.
  ///
  /// In es, this message translates to:
  /// **'Mañana'**
  String get remindersTomorrow;

  /// No description provided for @remindersThisWeek.
  ///
  /// In es, this message translates to:
  /// **'Esta semana'**
  String get remindersThisWeek;

  /// No description provided for @remindersNext7Days.
  ///
  /// In es, this message translates to:
  /// **'Próximos 7 días'**
  String get remindersNext7Days;

  /// No description provided for @remindersPastDue.
  ///
  /// In es, this message translates to:
  /// **'Pasados'**
  String get remindersPastDue;

  /// No description provided for @remindersTask.
  ///
  /// In es, this message translates to:
  /// **'Tarea'**
  String get remindersTask;

  /// No description provided for @remindersNote.
  ///
  /// In es, this message translates to:
  /// **'Nota'**
  String get remindersNote;

  /// No description provided for @remindersTaskBadge.
  ///
  /// In es, this message translates to:
  /// **'TAREA'**
  String get remindersTaskBadge;

  /// No description provided for @remindersNoteBadge.
  ///
  /// In es, this message translates to:
  /// **'NOTA'**
  String get remindersNoteBadge;

  /// No description provided for @remindersSelectDate.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la fecha del recordatorio'**
  String get remindersSelectDate;

  /// No description provided for @remindersSelectTime.
  ///
  /// In es, this message translates to:
  /// **'Selecciona la hora del recordatorio'**
  String get remindersSelectTime;

  /// No description provided for @remindersStale.
  ///
  /// In es, this message translates to:
  /// **'Los datos han cambiado. Abre el recordatorio de nuevo.'**
  String get remindersStale;

  /// No description provided for @remindersSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el recordatorio'**
  String get remindersSaveError;

  /// No description provided for @remindersDeleteDialogTitle.
  ///
  /// In es, this message translates to:
  /// **'Eliminar recordatorio'**
  String get remindersDeleteDialogTitle;

  /// No description provided for @remindersDeleteQuestion.
  ///
  /// In es, this message translates to:
  /// **'¿Seguro que quieres eliminar este recordatorio?'**
  String get remindersDeleteQuestion;

  /// No description provided for @remindersEdit.
  ///
  /// In es, this message translates to:
  /// **'Editar recordatorio'**
  String get remindersEdit;

  /// No description provided for @remindersCreateTitle.
  ///
  /// In es, this message translates to:
  /// **'Crear recordatorio'**
  String get remindersCreateTitle;

  /// No description provided for @remindersDeleteTooltip.
  ///
  /// In es, this message translates to:
  /// **'Eliminar recordatorio'**
  String get remindersDeleteTooltip;

  /// No description provided for @remindersTitleHint.
  ///
  /// In es, this message translates to:
  /// **'Introduce el título del recordatorio'**
  String get remindersTitleHint;

  /// No description provided for @remindersDescription.
  ///
  /// In es, this message translates to:
  /// **'Descripción'**
  String get remindersDescription;

  /// No description provided for @remindersDescriptionHint.
  ///
  /// In es, this message translates to:
  /// **'Introduce los detalles del recordatorio (opcional)'**
  String get remindersDescriptionHint;

  /// No description provided for @remindersSaving.
  ///
  /// In es, this message translates to:
  /// **'Guardando...'**
  String get remindersSaving;

  /// No description provided for @remindersUpdate.
  ///
  /// In es, this message translates to:
  /// **'Actualizar recordatorio'**
  String get remindersUpdate;

  /// No description provided for @remindersTodayTime.
  ///
  /// In es, this message translates to:
  /// **'Hoy · {time}'**
  String remindersTodayTime(String time);

  /// No description provided for @remindersTomorrowTime.
  ///
  /// In es, this message translates to:
  /// **'Mañana · {time}'**
  String remindersTomorrowTime(String time);

  /// No description provided for @remindersYesterdayTime.
  ///
  /// In es, this message translates to:
  /// **'Ayer · {time}'**
  String remindersYesterdayTime(String time);

  /// No description provided for @remindersDateTime.
  ///
  /// In es, this message translates to:
  /// **'{date} · {time}'**
  String remindersDateTime(String date, String time);

  /// No description provided for @remindersDeactivateNamed.
  ///
  /// In es, this message translates to:
  /// **'Desactivar recordatorio {title}'**
  String remindersDeactivateNamed(String title);

  /// No description provided for @remindersActivateNamed.
  ///
  /// In es, this message translates to:
  /// **'Activar recordatorio {title}'**
  String remindersActivateNamed(String title);

  /// No description provided for @remindersDeleteNamed.
  ///
  /// In es, this message translates to:
  /// **'Eliminar recordatorio {title}'**
  String remindersDeleteNamed(String title);

  /// No description provided for @remindersOpenRelated.
  ///
  /// In es, this message translates to:
  /// **'Abrir elemento relacionado'**
  String get remindersOpenRelated;

  /// No description provided for @remindersRelated.
  ///
  /// In es, this message translates to:
  /// **'Relacionado'**
  String get remindersRelated;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
