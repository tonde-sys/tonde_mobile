// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'TONDE';

  @override
  String get foundationTitle => 'Technical foundation';

  @override
  String get foundationStatus => 'Phase 1 — Foundation';

  @override
  String get foundationDescription =>
      'This application is under construction. No banking or health data is connected yet.';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundDescription => 'The requested page does not exist.';

  @override
  String get backToHome => 'Back to home';

  @override
  String get organizationsSearchHint => 'Search for an organization';

  @override
  String get organizationsEmpty => 'No organizations available.';

  @override
  String get organizationsNoResults => 'No organizations match your search.';

  @override
  String get loadError =>
      'Unable to load data. Check your connection and try again.';

  @override
  String get retry => 'Retry';

  @override
  String get organizationTypeBank => 'Bank';

  @override
  String get organizationTypeHealth => 'Health';

  @override
  String get agenciesTitle => 'Agencies';

  @override
  String get agenciesEmpty => 'No agencies available yet.';

  @override
  String get agencyOpen => 'Open';

  @override
  String agencyOpenUntil(String time) {
    return 'Open · closes at $time';
  }

  @override
  String get agencyClosed => 'Closed';

  @override
  String agencyClosedUntil(String time) {
    return 'Closed · opens at $time';
  }

  @override
  String queueCountSemantics(Object count) {
    return '$count people in the queue';
  }

  @override
  String queueAhead(Object count) {
    return '$count people ahead of you';
  }

  @override
  String get takeTicket => 'Take a ticket';

  @override
  String get ticketNumberLabel => 'Your ticket number';

  @override
  String ticketPositionLabel(Object position) {
    return 'Position in the queue: $position';
  }

  @override
  String get ticketActiveTitle => 'Active ticket';

  @override
  String ticketSuccessNote(Object agency) {
    return 'Go to the $agency branch.';
  }

  @override
  String get ticketConflictTitle => 'You already have an active ticket';

  @override
  String ticketConflictBody(Object agency, Object number) {
    return 'Only one active ticket at a time. Your ticket: $number — $agency.';
  }

  @override
  String get viewMyTicket => 'View my ticket';

  @override
  String get backToAgencies => 'Back to agencies';

  @override
  String get loginTitle => 'Sign in';

  @override
  String get loginSubtitle => 'Sign in to manage your queues.';

  @override
  String get emailLabel => 'Email address';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginButton => 'Sign in';

  @override
  String get noAccount => 'No account yet?';

  @override
  String get registerLink => 'Create an account';

  @override
  String get registerTitle => 'Sign up';

  @override
  String get registerSubtitle => 'Create your TONDE account.';

  @override
  String get nameLabel => 'Full name';

  @override
  String get registerButton => 'Sign up';

  @override
  String get haveAccount => 'Already have an account?';

  @override
  String get loginLink => 'Sign in';

  @override
  String get invalidCredentials => 'Incorrect email address or password.';

  @override
  String get emailTaken => 'This email address is already in use.';

  @override
  String get fieldRequired => 'This field is required.';

  @override
  String get tagline => 'Your time matters';

  @override
  String get heroTitle => 'Take a ticket, follow your turn';

  @override
  String get heroBody =>
      'No more standing in line: your phone tells you when your turn is near.';

  @override
  String get heroCta => 'Take a ticket';

  @override
  String get homeQuickReturnTitle => 'Same as last time';

  @override
  String get peopleAhead => 'people ahead of you';

  @override
  String estimatedTime(int minutes) {
    return 'Estimated time: $minutes min';
  }

  @override
  String get seePosition => 'See my position';

  @override
  String get heroTitleActive => 'You\'re in the queue';

  @override
  String get heroBodyActive =>
      'Your position updates in real time. Stay within earshot of the counter.';

  @override
  String get resumeTicket => 'Resume my ticket';

  @override
  String get resumeSuccess => 'Your ticket is back in the queue.';

  @override
  String get resumeWindowExpired =>
      'The recovery window has closed. Take a new ticket.';

  @override
  String get resumeMaxMissed =>
      'Too many missed calls: you can no longer resume. Take a new ticket.';

  @override
  String get resumeFailed =>
      'The ticket could not be resumed. Try again in a moment.';

  @override
  String ticketAbsentNote(String time) {
    return 'You didn\'t show up. Resume your ticket before $time.';
  }

  @override
  String get ticketClosedServedTitle => 'Your visit is complete';

  @override
  String ticketClosedServedBody(String number) {
    return 'The counter closed ticket $number. You can take another one whenever you like.';
  }

  @override
  String get ticketClosedExpiredTitle => 'Your ticket has expired';

  @override
  String ticketClosedExpiredBody(String number) {
    return 'Ticket $number is no longer in the queue. Take a new ticket to be called again.';
  }

  @override
  String get myOrganizations => 'My organizations';

  @override
  String get viewAll => 'View all';

  @override
  String get needHelp => 'Need help?';

  @override
  String get helpBody => 'Our team is here to assist you.';

  @override
  String get contact => 'Contact';

  @override
  String get noActiveTicket => 'No active ticket';

  @override
  String get noActiveTicketBody =>
      'Take a ticket at an agency to track your position in real time.';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get logout => 'Sign out';

  @override
  String get profileTitle => 'My profile';

  @override
  String get aboutTitle => 'About';

  @override
  String get tabHome => 'Home';

  @override
  String get tabTickets => 'Tickets';

  @override
  String get tabNotifications => 'Notifications';

  @override
  String get tabAssistance => 'Assistance';

  @override
  String get tabMore => 'More';

  @override
  String get tabRendezvous => 'Appointments';

  @override
  String get rdvRefresh => 'Refresh';

  @override
  String get rdvRetry => 'Try again';

  @override
  String get rdvCancel => 'Cancel booking';

  @override
  String get rdvSlotLabel => 'Slot';

  @override
  String get rdvEmptyTitle => 'No appointments';

  @override
  String get rdvEmptyBody => 'Your reservations will appear here.';

  @override
  String get rdvStatusPending => 'Pending';

  @override
  String get rdvStatusConfirmed => 'Confirmed';

  @override
  String get rdvStatusCompleted => 'Completed';

  @override
  String get rdvStatusCancelled => 'Cancelled';

  @override
  String get rdvStatusAbsent => 'No-show';

  @override
  String get notifWelcome => 'Welcome to TONDE';

  @override
  String get notifWelcomeBody => 'Your demo account is ready.';

  @override
  String get notifQueue => 'Your queue is moving';

  @override
  String get notifQueueBody => 'You are moving up in the queue.';

  @override
  String get notifAgency => 'New agency available';

  @override
  String get notifAgencyBody => 'New agencies have just been added.';

  @override
  String get profileEmail => 'Email address';

  @override
  String get profilePhone => 'Phone';

  @override
  String get profileRole => 'Role';

  @override
  String get profileOrganization => 'Organization';

  @override
  String get profileMemberSince => 'Member since';

  @override
  String get profileAccountInfo => 'Account information';

  @override
  String get profileNotAvailable => 'Not provided';

  @override
  String get editProfile => 'Edit profile';

  @override
  String get editProfileTitle => 'Edit my information';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get profileUpdated => 'Profile updated';

  @override
  String get profileUpdateFailed => 'Unable to update the profile.';

  @override
  String get invalidEmail => 'Invalid email address.';

  @override
  String get invalidPhone => 'Invalid phone number.';

  @override
  String get trackingTitle => 'Live tracking';

  @override
  String get trackingStatusWaiting => 'Waiting';

  @override
  String get trackingStatusCalled => 'Called';

  @override
  String get trackingStatusInService => 'In service';

  @override
  String get trackingStatusAbsent => 'Absent';

  @override
  String get trackingCalledNow => 'Now at the counter';

  @override
  String get trackingYourTicket => 'Your ticket';

  @override
  String get trackingPosition => 'Your position';

  @override
  String trackingYouAre(int position) {
    return 'You are #$position in line';
  }

  @override
  String get trackingQrHint => 'Show this code at the counter';

  @override
  String get trackingLive => 'Live';

  @override
  String get trackingPolling => 'Fallback';

  @override
  String trackingUpdatedAt(String time) {
    return 'Updated at $time';
  }

  @override
  String get trackingCalledBanner => 'It\'s your turn';

  @override
  String get trackingCalledBannerBody => 'Show your QR code at the counter.';

  @override
  String get trackingWaitTime => 'Estimated wait';

  @override
  String trackingMinutesValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get trackingEtaUnavailable => 'Estimating…';

  @override
  String get trackingEtaSoon => 'Your turn soon';

  @override
  String trackingCounterPaused(Object counter) {
    return '$counter is paused.';
  }

  @override
  String trackingCounterPausedUntil(Object counter, Object time) {
    return '$counter is paused until $time.';
  }

  @override
  String get trackingInQueue => 'in the queue';

  @override
  String get offlineMode => 'Offline mode';

  @override
  String get offlineLocalData => 'Showing local data';

  @override
  String get offlinePendingSync => 'Waiting to sync';

  @override
  String offlinePendingActions(int count) {
    return '$count action(s) pending';
  }

  @override
  String get ticketPendingSync => 'Not synced';

  @override
  String get trackingPendingTitle => 'Tracking pending';

  @override
  String get trackingPendingBody =>
      'Your ticket is saved on this phone. Live tracking will start as soon as the network is back.';

  @override
  String get ticketPendingTitle => 'Ticket saved offline';

  @override
  String get ticketPendingNote =>
      'It will be confirmed and synced as soon as the network is back.';

  @override
  String get moreSettings => 'Preferences';

  @override
  String get moreLanguage => 'Language';

  @override
  String get moreAppearance => 'Appearance';

  @override
  String get languageSystem => 'System';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String appVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutBody =>
      'Citizen app for managing queues in banks and health facilities in Burundi.';

  @override
  String get ticketDetailsTitle => 'Ticket details';

  @override
  String get passYourNumber => 'Your ticket number';

  @override
  String get passDesk => 'Counter';

  @override
  String get passDeskPending => 'Pending';

  @override
  String get passPendingQr =>
      'The QR code will appear once the ticket is synced.';

  @override
  String get passOpenDetails => 'View ticket details';

  @override
  String ticketSemantics(String number, int position) {
    return 'Ticket $number, position $position in the queue';
  }

  @override
  String get detailsQueue => 'Queue';

  @override
  String get detailsInstitution => 'Institution';

  @override
  String get detailsName => 'Name';

  @override
  String get detailsAgency => 'Branch';

  @override
  String get detailsAddress => 'Address';

  @override
  String get detailsTicket => 'Ticket';

  @override
  String get detailsPeopleAhead => 'People ahead of you';

  @override
  String get detailsCalledNumber => 'Now calling';

  @override
  String get detailsCounter => 'Counter';

  @override
  String get detailsIssuedAt => 'Issued at';

  @override
  String get detailsNumber => 'Number';

  @override
  String get detailsStatus => 'Status';

  @override
  String get detailsRefresh => 'Refresh tracking';

  @override
  String get detailsRefreshing => 'Refreshing…';

  @override
  String get detailsNotifications => 'Ticket notifications';

  @override
  String get detailsNotificationsEmpty => 'No notifications for this ticket.';

  @override
  String get detailsCancel => 'Cancel ticket';

  @override
  String detailsCancelTitle(String number) {
    return 'Cancel ticket $number?';
  }

  @override
  String get detailsCancelBody =>
      'Your place will be released immediately. This cannot be undone: you will need to take a new ticket.';

  @override
  String get detailsCancelKeep => 'Keep my ticket';

  @override
  String get detailsCancelConfirm => 'Yes, cancel';

  @override
  String get detailsCancelled => 'Ticket cancelled';

  @override
  String get detailsQrTitle => 'Validation pass';

  @override
  String get servicesTitle => 'Services';

  @override
  String get servicesChooseHint => 'Choose the service you need.';

  @override
  String get servicesEmpty => 'No services available for this branch.';

  @override
  String get serviceUnavailable =>
      'This service is no longer offered by this branch. Please choose another one.';

  @override
  String get changeService => 'Change service';

  @override
  String get rdvChange => 'Change';

  @override
  String get detailsService => 'Service';

  @override
  String serviceEstimatedWait(int minutes) {
    return '≈ $minutes min';
  }

  @override
  String get serviceEstimatedWaitLabel => 'Estimated wait';

  @override
  String get serviceEstimatedWaitUnavailable => 'Estimating…';

  @override
  String get ticketCancelQuestion => 'Do you want to cancel the ticket?';

  @override
  String ticketCancelBody(String number) {
    return 'Ticket $number will be removed from the queue and your place will be lost.';
  }

  @override
  String get backToDashboard => 'Back to dashboard';

  @override
  String get ticketServed => 'Completed';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingStart => 'Get started';

  @override
  String get onboardingTitle1 => 'No more endless queues.';

  @override
  String get onboardingBody1 =>
      'Take your ticket remotely and follow the queue in real time from your phone.';

  @override
  String get onboardingTitle2 => 'Arrive right on time.';

  @override
  String get onboardingBody2 =>
      'See how many people are ahead of you and get an alert when your turn approaches.';

  @override
  String get onboardingTitle3 => 'Already have a paper ticket? Scan it.';

  @override
  String get onboardingBody3 =>
      'Scan its QR code to see your position and estimated wait on your phone, wherever you are.';

  @override
  String get ticketServedNote =>
      'You\'re all set. You can take another ticket whenever you need.';

  @override
  String notifTicketConfirmedTitle(String number) {
    return 'Your ticket $number is confirmed';
  }

  @override
  String notifTicketConfirmedBody(String service, String agency) {
    return 'You’re in the $service queue at $agency.';
  }

  @override
  String notifProgressTitle(int count) {
    return '$count people ahead of you';
  }

  @override
  String notifProgressBody(int minutes) {
    return 'Estimated wait: $minutes minutes. Get your documents ready.';
  }

  @override
  String notifProgressBodyNoEta(Object count) {
    return '$count people still ahead of you. Get your documents ready.';
  }

  @override
  String get notifApproachingTitle => 'Your turn is coming up!';

  @override
  String notifApproachingBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Only $count people are ahead of you.',
      one: 'Only one person is ahead of you.',
    );
    return '$_temp0 Head to the agency.';
  }

  @override
  String get notifCalledTitle => 'It’s your turn!';

  @override
  String notifCalledBody(String number, String counter) {
    return 'Ticket $number is being called at $counter. Please come forward now.';
  }

  @override
  String get notifReminderTitle => 'Your ticket is still being called';

  @override
  String notifReminderBody(String counter) {
    return 'Please go to $counter right away.';
  }

  @override
  String get notifAbsentTitle => 'You were marked absent';

  @override
  String notifAbsentBody(String number) {
    return 'Ticket $number was marked absent. Check the app to see how to get back in line.';
  }

  @override
  String get notifResumedTitle => 'Your ticket is active again';

  @override
  String notifResumedBody(String number) {
    return 'Ticket $number is back in the queue.';
  }

  @override
  String get notifServedTitle => 'Your visit is complete';

  @override
  String get notifServedBody => 'Thanks for using TONDE!';

  @override
  String get notifCounterFallback => 'counter';

  @override
  String get notifCenterEmpty => 'No notifications yet';

  @override
  String get notifCenterEmptyBody =>
      'You’ll be notified at every step of your queue.';

  @override
  String get moreNotifications => 'Notifications';

  @override
  String get moreNotificationsSubtitle => 'Queue alerts and counter calls';

  @override
  String get moreCallSound => 'Call sound';

  @override
  String get moreCallSoundSubtitle => 'Rings when your number is called';

  @override
  String get notifDelete => 'Delete notification';

  @override
  String notifUnreadCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unread',
      one: '1 unread',
      zero: 'None unread',
    );
    return '$_temp0';
  }

  @override
  String get profilePhotoTitle => 'Profile photo';

  @override
  String get profilePhotoHint => 'Tap the photo to change it';

  @override
  String get profilePhotoCamera => 'Take a photo';

  @override
  String get profilePhotoGallery => 'Choose from gallery';

  @override
  String get profilePhotoRemove => 'Remove photo';

  @override
  String get profilePhotoUpdated => 'Profile photo updated';

  @override
  String get profilePhotoRemoved => 'Profile photo removed';

  @override
  String get profilePhotoFailed => 'Could not update the profile photo';

  @override
  String get emailInvalid => 'Enter a valid email address.';

  @override
  String get networkError => 'Server unreachable. Check your connection.';

  @override
  String get organizationTypeOther => 'Other';

  @override
  String get trackingStatusDone => 'Completed';

  @override
  String get accountDisabled =>
      'This account has been disabled. Contact your organization.';

  @override
  String get accountLocked => 'Too many attempts. Try again in a few minutes.';

  @override
  String get authErrorGeneric => 'Sign-in failed. Try again.';

  @override
  String get authServerError =>
      'The server is temporarily unavailable. Please try again shortly.';

  @override
  String get passwordTooShort =>
      'The password must be at least 8 characters long.';

  @override
  String get assistanceMyTicket => 'My ticket';

  @override
  String get assistanceFaq => 'Frequently asked questions';

  @override
  String get assistanceContact => 'Contact us';

  @override
  String get assistanceGiveFeedback => 'Give feedback';

  @override
  String get assistanceGiveFeedbackBody => 'Tell us how your visit went.';

  @override
  String get assistanceReportBug => 'Report a problem';

  @override
  String get assistanceReportBugBody => 'Something not working? Describe it.';

  @override
  String get assistanceMyFeedback => 'My feedback';

  @override
  String get assistanceMyFeedbackBody => 'Track what you have sent us.';

  @override
  String get assistanceFeedbackSection => 'Reviews and feedback';

  @override
  String get assistanceServiceStatus => 'Service status';

  @override
  String get helpCenterTitle => 'Help center';

  @override
  String get helpCenterQuestion => 'How can we help you?';

  @override
  String get helpInstitutionTitle => 'Contact my institution';

  @override
  String get helpInstitutionBody =>
      'A question about your ticket or the agency\'s service.';

  @override
  String get helpInstitutionAction => 'Call the institution';

  @override
  String get helpTondeTitle => 'Contact TONDE';

  @override
  String get helpTondeBody =>
      'A technical problem with the app or your account.';

  @override
  String get helpTondeAction => 'Contact support';

  @override
  String get helpFaqBody => 'Read the answers to common questions.';

  @override
  String get helpFaqAction => 'Read the FAQ';

  @override
  String get helpFeedbackTitle => 'Your feedback matters';

  @override
  String get helpFeedbackBody =>
      'Tell us what you would like to see improved in TONDE.';

  @override
  String get supportTondeSubtitle => 'App technical support';

  @override
  String get supportAlwaysOpen => 'Available 24/7';

  @override
  String get supportChooseInstitution => 'Choose my institution';

  @override
  String get supportInstitutionEmpty =>
      'No institution is linked to your account.';

  @override
  String get supportInstitutionEmptyBody =>
      'Take a ticket or browse the institutions to find their contact details.';

  @override
  String get supportBrowseInstitutions => 'Browse institutions';

  @override
  String get supportInstitutionNoChannel =>
      'This institution has not published contact details.';

  @override
  String get supportInstitutionNoChannelBody =>
      'Go to the agency: the staff will answer you on site.';

  @override
  String get supportCallInstitution => 'Call the institution';

  @override
  String get supportLoadFailed => 'Could not load the contact details.';

  @override
  String get supportClose => 'Close';

  @override
  String get faqIntro => 'The answers to the questions we get most often.';

  @override
  String get feedbackIntro =>
      'Tell us what works, what is broken, or what is missing.';

  @override
  String get feedbackThanksTitle => 'Thank you!';

  @override
  String get feedbackThanksBody =>
      'Your message has arrived. We read them every day.';

  @override
  String get serviceReachable => 'Service reachable';

  @override
  String get serviceUnreachable => 'Service unreachable';

  @override
  String get faqTakeTicketTitle => 'How do I take a ticket?';

  @override
  String get faqTakeTicketBody =>
      'Open the home screen, pick the organisation, the branch and the service, then confirm. Your ticket appears right away with your position.';

  @override
  String get faqAbsentTitle => 'I missed my call, what now?';

  @override
  String get faqAbsentBody =>
      'Your ticket switches to \"absent\" but keeps its place for a while. From the home screen, tap \"Resume my ticket\" before the time shown: you rejoin the queue at the end of your priority band.';

  @override
  String get faqExpiredTitle => 'My ticket expired';

  @override
  String get faqExpiredBody =>
      'A ticket nobody claims in time leaves the queue. Take a new one: your position will be computed from the queue at that moment.';

  @override
  String get faqPausedTitle => 'The counter is paused';

  @override
  String get faqPausedBody =>
      'The resumption time is shown under the counter name. Your position does not move during the pause: only the estimated wait is pushed back.';

  @override
  String get faqNotificationsTitle => 'I am not getting notifications';

  @override
  String get faqNotificationsBody =>
      'Check that notifications are allowed for TONDE in your phone settings, and that silent mode is off. The app works without them: tracking stays on screen.';

  @override
  String get faqTwoTicketsTitle => 'Can I take two tickets?';

  @override
  String get faqTwoTicketsBody =>
      'No. One active ticket per account, across all organisations: that is what keeps the queue honest for everyone.';

  @override
  String get feedbackReviewTitle => 'Give feedback';

  @override
  String get feedbackBugTitle => 'Report a problem';

  @override
  String get feedbackCategory => 'Category';

  @override
  String get feedbackCategoryReview => 'Review';

  @override
  String get feedbackCategoryBug => 'Problem';

  @override
  String get feedbackCategorySuggestion => 'Suggestion';

  @override
  String get feedbackRating => 'Your rating';

  @override
  String get feedbackRatingHint => 'Optional';

  @override
  String get feedbackMessage => 'Your message';

  @override
  String get feedbackMessageHint =>
      'Describe what happened, in a few sentences.';

  @override
  String feedbackMessageCounter(int count) {
    return '$count/1000';
  }

  @override
  String feedbackMessageTooShort(int count) {
    return '$count characters to go.';
  }

  @override
  String get feedbackSubmit => 'Send';

  @override
  String get feedbackSent => 'Thank you, your feedback has been sent.';

  @override
  String get feedbackRateLimited =>
      'You have sent several reports recently. Try again in an hour.';

  @override
  String get feedbackAlreadySent =>
      'You already reported this ticket in this category.';

  @override
  String get feedbackFailed => 'Sending failed. Try again.';

  @override
  String get feedbackPrivacyNote =>
      'Your feedback is tied to your account and is never published.';

  @override
  String get feedbackHistoryTitle => 'My feedback';

  @override
  String get feedbackHistoryEmpty => 'No feedback sent';

  @override
  String get feedbackHistoryEmptyBody =>
      'Your reviews and reports will appear here, with how they are being handled.';

  @override
  String get feedbackStatusReceived => 'Received';

  @override
  String get feedbackStatusRead => 'Read';

  @override
  String get feedbackStatusResolved => 'Resolved';

  @override
  String get contactWhatsApp => 'WhatsApp';

  @override
  String get contactCall => 'Call';

  @override
  String get contactEmail => 'Email';

  @override
  String get contactNoChannel =>
      'No contact method is configured for this organisation.';

  @override
  String get contactOpenFailed => 'Could not open that app.';

  @override
  String get errOfflineDetail =>
      'Check your connection, then try again. Nothing was lost.';

  @override
  String get errTicketActive => 'You already have a ticket in progress.';

  @override
  String get errTicketActiveDetail =>
      'One ticket at a time. Track this one, or cancel it before taking another.';

  @override
  String get errBranchClosed => 'This branch is closed.';

  @override
  String get errBranchClosedDetail =>
      'Tickets can only be taken during opening hours.';

  @override
  String get errDailyLimit => 'Today\'s ticket limit has been reached.';

  @override
  String get errDailyLimitDetail =>
      'Try again tomorrow, or choose another branch.';

  @override
  String get errRateLimited => 'Too many attempts.';

  @override
  String get errRateLimitedDetail => 'Wait a moment before trying again.';

  @override
  String get errGracePeriod => 'Your ticket cannot be resumed yet.';

  @override
  String get errGracePeriodDetail =>
      'The counter has just called you. Wait until the delay ends, then try again.';

  @override
  String get errTicketGone => 'That ticket no longer exists.';

  @override
  String get errTicketGoneDetail =>
      'It may have been closed in the meantime. Take a new one if needed.';

  @override
  String get errServer => 'The service ran into a problem.';

  @override
  String get errServerDetail =>
      'This is not your fault. Try again in a moment.';

  @override
  String get errValidation => 'Some information is invalid.';

  @override
  String get errForbidden => 'This action is not allowed for your account.';

  @override
  String get errUnexpected => 'An unexpected error occurred.';

  @override
  String get errUnexpectedDetail =>
      'Try again. If it persists, report it from the help tab.';

  @override
  String get errInProgress => 'An identical request is already in progress.';

  @override
  String get errTechnicalDetails => 'Technical details';

  @override
  String get actionChooseService => 'Choose a service';

  @override
  String get actionTakeNewTicket => 'Take a ticket';

  @override
  String get actionWait => 'Please wait';

  @override
  String errRateLimitedSeconds(int seconds) {
    return 'Too many attempts. Wait $seconds seconds.';
  }

  @override
  String errIncident(String id) {
    return 'Reference: $id';
  }

  @override
  String get widgetEmptyTitle => 'No ticket';

  @override
  String get widgetEmptyBody => 'Tap to get one';

  @override
  String widgetPosition(int position) {
    return 'Position $position';
  }

  @override
  String widgetEta(int minutes) {
    return '≈ $minutes min';
  }

  @override
  String widgetUpdated(String time) {
    return 'Updated at $time';
  }

  @override
  String get widgetCounterPaused => 'Desk paused';

  @override
  String widgetCounterPausedUntil(String time) {
    return 'Paused until $time';
  }

  @override
  String get moreHomeWidget => 'Home screen widget';

  @override
  String get moreHomeWidgetSubtitle =>
      'Your ticket at a glance, without opening the app';

  @override
  String get homeWidgetPinConfirm =>
      'Confirm the addition in your launcher\'s dialog.';

  @override
  String get homeWidgetPinUnsupported =>
      'Your launcher doesn\'t allow adding the widget from the app. Add it from your home screen.';

  @override
  String get homeWidgetInviteTitle => 'Follow your place from your home screen';

  @override
  String get homeWidgetInviteBody =>
      'Add the TONDE widget to see your number, your place and the wait without opening the app.';

  @override
  String get homeWidgetInviteAccept => 'Add the widget';

  @override
  String get homeWidgetInviteLater => 'Later';

  @override
  String get moreHomeWidgetAdded => 'Already on your home screen';

  @override
  String get homeWidgetAlreadyPlaced =>
      'The widget is already on your home screen. To remove it, touch and hold it.';

  @override
  String get passTitle => 'Your ticket';

  @override
  String get passLive => 'Live';

  @override
  String passTakenAt(String time) {
    return 'Taken at $time';
  }

  @override
  String passEtaClock(String time) {
    return 'Expected around $time';
  }

  @override
  String get passQrEnlarge => 'Enlarge QR code';

  @override
  String get passProgressTitle => 'Your progress';

  @override
  String get passAwaitingCall => 'Waiting to be called';

  @override
  String get passViewDetails => 'View details';

  @override
  String get passOffline => 'Offline';

  @override
  String get scanTitle => 'Scan a paper ticket';

  @override
  String get scanHint => 'Fit the ticket\'s QR code inside the frame';

  @override
  String get scanTorch => 'Torch';

  @override
  String get scanNotTonde => 'This QR code is not a TONDE ticket.';

  @override
  String get scanPermissionTitle => 'Camera access denied';

  @override
  String get scanPermissionBody =>
      'Allow camera access in your phone settings to scan your ticket.';

  @override
  String get scanUnavailable => 'The camera is not available on this device.';

  @override
  String get scannedTitle => 'Paper ticket';

  @override
  String get scannedReadOnly =>
      'Read-only: this ticket is not linked to your account, so you won\'t get alerts. Pull down to refresh.';

  @override
  String get scannedNotFoundTitle => 'Ticket not found';

  @override
  String get scannedNotFoundBody =>
      'This ticket doesn\'t exist or is more than 24 hours old.';

  @override
  String get scanAgain => 'Scan another ticket';

  @override
  String get homeScanAction => 'I have a paper ticket';

  @override
  String closureWaited(int minutes) {
    return '$minutes min wait';
  }

  @override
  String closureAtCounter(int minutes) {
    return '$minutes min at the counter';
  }

  @override
  String get historyTitle => 'My visits';

  @override
  String historyAverageWait(int minutes) {
    return 'Average wait: $minutes min';
  }

  @override
  String get historyServed => 'Served';

  @override
  String get historyCancelled => 'Cancelled';

  @override
  String absentTimeLeft(String remaining) {
    return '$remaining left to get back in line';
  }

  @override
  String get absentLastChance =>
      'Last chance: missing your turn again will cancel your ticket.';

  @override
  String get absentRecoveryRefused =>
      'Repeated absences: you can no longer get back in line. Cancel this ticket to take a new one.';

  @override
  String get forgotPasswordLink => 'Forgot password?';

  @override
  String get forgotPasswordTitle => 'Forgot password';

  @override
  String get forgotPasswordIntro =>
      'Enter your account\'s email address. We\'ll send you a link to choose a new password.';

  @override
  String get forgotPasswordSend => 'Send the link';

  @override
  String get forgotPasswordHaveLink => 'I have the link';

  @override
  String get forgotPasswordSentTitle => 'Check your email';

  @override
  String forgotPasswordSentBody(String email) {
    return 'If an account exists for $email, a link has just been sent there. It is valid for 30 minutes. Check your spam folder, then copy the link and paste it here.';
  }

  @override
  String get forgotPasswordResend => 'Resend or use another address';

  @override
  String get backToLogin => 'Back to sign in';

  @override
  String get resetPasswordTitle => 'New password';

  @override
  String get resetPasswordIntro =>
      'Paste the link you received by email, then choose your new password.';

  @override
  String get resetPasswordIntroFromLink => 'Choose your new password.';

  @override
  String get resetLinkDetected => 'Reset link recognised';

  @override
  String get resetTokenLabel => 'Link received by email';

  @override
  String get resetPasteLink => 'Paste the link';

  @override
  String get resetTokenInvalidFormat =>
      'This isn\'t a Tonde reset link. Copy the whole link from the email.';

  @override
  String get newPasswordLabel => 'New password';

  @override
  String get newPasswordHelper => 'At least 8 characters.';

  @override
  String get confirmPasswordLabel => 'Confirm password';

  @override
  String get passwordsDoNotMatch => 'The two passwords don\'t match.';

  @override
  String get passwordTooLong => 'Password too long: 72 bytes at most.';

  @override
  String get resetTokenExpired =>
      'This link has expired or was already used. Request a new one: it stays valid for 30 minutes.';

  @override
  String get resetPasswordNotSet =>
      'This account signs in without a password (SMS code). Use your phone number to sign in.';

  @override
  String get resetRequestNewLink => 'Request a new link';

  @override
  String get resetPasswordSubmit => 'Save password';

  @override
  String get passwordResetDone =>
      'Password changed. Sign in with the new one; your other devices have been signed out.';

  @override
  String get agencyMessageTitle => 'Message from the branch';

  @override
  String agencyMessageFrom(String agency) {
    return 'Message · $agency';
  }

  @override
  String get paperTicketNote =>
      'Paper ticket added to your account. Keep the paper: the counter may ask for it.';

  @override
  String get scannedPaperNotClaimable =>
      'Paper ticket already linked to an account, or closed. Read-only: you won\'t get alerts for this ticket.';

  @override
  String scannedIsYours(String number) {
    return 'This is your ticket $number: it is already tracked in the app.';
  }

  @override
  String get claimOpenMyTicket => 'Open my ticket';

  @override
  String get claimDone => 'Ticket added: you\'ll be alerted when called.';

  @override
  String get claimBody =>
      'This paper ticket isn\'t linked to any account. Add it to follow your place and be alerted when called, even away from the counter.';

  @override
  String get claimButton => 'Add to my account';

  @override
  String claimAlreadyActive(String number) {
    return 'You\'re already following ticket $number. Cancel it first to add this one.';
  }

  @override
  String get claimNotClaimable =>
      'This ticket can no longer be added: it is already linked to an account or no longer active.';

  @override
  String get claimOffline =>
      'No connection. Adding to your account needs the internet; try again once connected.';

  @override
  String get claimFailed => 'Adding failed. Try again in a moment.';

  @override
  String homeGreeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get moreAccountSubtitle => 'Photo, name and contact details';

  @override
  String get organizationsTitle => 'Organizations';

  @override
  String get stateLabel => 'Status';

  @override
  String get stateNext => 'You\'re next';

  @override
  String get stateCalledValue => 'Called now';

  @override
  String stateCalledBody(String counter) {
    return 'Go to $counter with your ticket.';
  }

  @override
  String get stateCounterOnScreen => 'See the call screen';

  @override
  String get stateAtCounterTitle => 'You\'re at the counter';

  @override
  String get stateAtCounterValue => 'At the counter';

  @override
  String stateAtCounterBody(String counter) {
    return 'You\'re being served at $counter.';
  }

  @override
  String get stateAtCounterBodyNoCounter => 'You\'re being served.';

  @override
  String get stateAbsentBody => 'Your number was called while you were away.';

  @override
  String get stateDoneBody =>
      'Thanks for your visit. You can take a new ticket at any time.';

  @override
  String get stateCancelledBody => 'This ticket is no longer in the queue.';

  @override
  String get showMyTicket => 'Show my ticket';

  @override
  String get notifNextTitle => 'You\'re next!';

  @override
  String notifNextBody(String number) {
    return 'Ticket $number will be called next. Stay close to the counters.';
  }

  @override
  String get notifCounterChangedTitle => 'Counter changed';

  @override
  String notifCounterChangedBody(String number, String counter) {
    return 'Ticket $number is now expected at $counter.';
  }

  @override
  String get notifCancelledTitle => 'Your ticket was cancelled';

  @override
  String notifCancelledBody(String number) {
    return 'Ticket $number is no longer in the queue. Take a new ticket if needed.';
  }

  @override
  String liveAheadTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people ahead of you',
      one: '1 person ahead of you',
    );
    return '$_temp0';
  }

  @override
  String liveTicketLine(String number, String detail) {
    return 'Ticket $number · $detail';
  }

  @override
  String liveEta(int minutes) {
    return 'about $minutes min wait';
  }

  @override
  String get legalSection => 'Legal information';

  @override
  String get legalPrivacy => 'Privacy policy';

  @override
  String get legalTerms => 'Terms of use';

  @override
  String get legalNotice => 'Legal notice';

  @override
  String get legalLicenses => 'Licenses';

  @override
  String get legalOpenError => 'Unable to open this page.';

  @override
  String get deleteAccount => 'Delete my account';

  @override
  String get deleteAccountConfirmTitle => 'Permanently delete my account?';

  @override
  String get deleteAccountConfirmBody =>
      'Your personal data will be anonymized, your current ticket cancelled and your session closed. Enter your password to confirm.';

  @override
  String get deleteAccountSecret => 'Password';

  @override
  String get deleteAccountConfirm => 'Delete permanently';

  @override
  String get deleteAccountSuccess => 'Account deleted.';

  @override
  String deleteAccountError(String reason) {
    return 'Deletion failed: $reason';
  }

  @override
  String get deleteAccountBadPassword => 'Incorrect or missing password.';

  @override
  String get deleteAccountNeedsSupport =>
      'This account has no password. Contact TONDE support to delete it.';

  @override
  String get featureComingSoon => 'Coming soon';

  @override
  String get comingSoonPasswordReset =>
      'Forgot password will be available in a future version.';

  @override
  String get comingSoonEmailVerification =>
      'Email address verification will be available in a future version.';

  @override
  String get comingSoonPhoneOtp =>
      'Sign in with an SMS code will be available in a future version.';

  @override
  String get phoneSignInTitle => 'Sign in with SMS';

  @override
  String get phoneSignInSubtitle =>
      'Enter your phone number and we\'ll send you a 6-digit code.';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get otpLabel => 'Verification code';

  @override
  String get sendOtpButton => 'Send the code';

  @override
  String get otpRequestedTitle => 'Code sent';

  @override
  String otpRequestedBody(String phone) {
    return 'A 6-digit code was just sent to $phone. Enter it to sign in.';
  }

  @override
  String get otpVerifyButton => 'Sign in';

  @override
  String get otpResend => 'Resend the code';

  @override
  String otpResendIn(String seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get otpInvalid => 'The code is incorrect or has expired.';

  @override
  String otpRateLimited(String seconds) {
    return 'Too many attempts. Try again in $seconds s.';
  }

  @override
  String get emailVerificationTitle => 'Verify your email';

  @override
  String emailVerificationBody(String email) {
    return 'We sent a message to $email. Confirm your address to activate your account.';
  }

  @override
  String get emailVerificationResend => 'Resend the email';

  @override
  String get emailVerificationCheck => 'I\'ve verified my address';

  @override
  String get registerVerificationNote =>
      'No email verification right now: your account is created immediately.';

  @override
  String get notifMarkAllRead => 'Mark all as read';

  @override
  String get notifClearAll => 'Clear all';

  @override
  String get notifSectionToday => 'Today';

  @override
  String get notifSectionYesterday => 'Yesterday';

  @override
  String get notifSectionEarlier => 'Earlier';

  @override
  String get notifAllRead => 'All caught up';

  @override
  String get onboardingTitleCall => 'We call you at the counter.';

  @override
  String get onboardingBodyCall =>
      'Your phone rings full screen the moment your number is called, even if you\'re in another app.';

  @override
  String get phoneInvalid => 'Invalid phone number.';

  @override
  String get otpLengthInvalid => 'The code must be 6 digits.';

  @override
  String get rdvNewBooking => 'New booking';

  @override
  String get rdvNewBookingTitle => 'New booking';

  @override
  String get rdvStepAgency => 'Agency';

  @override
  String get rdvStepService => 'Service';

  @override
  String get rdvStepSlot => 'Slot';

  @override
  String get rdvPickDate => 'Pick a date';

  @override
  String get rdvNoAgency => 'No agency available.';

  @override
  String get rdvNoService => 'No service available for this agency.';

  @override
  String get rdvNoSlots => 'No slots for this day. Try another date.';

  @override
  String get rdvSlotFull => 'Full';

  @override
  String get rdvSlotRemaining => 'Places left';

  @override
  String get rdvBookingConfirmed => 'Booking confirmed';

  @override
  String get rdvBookingConfirmedBody =>
      'Your appointment has been booked. You\'ll find it in the Appointments tab.';

  @override
  String get rdvBookingFailed => 'Booking failed';

  @override
  String get rdvDetailTitle => 'Appointment details';

  @override
  String get rdvViewDetail => 'View details';

  @override
  String get rdvDuration => 'Duration';

  @override
  String get rdvMinutesUnit => 'min';

  @override
  String get rdvCreatedOn => 'Created on';

  @override
  String get rdvReminderSent => 'Reminder sent';

  @override
  String get rdvCancelledOn => 'Cancelled on';

  @override
  String get rdvSlotClosed => 'Closed';

  @override
  String get rdvVisitor => 'Visitor';

  @override
  String get rdvSectionWhen => 'When';

  @override
  String get rdvToday => 'Today';

  @override
  String get rdvTomorrow => 'Tomorrow';

  @override
  String get rdvNoSlotsHint => 'Try another day or another agency.';

  @override
  String get rdvCancelConfirmBody =>
      'Do you really want to cancel this appointment? The slot will be released immediately.';

  @override
  String get rdvCancelConfirmYes => 'Cancel';

  @override
  String get rdvCancelConfirmNo => 'Keep';

  @override
  String get rdvCancelled => 'Appointment cancelled';

  @override
  String get rdvCancelFailed => 'Could not cancel';

  @override
  String get rdvClosedNotice =>
      'This appointment is closed. You can no longer cancel it.';

  @override
  String get rdvUpcomingNotice =>
      'Your appointment is confirmed. Show up at the agency at the slot time.';

  @override
  String get rdvStepDate => 'Date';

  @override
  String get rdvChooseDateHint => 'Choose a date first to see the slots.';

  @override
  String get rdvContinue => 'Continue';

  @override
  String get rdvChooseSlotHint => 'Choose a slot to continue.';

  @override
  String get rdvSummaryDate => 'Date';

  @override
  String get rdvBack => 'Back';

  @override
  String get rdvConfirmTitle => 'Summary';

  @override
  String get rdvConfirmSummary => 'Check the details before confirming.';

  @override
  String get rdvConfirmBook => 'Confirm booking';

  @override
  String get rdvHistoryTab => 'History';

  @override
  String get rdvUpcomingTab => 'Upcoming';

  @override
  String get rdvEmptyHistoryTitle => 'No past bookings';

  @override
  String get rdvEmptyHistoryMessage =>
      'Your completed or cancelled bookings will appear here.';

  @override
  String get rdvErrorTitle => 'Unable to load';

  @override
  String get rdvSlotDuration => 'Duration';

  @override
  String get rdvSummaryAgency => 'Agency';

  @override
  String get rdvSummaryService => 'Service';

  @override
  String get rdvSummarySlot => 'Slot';

  @override
  String get rdvErrorHint => 'Check your connection and try again.';

  @override
  String get rdvEmptyHistoryAction => 'New booking';

  @override
  String get rdvBookingPendingTitle => 'Request sent';

  @override
  String get rdvBookingPendingBody =>
      'Your request is awaiting confirmation by the agency. You will find it in the Appointments tab.';

  @override
  String get rdvSummaryAddress => 'Address';

  @override
  String get rdvCalendarSelectedLabel => 'Selected date';

  @override
  String get rdvCalendarLegendAvailable => 'Available';

  @override
  String get rdvCalendarLegendClosed => 'Closed';

  @override
  String get rdvCalendarLegendUnknown => 'Availability not provided';

  @override
  String get rdvCalendarEmptyMonth => 'No date available this month.';

  @override
  String get rdvModeMine => 'My appointments';

  @override
  String get rdvModeSlots => 'Slots';

  @override
  String get rdvReferenceCode => 'Appointment code';

  @override
  String get rdvArrivalNotice =>
      'Arrive 10 min before your slot at reception or show your QR code';

  @override
  String get rdvDirections => 'Directions';

  @override
  String get rdvReschedule => 'Reschedule';

  @override
  String get rdvRescheduleTitle => 'Reschedule appointment';

  @override
  String get rdvRescheduleSuccess => 'Appointment rescheduled';

  @override
  String get rdvRescheduleFailed => 'Reschedule failed';

  @override
  String get rdvConvertToTicket => 'Convert to ticket on arrival';

  @override
  String get rdvConvertSuccess => 'Ticket created in the queue';

  @override
  String get rdvConvertTicketNumber => 'Your ticket number';

  @override
  String get rdvViewMyTicket => 'View my ticket';

  @override
  String get rdvConvertFailed => 'Cannot convert this appointment';

  @override
  String get rdvCancelShort => 'Cancel';

  @override
  String get rdvFlowTitle => 'Book an appointment';

  @override
  String get rdvStep1Title => 'Institution, branch and service';

  @override
  String get rdvStep2Title => 'Date and time';

  @override
  String get rdvStep3Title => 'Your details';

  @override
  String get rdvStep4Title => 'Appointment confirmed';

  @override
  String get rdvStepShort1 => 'Service';

  @override
  String get rdvStepShort2 => 'Slot';

  @override
  String get rdvStepShort3 => 'Details';

  @override
  String get rdvStepShort4 => 'Confirmed';

  @override
  String get rdvInstitutionLabel => 'Institution';

  @override
  String get rdvChooseInstitutionHint => 'Select an institution to start';

  @override
  String get rdvAvgDurationLabel => 'Average duration';

  @override
  String get rdvDocumentsHint => 'ID card and file reference if requested.';

  @override
  String get rdvMorning => 'Morning';

  @override
  String get rdvAfternoon => 'Afternoon';

  @override
  String get rdvSlotAvailable => 'Available';

  @override
  String get rdvUpdatedJustNow => 'Slots updated just now';

  @override
  String get rdvSlotsFromCache => 'Offline — showing last known slots';

  @override
  String get rdvNoSlotsThisWeek => 'No slots available this week';

  @override
  String get rdvTakeOnSiteTicket => 'Get an on-site ticket';

  @override
  String get rdvNotifyIfSlotOpens => 'Notify me if a slot opens up';

  @override
  String get rdvAlertSubscribed =>
      'You\'ll be notified via the bell when a slot opens.';

  @override
  String get rdvAlertAlreadyOpenNow =>
      'Slots are already available — pick a date directly.';

  @override
  String get rdvAlertFailed => 'Could not save the alert right now';

  @override
  String get rdvFullNameLabel => 'Full name';

  @override
  String get rdvPhoneLabel => 'Phone';

  @override
  String get rdvNotesLabel => 'Reason or notes (optional)';

  @override
  String get rdvAddToCalendar => 'Add to phone calendar';

  @override
  String get rdvAddedToCalendar => 'Event added to calendar';

  @override
  String get rdvCalendarAddFailed => 'Could not open phone calendar';

  @override
  String get rdvViewMyRdv => 'View my appointments';

  @override
  String get rdvShareReceipt => 'Share / export receipt';

  @override
  String get rdvReceiptTitle => 'Appointment receipt';

  @override
  String get rdvErrSlotFull => 'This slot was just taken. Pick another one.';

  @override
  String get rdvErrAlreadyActive =>
      'You already have an active appointment for this service.';

  @override
  String get rdvErrNotCancellable =>
      'This appointment can no longer be cancelled.';

  @override
  String get rdvErrNotToday =>
      'Conversion to ticket is only possible on the day of the appointment.';

  @override
  String get rdvErrNotConfirmed =>
      'Only a confirmed appointment can be turned into a ticket.';

  @override
  String get rdvErrOfflineRetry =>
      'No connection. Check your network and try again.';

  @override
  String get rdvErrForbidden => 'Action not allowed for this account.';

  @override
  String get rdvSearchSlotsHint => 'Search institution or service';

  @override
  String get rdvChipThisWeek => 'This week';

  @override
  String get rdvChipSectorUniversity => 'University';

  @override
  String get rdvProximityChip => 'Nearby';

  @override
  String get rdvProximityUnavailable =>
      'Location unavailable — showing without distance';

  @override
  String get rdvBadgeOpen => 'Slots open';

  @override
  String get rdvBadgeFullWeek => 'Full this week';

  @override
  String get rdvExplorerEmpty => 'No service matches your search';

  @override
  String get rdvSeeSlotsCta => 'View slots / Book appointment';

  @override
  String get rdvTakeTicketCta => 'Get a ticket';

  @override
  String get rdvSlotSelectorTitle => 'Choose a slot';

  @override
  String get rdvMyOrgsFilterAll => 'All';

  @override
  String get rdvAgencyLabel => 'Branch';

  @override
  String get rdvPendingInfoShort => 'Confirmed by the branch within 15 min max';

  @override
  String get rdvSlotGridEmptyDay => 'No slots on this date';

  @override
  String rdvUpdatedAgo(int minutes) {
    return 'Slots updated $minutes min ago';
  }

  @override
  String rdvFreeTomorrowAt(String time) {
    return 'Free tomorrow at $time';
  }

  @override
  String rdvFreeTodayAt(String time) {
    return 'Free today at $time';
  }

  @override
  String rdvFreeOnDateAt(String date, String time) {
    return 'Free on $date at $time';
  }

  @override
  String rdvSlotsTodayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count slots today',
      one: '1 slot today',
    );
    return '$_temp0';
  }

  @override
  String get rdvRequirementsLabel => 'Requirements';

  @override
  String get rdvReminderScheduled =>
      'Reminder scheduled 10 min before your appointment';

  @override
  String get rdvPreparingTicket => 'Creating your ticket…';

  @override
  String get rdvDirectionsUnavailable =>
      'Directions unavailable for this branch';

  @override
  String get explorerByInstitution => 'By institution';

  @override
  String get explorerByService => 'By service';

  @override
  String get explorerOpenNow => 'Open now';

  @override
  String get institutionViewCta => 'About business';

  @override
  String get orgHoursTab => 'Hours';

  @override
  String get orgInfoTab => 'Info';

  @override
  String get orgClosedDay => 'Closed';

  @override
  String get orgTodaySuffix => '(today)';

  @override
  String get nextSlotShortLabel => 'Next slot';

  @override
  String serviceDocsCount(int count) {
    return '$count docs';
  }

  @override
  String moreServicesCount(int count) {
    return '+$count more';
  }

  @override
  String get servicePrepareTitle => 'Documents to bring';

  @override
  String serviceDocsReady(int done, int total) {
    return '$done/$total ready';
  }

  @override
  String get serviceDocsEmptyHint =>
      'No specific documents listed. Bring a valid ID just in case.';

  @override
  String get serviceHowItWorksTitle => 'How it works';

  @override
  String get serviceGeneralFlowNote =>
      'Arrive with your ticket or QR code at reception. Staff will check your documents before serving you.';

  @override
  String queueNowCount(int count) {
    return '$count in queue right now';
  }

  @override
  String get noOpenInstitutionsNow => 'No institutions open right now';

  @override
  String get serviceChooseSlotCta => 'Slots & booking';

  @override
  String get rdvCarouselHint => 'Swipe or tap to select a day';

  @override
  String get rdvSeeCalendar => 'View calendar';

  @override
  String get explorerFiltersTitle => 'Filters and view';

  @override
  String get explorerResetFilters => 'Reset';

  @override
  String get rdvSelectSlotTitle => 'Select a time slot';

  @override
  String rdvSlotPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spots',
      one: '1 spot',
    );
    return '$_temp0';
  }
}
