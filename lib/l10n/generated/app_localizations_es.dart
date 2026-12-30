// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get onboardingWelcomeTitle => 'Te damos la bienvenida a Nuvora';

  @override
  String get onboardingWelcomeDescription =>
      'Avanza con calma cada día con un espacio de trabajo diseñado para ayudarte a concentrarte, ganar claridad y progresar.';

  @override
  String get onboardingOrganizeTitle => 'Organiza tu vida';

  @override
  String get onboardingOrganizeDescription =>
      'Gestiona tareas y guarda notas en un solo lugar para mantener tus prioridades claras y listas para pasar a la acción.';

  @override
  String get onboardingInsightsTitle => 'Sigue tu productividad';

  @override
  String get onboardingInsightsDescription =>
      'Consulta tus tendencias de concentración, ritmo de finalización y señales de progreso en un panel prémium despejado.';

  @override
  String get onboardingTasksDescription =>
      'Prioriza tu día con claridad y ritmo.';

  @override
  String get onboardingNotesDescription =>
      'Guarda tus ideas antes de que desaparezcan.';

  @override
  String get onboardingSkip => 'Omitir';

  @override
  String get onboardingContinue => 'Continuar';

  @override
  String get onboardingStart => 'Comenzar';

  @override
  String onboardingPageProgress(int page, int total) {
    return 'Página $page de $total';
  }

  @override
  String get onboardingGoalTitle => 'Tu objetivo';

  @override
  String get onboardingGoalOptional =>
      'Opcional. Elige lo que te gustaría conseguir.';

  @override
  String get onboardingGoalOrganizeTasks => 'Organizar mis tareas';

  @override
  String get onboardingGoalProductivity => 'Mejorar mi productividad';

  @override
  String get onboardingGoalHabits => 'Crear hábitos de organización';

  @override
  String get onboardingGoalReminders => 'Gestionar mis recordatorios';

  @override
  String get onboardingGoalWorkStudy => 'Organizar el trabajo o los estudios';

  @override
  String get onboardingGoalOverview => 'Ver un resumen de mis actividades';

  @override
  String get onboardingGoalOther => 'Otro';

  @override
  String get onboardingGoalDescription => 'Describe tu objetivo (opcional)';

  @override
  String get onboardingGoalSaveDescription =>
      'Guardar descripción del objetivo';

  @override
  String onboardingGoalTooLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count caracteres',
      one: '$count carácter',
    );
    return 'Usa como máximo $_temp0.';
  }

  @override
  String get onboardingGoalLoading => 'Cargando objetivo';

  @override
  String get onboardingGoalLoadError => 'No se pudo cargar tu objetivo.';

  @override
  String get onboardingGoalSaveError => 'No se pudo guardar tu objetivo.';

  @override
  String get onboardingFirstTaskTitle => 'Empieza con una tarea';

  @override
  String get onboardingFirstTaskDescription =>
      'Te damos la bienvenida a Nuvora. Añade una tarea para tener claro tu siguiente paso y encontrarlo fácilmente.';

  @override
  String get onboardingCreateFirstTask => 'Crear mi primera tarea';

  @override
  String get onboardingSkipForNow => 'Omitir por ahora';

  @override
  String get onboardingTaskRecoveryError =>
      'No se pudo recuperar la tarea. Inténtalo de nuevo.';

  @override
  String get onboardingFirstReminderBack => 'Volver a la primera tarea';

  @override
  String get onboardingReminderReady => 'Tu recordatorio está listo';

  @override
  String get onboardingReminderTitle => 'Recuerda lo importante';

  @override
  String get onboardingReminderReadyDescription =>
      'Tu recordatorio está guardado. Termina la configuración para continuar.';

  @override
  String get onboardingReminderDescription =>
      'Crea un recordatorio para una tarea o actividad. Las notificaciones pueden ayudarte a recordarla en el momento oportuno.';

  @override
  String get onboardingNotificationsDisabled =>
      'Las notificaciones están desactivadas en Ajustes. Aun así, puedes guardar recordatorios.';

  @override
  String get onboardingPermissionChecking =>
      'Comprobando el permiso de notificaciones...';

  @override
  String get onboardingPermissionCheckError =>
      'No se pudo comprobar el permiso de notificaciones. Aun así, puedes guardar recordatorios.';

  @override
  String get onboardingPermissionRetry => 'Reintentar comprobación del permiso';

  @override
  String get onboardingPermissionGranted =>
      'Las notificaciones del dispositivo están permitidas.';

  @override
  String get onboardingPermissionUnsupported =>
      'Las notificaciones no están disponibles en este dispositivo.';

  @override
  String get onboardingPermissionBlocked =>
      'Las notificaciones del dispositivo están bloqueadas. Revisa los ajustes del dispositivo para activarlas.';

  @override
  String get onboardingPermissionDenied =>
      'El permiso de notificaciones del dispositivo está denegado. Aun así, puedes guardar recordatorios.';

  @override
  String get onboardingPermissionPrompt =>
      'Permite las notificaciones del dispositivo para recibir avisos de recordatorios. Puedes guardar recordatorios sin conceder el permiso.';

  @override
  String get onboardingPermissionAllow => 'Permitir notificaciones';

  @override
  String get onboardingPermissionNotGranted =>
      'No se ha concedido el permiso. Aun así, puedes guardar recordatorios.';

  @override
  String get onboardingPermissionRequestError =>
      'No se pudo solicitar el permiso. Aun así, puedes guardar recordatorios.';

  @override
  String get onboardingFutureRemindersOnly =>
      'Solo los recordatorios activos programados para una fecha futura pueden enviar avisos.';

  @override
  String get onboardingTasksLoading => 'Cargando tareas...';

  @override
  String get onboardingTasksLoadError =>
      'No se pudieron cargar las tareas. Puedes crear un recordatorio independiente.';

  @override
  String get onboardingTasksRetry => 'Reintentar carga de tareas';

  @override
  String get onboardingNoTaskNeeded =>
      'No hace falta una tarea: crea un recordatorio independiente.';

  @override
  String get onboardingLinkTask => 'Vincular una tarea (opcional)';

  @override
  String get onboardingLinkTaskHint =>
      'Para vincular una tarea, selecciona Tarea como tipo de recordatorio.';

  @override
  String get onboardingNoLinkedTask => 'Sin tarea vinculada';

  @override
  String get onboardingCreateFirstReminder => 'Crear mi primer recordatorio';

  @override
  String get onboardingSkipReminder => 'Omitir recordatorio';

  @override
  String get onboardingFinishSetup => 'Terminar configuración';

  @override
  String get onboardingReminderScheduleError =>
      'El recordatorio se guardó, pero no se pudieron programar algunas notificaciones. Inténtalo de nuevo más tarde.';

  @override
  String get onboardingReminderRecoveryError =>
      'No se pudo recuperar el recordatorio. Inténtalo de nuevo.';

  @override
  String get onboardingProgressSaveError =>
      'No se pudo guardar el progreso. Inténtalo de nuevo.';

  @override
  String get onboardingRecoveryLoading =>
      'Recuperando la configuración inicial';

  @override
  String get onboardingRecoveryError =>
      'No se pudo recuperar la configuración inicial.';

  @override
  String get insightsRecPendingTitle => 'Revisa tus tareas pendientes';

  @override
  String insightsRecPendingExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas activas pendientes',
      one: '$countString tarea activa pendiente',
    );
    return 'Tienes $_temp0. Considera revisar y priorizar la lista.';
  }

  @override
  String get insightsRecPendingEvidence => 'Tareas activas pendientes';

  @override
  String get insightsRecCurrentTasks => 'Tareas activas actuales';

  @override
  String insightsRecOfTotal(int count, int total) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$countString de $totalString';
  }

  @override
  String get insightsRecOpenTasks => 'Abrir tareas';

  @override
  String get insightsRecOverdueTitle => 'Revisa las tareas vencidas';

  @override
  String insightsRecOverdueExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas activas vencidas',
      one: '$countString tarea activa vencida',
    );
    return 'Tienes $_temp0. Revisa si sus fechas siguen encajando en tus planes.';
  }

  @override
  String get insightsRecOverdueEvidence => 'Tareas activas vencidas';

  @override
  String get insightsRecTasksDueDates =>
      'Tareas activas actuales y fechas de vencimiento';

  @override
  String get insightsRecReviewTasks => 'Revisar tareas';

  @override
  String get insightsRecHighTitle => 'Revisa tu lista de tareas prioritarias';

  @override
  String insightsRecHighExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas activas pendientes están marcadas',
      one: '$countString tarea activa pendiente está marcada',
    );
    return '$_temp0 como de prioridad alta o urgente. Revisa si sus prioridades reflejan lo que más importa.';
  }

  @override
  String get insightsRecHighEvidence =>
      'Tareas pendientes de prioridad alta o urgente';

  @override
  String get insightsRecFocusTitle =>
      'Tus tareas completadas se concentran en una categoría';

  @override
  String insightsRecFocusExplanation(int share, int count, String category) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'El $share% de tus $countString tareas activas actualmente completadas está en $category. Esto describe la distribución de tareas, no el tiempo dedicado ni la productividad.';
  }

  @override
  String insightsRecFocusValue(int count, int total, int share) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$countString de $totalString ($share%)';
  }

  @override
  String get insightsRecCompletedTasks =>
      'Tareas activas completadas actualmente';

  @override
  String insightsRecCategoryTitle(String category) {
    return 'Revisa las tareas pendientes en $category';
  }

  @override
  String insightsRecCategoryExplanation(int count, String category) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas activas pendientes están',
      one: '$countString tarea activa pendiente está',
    );
    return '$_temp0 en $category. Considera revisar esta categoría en conjunto.';
  }

  @override
  String insightsRecCategoryEvidence(String category) {
    return 'Tareas pendientes en $category';
  }

  @override
  String get insightsRecTasksByCategory =>
      'Tareas activas actuales por categoría';

  @override
  String get insightsRecReminderOverdueTitle =>
      'Revisa los recordatorios vencidos';

  @override
  String insightsRecReminderOverdueExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString recordatorios activos están programados',
      one: '$countString recordatorio activo está programado',
    );
    return '$_temp0 en el pasado. Comprueba si siguen siendo necesarios; una fecha pasada no indica si se atendió el recordatorio.';
  }

  @override
  String get insightsRecReminderOverdueEvidence =>
      'Recordatorios activos programados en el pasado';

  @override
  String get insightsRecCurrentReminders => 'Recordatorios activos actuales';

  @override
  String get insightsRecOpenCalendar => 'Abrir calendario';

  @override
  String get insightsRecUpcomingTitle => 'Hay varios recordatorios próximos';

  @override
  String insightsRecUpcomingExplanation(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString recordatorios activos están programados',
      one: '$countString recordatorio activo está programado',
    );
    return '$_temp0 en los próximos siete días. Consulta el calendario para revisarlos.';
  }

  @override
  String get insightsRecUpcomingEvidence =>
      'Recordatorios activos en los próximos siete días';

  @override
  String get insightsRecReminderDates =>
      'Recordatorios activos actuales y fechas programadas';

  @override
  String insightsRecRateRise(String value) {
    return 'La tasa de finalización registrada subió $value puntos porcentuales.';
  }

  @override
  String insightsRecRateFall(String value) {
    return 'La tasa de finalización registrada bajó $value puntos porcentuales.';
  }

  @override
  String insightsRecPendingRise(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'El número registrado de tareas pendientes aumentó en $countString.';
  }

  @override
  String insightsRecPendingFall(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'El número registrado de tareas pendientes disminuyó en $countString.';
  }

  @override
  String get insightsRecRecordedRate => 'Tasa de finalización registrada';

  @override
  String get insightsRecRecordedPending =>
      'Número registrado de tareas pendientes';

  @override
  String get insightsRecLatestStates =>
      'Últimas instantáneas guardadas de estados de tareas';

  @override
  String insightsRecVersus(String current, String previous) {
    return '$current frente a $previous';
  }

  @override
  String get insightsRecSnapshotDates => 'Fechas de las instantáneas';

  @override
  String get insightsRecEquivalentPeriods =>
      'Periodos seleccionado y equivalente anterior';

  @override
  String get insightsRecCoverage => 'Cobertura';

  @override
  String insightsRecCoverageValue(String current, String previous) {
    return '$current frente a $previous días';
  }

  @override
  String get insightsRecDailySnapshots => 'Instantáneas diarias';

  @override
  String get insightsRecTrendNegativeTitle =>
      'Revisa el cambio registrado en el estado de las tareas';

  @override
  String get insightsRecTrendTitle =>
      'Han cambiado las instantáneas del estado de las tareas';

  @override
  String insightsRecTrendExplanation(String observations) {
    return '$observations Son diferencias entre estados guardados, no eventos de finalización de tareas; los totales históricos incluyen tareas archivadas.';
  }

  @override
  String get insightsCharts => 'Gráficos de análisis';

  @override
  String get insightsChartNoSnapshots =>
      'No hay instantáneas registradas para este periodo.';

  @override
  String get insightsChartsIntro =>
      'Los gráficos utilizan instantáneas registradas y distribuciones actuales de tareas. Las instantáneas ausentes se omiten, no se consideran actividad nula.';

  @override
  String get insightsChartsLoading => 'Cargando gráficos de análisis';

  @override
  String get insightsChartsError =>
      'No se pudieron cargar los datos de los gráficos.';

  @override
  String insightsChartCompletionTitle(String period) {
    return 'Estado de finalización registrado · $period';
  }

  @override
  String get insightsChartNoTasks =>
      'Las instantáneas no contienen tareas; no se pueden representar porcentajes de finalización.';

  @override
  String get insightsChartRateScale => 'Tasa de finalización · 0–100%';

  @override
  String get insightsChartSnapshotDisclaimer =>
      'Cada barra representa un estado guardado de tareas, no las tareas completadas en esa fecha. Los totales incluyen tareas archivadas; se omiten los días sin instantánea.';

  @override
  String insightsChartSnapshotDetails(
    String date,
    int completed,
    int pending,
    int total,
    String rate,
  ) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat pendingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pendingString = pendingNumberFormat.format(pending);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$date: $completedString completadas, $pendingString pendientes, $totalString en total; $rate';
  }

  @override
  String get insightsChartRateUnavailable => 'tasa no disponible';

  @override
  String insightsChartRateValue(int percent) {
    return 'tasa de finalización del $percent%';
  }

  @override
  String get insightsChartRateShort => 'Tasa n/d';

  @override
  String get insightsChartNoDenominator =>
      'Sin tareas como denominador; no se representa la tasa.';

  @override
  String insightsChartTaskCounts(int completed, int pending, int total) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat pendingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pendingString = pendingNumberFormat.format(pending);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Completadas $completedString · Pendientes $pendingString · Total $totalString';
  }

  @override
  String get insightsChartFocus =>
      'Distribución del enfoque · tareas completadas actuales';

  @override
  String get insightsChartFocusDisclaimer =>
      'Las barras muestran la proporción de tareas, no el tiempo dedicado. No se guardan datos históricos de categorías y prioridades.';

  @override
  String insightsChartDistributionDetails(
    String label,
    int count,
    int percent,
  ) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas completadas',
      one: '$countString tarea completada',
    );
    return '$label: $_temp0, $percent%';
  }

  @override
  String get insightsChartComparison =>
      'Comparación de tasas de finalización registradas';

  @override
  String insightsChartPreviousCoverage(int available, int expected) {
    return 'Instantáneas del periodo anterior: $available/$expected.';
  }

  @override
  String get insightsChartEmptyComparison =>
      'La comparación de tasas de finalización no está disponible porque al menos una instantánea no tiene tareas como denominador.';

  @override
  String get insightsChartComparisonScale =>
      'Misma escala de 0–100% · última instantánea de cada periodo';

  @override
  String insightsChartSelectedPeriod(String period) {
    return 'Seleccionado · $period';
  }

  @override
  String insightsChartPreviousPeriod(String period) {
    return 'Anterior · $period';
  }

  @override
  String get insightsChartComparisonDisclaimer =>
      'Esto compara estados de tareas registrados, no finalizaciones durante cada periodo. Los totales incluyen tareas archivadas.';

  @override
  String insightsChartTrendDetails(
    String label,
    String date,
    int completed,
    int total,
    int percent,
  ) {
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return '$label, última instantánea $date: $completedString de $totalString tareas, $percent%';
  }

  @override
  String get insightsChartConsistencyStreaks => 'Constancia y rachas';

  @override
  String insightsChartSelectedCoverage(int available, int expected) {
    return 'Instantáneas del periodo seleccionado: $available/$expected. La cobertura no confirma actividad.';
  }

  @override
  String get insightsChartNoActivity =>
      'No se muestra un gráfico de actividad hasta que se registren fechas de finalización fiables.';

  @override
  String insightsChartNotCharted(String title) {
    return '$title · sin gráfico';
  }

  @override
  String insightsChartCoverage(
    String start,
    String end,
    int available,
    int expected,
  ) {
    return '$start – $end · $available/$expected instantáneas.';
  }

  @override
  String get insightsMetrics => 'Métricas de productividad';

  @override
  String get insightsMetricsIntro =>
      'Las métricas actuales utilizan tareas activas. Las tendencias comparan estados guardados, no eventos de actividad. Las notas y los recordatorios no se consideran prueba de trabajo completado.';

  @override
  String get insightsMetricsLoading => 'Cargando métricas de productividad';

  @override
  String get insightsMetricsError =>
      'No se pudieron cargar las métricas de productividad.';

  @override
  String get insightsConsistency => 'Constancia';

  @override
  String get insightsStreak => 'Racha';

  @override
  String get insightsStreaks => 'Rachas';

  @override
  String get insightsConsistencyExplanation =>
      'No disponible: las tareas no tienen una fecha de finalización fiable ni eventos diarios de finalización. La fecha de actualización también cambia al editar una tarea; la cobertura de instantáneas no demuestra actividad.';

  @override
  String get insightsStreakExplanation =>
      'No disponible: las instantáneas registran el estado de las tareas, no fechas de finalización confirmadas. Una instantánea ausente no confirma un día sin actividad ni permite ampliar una racha con seguridad.';

  @override
  String get insightsCompletionTitle =>
      'Finalización · tareas activas actuales';

  @override
  String get insightsCompletionExplanation =>
      'Tasa = tareas activas completadas / todas las tareas activas. Se excluyen las tareas archivadas y eliminadas; cada tarea recurrente se cuenta una vez.';

  @override
  String get insightsCompletionEmpty =>
      'No hay tareas activas para calcular una tasa.';

  @override
  String get insightsCompletedTotal => 'Completadas / total';

  @override
  String get insightsPendingOverdue => 'Pendientes · vencidas';

  @override
  String insightsRecordedCoverage(int recorded, int expected) {
    String _temp0 = intl.Intl.pluralLogic(
      expected,
      locale: localeName,
      other: '$expected días',
      one: '$expected día',
    );
    return 'Instantáneas registradas: $recorded de $_temp0. Esto representa cobertura, no actividad.';
  }

  @override
  String get insightsFocusTitle => 'Enfoque · distribución actual';

  @override
  String get insightsFocusEmpty =>
      'No hay tareas activas completadas para distribuir.';

  @override
  String get insightsFocusExplanation =>
      'Distribución de las tareas activas actualmente completadas. No se registran datos históricos de categorías y prioridades ni el tiempo dedicado.';

  @override
  String insightsCompletedActiveCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas activas completadas',
      one: '$countString tarea activa completada',
    );
    return '$_temp0';
  }

  @override
  String get insightsByCategory => 'Por categoría';

  @override
  String get insightsByPriority => 'Por prioridad';

  @override
  String get insightsUncategorized => 'Sin categoría';

  @override
  String get insightsUnknownCategory => 'Categoría desconocida';

  @override
  String insightsTrendsTitle(String period) {
    return 'Tendencias · $period';
  }

  @override
  String get insightsDaily => 'diarias';

  @override
  String get insightsWeekly => 'semanales';

  @override
  String get insightsMonthly => 'mensuales';

  @override
  String get insightsYearly => 'anuales';

  @override
  String get insightsTaskTotalsComparison =>
      'Total de tareas (actual · anterior)';

  @override
  String get insightsCompletedStateChange =>
      'Cambio de estado de tareas completadas';

  @override
  String get insightsRateChange => 'Cambio de tasa de finalización';

  @override
  String get insightsEmptySnapshotRate =>
      'No disponible (instantánea sin tareas)';

  @override
  String insightsPercentagePoints(String value) {
    return '$value pp';
  }

  @override
  String insightsLatestSnapshots(String current, String previous) {
    return 'Últimas instantáneas: $current frente a $previous.';
  }

  @override
  String insightsComparisonCoverage(String current, String previous) {
    return 'Cobertura: $current frente a $previous días.';
  }

  @override
  String get insightsTrendDisclaimer =>
      'Las diferencias de estado no son eventos de finalización. Las instantáneas históricas incluyen tareas archivadas; el cambio relativo no está disponible cuando el valor anterior es cero. Las notas y los recordatorios no se consideran trabajo completado.';

  @override
  String get insightsTrendMissingSnapshot =>
      'Se necesita una instantánea tanto en el periodo seleccionado como en el periodo equivalente anterior.';

  @override
  String get insightsTrendSchemaMismatch =>
      'Las instantáneas seleccionada y de comparación usan versiones diferentes del esquema de métricas y no se pueden comparar con seguridad.';

  @override
  String get insightsTrendUnavailable =>
      'No hay disponible una comparación segura.';

  @override
  String get insightsShortUnavailable => 'n/d';

  @override
  String get insightsRecommendations => 'Recomendaciones';

  @override
  String get insightsRecommendationsIntro =>
      'Se utilizan las tareas y los recordatorios actuales cuando el periodo seleccionado incluye hoy. Las comparaciones históricas utilizan instantáneas guardadas.';

  @override
  String get insightsRecommendationsLoading => 'Cargando recomendaciones';

  @override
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
  ) {
    return 'Las reglas requieren evidencia mínima: $pending tareas pendientes, $overdue tareas vencidas, $high tareas de prioridad alta o urgente, $category tareas en una categoría, $pastReminders recordatorios vencidos o $upcoming próximos, o el $share% de $completed tareas completadas en una categoría. Las tendencias requieren una cobertura completa de instantáneas y cambios de al menos $points puntos porcentuales o $change tareas pendientes. La constancia y las rachas no se muestran porque no se registran fechas de finalización; las marcas de tiempo de las notas no se consideran prueba de trabajo.';
  }

  @override
  String get insightsRecommendationsInsufficientCurrent =>
      'No hay suficientes datos actuales de tareas o recordatorios para sugerir una acción.';

  @override
  String get insightsRecommendationsInsufficientHistory =>
      'Las instantáneas históricas no tienen una cobertura completa para una comparación fiable.';

  @override
  String get insightsRecommendationsNone =>
      'Ningún patrón alcanzó los umbrales de recomendación en este periodo.';

  @override
  String get insightsRecommendationsError =>
      'No se pudieron cargar las recomendaciones.';

  @override
  String get insightsRecommendationTaskManagement => 'Gestión de tareas';

  @override
  String get insightsRecommendationConsistency => 'Constancia';

  @override
  String get insightsRecommendationFocus => 'Enfoque';

  @override
  String get insightsRecommendationReminders => 'Recordatorios';

  @override
  String get insightsRecommendationTrends => 'Tendencias de productividad';

  @override
  String get insightsRecommendationAttention => 'Atención';

  @override
  String get insightsRecommendationSuggested => 'Sugerencia';

  @override
  String get insightsRecommendationInformational => 'Información';

  @override
  String get calendarPlanning => 'Planificación';

  @override
  String get calendarPrevious => 'Periodo anterior';

  @override
  String get calendarNext => 'Periodo siguiente';

  @override
  String get calendarDay => 'Día';

  @override
  String get calendarWeek => 'Semana';

  @override
  String get calendarMonth => 'Mes';

  @override
  String calendarTasksFor(String date) {
    return 'Tareas para el $date';
  }

  @override
  String calendarRemindersFor(String date) {
    return 'Recordatorios del $date';
  }

  @override
  String get calendarNoTasksDay => 'No hay tareas con vencimiento este día';

  @override
  String get calendarNoRemindersDay =>
      'No hay recordatorios programados este día';

  @override
  String get calendarTasksWeek => 'Tareas de esta semana';

  @override
  String get calendarNoTasksWeek => 'No hay tareas con vencimiento esta semana';

  @override
  String get calendarRemindersWeek => 'Recordatorios de esta semana';

  @override
  String get calendarNoRemindersWeek =>
      'No hay recordatorios programados esta semana';

  @override
  String calendarTaskCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas',
      one: '$countString tarea',
    );
    return '$_temp0';
  }

  @override
  String calendarReminderCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString recordatorios',
      one: '$countString recordatorio',
    );
    return '$_temp0';
  }

  @override
  String get calendarDailyPlan => 'Plan diario';

  @override
  String get calendarAddTask => 'Añadir tarea';

  @override
  String get calendarAddReminder => 'Añadir recordatorio';

  @override
  String get calendarEmptyDay => 'Aún no hay nada planificado para este día';

  @override
  String calendarReminderSemantics(String title, String time, String status) {
    return 'Recordatorio: $title, $time, $status';
  }

  @override
  String calendarDeactivate(String title) {
    return 'Desactivar $title';
  }

  @override
  String calendarActivate(String title) {
    return 'Activar $title';
  }

  @override
  String calendarMarkPending(String title) {
    return 'Marcar $title como pendiente';
  }

  @override
  String get calendarLoadTasksError => 'No se pudieron cargar las tareas.';

  @override
  String get calendarLoadRemindersError =>
      'No se pudieron cargar los recordatorios.';

  @override
  String get calendarTryAgain => 'Inténtalo de nuevo';

  @override
  String get insightsHistorical => 'Instantáneas históricas';

  @override
  String get insightsYear => 'Año';

  @override
  String insightsPreviousPeriod(String period) {
    return '$period anterior';
  }

  @override
  String insightsNextPeriod(String period) {
    return '$period siguiente';
  }

  @override
  String insightsCurrentPeriod(String period) {
    return '$period actual';
  }

  @override
  String get insightsLoadingHistory => 'Cargando análisis históricos';

  @override
  String get insightsNoSnapshots =>
      'No hay instantáneas registradas para este periodo.';

  @override
  String get insightsPartialData => 'Datos parciales';

  @override
  String get insightsCompleteCoverage => 'Cobertura diaria completa';

  @override
  String insightsSnapshotCoverage(int expected, int available) {
    final intl.NumberFormat expectedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String expectedString = expectedNumberFormat.format(expected);
    final intl.NumberFormat availableNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String availableString = availableNumberFormat.format(available);

    String _temp0 = intl.Intl.pluralLogic(
      expected,
      locale: localeName,
      other: '$availableString de $expectedString días con instantáneas.',
      one: '$availableString de $expectedString día con instantáneas.',
    );
    return '$_temp0';
  }

  @override
  String insightsLatestState(String date) {
    return 'Último estado registrado · $date';
  }

  @override
  String get insightsCompletedTasks => 'Tareas completadas';

  @override
  String get insightsPendingTasks => 'Tareas pendientes';

  @override
  String get insightsCompletionRate => 'Tasa de finalización';

  @override
  String get insightsNotAvailable => 'No disponible';

  @override
  String get insightsProductivityScore => 'Puntuación de productividad';

  @override
  String get insightsActiveReminders => 'Recordatorios activos';

  @override
  String get insightsLatestOnly =>
      'Se muestra la última instantánea de este periodo; las métricas no se suman.';

  @override
  String get insightsTaskStateDisclaimer =>
      'Los totales incluyen tareas archivadas y describen estados guardados, no tareas completadas durante este periodo.';

  @override
  String get insightsSnapshotsError =>
      'No se pudieron cargar las instantáneas de este periodo.';

  @override
  String get insightsLoadError => 'No se pudieron cargar los análisis';

  @override
  String insightsLoadSources(String sources) {
    return 'No se pudieron cargar: $sources.';
  }

  @override
  String insightsSourcesAnd(String first, String last) {
    return '$first y $last';
  }

  @override
  String get insightsSourceTasks => 'tareas';

  @override
  String get insightsSourceNotes => 'notas';

  @override
  String get insightsSourceReminders => 'recordatorios';

  @override
  String get insightsSourceAnalytics => 'datos de análisis';

  @override
  String get insightsLoading => 'Cargando análisis...';

  @override
  String get insightsIntro =>
      'Un resumen de tu ritmo de trabajo y de tus ideas.';

  @override
  String insightsSignals(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString señales registradas',
      one: '$countString señal registrada',
    );
    return '$_temp0';
  }

  @override
  String get insightsCurrentOverview => 'Resumen actual';

  @override
  String get insightsJourneyStart =>
      'Tu camino hacia la productividad comienza aquí';

  @override
  String get insightsJourneyHint =>
      'Crea tareas y notas para acceder a análisis de progreso prémium.';

  @override
  String get insightsGenerateFirst => 'Generar primeros análisis';

  @override
  String get insightsScoreBasis =>
      'Basado en los totales guardados de tareas (incluidas las archivadas) y notas.';

  @override
  String get insightsScoreEmpty =>
      'Completa algunas tareas para desbloquear la tendencia de puntuación.';

  @override
  String get insightsCurrentTotals =>
      'Totales actuales · incluyen tareas archivadas';

  @override
  String get insightsSummary => 'Resumen de análisis';

  @override
  String get insightsCompletionArchived =>
      'Tasa de finalización (incluye tareas archivadas)';

  @override
  String get insightsNotesThisWeek => 'Notas creadas esta semana';

  @override
  String get insightsNoCompletionDates =>
      'No se registran fechas de finalización, por lo que los cambios históricos de estado no se consideran tareas completadas.';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get language => 'Idioma';

  @override
  String get spanish => 'Español';

  @override
  String get english => 'English';

  @override
  String get languageTranslationNote =>
      'La traducción de otras pantallas está pendiente.';

  @override
  String get languageSaveError =>
      'No se pudo guardar el idioma. Inténtalo de nuevo.';

  @override
  String get appearanceTitle => 'Apariencia';

  @override
  String get appearanceSubtitle =>
      'Elige un tema y un color de acento para Nuvora.';

  @override
  String get appearanceTheme => 'Tema';

  @override
  String get appearanceThemeSystem => 'Sistema';

  @override
  String get appearanceThemeLight => 'Claro';

  @override
  String get appearanceThemeDark => 'Oscuro';

  @override
  String get appearanceThemeUnavailable =>
      'La preferencia de tema no está disponible.';

  @override
  String get appearanceThemeRetry => 'Reintentar tema';

  @override
  String get appearanceThemeSaveError =>
      'No se pudo guardar la preferencia de tema.';

  @override
  String get appearanceAccent => 'Color de acento';

  @override
  String get appearanceAccentIndigo => 'Índigo';

  @override
  String get appearanceAccentBlue => 'Azul';

  @override
  String get appearanceAccentTeal => 'Verde azulado';

  @override
  String get appearanceAccentViolet => 'Violeta';

  @override
  String get appearanceAccentRose => 'Rosa';

  @override
  String get appearanceAccentUnavailable =>
      'El color de acento no está disponible.';

  @override
  String get appearanceAccentRetry => 'Reintentar color de acento';

  @override
  String get appearanceAccentSaveError =>
      'No se pudo guardar el color de acento.';

  @override
  String get appearanceThemePreference => 'Preferencia de tema';

  @override
  String get taskNew => 'Nueva tarea';

  @override
  String get taskTitleHint => 'Introduce el título de la tarea';

  @override
  String get taskDescriptionHint => 'Añade detalles de la tarea';

  @override
  String get taskRepeat => 'Repetir';

  @override
  String get taskRepeatNone => 'Sin repetición';

  @override
  String get taskRepeatDaily => 'Diariamente';

  @override
  String get taskRepeatWeekly => 'Semanalmente';

  @override
  String get taskRepeatMonthly => 'Mensualmente';

  @override
  String get taskCategory => 'Categoría';

  @override
  String get taskNoCategory => 'Sin categoría';

  @override
  String get taskCreateCategory => 'Crear categoría';

  @override
  String get taskCategoryName => 'Nombre de la categoría';

  @override
  String get taskCategoryNameRequired =>
      'El nombre de la categoría es obligatorio';

  @override
  String get taskCreateCategoryError => 'No se pudo crear la categoría';

  @override
  String get taskDueDate => 'Fecha de vencimiento';

  @override
  String get taskSelectDueDate => 'Selecciona la fecha de vencimiento';

  @override
  String get taskSelectDate => 'Seleccionar fecha';

  @override
  String get taskChangeDate => 'Cambiar';

  @override
  String get taskRemoveDueDate => 'Quitar fecha de vencimiento';

  @override
  String get taskStaleCategory =>
      'Los datos han cambiado. Selecciona la categoría de nuevo.';

  @override
  String get taskSaveError => 'No se pudo guardar la tarea';

  @override
  String get taskPriority => 'Prioridad';

  @override
  String taskPriorityValue(String priority) {
    return 'Prioridad: $priority';
  }

  @override
  String taskCreatedAt(String date) {
    return 'Creada: $date';
  }

  @override
  String taskUpdatedAt(String date) {
    return 'Actualizada: $date';
  }

  @override
  String get taskStale => 'Los datos han cambiado. Abre la tarea de nuevo.';

  @override
  String get taskUpdateError => 'No se pudo actualizar la tarea';

  @override
  String get taskUpdated => 'Tarea actualizada';

  @override
  String get taskArchived => 'Tarea archivada';

  @override
  String get taskUnarchived => 'Tarea desarchivada';

  @override
  String get taskArchiveError => 'No se pudo archivar la tarea';

  @override
  String get taskUnarchiveError => 'No se pudo desarchivar la tarea';

  @override
  String get taskEdit => 'Editar tarea';

  @override
  String get taskDetail => 'Detalle de tarea';

  @override
  String get taskArchivedStatus => 'Tarea archivada';

  @override
  String get taskNoDescription => 'Sin descripción';

  @override
  String get taskReminder => 'Recordatorio';

  @override
  String get taskArchive => 'Archivar';

  @override
  String get taskUnarchive => 'Desarchivar';

  @override
  String get taskEditAction => 'Editar';

  @override
  String get taskSaveChanges => 'Guardar cambios';

  @override
  String get taskNoneArchived => 'No hay tareas archivadas';

  @override
  String get taskStartPlanning => 'Empieza a planificar tu día';

  @override
  String get taskArchiveHint => 'Archiva tareas para verlas aquí';

  @override
  String get taskNoneYet => 'Aún no hay tareas';

  @override
  String get taskArchiveReference =>
      'Las tareas archivadas siguen disponibles para consultarlas';

  @override
  String get taskCreateFirstDescription => 'Crea tu primera tarea para empezar';

  @override
  String get taskCreateFirst => 'Crea tu primera tarea';

  @override
  String get taskNoMatch => 'No hay tareas coincidentes';

  @override
  String get taskNoMatchDetail =>
      'Ninguna tarea coincide con los filtros seleccionados';

  @override
  String get taskAdjustFilters => 'Ajusta o borra los filtros para ver tareas.';

  @override
  String taskCompletionToday(int percent) {
    final intl.NumberFormat percentNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String percentString = percentNumberFormat.format(percent);

    return '$percentString% completado hoy';
  }

  @override
  String get taskDailyScore => 'Progreso diario';

  @override
  String get taskMustDo => 'Para hacer ahora';

  @override
  String get taskNoUrgent => 'No hay tareas urgentes ahora';

  @override
  String get taskNoUpcoming => 'No hay próximas tareas';

  @override
  String get taskCompletedToday => 'Completadas hoy';

  @override
  String get taskNoneCompleted => 'Aún no hay tareas completadas';

  @override
  String get taskLoadingArchived => 'Cargando tareas archivadas...';

  @override
  String get taskLoadArchivedError => 'Error al cargar tareas archivadas';

  @override
  String get taskLoadError => 'Error al cargar tareas';

  @override
  String get taskActiveTasks => 'Tareas activas';

  @override
  String get taskDeleteTitle => '¿Eliminar tarea?';

  @override
  String get taskDeleteMessage =>
      'Esta tarea se eliminará de tu lista. Esta acción no se puede deshacer en la aplicación.';

  @override
  String get taskDeleteError => 'No se pudo eliminar la tarea';

  @override
  String get taskFilterTitle => 'Filtrar tareas';

  @override
  String get taskAllPriorities => 'Todas las prioridades';

  @override
  String get taskAllCategories => 'Todas las categorías';

  @override
  String get taskUncategorized => 'Sin categoría';

  @override
  String get taskCategoriesLoading => 'Cargando categorías...';

  @override
  String get taskCategoriesError => 'No se pudieron cargar las categorías';

  @override
  String get taskPending => 'Pendiente';

  @override
  String get taskOverviewEmpty =>
      'Aún no hay tareas. Empieza a planificar tu día.';

  @override
  String taskOverviewCounts(int active, int completed) {
    final intl.NumberFormat activeNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String activeString = activeNumberFormat.format(active);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    return '$activeString activas • $completedString completadas';
  }

  @override
  String get taskFocusPlan => 'Plan de enfoque';

  @override
  String get loadDataRetry => 'Inténtalo de nuevo.';

  @override
  String get settingsIntro =>
      'Controles sencillos para adaptar Nuvora a tu día a día.';

  @override
  String get settingsWorkspaceProfile => 'Perfil del espacio de trabajo';

  @override
  String get settingsProfileName => 'Usuario de Nuvora';

  @override
  String get settingsProfileDescription =>
      'Centrado en la claridad, la planificación y el progreso constante.';

  @override
  String get settingsAbout => 'Acerca de';

  @override
  String get settingsAboutDescription =>
      'Detalles del producto e información pública provisional.';

  @override
  String get settingsVersion => 'Versión';

  @override
  String get settingsLicense => 'Licencia';

  @override
  String get settingsPlaceholder => 'Pendiente';

  @override
  String get settingsDeveloper => 'Desarrollador';

  @override
  String get settingsFocus => 'Enfoque';

  @override
  String get settingsProDescription =>
      'Herramientas prémium para planificar con más claridad y avanzar.';

  @override
  String get settingsProInsights => 'Análisis avanzados';

  @override
  String get settingsProStatistics => 'Estadísticas ilimitadas';

  @override
  String get settingsProPlanning => 'Planificación inteligente';

  @override
  String get settingsProCloud => 'Sincronización en la nube';

  @override
  String get settingsProAssistant => 'Asistente de IA';

  @override
  String get settingsSavedPreferences => 'Preferencias guardadas';

  @override
  String get settingsSavedPreferencesDescription =>
      'Guardadas en este dispositivo. Puedes cambiar la apariencia arriba.';

  @override
  String get settingsPreferencesLoading =>
      'Cargando preferencias de este dispositivo.';

  @override
  String get settingsPreferences => 'Preferencias';

  @override
  String get settingsLoading => 'Cargando';

  @override
  String get settingsPreferencesError =>
      'No se pudieron cargar las preferencias de este dispositivo.';

  @override
  String get settingsDataManagement => 'Gestión de datos';

  @override
  String get settingsDataDescription =>
      'Exporta tareas, categorías, notas, recordatorios, preferencias y análisis en JSON. Incluye elementos archivados y eliminados de forma lógica. Se pueden restaurar copias de versión 2.';

  @override
  String get settingsExportReady =>
      'La exportación está lista. Elige dónde guardarla o compartirla.';

  @override
  String get settingsExportCanceled =>
      'Exportación cancelada. Tus datos no han cambiado.';

  @override
  String get settingsExportUnsupported =>
      'Este dispositivo no permite compartir archivos.';

  @override
  String get settingsExportError =>
      'No se pudieron exportar tus datos. Inténtalo de nuevo.';

  @override
  String get settingsExportPreparing => 'Preparando exportación...';

  @override
  String get settingsExport => 'Exportar datos';

  @override
  String get settingsRestorePreparing => 'Preparando restauración...';

  @override
  String get settingsRestore => 'Restaurar copia';

  @override
  String get settingsRestoreVersion =>
      'Solo se pueden restaurar copias de versión 2.';

  @override
  String settingsBackupInvalid(String path) {
    return 'Copia no válida o incompatible. Ubicación: $path';
  }

  @override
  String get settingsRestoreTitle => '¿Restaurar copia?';

  @override
  String get settingsRestoreWarning =>
      'Esto reemplaza tus datos actuales y no se puede deshacer.';

  @override
  String settingsBackupExported(String date) {
    return 'Exportada: $date';
  }

  @override
  String settingsBackupCount(String dataset, int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$dataset: $countString';
  }

  @override
  String get settingsDatasetTasks => 'Tareas';

  @override
  String get settingsDatasetCategories => 'Categorías';

  @override
  String get settingsDatasetNotes => 'Notas';

  @override
  String get settingsDatasetReminders => 'Recordatorios';

  @override
  String get settingsDatasetSettings => 'Ajustes';

  @override
  String get settingsDatasetAnalytics => 'Análisis';

  @override
  String get settingsRestoreDetails =>
      'La sincronización de notificaciones puede quedar pendiente. No se podrá restaurar otra copia hasta verificarla. Las copias no incluyen una suma de verificación de autenticidad.';

  @override
  String get settingsReplaceData => 'Reemplazar datos';

  @override
  String get settingsBackupReadError =>
      'No se pudo leer la copia. Comprueba que sea un archivo JSON UTF-8 válido.';

  @override
  String get settingsRestoreComplete => 'Datos restaurados correctamente.';

  @override
  String get settingsRestoreRefreshFailed =>
      'Los datos se han restaurado, pero no se pudo actualizar la aplicación. Reinicia Nuvora; la sincronización de notificaciones está pendiente.';

  @override
  String get settingsRestorePending =>
      'Datos restaurados. La sincronización de notificaciones está pendiente; no se podrá restaurar otra copia hasta verificarla.';

  @override
  String get settingsRestoreFailed =>
      'Falló la restauración. Tus datos anteriores no se han reemplazado.';

  @override
  String get settingsRestoreUncertain =>
      'El resultado de la restauración es incierto. Reinicia Nuvora antes de usar tus datos.';

  @override
  String settingsRestoreCleanupFailed(String message) {
    return '$message No se pudo limpiar la copia temporal.';
  }

  @override
  String get settingsRestoreNeedsAttention =>
      'La restauración requiere atención. Reinicia Nuvora.';

  @override
  String get settingsRestoring => 'Restaurando datos';

  @override
  String get settingsLoadError => 'No se pudieron cargar los ajustes.';

  @override
  String get settingsLoadingLabel => 'Cargando ajustes';

  @override
  String get taskPrioritySoon => 'Requiere atención pronto';

  @override
  String get taskPriorityLater => 'Se puede hacer más tarde';

  @override
  String get taskPriorityFlexible => 'Flexible';

  @override
  String get taskCompleteAction => 'Completar';

  @override
  String taskMarkIncompleteNamed(String title) {
    return 'Marcar $title como pendiente';
  }

  @override
  String taskMarkCompletedNamed(String title) {
    return 'Marcar $title como completada';
  }

  @override
  String taskArchiveNamed(String title) {
    return 'Archivar tarea $title';
  }

  @override
  String taskUnarchiveNamed(String title) {
    return 'Desarchivar tarea $title';
  }

  @override
  String taskDeleteNamed(String title) {
    return 'Eliminar tarea $title';
  }

  @override
  String get settingsNotifications => 'Notificaciones';

  @override
  String get notificationChannelDescription =>
      'Notificaciones de recordatorios y tareas de Nuvora';

  @override
  String get settingsNotificationsDescription =>
      'Controla las notificaciones de Nuvora independientemente de los permisos del dispositivo.';

  @override
  String get settingsNotificationsLoadError =>
      'No se pudieron cargar las preferencias de notificaciones.';

  @override
  String get settingsNotificationsInApp => 'Notificaciones en Nuvora';

  @override
  String get settingsNotificationsAllowed =>
      'Los recordatorios programados están permitidos.';

  @override
  String get settingsNotificationsPaused =>
      'Los recordatorios programados están pausados.';

  @override
  String get settingsPermission => 'Permiso del dispositivo';

  @override
  String get settingsPermissionChecking => 'Comprobando permiso...';

  @override
  String get settingsPermissionCheckError =>
      'No se pudo comprobar el permiso de notificaciones.';

  @override
  String get settingsPermissionGranted => 'Concedido';

  @override
  String get settingsPermissionDenied => 'Denegado';

  @override
  String get settingsPermissionBlocked => 'Bloqueado';

  @override
  String get settingsPermissionNotRequested => 'No solicitado';

  @override
  String get settingsPermissionUnknown => 'Desconocido';

  @override
  String get settingsPermissionRestricted => 'Restringido';

  @override
  String get settingsPermissionUnsupported =>
      'No disponible en este dispositivo';

  @override
  String get settingsPermissionEnable => 'Activar';

  @override
  String get settingsPermissionRequest => 'Solicitar permiso';

  @override
  String get settingsOpenDeviceSettings => 'Abrir ajustes';

  @override
  String get settingsNotificationsRestricted =>
      'Las notificaciones están restringidas por el dispositivo.';

  @override
  String get settingsPermissionPromptTitle =>
      'No te pierdas un recordatorio importante';

  @override
  String get settingsPermissionPromptBody =>
      'Permite que Nuvora envíe notificaciones para estar al tanto de tus tareas y recordatorios.';

  @override
  String get settingsNotNow => 'Ahora no';

  @override
  String get settingsEnableNotifications => 'Activar notificaciones';

  @override
  String get settingsPermissionGrantedMessage =>
      'Permiso del dispositivo concedido.';

  @override
  String get settingsPermissionDeniedMessage =>
      'No se concedió el permiso del dispositivo. Puedes volver a intentarlo más tarde.';

  @override
  String get settingsPermissionRequestError =>
      'No se pudo solicitar el permiso de notificaciones. Inténtalo de nuevo.';

  @override
  String get settingsPermissionBlockedTitle =>
      'Las notificaciones del dispositivo están bloqueadas';

  @override
  String get settingsPermissionBlockedBody =>
      'Puedes activar las notificaciones en los ajustes del dispositivo para recibir tus recordatorios.';

  @override
  String get settingsMaybeLater => 'Quizá más tarde';

  @override
  String get settingsOpenDeviceSettingsError =>
      'No se pudieron abrir los ajustes del dispositivo.';

  @override
  String get settingsNotificationSaveError =>
      'No se pudo actualizar la preferencia de notificaciones.';

  @override
  String unsupportedLanguage(String language) {
    return 'Idioma no compatible: $language';
  }

  @override
  String get homeGoodMorning => 'Buenos días';

  @override
  String get homeGoodAfternoon => 'Buenas tardes';

  @override
  String get homeGoodEvening => 'Buenas noches';

  @override
  String get homeMotto => 'Un pequeño avance, paso a paso.';

  @override
  String get homeQuickActions => 'Accesos rápidos';

  @override
  String get homeQuickActionsSubtitle => 'Haz espacio para lo que importa';

  @override
  String get homeCreateTask => 'Crear tarea';

  @override
  String get homeCreateNote => 'Crear nota';

  @override
  String get homeCreateReminder => 'Crear recordatorio';

  @override
  String get homeFocus => 'Objetivo de hoy';

  @override
  String get homeProgressTitle => 'TU PROGRESO DE HOY';

  @override
  String get homeTasksTitle => 'Tus tareas';

  @override
  String get homeTaskLoadError => 'No se pudieron cargar las tareas.';

  @override
  String get homeDashboardLoading => 'Cargando tu inicio...';

  @override
  String get homeFreshStart => 'Un nuevo comienzo';

  @override
  String homeProgress(String percent) {
    return '$percent completado';
  }

  @override
  String get homeNoTasksToday => 'No hay tareas para hoy.';

  @override
  String homeTodayCompleted(int total, int completed) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$completedString de $totalString tareas de hoy completadas',
      one: '$completedString de $totalString tarea de hoy completada',
    );
    return '$_temp0';
  }

  @override
  String homeTodayPending(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas pendientes de hoy',
      one: '$countString tarea pendiente de hoy',
    );
    return '$_temp0';
  }

  @override
  String homeTodayCompletedCompact(int total, int completed) {
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$completedString de $totalString tareas completadas',
      one: '$completedString de $totalString tarea completada',
    );
    return '$_temp0';
  }

  @override
  String homeTodayPendingCompact(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString tareas pendientes',
      one: '$countString tarea pendiente',
    );
    return '$_temp0';
  }

  @override
  String get homeProgressSemantics => 'Tareas de hoy completadas';

  @override
  String get homeYourDay => 'Tu día';

  @override
  String get homeYourDaySubtitle => 'Para hoy, pendientes y sin fecha';

  @override
  String get homeTasksLoading => 'Cargando tareas...';

  @override
  String get homeEmptyTasks => 'Tu lista está vacía';

  @override
  String get homeEmptyTasksDetail =>
      'Aquí aparecerán las tareas para hoy y las que no tienen fecha.';

  @override
  String homeMoreTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hay $countString tareas más en tu lista',
      one: 'Hay $countString tarea más en tu lista',
    );
    return '$_temp0';
  }

  @override
  String homeSeeAllTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ver todas las tareas ($countString)';
  }

  @override
  String get homeCompleted => 'Completada';

  @override
  String get homeOverdue => 'Atrasada';

  @override
  String get homeNoDueDate => 'Sin fecha';

  @override
  String get homeDueToday => 'Para hoy';

  @override
  String homeMarkIncomplete(String title) {
    return 'Marcar $title como pendiente';
  }

  @override
  String homeMarkComplete(String title) {
    return 'Completar $title';
  }

  @override
  String get homeStaleTasks =>
      'Tus datos han cambiado. Se han actualizado las tareas.';

  @override
  String get homeUpdateTaskError =>
      'No se pudo actualizar la tarea. Inténtalo de nuevo.';

  @override
  String get homeUpcomingReminders => 'Próximos recordatorios';

  @override
  String get homeUpcomingSubtitle => 'Un aviso para lo que está por llegar';

  @override
  String get homeReminderLoadError =>
      'No se pudieron cargar los recordatorios.';

  @override
  String get homeRemindersLoading => 'Cargando recordatorios...';

  @override
  String get homeRetryReminders => 'Reintentar recordatorios';

  @override
  String get homeEmptyReminders => 'No hay próximos recordatorios';

  @override
  String get homeEmptyRemindersDetail =>
      'Aquí aparecerán tus próximos recordatorios.';

  @override
  String get navigationHome => 'Inicio';

  @override
  String get navigationTasks => 'Tareas';

  @override
  String get navigationNotes => 'Notas';

  @override
  String get navigationInsights => 'Insights';

  @override
  String get navigationCalendar => 'Calendario';

  @override
  String get navigationSettings => 'Ajustes';

  @override
  String get navigationSearch => 'Buscar';

  @override
  String get navigationMore => 'Más';

  @override
  String get navigationMoreSections => 'Más secciones';

  @override
  String get navigationCloseSections => 'Cerrar secciones';

  @override
  String get retry => 'Reintentar';

  @override
  String firstWeekTitle(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Tu primera semana · Día $dayString de 7';
  }

  @override
  String get firstWeekHeading => 'Tu primera semana';

  @override
  String firstWeekDayLabel(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Día $dayString de 7';
  }

  @override
  String get firstWeekSinceSetup =>
      'Tu progreso desde que comenzaste con Nuvora';

  @override
  String get firstWeekTimelineLegend =>
      'Días transcurridos · Hoy · Próximos días';

  @override
  String firstWeekDayElapsed(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Día $dayString: transcurrido desde la configuración';
  }

  @override
  String firstWeekDayCurrent(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Día $dayString: día actual';
  }

  @override
  String firstWeekDayUpcoming(int day) {
    final intl.NumberFormat dayNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dayString = dayNumberFormat.format(day);

    return 'Día $dayString: próximo';
  }

  @override
  String firstWeekTaskCounts(int due, int pending, int completed) {
    final intl.NumberFormat dueNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String dueString = dueNumberFormat.format(due);
    final intl.NumberFormat pendingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pendingString = pendingNumberFormat.format(pending);
    final intl.NumberFormat completedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String completedString = completedNumberFormat.format(completed);

    return 'Hoy: $dueString pendientes · $pendingString pendientes en total · $completedString completadas';
  }

  @override
  String firstWeekDueTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hoy: $countString tareas pendientes',
      one: 'Hoy: $countString tarea pendiente',
    );
    return '$_temp0';
  }

  @override
  String firstWeekPendingTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total pendientes: $countString';
  }

  @override
  String firstWeekCompletedTasks(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Total completadas: $countString';
  }

  @override
  String firstWeekCompletedMetric(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tareas completadas',
      one: 'Tarea completada',
    );
    return '$_temp0';
  }

  @override
  String firstWeekPendingMetric(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tareas pendientes',
      one: 'Tarea pendiente',
    );
    return '$_temp0';
  }

  @override
  String firstWeekReminderMetric(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recordatorios activos hoy',
      one: 'Recordatorio activo hoy',
    );
    return '$_temp0';
  }

  @override
  String get firstWeekReminderMetricLabel => 'Recordatorios activos hoy';

  @override
  String firstWeekTaskPriority(String title, String priority) {
    return '$title · prioridad $priority';
  }

  @override
  String get priorityLow => 'baja';

  @override
  String get priorityMedium => 'media';

  @override
  String get priorityHigh => 'alta';

  @override
  String get priorityUrgent => 'urgente';

  @override
  String get firstWeekLoading =>
      'Cargando recordatorios y actividad registrada...';

  @override
  String get firstWeekLoadError =>
      'No se pudieron cargar los recordatorios ni la actividad registrada.';

  @override
  String firstWeekReminders(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hoy: $countString recordatorios activos',
      one: 'Hoy: $countString recordatorio activo',
    );
    return '$_temp0';
  }

  @override
  String firstWeekActivity(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Al menos $countString días creando tareas o recordatorios.',
      one: 'Al menos $countString día creando tareas o recordatorios.',
    );
    return '$_temp0';
  }

  @override
  String get firstWeekActivityUnknown =>
      'Se desconoce la actividad de los demás días.';

  @override
  String firstWeekActivitySummary(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Al menos $countString días con tareas o recordatorios creados; la actividad de los demás días es desconocida.',
      one:
          'Al menos $countString día con tareas o recordatorios creados; la actividad de los demás días es desconocida.',
    );
    return '$_temp0';
  }

  @override
  String get firstWeekDismiss => 'Descartar sugerencia';

  @override
  String get firstWeekOpenTasks => 'Abrir tareas';

  @override
  String get firstWeekOpenCalendar => 'Abrir calendario';

  @override
  String get firstWeekPlanTomorrow => 'Planificar mañana';

  @override
  String get firstWeekTasksSuggestion =>
      'Empieza añadiendo una tarea que quieras hacer.';

  @override
  String get firstWeekRemindersSuggestion =>
      'Un recordatorio puede ayudarte a no olvidar una tarea o actividad.';

  @override
  String get firstWeekPlanningSuggestion =>
      'Añade fechas o prioridades a las tareas y usa el calendario para planificar.';

  @override
  String get firstWeekInsightsSuggestion =>
      'Insights: tareas completadas e historial que crece con los datos.';

  @override
  String get firstWeekInsightsTitle => 'Tus Insights';

  @override
  String get firstWeekExploreTasks => 'Explorar tareas';

  @override
  String get firstWeekExploreReminders => 'Explorar recordatorios';

  @override
  String get firstWeekExplorePlanning => 'Explorar planificación';

  @override
  String get firstWeekExploreInsights => 'Explorar insights';

  @override
  String get firstWeekSaveError =>
      'No se pudo guardar tu elección. Inténtalo de nuevo.';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get notesAll => 'Todas las notas';

  @override
  String get notesActive => 'Notas activas';

  @override
  String get notesActiveSection => 'Notas activas';

  @override
  String get notesArchivedSection => 'Notas archivadas';

  @override
  String get notesArchived => 'Archivadas';

  @override
  String get notesArchivedTitle => 'Notas archivadas';

  @override
  String get notesLoading => 'Cargando notas...';

  @override
  String get notesLoadingArchived => 'Cargando notas archivadas...';

  @override
  String get notesError => 'Error al cargar las notas';

  @override
  String get notesErrorArchived => 'Error al cargar las notas archivadas';

  @override
  String get notesFilters => 'Filtros';

  @override
  String notesFilterCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Filtros ($countString)';
  }

  @override
  String notesResults(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString resultados',
      one: '$countString resultado',
    );
    return '$_temp0';
  }

  @override
  String notesCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString notas',
      one: '$countString nota',
    );
    return '$_temp0';
  }

  @override
  String notesArchivedCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString archivadas',
      one: '$countString archivada',
    );
    return '$_temp0';
  }

  @override
  String get clearAll => 'Borrar todo';

  @override
  String get clearFilters => 'Borrar filtros';

  @override
  String get clearSearch => 'Borrar búsqueda';

  @override
  String get notesArchivedSubtitle =>
      'Consulta y restaura tus ideas archivadas.';

  @override
  String get notesAllSubtitle => 'Explora tus ideas activas y archivadas.';

  @override
  String get notesSubtitle => 'Guarda, conecta y revisa tus ideas.';

  @override
  String get notesSearch => 'Buscar notas...';

  @override
  String get notesNew => 'Nueva nota';

  @override
  String get notesEdit => 'Editar nota';

  @override
  String get notesNoMatch => 'No hay notas coincidentes';

  @override
  String get notesNoMatchDetail =>
      'Ninguna nota coincide con los filtros seleccionados';

  @override
  String get notesAdjustFilters => 'Ajusta o borra los filtros para ver notas.';

  @override
  String get notesNoArchived => 'No hay notas archivadas';

  @override
  String get notesNoArchivedYet => 'Todavía no hay notas archivadas';

  @override
  String get notesArchivedReference =>
      'Las notas archivadas siguen disponibles para consultarlas';

  @override
  String get notesNotFound => 'No se encontraron notas';

  @override
  String get notesAdjustSearch => 'Prueba a ajustar la búsqueda';

  @override
  String get notesFirstIdea => 'Guarda tu primera idea';

  @override
  String get notesNoneYet => 'Todavía no hay notas';

  @override
  String get notesCreateFirst => 'Crea tu primera nota';

  @override
  String get notesPinnedArchived => 'Notas archivadas fijadas';

  @override
  String get notesOtherArchived => 'Otras notas archivadas';

  @override
  String get notesSummary => 'Resumen de conocimiento';

  @override
  String get notesYouHave => 'Tus notas';

  @override
  String get notesPinnedIdeas => 'Ideas fijadas';

  @override
  String get notesCreatedRecently => 'Creadas recientemente';

  @override
  String get notesPinned => 'Notas fijadas';

  @override
  String get notesRecent => 'Notas recientes';

  @override
  String get notesReview => 'Revisión sugerida';

  @override
  String notesReviewCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Revisa $countString notas recientes para mantener tus ideas frescas.',
      one: 'Revisa $countString nota reciente para mantener tus ideas frescas.',
    );
    return '$_temp0';
  }

  @override
  String get notesDeleteTitle => '¿Eliminar nota?';

  @override
  String get notesDeleteMessage =>
      'Esta nota se eliminará de tus notas. Esta acción no se puede deshacer en la aplicación.';

  @override
  String get notesDeleteError => 'No se pudo eliminar la nota';

  @override
  String get notesUnpinError => 'No se pudo desfijar la nota';

  @override
  String get notesPinError => 'No se pudo fijar la nota';

  @override
  String get notesArchiveSuccess => 'Nota archivada';

  @override
  String get notesUnarchiveSuccess => 'Nota desarchivada';

  @override
  String get notesArchiveError => 'No se pudo archivar la nota';

  @override
  String get notesUnarchiveError => 'No se pudo desarchivar la nota';

  @override
  String get notesStale => 'Los datos han cambiado. Abre la nota de nuevo.';

  @override
  String get notesUpdateError => 'No se pudo actualizar la nota';

  @override
  String get notesSaveError => 'No se pudo guardar la nota';

  @override
  String get notesUnarchive => 'Desarchivar nota';

  @override
  String get notesArchive => 'Archivar nota';

  @override
  String get notesUnpin => 'Desfijar nota';

  @override
  String get notesPin => 'Fijar nota';

  @override
  String get notesTitleField => 'Título';

  @override
  String get notesTitleHint => 'Introduce el título de la nota';

  @override
  String get notesTitleRequired => 'El título es obligatorio';

  @override
  String get notesContentField => 'Contenido';

  @override
  String get notesContentHint => 'Escribe tu nota...';

  @override
  String get notesContentRequired => 'El contenido es obligatorio';

  @override
  String get notesUpdate => 'Actualizar nota';

  @override
  String get notesCreate => 'Crear nota';

  @override
  String get notesFilterTitle => 'Filtrar notas';

  @override
  String get notesCloseFilters => 'Cerrar filtros';

  @override
  String get notesFilterPinned => 'Fijadas';

  @override
  String get notesFilterUpdated => 'Actualizadas';

  @override
  String get showResults => 'Mostrar resultados';

  @override
  String get chooseDateRange => 'Elegir intervalo de fechas';

  @override
  String get notesAllLower => 'Todas las notas';

  @override
  String get notesPinnedFilter => 'Fijadas';

  @override
  String get notesUnpinnedFilter => 'Sin fijar';

  @override
  String get notesActiveFilter => 'Activas';

  @override
  String get notesAnyDate => 'Cualquier fecha';

  @override
  String get notesToday => 'Hoy';

  @override
  String get notesYesterday => 'Ayer';

  @override
  String get notesLast7Days => 'Últimos 7 días';

  @override
  String get notesLast30Days => 'Últimos 30 días';

  @override
  String get notesThisMonth => 'Este mes';

  @override
  String get notesCustomRange => 'Intervalo personalizado';

  @override
  String notesDaysAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $countString días',
      one: 'Hace $countString día',
    );
    return '$_temp0';
  }

  @override
  String notesWeeksAgo(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hace $countString semanas',
      one: 'Hace $countString semana',
    );
    return '$_temp0';
  }

  @override
  String notesAddReminderFor(String title) {
    return 'Añadir recordatorio para $title';
  }

  @override
  String notesPinNamed(String title) {
    return 'Fijar nota $title';
  }

  @override
  String notesUnpinNamed(String title) {
    return 'Desfijar nota $title';
  }

  @override
  String notesArchiveNamed(String title) {
    return 'Archivar nota $title';
  }

  @override
  String notesUnarchiveNamed(String title) {
    return 'Desarchivar nota $title';
  }

  @override
  String notesDeleteNamed(String title) {
    return 'Eliminar nota $title';
  }

  @override
  String notesDeletePinnedNamed(String title) {
    return 'Eliminar nota fijada $title';
  }

  @override
  String get remindersTitle => 'Recordatorios';

  @override
  String get remindersSubtitle => 'Programa y gestiona tus avisos.';

  @override
  String get remindersEmpty => 'Todavía no hay recordatorios';

  @override
  String get remindersNoneScheduled => 'No hay recordatorios programados';

  @override
  String get remindersEmptyDescription =>
      'Los recordatorios te avisarán cuando tus tareas o notas necesiten atención.';

  @override
  String get remindersNoMatch => 'No hay recordatorios coincidentes';

  @override
  String get remindersNoMatchDetail =>
      'Ningún recordatorio coincide con los filtros seleccionados';

  @override
  String get remindersAdjustFilters =>
      'Ajusta o borra los filtros para ver recordatorios.';

  @override
  String get remindersUpcoming => 'Próximos';

  @override
  String get remindersInactive => 'Inactivos';

  @override
  String get remindersCreate => 'Crear';

  @override
  String remindersTotal(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString en total';
  }

  @override
  String get remindersUpdateError => 'No se pudo actualizar el recordatorio';

  @override
  String get remindersDeleteError => 'No se pudo eliminar el recordatorio';

  @override
  String get remindersNoRelated => 'No hay elemento relacionado';

  @override
  String get remindersRelatedNotFound =>
      'No se encontró el elemento relacionado';

  @override
  String get remindersDeleteTitle => '¿Eliminar recordatorio?';

  @override
  String get remindersDeleteMessage =>
      'Este recordatorio se eliminará de tus recordatorios. Esta acción no se puede deshacer en la aplicación.';

  @override
  String get remindersError => 'Error al cargar los recordatorios';

  @override
  String get remindersFilterTitle => 'Filtrar recordatorios';

  @override
  String get remindersStatus => 'Estado';

  @override
  String get remindersDate => 'Fecha';

  @override
  String get remindersTime => 'Hora';

  @override
  String get remindersType => 'Tipo';

  @override
  String get remindersAllTypes => 'Todos los tipos';

  @override
  String get remindersAll => 'Todos';

  @override
  String get remindersActive => 'Activo';

  @override
  String get remindersInactiveFilter => 'Inactivo';

  @override
  String get remindersTomorrow => 'Mañana';

  @override
  String get remindersThisWeek => 'Esta semana';

  @override
  String get remindersNext7Days => 'Próximos 7 días';

  @override
  String get remindersPastDue => 'Pasados';

  @override
  String get remindersTask => 'Tarea';

  @override
  String get remindersNote => 'Nota';

  @override
  String get remindersTaskBadge => 'TAREA';

  @override
  String get remindersNoteBadge => 'NOTA';

  @override
  String get remindersSelectDate => 'Selecciona la fecha del recordatorio';

  @override
  String get remindersSelectTime => 'Selecciona la hora del recordatorio';

  @override
  String get remindersStale =>
      'Los datos han cambiado. Abre el recordatorio de nuevo.';

  @override
  String get remindersSaveError => 'No se pudo guardar el recordatorio';

  @override
  String get remindersDeleteDialogTitle => 'Eliminar recordatorio';

  @override
  String get remindersDeleteQuestion =>
      '¿Seguro que quieres eliminar este recordatorio?';

  @override
  String get remindersEdit => 'Editar recordatorio';

  @override
  String get remindersCreateTitle => 'Crear recordatorio';

  @override
  String get remindersDeleteTooltip => 'Eliminar recordatorio';

  @override
  String get remindersTitleHint => 'Introduce el título del recordatorio';

  @override
  String get remindersDescription => 'Descripción';

  @override
  String get remindersDescriptionHint =>
      'Introduce los detalles del recordatorio (opcional)';

  @override
  String get remindersSaving => 'Guardando...';

  @override
  String get remindersUpdate => 'Actualizar recordatorio';

  @override
  String remindersTodayTime(String time) {
    return 'Hoy · $time';
  }

  @override
  String remindersTomorrowTime(String time) {
    return 'Mañana · $time';
  }

  @override
  String remindersYesterdayTime(String time) {
    return 'Ayer · $time';
  }

  @override
  String remindersDateTime(String date, String time) {
    return '$date · $time';
  }

  @override
  String remindersDeactivateNamed(String title) {
    return 'Desactivar recordatorio $title';
  }

  @override
  String remindersActivateNamed(String title) {
    return 'Activar recordatorio $title';
  }

  @override
  String remindersDeleteNamed(String title) {
    return 'Eliminar recordatorio $title';
  }

  @override
  String get remindersOpenRelated => 'Abrir elemento relacionado';

  @override
  String get remindersRelated => 'Relacionado';
}
