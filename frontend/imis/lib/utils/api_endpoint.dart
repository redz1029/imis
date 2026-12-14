import 'package:flutter/foundation.dart';

/// This class shall contain the collection of endpoints.
/// Do not ever set the URL's in each page as you would end up doing it multiple times.
class ApiEndpoint {
  static String baseUrl = '';

  late String login;
  late String register;
  late String changepassword;
  late String keyresult;
  late String auditor;
  late String pgsperiod;
  late String deliverables;
  late String performancegovernancesystem;
  late String officewithInactive;
  late String team;
  late String auditorteam;
  late String userRole;
  late String roles;
  late String users;
  late String useroffice;
  late String updateUserRole;
  late String getUser;
  late String updateUser;
  late String auditSchedule;
  late String signatoryTemplate;
  late String generatePdf;
  late String refresh;
  late String filterBy;
  late String pgsScoreMonitoring;
  late String pgsDeliverableScoreHistory;
  late String pgsDeliverableScoreHistoryGrouped;
  late String officetype;
  late String pgsSubmit;
  late String fetchPGSUserId;
  late String performancegovernancesystemFilter;
  late String disapprovePgs;
  late String pgsDeliverableHistory;
  late String pgsSaveAsDraft;
  late String auditorOffice;
  late String officePgsAuditor;
  late String rolesPermissions;
  late String summaryNarrative;
  late String pgsSummaryNarrativeListReport;
  late String pgsDeliverableAccomplishment;
  late String downloadFile;
  late String announcement;
  late String announcementActive;
  late String summaryNarrativeAuditorHead;
  late String deletePgs;
  late String breakThroughScoring;
  late String swotAnalysis;
  late String kraRoadMapPeriod;
  late String kraRoadMap;
  late String kraRoadMapRoleId;
  late String kraRoadMapReport;
  late String kraRoadmapRole;
  late String standardVersion;
  late String scorecardMonitoringFilter;
  late String kraroadmapAccomplishment;
  late String kraroadmapkpiAccomplishment;
  late String kraRoadmapCoreAndSupport;
  late String usersFilter;
  late String allOffices;
  late String officeServices;
  late String accomplishmemnt;
  late String operationReviewProtocol;
  late String pgsAuditorOperationReview;
  late String pgsidlist;
  late String pgs;
  late String reportProtocol;
  late String pgsAccomplishment;
  late String pgsRoadMapPeriodId;
  late String strategyReview;
  late String strategyReviewPeriod;
  late String performanceValidationToolPeriod;
  late String performanceValidationTool;
  late String pendingAudits;
  late String performanceValidationToolSignatoryTemplate;
  late String dashboardTotalAudited;
  late String dashboardTotalOffices;
  late String dashboardTotalDeliverables;
  late String dashboardAuditStatus;
  late String performanceValidationPdfReport;
  late String serviceOfficePeriodReport;
  late String calendarActivity;
  late String roadmapidlist;
  late String pgsSignatory;
  late String impactStrategicGoalScoreCardPeriod;
  late String impactStrategicGoalScoreCard;
  late String kraRoadmapKPISequence;
  late String sWOTAnalysisStrengthWeakness;
  late String sWOTAnalysisOpportunitiesThreats;
  late String evaluatorOffices;
  late String oprReport;
  late String sWOTAnalysisServiceHead;
  late String serviceHeadOffices;
  late String strategicChangeAgenda;
  late String auditProgramme;
  late String isoStandard;
  late String auditChecklist;
  late String auditee;
  late String auditPlanEntry;
  late String auditReport;
  late String iqaSignatory;
  late String ncar;
  late String ncarMonitoring;
  late String iqaNotifications;
  late String isatPeriod;
  late String isat;
  late String iSATSignatoryTemplate;
  late String filterAccomplishmentReport;
  late String deliverable;
  late String policyAndProcedure;
  late String papSignatoryTemplate;
  late String policyAndProcedureHistoryLog;
  late String policyAndProcedureDCRRF;
  late String policyAndProcedureSectionNumbering;
  late String policyAndProcedureOfficeDocumentDistribution;
  late String policyAndProcedureOverAllDocumentDistribution;

  ApiEndpoint() {
    login = '$baseUrl/login';
    register = '$baseUrl/register';
    changepassword = '$baseUrl/changePassword';
    keyresult = '$baseUrl/KeyResultArea';
    auditor = '$baseUrl/auditors';
    pgsperiod = '$baseUrl/PgsPeriod';
    deliverables = '$baseUrl/deliverables';
    deliverable = '$baseUrl/deliverable';
    performancegovernancesystem = '$baseUrl/pgs';
    officewithInactive = '$baseUrl/Office';
    team = '$baseUrl/Team';
    auditorteam = '$baseUrl/auditorTeam';
    userRole = '$baseUrl/userRoles';
    roles = '$baseUrl/roles';
    users = '$baseUrl/users';
    useroffice = '$baseUrl/userOffice';
    updateUserRole = '$baseUrl/updateUserRole';
    getUser = '$baseUrl/getUser';
    updateUser = '$baseUrl/updateUser';
    auditSchedule = '$baseUrl/auditSchedule';
    signatoryTemplate = '$baseUrl/pgsSignatoryTemplate';
    pgsSaveAsDraft = "$baseUrl/pgs/draft";
    generatePdf = '$baseUrl/pgs/list-report/pdf';
    refresh = '$baseUrl/refresh';
    filterBy = '$baseUrl/deliverables/filter';
    pgsScoreMonitoring = '$baseUrl/deliverables/filter/update';
    pgsDeliverableScoreHistory = '$baseUrl/pgsDeliverableScoreHistory';
    pgsDeliverableScoreHistoryGrouped =
        '$baseUrl/pgsDeliverableScoreHistory/grouped';
    officetype = '$baseUrl/officetype';
    pgsSubmit = '$baseUrl/pgs/submit';
    fetchPGSUserId = '$baseUrl/pgs/submit/userId';
    performancegovernancesystemFilter = '$baseUrl/pgs/filter';
    disapprovePgs = '$baseUrl/pgs/disapprove';
    pgsDeliverableHistory = '$baseUrl/pgsDeliverableHistory';
    auditorOffice = '$baseUrl/auditorsOffices';
    officePgsAuditor = '$baseUrl/office/pgs-auditor';
    rolesPermissions = '$baseUrl/roles/permissions';
    summaryNarrative = '$baseUrl/pgsSummaryNarrative';
    pgsSummaryNarrativeListReport =
        '$baseUrl/pgsSummaryNarrative/list-report/pdf';
    pgsDeliverableAccomplishment = '$baseUrl/pgsDeliverableAccomplishment';
    downloadFile = '$baseUrl/download';
    announcement = '$baseUrl/announcement';
    announcementActive = '$baseUrl/announcement/Active';
    summaryNarrativeAuditorHead = '$baseUrl/pgsSummaryNarrativeAuditorHead';
    deletePgs = '$baseUrl/pgs/deliverable';
    breakThroughScoring = '$baseUrl/BreakThroughScoring';
    swotAnalysis = '$baseUrl/swotAnalysis';
    kraRoadMapPeriod = '$baseUrl/kraRoadMapPeriod';
    kraRoadMap = '$baseUrl/kraRoadMap';
    kraRoadMapRoleId = '$baseUrl/KRARoadmapRole/roleid';
    kraRoadMapReport = '$baseUrl/kraRoadMap/list-report/pdf';
    kraRoadmapRole = '$baseUrl/kraRoadmapRole/roleid';
    standardVersion = '$baseUrl/standardVersions';
    scorecardMonitoringFilter = '$baseUrl/kraRoadMap/filter';
    kraroadmapAccomplishment = '$baseUrl/kraRoadmapAccomplishment';
    kraroadmapkpiAccomplishment = '$baseUrl/kraRoadmapKpiAccomplishment';
    kraRoadmapCoreAndSupport = '$baseUrl/KraRoadmapCoreAndSupport';
    usersFilter = '$baseUrl/users/filter';
    allOffices = '$baseUrl/office/alloffices';
    officeServices = '$baseUrl/office/pgs/services';
    accomplishmemnt = '$baseUrl/accomplishments';
    operationReviewProtocol = '$baseUrl/operationReviewProtocol';
    pgsAuditorOperationReview = '$baseUrl/pgsAuditor/operationReview';
    pgsidlist = '$baseUrl/pgsidlist';
    pgs = '$baseUrl/pgs';
    reportProtocol = '$baseUrl/report/pdf';
    pgsAccomplishment = '$baseUrl/pgs/accomplishments';
    pgsRoadMapPeriodId = '$baseUrl/KRARoadmapRole/strategyreview/roleid';
    strategyReview = '$baseUrl/strategyReview';
    strategyReviewPeriod = '$baseUrl/strategyReviewPeriod';
    performanceValidationToolPeriod =
        '$baseUrl/performanceValidationToolPeriod';
    performanceValidationTool = '$baseUrl/performanceValidationTool';
    pendingAudits = '$baseUrl/auditor/pending-audits';
    performanceValidationToolSignatoryTemplate =
        '$baseUrl/performanceValidationToolSignatoryTemplate';
    dashboardTotalDeliverables = '$baseUrl/dashboard/total-deliverables-count';
    dashboardTotalOffices = '$baseUrl/dashboard/total-offices-count';
    dashboardTotalAudited = '$baseUrl/dashboard/total-audited-count';
    dashboardAuditStatus = '$baseUrl/dashboard/audit-status-count';
    performanceValidationPdfReport =
        '$baseUrl/performanceValidationTool/pdf-report';
    serviceOfficePeriodReport = '$baseUrl/pgs/service-office-period-report';
    calendarActivity = '$baseUrl/calendarActivity';
    roadmapidlist = '$baseUrl/roadmapidlist';
    pgsSignatory = '$baseUrl/pgs/pgssignatory';
    impactStrategicGoalScoreCardPeriod =
        '$baseUrl/impactStrategicGoalScoreCardPeriod';
    impactStrategicGoalScoreCard = '$baseUrl/ImpactStrategicGoalScoreCard';
    kraRoadmapKPISequence = '$baseUrl/KraRoadmapKPISequence';
    sWOTAnalysisStrengthWeakness = '$baseUrl/SWOTAnalysisStrengthWeakness';
    sWOTAnalysisOpportunitiesThreats =
        '$baseUrl/SWOTAnalysisOpportunitiesThreats';
    evaluatorOffices = '$baseUrl/evaluatorOffices';
    oprReport = '$baseUrl/report-opr-list';
    sWOTAnalysisServiceHead = '$baseUrl/sWOTAnalysisServiceHead';
    serviceHeadOffices = '$baseUrl/serviceHeadOffices';
    strategicChangeAgenda = '$baseUrl/strategicChangeAgenda';
    auditProgramme = '$baseUrl/auditProgramme';
    isoStandard = '$baseUrl/isoStandard';
    auditChecklist = '$baseUrl/auditchecklist';
    auditee = '$baseUrl/auditee';
    auditPlanEntry = '$baseUrl/auditPlanEntry';
    auditReport = '$baseUrl/auditreport';
    iqaSignatory = '$baseUrl/IQASignatory';
    ncar = '$baseUrl/ncar';
    ncarMonitoring = '$baseUrl/api/NcarMonitoring';
    iqaNotifications = '$baseUrl/iqaNotifications';
    isatPeriod = '$baseUrl/ISATPeriod';
    isat = '$baseUrl/ISAT';
    iSATSignatoryTemplate = '$baseUrl/iSATSignatoryTemplate';
    filterAccomplishmentReport = '$baseUrl/filter-accomplishment-report';
    policyAndProcedure = '$baseUrl/PolicyAndProcedure';
    papSignatoryTemplate = '$baseUrl/papSignatoryTemplate';
    policyAndProcedureHistoryLog = '$baseUrl/PolicyAndProcedureHistoryLog';
    policyAndProcedureDCRRF = '$baseUrl/PolicyAndProcedureDCRRF';
    policyAndProcedureSectionNumbering =
        '$baseUrl/policyAndProcedureSectionNumbering';
    policyAndProcedureOfficeDocumentDistribution =
        '$baseUrl/PolicyAndProcedureOfficeDocumentDistribution';
    policyAndProcedureOverAllDocumentDistribution =
        '$baseUrl/PolicyAndProcedureOverAllDocumentDistribution';
  }
  static Future<void> setBaseUrl() async {
    if (kDebugMode) {
      baseUrl = 'https://localhost:7273';
    } else if (kReleaseMode) {
      baseUrl = 'https://api.cpems.crmc.ph';
      // baseUrl = 'http://192.168.0.74';
    } else {
      throw Exception("Test base Url is not specified!");
    }
  }
}
