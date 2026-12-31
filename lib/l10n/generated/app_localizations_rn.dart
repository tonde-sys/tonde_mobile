// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Rundi (`rn`).
class AppLocalizationsRn extends AppLocalizations {
  AppLocalizationsRn([String locale = 'rn']) : super(locale);

  @override
  String get appTitle => 'TONDE';

  @override
  String get foundationTitle => 'Ishingiro ry\'ubuhanga';

  @override
  String get foundationStatus => 'Icyiciro ca 1 — Ishingiro';

  @override
  String get foundationDescription =>
      'Iyi porogaramu iracyubakwa. Nta makuru y\'amabanki canke y\'ubuzima arahujwe na yo.';

  @override
  String get notFoundTitle => 'Urupapuro ntirubonetse';

  @override
  String get notFoundDescription => 'Urupapuro mwasavye ntirubaho.';

  @override
  String get backToHome => 'Subira ahabanza';

  @override
  String get organizationsSearchHint => 'Rondera ishirahamwe';

  @override
  String get organizationsEmpty => 'Nta shirahamwe riboneka.';

  @override
  String get organizationsNoResults =>
      'Nta shirahamwe rihuye n\'ivyo warondera.';

  @override
  String get loadError =>
      'Ntibishoboka kuronka amakuru. Raba urusamaro hanyuma ugerageze ubundi.';

  @override
  String get retry => 'Subira ugerageze';

  @override
  String get organizationTypeBank => 'Ibanki';

  @override
  String get organizationTypeHealth => 'Ubuzima';

  @override
  String get agenciesTitle => 'Amashami';

  @override
  String get agenciesEmpty => 'Nta shami riboneka kuri ubu.';

  @override
  String get agencyOpen => 'Ryafunguye';

  @override
  String agencyOpenUntil(String time) {
    return 'Ryafunguye kugeza $time';
  }

  @override
  String get agencyClosed => 'Ryafunze';

  @override
  String agencyClosedUntil(String time) {
    return 'Ryafunze · rifungura $time';
  }

  @override
  String queueCountSemantics(Object count) {
    return '$count bantu bari muri umurongo';
  }

  @override
  String queueAhead(Object count) {
    return '$count bantu imbere yawe';
  }

  @override
  String get takeTicket => 'Fata itike';

  @override
  String get ticketNumberLabel => 'Nomero y\'itike ryawe';

  @override
  String ticketPositionLabel(Object position) {
    return 'Umwanya muri umurongo: $position';
  }

  @override
  String get ticketActiveTitle => 'Itike iriho';

  @override
  String ticketSuccessNote(Object agency) {
    return 'Ja ku biro vya $agency.';
  }

  @override
  String get ticketConflictTitle => 'Ufise itike iriho';

  @override
  String ticketConflictBody(Object agency, Object number) {
    return 'Ni itike imwe gusa ikora icyarimwe. Itike yawe: $number — $agency.';
  }

  @override
  String get viewMyTicket => 'Raba itike yanje';

  @override
  String get backToAgencies => 'Subira ku mashami';

  @override
  String get loginTitle => 'Kwinjira';

  @override
  String get loginSubtitle => 'Injira kugira utunganye imirongo yawe.';

  @override
  String get emailLabel => 'Aderesi imeyili';

  @override
  String get passwordLabel => 'Ijambo ry\'ibanga';

  @override
  String get loginButton => 'Injira';

  @override
  String get noAccount => 'Nta konti ufise?';

  @override
  String get registerLink => 'Fungura konti';

  @override
  String get registerTitle => 'Kwiyandikisha';

  @override
  String get registerSubtitle => 'Fungura konti yawe ya TONDE.';

  @override
  String get nameLabel => 'Amazina yose';

  @override
  String get registerButton => 'Iyandikishe';

  @override
  String get haveAccount => 'Ufise konti?';

  @override
  String get loginLink => 'Injira';

  @override
  String get invalidCredentials =>
      'Aderesi imeyili canke ijambo ry\'ibanga ntivyo.';

  @override
  String get emailTaken => 'Iyi aderesi imeyili isanzwe ikoreshwa.';

  @override
  String get fieldRequired => 'Iki kibanza kirakenewe.';

  @override
  String get tagline => 'Igihe cawe ni ngirakamaro';

  @override
  String get heroTitle => 'Fata itike, kurikira umwanya wawe';

  @override
  String get heroBody =>
      'Fata itike, kurikira umwanya wawe uko bitasiba hanyuma uzigame umwanya.';

  @override
  String get heroCta => 'Fata itike';

  @override
  String get homeQuickReturnTitle => 'Nk\'ubushize';

  @override
  String get peopleAhead => 'bantu imbere yawe';

  @override
  String estimatedTime(int minutes) {
    return 'Igihe giteganyijwe: iminota $minutes';
  }

  @override
  String get seePosition => 'Raba umwanya wanje';

  @override
  String get heroTitleActive => 'Uri mu murongo';

  @override
  String get heroBodyActive =>
      'Umwanya wawe urahinduka uko igihe kigenda. Guma hafi y\'idirishya.';

  @override
  String get resumeTicket => 'Ongera ufate itike yawe';

  @override
  String get resumeSuccess => 'Itike yawe yasubiye mu murongo.';

  @override
  String get resumeWindowExpired =>
      'Igihe co gusubiza gishize. Fata itike nshasha.';

  @override
  String get resumeMaxMissed =>
      'Wabuze inshuro nyinshi: ntushobora gusubiza. Fata itike nshasha.';

  @override
  String get resumeFailed =>
      'Gusubiza ntibishobotse. Gerageza kandi ako kanya.';

  @override
  String ticketAbsentNote(String time) {
    return 'Ntiwabonetse. Ongera ufate itike yawe imbere ya $time.';
  }

  @override
  String get ticketClosedServedTitle => 'Itike yawe yarangiye';

  @override
  String ticketClosedServedBody(String number) {
    return 'Idirishya ryarangiye itike $number. Ushobora gufata irindi igihe cose ushakiye.';
  }

  @override
  String get ticketClosedExpiredTitle => 'Itike yawe yashize';

  @override
  String ticketClosedExpiredBody(String number) {
    return 'Itike $number ntikiri mu murongo. Fata itike nshasha kugira uhamagarwe.';
  }

  @override
  String get myOrganizations => 'Amashirahamwe yanje';

  @override
  String get viewAll => 'Raba vyose';

  @override
  String get needHelp => 'Ukeneye ubufasha?';

  @override
  String get helpBody => 'Itsinda ryacu ririko kugufasha.';

  @override
  String get contact => 'Tuvugane';

  @override
  String get noActiveTicket => 'Nta tike rikora';

  @override
  String get noActiveTicketBody =>
      'Fata itike mu shami kugira ukurikirane umwanya wawe uko bitasiba.';

  @override
  String get comingSoon => 'Kirashika bidatevye';

  @override
  String get logout => 'Sohoka';

  @override
  String get profileTitle => 'Umusomyi wanje';

  @override
  String get aboutTitle => 'Ibiraba';

  @override
  String get tabHome => 'Intango';

  @override
  String get tabTickets => 'Amatike';

  @override
  String get tabNotifications => 'Amatangazo';

  @override
  String get tabAssistance => 'Ubufasha';

  @override
  String get tabMore => 'Ibindi';

  @override
  String get tabRendezvous => 'Ibikubiyemo';

  @override
  String get rdvRefresh => 'Kongera';

  @override
  String get rdvRetry => 'Vizwa';

  @override
  String get rdvCancel => 'Gukuraho gahunda';

  @override
  String get rdvSlotLabel => 'Igihe';

  @override
  String get rdvEmptyTitle => 'Nta gahunda';

  @override
  String get rdvEmptyBody => 'Ibikubiyemo byawe bizagarara hano.';

  @override
  String get rdvStatusPending => 'Kuategerezwa';

  @override
  String get rdvStatusConfirmed => 'Kemewe';

  @override
  String get rdvStatusCompleted => 'Vuzwe';

  @override
  String get rdvStatusCancelled => 'Kukurahwo';

  @override
  String get rdvStatusAbsent => 'Nta hawe';

  @override
  String get notifWelcome => 'Kaze kuri TONDE';

  @override
  String get notifWelcomeBody => 'Konti yawe y\'ikwerekana iriteguye.';

  @override
  String get notifQueue => 'Umurongo wawe uratera imbere';

  @override
  String get notifQueueBody => 'Urimo utera imbere mu murongo.';

  @override
  String get notifAgency => 'Ishami rishasha riraboneka';

  @override
  String get notifAgencyBody => 'Amashami mashasha amaze kongerwa.';

  @override
  String get profileEmail => 'Aderesi ya email';

  @override
  String get profilePhone => 'Telefoni';

  @override
  String get profileRole => 'Umwanya';

  @override
  String get profileOrganization => 'Ishirahamwe';

  @override
  String get profileMemberSince => 'Umunyamuryango guhera';

  @override
  String get profileAccountInfo => 'Amakuru y\'ikonti';

  @override
  String get profileNotAvailable => 'Ntibavugise';

  @override
  String get editProfile => 'Hindura umusomyi';

  @override
  String get editProfileTitle => 'Hindura amakuru yanjye';

  @override
  String get save => 'Bika';

  @override
  String get cancel => 'Hagarika';

  @override
  String get profileUpdated => 'Umusomyi wahindurwe';

  @override
  String get profileUpdateFailed => 'Ntibishoboka guhindura umusomyi.';

  @override
  String get invalidEmail => 'Aderesi ya email ntibikwiye.';

  @override
  String get invalidPhone => 'Nomero ya telefone ntibikwiye.';

  @override
  String get trackingTitle => 'Gukurikirana mu gihe nyacyo';

  @override
  String get trackingStatusWaiting => 'Utegereje';

  @override
  String get trackingStatusCalled => 'Yahamagawe';

  @override
  String get trackingStatusInService => 'Biriko birakorwa';

  @override
  String get trackingStatusAbsent => 'Ntaboneka';

  @override
  String get trackingCalledNow => 'Kuri ibiro ubu';

  @override
  String get trackingYourTicket => 'Itike yawe';

  @override
  String get trackingPosition => 'Umwanya wawe';

  @override
  String trackingYouAre(int position) {
    return 'Uri inomero $position mu murongo';
  }

  @override
  String get trackingQrHint => 'Erekana iyi kode ku biro';

  @override
  String get trackingLive => 'Mu gihe nyacyo';

  @override
  String get trackingPolling => 'Uburyo bw\'inyuma';

  @override
  String trackingUpdatedAt(String time) {
    return 'Yavuguruwe $time';
  }

  @override
  String get trackingCalledBanner => 'Ni igihe cawe';

  @override
  String get trackingCalledBannerBody => 'Erekana kode yawe ya QR ku biro.';

  @override
  String get trackingWaitTime => 'Igihe giteganyijwe';

  @override
  String trackingMinutesValue(int minutes) {
    return 'iminota $minutes';
  }

  @override
  String get trackingEtaUnavailable => 'Igihe kirategurwa';

  @override
  String get trackingEtaSoon => 'Umwanya wawe uri hafi';

  @override
  String trackingCounterPaused(Object counter) {
    return '$counter iri mu kuruhuka.';
  }

  @override
  String trackingCounterPausedUntil(Object counter, Object time) {
    return '$counter iri mu kuruhuka kugeza saa $time.';
  }

  @override
  String get trackingInQueue => 'mu murongo';

  @override
  String get offlineMode => 'Nta murandasi';

  @override
  String get offlineLocalData => 'Amakuru abitswe mu telefone';

  @override
  String get offlinePendingSync => 'Itegereje guhuza';

  @override
  String offlinePendingActions(int count) {
    return 'Ibikorwa $count bitegereje';
  }

  @override
  String get ticketPendingSync => 'Ntibihujwe';

  @override
  String get trackingPendingTitle => 'Ugukurikirana kurategereje';

  @override
  String get trackingPendingBody =>
      'Itike yawe yabitswe kuri telefone. Ugukurikirana mu gihe nyacyo kuzotangira umurandasi umaze kugaruka.';

  @override
  String get ticketPendingTitle => 'Itike yabitswe nta murandasi';

  @override
  String get ticketPendingNote =>
      'Izohamwa no guhuzwa umurandasi umaze kugaruka.';

  @override
  String get moreSettings => 'Igenamiterere';

  @override
  String get moreLanguage => 'Ururimi';

  @override
  String get moreAppearance => 'Isura';

  @override
  String get languageSystem => 'Sisitemu';

  @override
  String get themeSystem => 'Sisitemu';

  @override
  String get themeLight => 'Umucyo';

  @override
  String get themeDark => 'Umwijima';

  @override
  String appVersion(String version) {
    return 'Verisiyo $version';
  }

  @override
  String get aboutBody =>
      'Porogarama y\'abaturage yo gucunga umurongo w\'abategereje mu mabanki n\'ibitaro mu Burundi.';

  @override
  String get ticketDetailsTitle => 'Ibisobanuro vy\'itike';

  @override
  String get passYourNumber => 'Inomero y\'itike yawe';

  @override
  String get passDesk => 'Idirishya';

  @override
  String get passDeskPending => 'Birindiriwe';

  @override
  String get passPendingQr => 'Kode QR izoboneka itike imaze kwemezwa.';

  @override
  String get passOpenDetails => 'Raba ibisobanuro vy\'itike';

  @override
  String ticketSemantics(String number, int position) {
    return 'Itike $number, umwanya $position mu murongo';
  }

  @override
  String get detailsQueue => 'Umurongo w\'abantu';

  @override
  String get detailsInstitution => 'Ikigo';

  @override
  String get detailsName => 'Izina';

  @override
  String get detailsAgency => 'Ishami';

  @override
  String get detailsAddress => 'Aderesi';

  @override
  String get detailsTicket => 'Itike';

  @override
  String get detailsPeopleAhead => 'Abantu imbere yawe';

  @override
  String get detailsCalledNumber => 'Inomero iri guhamagarwa';

  @override
  String get detailsCounter => 'Idirishya';

  @override
  String get detailsIssuedAt => 'Yatanzwe ku';

  @override
  String get detailsNumber => 'Inomero';

  @override
  String get detailsStatus => 'Uko ihagaze';

  @override
  String get detailsRefresh => 'Kuvugurura ugukurikirana';

  @override
  String get detailsRefreshing => 'Biravugururwa…';

  @override
  String get detailsNotifications => 'Amatangazo y\'itike';

  @override
  String get detailsNotificationsEmpty => 'Nta matangazo y\'itike iyi.';

  @override
  String get detailsCancel => 'Guhagarika itike';

  @override
  String detailsCancelTitle(String number) {
    return 'Guhagarika itike $number?';
  }

  @override
  String get detailsCancelBody =>
      'Umwanya wawe uzofungurwa ako kanya. Ntibishobora gusubizwa: uzokenera gufata itike nshasha.';

  @override
  String get detailsCancelKeep => 'Komeza ufise itike';

  @override
  String get detailsCancelConfirm => 'Ego, hagarika';

  @override
  String get detailsCancelled => 'Itike yahagaritswe';

  @override
  String get detailsQrTitle => 'Pass yo kwemeza';

  @override
  String get servicesTitle => 'Serivisi';

  @override
  String get servicesChooseHint => 'Hitamo serivisi ihuye n\'icyo ukeneye.';

  @override
  String get servicesEmpty => 'Nta serivisi iboneka kuri iri shami.';

  @override
  String get serviceUnavailable =>
      'Iyi serivisi ntisubira gutangwa kuri iri shami. Hitamo indi.';

  @override
  String get changeService => 'Hindura serivisi';

  @override
  String get rdvChange => 'Hindura';

  @override
  String get detailsService => 'Serivisi';

  @override
  String serviceEstimatedWait(int minutes) {
    return '≈ $minutes min';
  }

  @override
  String get serviceEstimatedWaitLabel => 'Igihe cy\'abaye';

  @override
  String get serviceEstimatedWaitUnavailable => 'Konti igabanya…';

  @override
  String get ticketCancelQuestion => 'Urashaka guhagarika itike?';

  @override
  String ticketCancelBody(String number) {
    return 'Itike $number izokurwa mu murongo kandi umwanya wawe uzobura.';
  }

  @override
  String get backToDashboard => 'Subira ku rupapuro rukuru';

  @override
  String get ticketServed => 'Yarangiye';

  @override
  String get onboardingSkip => 'Simbuka';

  @override
  String get onboardingNext => 'Komeza';

  @override
  String get onboardingBack => 'Subiza';

  @override
  String get onboardingStart => 'Tangira';

  @override
  String get onboardingTitle1 => 'Nta murongo muremure ukiriho.';

  @override
  String get onboardingBody1 =>
      'Fata itike yawe aho uri hose kandi ukurikire umurongo mu gihe nyaco ku telefone yawe.';

  @override
  String get onboardingTitle2 => 'Gera ku gihe nyaco.';

  @override
  String get onboardingBody2 =>
      'Raba abantu bari imbere yawe hanyuma umenyeshwe igihe umwanya wawe wegera.';

  @override
  String get onboardingTitle3 => 'Ufise itike y\'impapuro? Yisikane.';

  @override
  String get onboardingBody3 =>
      'Sikana QR code yayo urabe umwanya wawe n\'igihe usigaje kuri telefone, aho uri hose.';

  @override
  String get ticketServedNote =>
      'Uraheze. Ushobora gufata itike indi igihe icyo ari cyo cose.';

  @override
  String notifTicketConfirmedTitle(String number) {
    return 'Itike yawe $number yemejwe';
  }

  @override
  String notifTicketConfirmedBody(String service, String agency) {
    return 'Uri mu murongo wa $service ku ishami rya $agency.';
  }

  @override
  String notifProgressTitle(int count) {
    return 'Harasigaye abantu $count imbere yawe';
  }

  @override
  String notifProgressBody(int minutes) {
    return 'Igihe utegereje: iminota $minutes. Tegura inyandiko zawe.';
  }

  @override
  String notifProgressBodyNoEta(Object count) {
    return 'Harasigaye abantu $count imbere yawe. Tegura inyandiko zawe.';
  }

  @override
  String get notifApproachingTitle => 'Uru rwawe ruregereje!';

  @override
  String notifApproachingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Harasigaye abantu $count gusa imbere yawe.',
      one: 'Harasigaye umuntu umwe gusa imbere yawe.',
    );
    return '$_temp0 Egera ku ishami.';
  }

  @override
  String get notifCalledTitle => 'Ni uru rwawe!';

  @override
  String notifCalledBody(String number, String counter) {
    return 'Itike $number irahamagarwa kuri $counter. Ihutire kwitaba.';
  }

  @override
  String get notifReminderTitle => 'Itike yawe iracahamagarwa';

  @override
  String notifReminderBody(String counter) {
    return 'Nyegera kuri $counter ntubandanye gutegereza.';
  }

  @override
  String get notifAbsentTitle => 'Wanditswe nk’uwo kuba adahari';

  @override
  String notifAbsentBody(String number) {
    return 'Itike $number yanditswe nk’iy’uwo kuba adahari. Raba porogaramu kugira ngo umenye uko ushobora kongera kwinjira mu murongo.';
  }

  @override
  String get notifResumedTitle => 'Itike yawe yongeye gukora';

  @override
  String notifResumedBody(String number) {
    return 'Itike $number iri mu murongo yongeye.';
  }

  @override
  String get notifServedTitle => 'Urugendo rwawe rwarangiye';

  @override
  String get notifServedBody => 'Urakoze gukoresha TONDE!';

  @override
  String get notifCounterFallback => 'guichet';

  @override
  String get notifCenterEmpty => 'Nta nkuru ufise ubu';

  @override
  String get notifCenterEmptyBody =>
      'Uzomenyeshwa mu ntambwe zose z’umurongo wawe.';

  @override
  String get moreNotifications => 'Amatangazo';

  @override
  String get moreNotificationsSubtitle =>
      'Amatangazo y’umurongo n’uhamagarwa ku guichet';

  @override
  String get moreCallSound => 'Ijwi iyo uhamagariwe';

  @override
  String get moreCallSoundSubtitle =>
      'Ijwi ryumvikana iyo nimero yawe ihamagariwe';

  @override
  String get notifDelete => 'Siba iyi nkuru';

  @override
  String notifUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zitarasomwa',
      one: '1 itarasomwa',
      zero: 'Nta nkuru itarasomwa',
    );
    return '$_temp0';
  }

  @override
  String get profilePhotoTitle => 'Ifoto y\'umusomyi';

  @override
  String get profilePhotoHint => 'Kanda ku ifoto kugira uyihindure';

  @override
  String get profilePhotoCamera => 'Fata ifoto';

  @override
  String get profilePhotoGallery => 'Hitamwo mu bishashara';

  @override
  String get profilePhotoRemove => 'Kuraho ifoto';

  @override
  String get profilePhotoUpdated => 'Ifoto yahindurwe';

  @override
  String get profilePhotoRemoved => 'Ifoto yakuwemo';

  @override
  String get profilePhotoFailed => 'Ifoto ntishoboye guhindurwa';

  @override
  String get emailInvalid => 'Andika aderesi imeyili ibereye.';

  @override
  String get networkError =>
      'Seriveri ntishobora kugerwaho. Reba umurongo wawe.';

  @override
  String get organizationTypeOther => 'Ibindi';

  @override
  String get trackingStatusDone => 'Byarangiye';

  @override
  String get accountDisabled =>
      'Iyi konti yahagaritswe. Vugana n\'umuryango wawe.';

  @override
  String get accountLocked =>
      'Ugerageje kenshi. Ongera ugerageze nyuma y\'iminota mike.';

  @override
  String get authErrorGeneric => 'Kwinjira ntibishobotse. Ongera ugerageze.';

  @override
  String get authServerError =>
      'Serivisi ikorana n\'ikibazo. Ongera ugerageze nyuma y\'akanya.';

  @override
  String get passwordTooShort =>
      'Ijambobanga rigomba kuba rifise nibura inyuguti 8.';

  @override
  String get assistanceMyTicket => 'Itike yanje';

  @override
  String get assistanceFaq => 'Ibibazo bibazwa kenshi';

  @override
  String get assistanceContact => 'Tuvugane';

  @override
  String get assistanceGiveFeedback => 'Tanga ivyiyumviro vyawe';

  @override
  String get assistanceGiveFeedbackBody => 'Tubwire uko vyagenda ku biro.';

  @override
  String get assistanceReportBug => 'Menyesha ikibazo';

  @override
  String get assistanceReportBugBody => 'Hari ikidashira? Sobanura.';

  @override
  String get assistanceMyFeedback => 'Ivyo wantanze';

  @override
  String get assistanceMyFeedbackBody => 'Kurikirana ivyo watwohereje.';

  @override
  String get assistanceFeedbackSection => 'Ivyiyumviro n\'ibibazo';

  @override
  String get assistanceServiceStatus => 'Uko serivisi ihagaze';

  @override
  String get helpCenterTitle => 'Ikigo c\'ubufasha';

  @override
  String get helpCenterQuestion => 'Twoshobora kubafasha gute?';

  @override
  String get helpInstitutionTitle => 'Vugana n\'umuryango wawe';

  @override
  String get helpInstitutionBody =>
      'Ikibazo ku itike yawe canke ku murimo w\'ibiro.';

  @override
  String get helpInstitutionAction => 'Hamagara umuryango';

  @override
  String get helpTondeTitle => 'Vugana na TONDE';

  @override
  String get helpTondeBody => 'Ikibazo ku porogarama canke kuri konti yawe.';

  @override
  String get helpTondeAction => 'Vugana n\'ubufasha';

  @override
  String get helpFaqBody => 'Raba inyishu z\'ibibazo bibazwa kenshi.';

  @override
  String get helpFaqAction => 'Raba FAQ';

  @override
  String get helpFeedbackTitle => 'Ivyiyumviro vyawe ni vy\'ingirakamaro';

  @override
  String get helpFeedbackBody => 'Tubwire ivyo ushaka ko TONDE itunganya.';

  @override
  String get supportTondeSubtitle => 'Ubufasha bwa tekiniki bw\'iyi porogarama';

  @override
  String get supportAlwaysOpen =>
      'Iraboneka amasaha 24 kuri 24, imisi 7 kuri 7';

  @override
  String get supportChooseInstitution => 'Hitamo umuryango wawe';

  @override
  String get supportInstitutionEmpty => 'Nta muryango wometse kuri konti yawe.';

  @override
  String get supportInstitutionEmptyBody =>
      'Fata itike canke raba amashirahamwe kugira ubone aho avugira.';

  @override
  String get supportBrowseInstitutions => 'Raba amashirahamwe';

  @override
  String get supportInstitutionNoChannel =>
      'Uyu muryango ntuwereka aho uvugira.';

  @override
  String get supportInstitutionNoChannelBody =>
      'Ja ku biro: abakozi bazokwishura aho.';

  @override
  String get supportCallInstitution => 'Hamagara umuryango';

  @override
  String get supportLoadFailed => 'Ntivyashobotse kuronka aho bavugira.';

  @override
  String get supportClose => 'Funga';

  @override
  String get faqIntro => 'Inyishu z\'ibibazo bibazwa kenshi.';

  @override
  String get feedbackIntro => 'Tubwire ivyiza, ividashira, canke ivyobura.';

  @override
  String get feedbackThanksTitle => 'Urakoze cane!';

  @override
  String get feedbackThanksBody =>
      'Ubutumwa bwawe bwageze. Turawusoma imisi yose.';

  @override
  String get serviceReachable => 'Serivisi iraboneka';

  @override
  String get serviceUnreachable => 'Serivisi ntiboneka';

  @override
  String get faqTakeTicketTitle => 'Nofata gute itike?';

  @override
  String get faqTakeTicketBody =>
      'Fungura ahabanza, uhitemwo ishirahamwe, ishami na serivisi, hanyuma wemeze. Itike yawe irahita iboneka hamwe n\'umwanya wawe.';

  @override
  String get faqAbsentTitle => 'Sinumvise aho nahamagarirwa, nkore iki?';

  @override
  String get faqAbsentBody =>
      'Itike yawe ihinduka « ntaboneka » ariko igumana umwanya wayo akanya. Ku rupapuro rw\'ahabanza, kanda « Ongera ufate itike yawe » imbere y\'isaha yerekanywe: usubira mu murongo, ku mpera y\'urwego rwawe.';

  @override
  String get faqExpiredTitle => 'Itike yanje yarangiye';

  @override
  String get faqExpiredBody =>
      'Itike itasavwe ku gihe irakuka mu murongo. Fata indi nshasha: umwanya wawe uzobarwa ku murongo wo kuri uwo mwanya.';

  @override
  String get faqPausedTitle => 'Ibiro biri mu kiruhuko';

  @override
  String get faqPausedBody =>
      'Isaha yo gusubira iraboneka munsi y\'izina ry\'ibiro. Umwanya wawe ntuhinduka mu kiruhuko: igihe utegereje gusa ni co kijanjagurwa.';

  @override
  String get faqNotificationsTitle => 'Sinkirabwa n\'imenyesha';

  @override
  String get faqNotificationsBody =>
      'Raba ko imenyesha yemererwa kuri TONDE mu ma settings y\'telefone, kandi ko mode idahumye itari gukora. Porogaramu irakora nta zo: ukurikiranira ku rupapuro.';

  @override
  String get faqTwoTicketsTitle => 'Noshobora gufata itike zibiri?';

  @override
  String get faqTwoTicketsBody =>
      'Oya. Itike imwe gusa ikora kuri konti imwe, mu mashirahamwe yose: ni co gituma umurongo uguma ari uwo ukuri ku bose.';

  @override
  String get feedbackReviewTitle => 'Tanga ivyiyumviro vyawe';

  @override
  String get feedbackBugTitle => 'Menyesha ikibazo';

  @override
  String get feedbackCategory => 'Icyiciro';

  @override
  String get feedbackCategoryReview => 'Ivyiyumviro';

  @override
  String get feedbackCategoryBug => 'Ikibazo';

  @override
  String get feedbackCategorySuggestion => 'Inama';

  @override
  String get feedbackRating => 'Amanota yawe';

  @override
  String get feedbackRatingHint => 'Si ngombwa';

  @override
  String get feedbackMessage => 'Ubutumwa bwawe';

  @override
  String get feedbackMessageHint => 'Sobanura ivyabaye mu nteruro nke.';

  @override
  String feedbackMessageCounter(int count) {
    return '$count/1000';
  }

  @override
  String feedbackMessageTooShort(int count) {
    return 'Harasigaye inyuguti $count.';
  }

  @override
  String get feedbackSubmit => 'Rungika';

  @override
  String get feedbackSent => 'Urakoze, ivyiyumviro vyawe vyarungitswe.';

  @override
  String get feedbackRateLimited =>
      'Warungitse ivyiyumviro vyinshi vuba. Ongera ugerageze mu saha imwe.';

  @override
  String get feedbackAlreadySent =>
      'Wamaze kumenyesha iyi tike muri iki cyiciro.';

  @override
  String get feedbackFailed => 'Kurungika ntibishobotse. Ongera ugerageze.';

  @override
  String get feedbackPrivacyNote =>
      'Ivyiyumviro vyawe bifitanye isano na konti yawe, ntibisohoka ahabona.';

  @override
  String get feedbackHistoryTitle => 'Ivyo wantanze';

  @override
  String get feedbackHistoryEmpty => 'Nta kintu warungitse';

  @override
  String get feedbackHistoryEmptyBody =>
      'Ivyiyumviro n\'ibibazo watanze bizoboneka ngaha, hamwe n\'uko biriko birakorwa.';

  @override
  String get feedbackStatusReceived => 'Byakiriwe';

  @override
  String get feedbackStatusRead => 'Byasomwe';

  @override
  String get feedbackStatusResolved => 'Byakorewe';

  @override
  String get contactWhatsApp => 'WhatsApp';

  @override
  String get contactCall => 'Hamagara';

  @override
  String get contactEmail => 'Imeyili';

  @override
  String get contactNoChannel =>
      'Nta nzira yo kuvugana yashizweho kuri iri shirahamwe.';

  @override
  String get contactOpenFailed => 'Ntibishobotse kufungura iyi porogaramu.';

  @override
  String get errOfflineDetail =>
      'Raba umurongo wawe, hanyuma ugerageze ubundi. Nta kintu catakaye.';

  @override
  String get errTicketActive => 'Ufise itike iriho.';

  @override
  String get errTicketActiveDetail =>
      'Itike imwe gusa icyarimwe. Kurikirana iyi, canke uyihagarike imbere yo gufata indi.';

  @override
  String get errBranchClosed => 'Iri shami ryafunze.';

  @override
  String get errBranchClosedDetail =>
      'Itike zifatwa gusa mu ma saha yo gufungura.';

  @override
  String get errDailyLimit => 'Umusozo w\'amatike y\'uyu munsi wageze.';

  @override
  String get errDailyLimitDetail =>
      'Ongera ugerageze ejo, canke uhitemwo irindi shami.';

  @override
  String get errRateLimited => 'Wagerageje kenshi.';

  @override
  String get errRateLimitedDetail =>
      'Tegereza akanya imbere yo kongera ugerageza.';

  @override
  String get errGracePeriod => 'Itike yawe ntirashobora gufatwa ubundi.';

  @override
  String get errGracePeriodDetail =>
      'Ibiro biherutse kuguhamagara. Tegereza ko igihe kirangira, hanyuma ugerageze ubundi.';

  @override
  String get errTicketGone => 'Iyi tike ntisubira kuboneka.';

  @override
  String get errTicketGoneDetail =>
      'Hashobora kuba yarafunzwe hagati. Fata indi niba bikenewe.';

  @override
  String get errServer => 'Serivisi yahuye n\'ikibazo.';

  @override
  String get errServerDetail =>
      'Si amakosa yawe. Ongera ugerageze akanya gato.';

  @override
  String get errValidation => 'Hari amakuru adakwiye.';

  @override
  String get errForbidden => 'Iki gikorwa ntikwemererwa kuri konti yawe.';

  @override
  String get errUnexpected => 'Habaye ikibazo kitateganijwe.';

  @override
  String get errUnexpectedDetail =>
      'Ongera ugerageze. Niba biguma, bimenyeshe ku rupapuro rw\'ubufasha.';

  @override
  String get errInProgress => 'Hari ikindi gisabwa kimwe kiriko kirakorwa.';

  @override
  String get errTechnicalDetails => 'Amatariki y\'ubuhinga';

  @override
  String get actionChooseService => 'Hitamo serivisi';

  @override
  String get actionTakeNewTicket => 'Fata itike';

  @override
  String get actionWait => 'Tegereza';

  @override
  String errRateLimitedSeconds(int seconds) {
    return 'Wagerageje kenshi. Tegereza amasegonda $seconds.';
  }

  @override
  String errIncident(String id) {
    return 'Inomero: $id';
  }

  @override
  String get widgetEmptyTitle => 'Nta tike';

  @override
  String get widgetEmptyBody => 'Kanda ufate itike';

  @override
  String widgetPosition(int position) {
    return 'Umwanya $position';
  }

  @override
  String widgetEta(int minutes) {
    return '≈ $minutes min';
  }

  @override
  String widgetUpdated(String time) {
    return 'Byavuguruwe saa $time';
  }

  @override
  String get widgetCounterPaused => 'Icyumba kirahagaze';

  @override
  String widgetCounterPausedUntil(String time) {
    return 'Bihagaze kugeza $time';
  }

  @override
  String get moreHomeWidget => 'Widgeti y\'ecran y\'itangiriro';

  @override
  String get moreHomeWidgetSubtitle =>
      'Itike yawe iragaragara utarinjiye muri porogaramu';

  @override
  String get homeWidgetPinConfirm => 'Emeza ko wongeyeko widgeti.';

  @override
  String get homeWidgetPinUnsupported =>
      'Ecran yawe ntishobora kwongerako widgeti uhereye muri porogaramu. Yongeza ku ecran y\'itangiriro.';

  @override
  String get homeWidgetInviteTitle =>
      'Kurikirana ikibanza cawe kuva ku ecran y\'itangiriro';

  @override
  String get homeWidgetInviteBody =>
      'Ongeraho widgeti TONDE kugira ngo ubone inomero, ikibanza n\'igihe gisigaye utarinze gufungura porogaramu.';

  @override
  String get homeWidgetInviteAccept => 'Ongeraho widgeti';

  @override
  String get homeWidgetInviteLater => 'Nyuma';

  @override
  String get moreHomeWidgetAdded => 'Isanzwe ku ecran y\'itangiriro';

  @override
  String get homeWidgetAlreadyPlaced =>
      'Widgeti isanzwe iri ku ecran y\'itangiriro yawe. Kugira ngo uyikureho, yikomeze.';

  @override
  String get passTitle => 'Itike yawe';

  @override
  String get passLive => 'Mu gihe nyacyo';

  @override
  String passTakenAt(String time) {
    return 'Yafashwe i Saa $time';
  }

  @override
  String passEtaClock(String time) {
    return 'Biteganijwe nko saa $time';
  }

  @override
  String get passQrEnlarge => 'Kwagura QR code';

  @override
  String get passProgressTitle => 'Aho mugeze';

  @override
  String get passAwaitingCall => 'Utegereje gutumirwa';

  @override
  String get passViewDetails => 'Raba amakuru';

  @override
  String get passOffline => 'Ntakwirakwizwa';

  @override
  String get scanTitle => 'Sikana itike y\'impapuro';

  @override
  String get scanHint => 'Shira QR code y\'itike mu kazu';

  @override
  String get scanTorch => 'Itara';

  @override
  String get scanNotTonde => 'Iyi QR code si itike ya TONDE.';

  @override
  String get scanPermissionTitle => 'Kamera ntiyemerewe';

  @override
  String get scanPermissionBody =>
      'Emerera kamera mu mategeko ya telefone kugira usikane itike yawe.';

  @override
  String get scanUnavailable => 'Kamera ntiboneka kuri iki gikoresho.';

  @override
  String get scannedTitle => 'Itike y\'impapuro';

  @override
  String get scannedReadOnly =>
      'Gusoma gusa: iyi tike ntifatanye na konti yawe, ntuzoronka imenyesha. Kwegera hasi kugira uvugurure.';

  @override
  String get scannedNotFoundTitle => 'Itike ntiyabonetse';

  @override
  String get scannedNotFoundBody =>
      'Iyi tike ntibaho canke imaze amasaha arenga 24.';

  @override
  String get scanAgain => 'Sikana iyindi tike';

  @override
  String get homeScanAction => 'Mfise itike y\'impapuro';

  @override
  String closureWaited(int minutes) {
    return 'Wategereje iminota $minutes';
  }

  @override
  String closureAtCounter(int minutes) {
    return 'Iminota $minutes ku idirishya';
  }

  @override
  String get historyTitle => 'Ingendo zanje';

  @override
  String historyAverageWait(int minutes) {
    return 'Ugutegereza kwa misi yose: iminota $minutes';
  }

  @override
  String get historyServed => 'Wakiriwe';

  @override
  String get historyCancelled => 'Yahagaritswe';

  @override
  String absentTimeLeft(String remaining) {
    return 'Hasigaye $remaining ngo usubire ku murongo';
  }

  @override
  String get absentLastChance =>
      'Ubwa nyuma: nimba utabonetse kandi, itike yawe izohagarikwa.';

  @override
  String get absentRecoveryRefused =>
      'Ntiwabonetse incuro nyinshi: ntushobora gusubira ku murongo. Hagarika iyi tike ufate iyindi.';

  @override
  String get forgotPasswordLink => 'Wibagiye ijambo ry\'ibanga?';

  @override
  String get forgotPasswordTitle => 'Wibagiye ijambo ry\'ibanga';

  @override
  String get forgotPasswordIntro =>
      'Andika aderese imeyili ya konte yawe. Turakurungikira umuhora wo guhitamwo ijambo ry\'ibanga rishasha.';

  @override
  String get forgotPasswordSend => 'Rungika umuhora';

  @override
  String get forgotPasswordHaveLink => 'Naronse umuhora';

  @override
  String get forgotPasswordSentTitle => 'Raba imeyili zawe';

  @override
  String forgotPasswordSentBody(String email) {
    return 'Nimba hariho konte ya $email, umuhora umaze kurungikwa. Uzomara iminota 30. Raba no mu zitagomba, hanyuma ukoporore umuhora uwushire ngaha.';
  }

  @override
  String get forgotPasswordResend => 'Subira urungike canke uhindure aderese';

  @override
  String get backToLogin => 'Subira ku kwinjira';

  @override
  String get resetPasswordTitle => 'Ijambo ry\'ibanga rishasha';

  @override
  String get resetPasswordIntro =>
      'Shira umuhora waronse kuri imeyili, hanyuma uhitemwo ijambo ry\'ibanga rishasha.';

  @override
  String get resetPasswordIntroFromLink =>
      'Hitamwo ijambo ry\'ibanga rishasha.';

  @override
  String get resetLinkDetected => 'Umuhora wamenyekanye';

  @override
  String get resetTokenLabel => 'Umuhora waronse kuri imeyili';

  @override
  String get resetPasteLink => 'Shira umuhora';

  @override
  String get resetTokenInvalidFormat =>
      'Uyu si umuhora wa Tonde. Koporora umuhora wose uri muri imeyili.';

  @override
  String get newPasswordLabel => 'Ijambo ry\'ibanga rishasha';

  @override
  String get newPasswordHelper => 'Nibura indome 8.';

  @override
  String get confirmPasswordLabel => 'Emeza ijambo ry\'ibanga';

  @override
  String get passwordsDoNotMatch => 'Amajambo y\'ibanga yompi ntasa.';

  @override
  String get passwordTooLong =>
      'Ijambo ry\'ibanga rirarengeje: ntirirenze ibice 72.';

  @override
  String get resetTokenExpired =>
      'Uyu muhora warahejeje canke waramaze gukoreshwa. Saba uwundi: umara iminota 30.';

  @override
  String get resetPasswordNotSet =>
      'Iyi konte yinjira ata jambo ry\'ibanga (kode ya SMS). Koresha inomero ya terefone yawe kugira winjire.';

  @override
  String get resetRequestNewLink => 'Saba umuhora mushasha';

  @override
  String get resetPasswordSubmit => 'Bika ijambo ry\'ibanga';

  @override
  String get passwordResetDone =>
      'Ijambo ry\'ibanga ryahinduwe. Injira ukoresheje irishasha; ibindi bikoresho vyawe vyasohowe.';

  @override
  String get agencyMessageTitle => 'Ubutumwa bw\'ishami';

  @override
  String agencyMessageFrom(String agency) {
    return 'Ubutumwa · $agency';
  }

  @override
  String get paperTicketNote =>
      'Itike y\'urupapuro yongewe kuri konte yawe. Bika urupapuro: ku idirisha barashobora kurugusaba.';

  @override
  String get scannedPaperNotClaimable =>
      'Itike y\'urupapuro yamaze guhuzwa na konte, canke yarangiye. Ni ukuraba gusa: ntuzoronka integuza kuri iyi tike.';

  @override
  String scannedIsYours(String number) {
    return 'Iyi ni itike yawe $number: isanzwe ikurikiranwa muri porogarama.';
  }

  @override
  String get claimOpenMyTicket => 'Fungura itike yanje';

  @override
  String get claimDone => 'Itike yongewe: uzomenyeshwa igihe uhamagawe.';

  @override
  String get claimBody =>
      'Iyi tike y\'urupapuro ntihuzwa na konte n\'imwe. Yongeremwo kugira ukurikirane umwanya wawe kandi umenyeshwe igihe uhamagawe, naho woba kure y\'idirisha.';

  @override
  String get claimButton => 'Ongera kuri konte yanje';

  @override
  String claimAlreadyActive(String number) {
    return 'Usanzwe ukurikirana itike $number. Banza uyihagarike kugira wongeremwo iyi.';
  }

  @override
  String get claimNotClaimable =>
      'Iyi tike ntigishobora kwongerwamwo: yamaze guhuzwa na konte canke ntikiri ngirakamaro.';

  @override
  String get claimOffline =>
      'Nta murongo. Kwongera kuri konte bisaba internet; subira ugerageze umaze kwifatanya.';

  @override
  String get claimFailed => 'Kwongeramwo vyanse. Subira ugerageze mu kanya.';

  @override
  String homeGreeting(String name) {
    return 'Amahoro, $name';
  }

  @override
  String get moreAccountSubtitle => 'Ifoto, izina n\'aho ubonekera';

  @override
  String get organizationsTitle => 'Ibigo';

  @override
  String get stateLabel => 'Uko bimeze';

  @override
  String get stateNext => 'Ni wewe ukurikira';

  @override
  String get stateCalledValue => 'Wahamagawe ubu';

  @override
  String stateCalledBody(String counter) {
    return 'Ja kuri $counter witwaje itike yawe.';
  }

  @override
  String get stateCounterOnScreen => 'Raba kuri ekarani y\'ihamagara';

  @override
  String get stateAtCounterTitle => 'Uri ku idirishya';

  @override
  String get stateAtCounterValue => 'Ku idirishya';

  @override
  String stateAtCounterBody(String counter) {
    return 'Uriko urakirwa kuri $counter.';
  }

  @override
  String get stateAtCounterBodyNoCounter => 'Uriko urakirwa.';

  @override
  String get stateAbsentBody => 'Inomero yawe yahamagawe udahari.';

  @override
  String get stateDoneBody =>
      'Murakoze kutugendera. Ushobora gufata iyindi itike igihe cose.';

  @override
  String get stateCancelledBody => 'Iyi tike ntikiri mu murongo.';

  @override
  String get showMyTicket => 'Erekana itike yanje';

  @override
  String get notifNextTitle => 'Ni wewe ukurikira!';

  @override
  String notifNextBody(String number) {
    return 'Itike $number niyo izokurikira guhamagarwa. Guma hafi y\'amadirishya.';
  }

  @override
  String get notifCounterChangedTitle => 'Idirishya ryahindutse';

  @override
  String notifCounterChangedBody(String number, String counter) {
    return 'Itike $number ubu irindiriwe kuri $counter.';
  }

  @override
  String get notifCancelledTitle => 'Itike yawe yahagaritswe';

  @override
  String notifCancelledBody(String number) {
    return 'Itike $number ntikiri mu murongo. Fata iyindi itike nibiba ngombwa.';
  }

  @override
  String liveAheadTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Abantu $count imbere yawe',
      one: 'Umuntu 1 imbere yawe',
    );
    return '$_temp0';
  }

  @override
  String liveTicketLine(String number, String detail) {
    return 'Itike $number · $detail';
  }

  @override
  String liveEta(int minutes) {
    return 'nk\'iminota $minutes yo gutegereza';
  }

  @override
  String get legalSection => 'Amakuru y\'amategeko';

  @override
  String get legalPrivacy => 'Ibanga ry\'amakuru yawe';

  @override
  String get legalTerms => 'Amabwiriza yo gukoresha';

  @override
  String get legalNotice => 'Ibimenyeshwa vy\'amategeko';

  @override
  String get legalLicenses => 'Impushya';

  @override
  String get legalOpenError => 'Ntibishobotse kufungura uru rupapuro.';

  @override
  String get deleteAccount => 'Gusiba konti yanje';

  @override
  String get deleteAccountConfirmTitle => 'Gusiba burundu konti yanje?';

  @override
  String get deleteAccountConfirmBody =>
      'Amakuru yawe bwite azokurwako ibikuranga, itike yawe iriko irakora izohagarikwa, kandi uzosohorwa. Andika ijambo ry\'ibanga kugira wemeze.';

  @override
  String get deleteAccountSecret => 'Ijambo ry\'ibanga';

  @override
  String get deleteAccountConfirm => 'Siba burundu';

  @override
  String get deleteAccountSuccess => 'Konti yasibwe.';

  @override
  String deleteAccountError(String reason) {
    return 'Gusiba ntibikunze: $reason';
  }

  @override
  String get deleteAccountBadPassword =>
      'Ijambo ry\'ibanga ntiryo canke ntiryanditswe.';

  @override
  String get deleteAccountNeedsSupport =>
      'Iyi konti ntigira ijambo ry\'ibanga. Vugana n\'abafasha ba TONDE kugira bayisibe.';

  @override
  String get featureComingSoon => 'Kaze nzaza';

  @override
  String get comingSoonPasswordReset =>
      'Ijambo ry\'ibanga ryasibake rizaba ryanditswe mu gihe kizaza.';

  @override
  String get comingSoonEmailVerification =>
      'Kwemeza imero y\'imeyi zizaba zikora mu gihe kizaza.';

  @override
  String get comingSoonPhoneOtp =>
      'Kuja mu gihe useka code ya SMS bizaba bikora mu gihe kizaza.';

  @override
  String get phoneSignInTitle => 'Kuja mu gihe useka SMS';

  @override
  String get phoneSignInSubtitle =>
      'Andika numero yawe ya telefone: tuzohereza code y\'ibitari bitandatu.';

  @override
  String get phoneLabel => 'Numero ya telefone';

  @override
  String get otpLabel => 'Code y\'ukwemeza';

  @override
  String get sendOtpButton => 'Kohereza code';

  @override
  String get otpRequestedTitle => 'Code yoherejwe';

  @override
  String otpRequestedBody(String phone) {
    return 'Code y\'ibitari bitandatu yoherejwe kuri $phone. Andika muyi wuzuze.';
  }

  @override
  String get otpVerifyButton => 'Kuja';

  @override
  String get otpResend => 'Korohereza code';

  @override
  String otpResendIn(String seconds) {
    return 'Korohereza mu $seconds s';
  }

  @override
  String get otpInvalid => 'Code ntiyemewe canke yarangije iminsi.';

  @override
  String otpRateLimited(String seconds) {
    return 'Vyagenze kenshi. Janglede mu $seconds s.';
  }

  @override
  String get emailVerificationTitle => 'Kwemeza imeyi yawe';

  @override
  String emailVerificationBody(String email) {
    return 'Twahereje ubutumwa kuri $email. Yemeza imero kugira konti yawe ikorakura.';
  }

  @override
  String get emailVerificationResend => 'Korohereza imeyi';

  @override
  String get emailVerificationCheck => 'Nayemeje imero';

  @override
  String get registerVerificationNote =>
      'Nta kwemeza imeyi n\'ubu: konti yawe yanditswe utaha.';

  @override
  String get notifMarkAllRead => 'Kwerekana ko byose byasomwe';

  @override
  String get notifClearAll => 'Gutandukanya byose';

  @override
  String get notifSectionToday => 'Kuri uno musi';

  @override
  String get notifSectionYesterday => 'Ejo';

  @override
  String get notifSectionEarlier => 'Imbere';

  @override
  String get notifAllRead => 'Byose byasomwe';

  @override
  String get onboardingTitleCall => 'Turahamaga kuri guichet.';

  @override
  String get onboardingBodyCall =>
      'Telefone yawe ikarira wundi nk\'uko barahamaga number yawe, nubwo uri mu yandikoranabuhanga.';

  @override
  String get phoneInvalid => 'Numero ya telefone ntuhiye.';

  @override
  String get otpLengthInvalid => 'Code igiramo ibitari bitandatu.';

  @override
  String get rdvNewBooking => 'Nouvelle réservation';

  @override
  String get rdvNewBookingTitle => 'Nouvelle réservation';

  @override
  String get rdvStepAgency => 'Agence';

  @override
  String get rdvStepService => 'Service';

  @override
  String get rdvStepSlot => 'Créneau';

  @override
  String get rdvPickDate => 'Choisir une date';

  @override
  String get rdvNoAgency => 'Aucune agence disponible.';

  @override
  String get rdvNoService => 'Aucun service pour cette agence.';

  @override
  String get rdvNoSlots => 'Aucun créneau ce jour. Essayez une autre date.';

  @override
  String get rdvSlotFull => 'Byuzuye';

  @override
  String get rdvSlotRemaining => 'Places restantes';

  @override
  String get rdvBookingConfirmed => 'Réservation confirmée';

  @override
  String get rdvBookingConfirmedBody =>
      'Votre rendez-vous est réservé. Vous le retrouverez dans l\'onglet Rendez-vous.';

  @override
  String get rdvBookingFailed => 'Échec de la réservation';

  @override
  String get rdvDetailTitle => 'Détails du rendez-vous';

  @override
  String get rdvViewDetail => 'Voir les détails';

  @override
  String get rdvDuration => 'Durée';

  @override
  String get rdvMinutesUnit => 'min';

  @override
  String get rdvCreatedOn => 'Créé le';

  @override
  String get rdvReminderSent => 'Rappel envoyé';

  @override
  String get rdvCancelledOn => 'Annulé le';

  @override
  String get rdvSlotClosed => 'Fermé';

  @override
  String get rdvVisitor => 'Visiteur';

  @override
  String get rdvSectionWhen => 'Ugihe';

  @override
  String get rdvToday => 'Uyu musi';

  @override
  String get rdvTomorrow => 'Ejo';

  @override
  String get rdvNoSlotsHint => 'Gerageza indi musi canke indi kibanza.';

  @override
  String get rdvCancelConfirmBody =>
      'Urashaka koko guhosha iri gahinda? Ikibanza kizocana ko ubu.';

  @override
  String get rdvCancelConfirmYes => 'Hosha';

  @override
  String get rdvCancelConfirmNo => 'Kubungura';

  @override
  String get rdvCancelled => 'Ihinda ryahindse';

  @override
  String get rdvCancelFailed => 'Ntibikunze kuhosha';

  @override
  String get rdvClosedNotice => 'Iri gahinda ryarangiye. Ntushobora kuyihosha.';

  @override
  String get rdvUpcomingNotice =>
      'Ihinda ryawe ryemejwe. Uzohagera ku kibanza ku gihe cyawo.';

  @override
  String get rdvStepDate => 'Italiki';

  @override
  String get rdvChooseDateHint => 'Hitamo italiki mbere kugira ube ibice.';

  @override
  String get rdvContinue => 'Komeza';

  @override
  String get rdvChooseSlotHint => 'Hitamo igice kugira wakomeze.';

  @override
  String get rdvSummaryDate => 'Italiki';

  @override
  String get rdvBack => 'Subira';

  @override
  String get rdvConfirmTitle => 'Incamake';

  @override
  String get rdvConfirmSummary => 'Emeza ibintu vyose mbere yo kwemeza.';

  @override
  String get rdvConfirmBook => 'Emeza gahunda';

  @override
  String get rdvHistoryTab => 'Amateka';

  @override
  String get rdvUpcomingTab => 'Bizokurikira';

  @override
  String get rdvEmptyHistoryTitle => 'Nta gahunda ya kera';

  @override
  String get rdvEmptyHistoryMessage =>
      'Amaderange yarangiye cangwa yahagarirwe azokurikira hano.';

  @override
  String get rdvErrorTitle => 'Ntibishobora gukwa';

  @override
  String get rdvSlotDuration => 'Igihe';

  @override
  String get rdvSummaryAgency => 'Ikaranti';

  @override
  String get rdvSummaryService => 'Serivisi';

  @override
  String get rdvSummarySlot => 'Igice';

  @override
  String get rdvErrorHint => 'Emeza umuzi wawe hanyuma wonge kugerageze.';

  @override
  String get rdvEmptyHistoryAction => 'Gahunda nshasha';

  @override
  String get rdvBookingPendingTitle => 'Icisabo cyoherejwe';

  @override
  String get rdvBookingPendingBody =>
      'Icisabo cawe birindiriwe kwemezwa n\'ikaranti. Ucazongana muri ruhande rw\'amaderange.';

  @override
  String get rdvSummaryAddress => 'Aderesi';

  @override
  String get rdvCalendarSelectedLabel => 'Italiki washimwe';

  @override
  String get rdvCalendarLegendAvailable => 'Birahari';

  @override
  String get rdvCalendarLegendClosed => 'Birafunze';

  @override
  String get rdvCalendarLegendUnknown => 'Ibirabonetse ntibizwi';

  @override
  String get rdvCalendarEmptyMonth => 'Nta italiki irabonetse muri uku kwezi';

  @override
  String get rdvModeMine => 'Amagendekanwa anje';

  @override
  String get rdvModeSlots => 'Ibigumbikira';

  @override
  String get rdvReferenceCode => 'Kode y\'amagendekanwa';

  @override
  String get rdvArrivalNotice =>
      'Sana umusinzi 10 gusa mbere mu kibanza cyakira cyangwa ureke kode yawe';

  @override
  String get rdvDirections => 'Inzira';

  @override
  String get rdvReschedule => 'Hindura ighe';

  @override
  String get rdvRescheduleTitle => 'Hindura ighe ry\'amagendekanwa';

  @override
  String get rdvRescheduleSuccess => 'Amagendekanwa yahinduwe';

  @override
  String get rdvRescheduleFailed => 'Guhindura amagendekanwa byanze';

  @override
  String get rdvConvertToTicket => 'Kora tiketi iyo urageze';

  @override
  String get rdvConvertSuccess => 'Tiketi yaremwe mu rugendo';

  @override
  String get rdvConvertTicketNumber => 'Inomero yawe ya tiketi';

  @override
  String get rdvViewMyTicket => 'Reba tiketi yanjye';

  @override
  String get rdvConvertFailed => 'Ntibishoboka guhindura aya magendekanwa';

  @override
  String get rdvCancelShort => 'Reka';

  @override
  String get rdvFlowTitle => 'Gusaba ighe';

  @override
  String get rdvStep1Title => 'Ikigo, ishami n\'umusaruro';

  @override
  String get rdvStep2Title => 'Itariki n\'ighe';

  @override
  String get rdvStep3Title => 'Amakuru yawe';

  @override
  String get rdvStep4Title => 'Amagendekanwa yemejwe';

  @override
  String get rdvStepShort1 => 'Serivisi';

  @override
  String get rdvStepShort2 => 'Ighe';

  @override
  String get rdvStepShort3 => 'Amakuru';

  @override
  String get rdvStepShort4 => 'Yemejwe';

  @override
  String get rdvInstitutionLabel => 'Ikigo';

  @override
  String get rdvChooseInstitutionHint => 'Hitamo ikigo kugira utangire';

  @override
  String get rdvAvgDurationLabel => 'Ighe rimwe';

  @override
  String get rdvDocumentsHint => 'Indangamuntu n\'inyandiko niba bisabwa.';

  @override
  String get rdvMorning => 'Mu gitondo';

  @override
  String get rdvAfternoon => 'Nyuza';

  @override
  String get rdvSlotAvailable => 'Iriho';

  @override
  String get rdvUpdatedJustNow => 'Ibigumbikira bigurishijwe ubu';

  @override
  String get rdvSlotsFromCache => 'Nta internet — bigaragazwa mu bukule';

  @override
  String get rdvNoSlotsThisWeek => 'Nta bigumbikira bihari muri iki cyumweru';

  @override
  String get rdvTakeOnSiteTicket => 'Fata tiketi kuri site';

  @override
  String get rdvNotifyIfSlotOpens => 'Nmbwire niba ighe riboneka';

  @override
  String get rdvAlertSubscribed => 'Tuzagutumira ubutumwa niba ighe riboneka.';

  @override
  String get rdvAlertAlreadyOpenNow =>
      'Ibigumbikira birahari — hitamo itariki.';

  @override
  String get rdvAlertFailed => 'Kubika inkurunziza byanze';

  @override
  String get rdvFullNameLabel => 'Izina ryuzuye';

  @override
  String get rdvPhoneLabel => 'Telefone';

  @override
  String get rdvNotesLabel => 'Impamvu (ntibitegetswe)';

  @override
  String get rdvAddToCalendar => 'Shyiraho muri kalenda ya telefone';

  @override
  String get rdvAddedToCalendar => 'Ighe ryashyizwe muri kalenda';

  @override
  String get rdvCalendarAddFailed => 'Ntibishoboka gufungura kalenda';

  @override
  String get rdvViewMyRdv => 'Reba amagendekanwa anje';

  @override
  String get rdvShareReceipt => 'Sangiza / sohoza ikiterezwa';

  @override
  String get rdvReceiptTitle => 'Ikiterezwa cy\'amagendekanwa';

  @override
  String get rdvErrSlotFull => 'Igihe cyarafashwe. Hitamo ikindi.';

  @override
  String get rdvErrAlreadyActive => 'Usanzwe ufite amagendekanwa ku serivisi.';

  @override
  String get rdvErrNotCancellable => 'Aya magendekanwa ntishobora guhagarikwa.';

  @override
  String get rdvErrNotToday => 'Guhindura muri tiketi ni uyu munsi gusa.';

  @override
  String get rdvErrNotConfirmed =>
      'Amagendekanwa yemejwe gusa ari aguhindurwa.';

  @override
  String get rdvErrOfflineRetry => 'Nta internet. Gerageza nanone.';

  @override
  String get rdvErrForbidden => 'Igikorwa ntibikwiriye kuri konti.';

  @override
  String get rdvSearchSlotsHint => 'Shakira ikigo cyangwa serivisi';

  @override
  String get rdvChipThisWeek => 'Iki cyumweru';

  @override
  String get rdvChipSectorUniversity => 'Yuniversite';

  @override
  String get rdvProximityChip => 'Hafi';

  @override
  String get rdvProximityUnavailable => 'Aho uri ntibihagaze — nta ntera';

  @override
  String get rdvBadgeOpen => 'Ibigumbikira birafunguwe';

  @override
  String get rdvBadgeFullWeek => 'Biruzuye muri iki cyumweru';

  @override
  String get rdvExplorerEmpty => 'Nta serivisi ihuye n\'ishakwa';

  @override
  String get rdvSeeSlotsCta => 'Reba ibigumbikira / Gusaba ighe';

  @override
  String get rdvTakeTicketCta => 'Fata tiketi';

  @override
  String get rdvSlotSelectorTitle => 'Hitamo ighe';

  @override
  String get rdvMyOrgsFilterAll => 'Byose';

  @override
  String get rdvAgencyLabel => 'Ishami';

  @override
  String get rdvPendingInfoShort => 'Kugera 15 gusa gukemurwa';

  @override
  String get rdvSlotGridEmptyDay => 'Nta bigumbikira kuri iri tariki';

  @override
  String rdvUpdatedAgo(int minutes) {
    return 'Ibigumbikira bigurishijwe nyuma y\'iminota $minutes';
  }

  @override
  String rdvFreeTomorrowAt(String time) {
    return 'Bihari ejo ku isaha $time';
  }

  @override
  String rdvFreeTodayAt(String time) {
    return 'Bihari uyu munsi ku isaha $time';
  }

  @override
  String rdvFreeOnDateAt(String date, String time) {
    return 'Bihari ku $date isaha $time';
  }

  @override
  String rdvSlotsTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bigumbikira uyu munsi',
      one: 'Ighe rimwe uyu munsi',
    );
    return '$_temp0';
  }

  @override
  String get rdvRequirementsLabel => 'Ibisabwa';

  @override
  String get rdvReminderScheduled =>
      'Icyibutsa gitegurwa iminota 10 mbere y\'inama';

  @override
  String get rdvPreparingTicket => 'Ticket iri gutegurwa…';

  @override
  String get rdvDirectionsUnavailable => 'Inzira ntaboneka kuri iki biro';

  @override
  String get explorerByInstitution => 'Kuri shirahamwe';

  @override
  String get explorerByService => 'Kuri serivisi';

  @override
  String get explorerOpenNow => 'Yafunguye ubu';

  @override
  String get institutionViewCta => 'Reba ibindi';

  @override
  String get orgHoursTab => 'Amasaha';

  @override
  String get orgInfoTab => 'Amakuru';

  @override
  String get orgClosedDay => 'Yafunze';

  @override
  String get orgTodaySuffix => '(uyu munsi)';

  @override
  String get nextSlotShortLabel => 'Igihe gikurikira';

  @override
  String serviceDocsCount(int count) {
    return 'Inyandiko $count';
  }

  @override
  String moreServicesCount(int count) {
    return '+$count izindi';
  }

  @override
  String get servicePrepareTitle => 'Inyandiko uzana';

  @override
  String serviceDocsReady(int done, int total) {
    return '$done/$total ziteguriwe';
  }

  @override
  String get serviceDocsEmptyHint =>
      'Nta nyandiko zihariye zashizweho. Zana indangamuntu wawe nugwibo.';

  @override
  String get serviceHowItWorksTitle => 'Uko bigenda';

  @override
  String get serviceGeneralFlowNote =>
      'Reka n\'itike yawe canke kode ya QR ku biro. Umukozi azagena inyandiko zawe mbere yo kugufasha.';

  @override
  String queueNowCount(int count) {
    return '$count muri fila ubu';
  }

  @override
  String get noOpenInstitutionsNow => 'Nta shirahamwe rafunguye ubu';

  @override
  String get serviceChooseSlotCta => 'Igihe & RDV';

  @override
  String get rdvCarouselHint => 'Kurura canke hagarika umusi';

  @override
  String get rdvSeeCalendar => 'Reba kalendarye';

  @override
  String get explorerFiltersTitle => 'Filtre no kugaragaza';

  @override
  String get explorerResetFilters => 'Subira';

  @override
  String get rdvSelectSlotTitle => 'Hitamwo igihe';

  @override
  String rdvSlotPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count imyanya',
      one: '1 umwanya',
    );
    return '$_temp0';
  }
}
