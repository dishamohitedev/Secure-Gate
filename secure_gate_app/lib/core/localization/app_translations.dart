import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/providers.dart';

class AppTranslations {
  final String languageCode;

  AppTranslations(this.languageCode);

  static final Map<String, Map<String, String>> _strings = {
    'en': {
      'appName': 'Secure Gate',
      'tagline': 'Smart Society & Gate Management',
      'chooseRole': 'Choose your role to continue',
      'securityGuard': 'Security Guard',
      'societyResident': 'Society Resident',
      'societyAdmin': 'Society Admin',
      'guard': 'Security Guard',
      'resident': 'Society Resident',
      'admin': 'Society Admin',
      'login': 'Sign In',
      'logout': 'Sign Out',
      'username': 'Username',
      'password': 'Password',
      'navOverview': 'Overview',
      'navEntry': 'Entry',
      'navPreReg': 'Pre-Register',
      'navLogbook': 'Logbook',
      'navAlerts': 'Alerts',
      'navLockers': 'Lockers',
      'navBlacklist': 'Blacklist',
      'navAnalytics': 'Analytics',
      'navEmergency': 'Emergency',
      'navVendors': 'Vendors',
      'trustedVendors': 'Trusted Vendors',
      'statToday': "Today's Entries",
      'statActive': 'Active Visitors',
      'statAlerts': 'Security Alerts',
      'statTotal': 'Total Logs',
      'pendingBannerTitle': 'Visitors waiting for gate exit confirmation',
      'pendingBannerSub': 'Residents have marked them leaving — confirm when they exit the gate.',
      'pendingApprovals': 'Gate Approvals',
      'pendingApprovalsSub': 'Waiting for residents to approve or deny walk-in requests.',
      'confirmGateExit': 'Confirm Gate Exit',
      'recentActivity': 'Recent Activity',
      'visitorEntry': 'Visitor Entry',
      'walkInSubtitle': 'Register walk-in visitors — resident approval required',
      'newWalkIn': 'New Walk-in Visitor',
      'lblVisName': 'Visitor Name',
      'lblVisPhone': 'Phone Number',
      'lblFlat': 'Flat No.',
      'lblPurpose': 'Purpose',
      'selectPurpose': 'Select purpose...',
      'sendApprovalReq': 'Send Approval Request to Resident',
      'verifyOtp': 'Verify Pre-Registered OTP',
      'verifyOtpSub': 'If a visitor shows an OTP from a resident, enter it here to verify and grant entry.',
      'lblOtp': 'OTP Code',
      'verifyBtn': 'Verify OTP',
      'approvalQueue': 'Walk-in Approval Queue',
      'noRequests': 'No walk-in requests sent yet.',
      'logbook': 'Visitor Logbook',
      'logSubtitle': 'Complete visitor records',
      'securityAlerts': 'System Alerts',
      'smartLockers': 'My Delivery Lockers',
      'lockersTitle': 'Smart Lockers',
      'lockerSub': 'Delivery locker management',
      'lockerStatus': 'Locker Status',
      'lockerHint': 'Tap an available locker to assign a delivery',
      'emergency': 'Emergency',
      'emergencyTitle': 'Emergency Alert',
      'greeting': 'Welcome',
      'preRegisterVisitor': 'Pre-Register Visitor',
      'generateOtp': 'Generate an OTP to share with your expected visitor',
      'registerExpectedVisitor': 'Register Expected Visitor',
      'visitorFullName': "Visitor's full name",
      'visitorPhone': '10-digit phone number',
      'expectedDate': 'Expected Date',
      'expectedTime': 'Expected Time',
      'generateOtpBtn': 'Generate OTP & Pre-Register',
      'shareOtpMsg': 'Share this OTP with your visitor:',
      'validUntilScheduled': 'Valid until the scheduled time',
      'preRegisteredVisitors': 'Your Pre-Registered Visitors',
      'noPrereg': 'No pre-registered visitors yet.',
      'walkInApprovalRequests': 'Walk-in Approval Requests',
      'noPendingRequests': 'No pending visitor approvals at the gate.',
      'noPackages': 'No packages waiting for collection.',
      'addVisitorBtn': 'Add Visitor',
      'searchPlaceholder': 'Search name, flat, phone, purpose...',
      'statusLabel': 'Status',
      'purposeLabel': 'Purpose',
      'dateLabel': 'Date',
      'clearFilters': 'Clear Filters',
      'markLeftFlat': 'Mark Left Flat',
      'markExited': 'Mark Exited',
      'settings': 'Settings',
      'appearance': 'Appearance & Display',
      'darkMode': 'Dark Mode',
      'language': 'Language (भाषा)',
      'securityPrivacy': 'Security & Privacy',
      'biometricLock': 'Biometric App Lock',
      'serverConnection': 'Server Connection',
      'refresh': 'Refresh',
      'rateVendor': 'Rate Vendor',
      'all': 'All',
      'inside': 'Inside',
      'exited': 'Exited',
      'leftFlat': 'Left Flat',
      'sosHold': 'Hold to Send SOS',
    },
    'hi': {
      'appName': 'सिक्योर गेट',
      'tagline': 'स्मार्ट सोसायटी और गेट प्रबंधन',
      'chooseRole': 'जारी रखने के लिए अपनी भूमिका चुनें',
      'securityGuard': 'सुरक्षा गार्ड',
      'societyResident': 'सोसायटी निवासी',
      'societyAdmin': 'सोसायटी एडमिन',
      'guard': 'सुरक्षा गार्ड',
      'resident': 'सोसायटी निवासी',
      'admin': 'सोसायटी एडमिन',
      'login': 'साइन इन करें',
      'logout': 'साइन आउट',
      'username': 'उपयोगकर्ता नाम',
      'password': 'पासवर्ड',
      'navOverview': 'डैशबोर्ड',
      'navEntry': 'प्रवेश',
      'navPreReg': 'पहले से दर्ज',
      'navLogbook': 'रजिस्टर',
      'navAlerts': 'अलर्ट्स',
      'navLockers': 'लॉकर',
      'navBlacklist': 'ब्लॉक सूची',
      'navAnalytics': 'आंकड़े',
      'navEmergency': 'आपातकाल',
      'navVendors': 'विक्रेता',
      'trustedVendors': 'विश्वसनीय विक्रेता',
      'statToday': 'आज के मेहमान',
      'statActive': 'अभी अंदर हैं',
      'statAlerts': 'सुरक्षा अलर्ट',
      'statTotal': 'कुल रिकॉर्ड',
      'pendingBannerTitle': 'गेट से जाने की पुष्टि के लिए इंतजार',
      'pendingBannerSub': 'निवासियों ने जाने का संकेत दिया है — गेट से बाहर निकलने पर पुष्टि करें।',
      'pendingApprovals': 'गेट से अनुमोदन',
      'pendingApprovalsSub': 'सीधे आने वाले मेहमानों के लिए निवासी के अनुमोदन का इंतजार।',
      'confirmGateExit': 'गेट निकास पुष्टि करें',
      'recentActivity': 'हाल की गतिविधि',
      'visitorEntry': 'मेहमान प्रवेश',
      'walkInSubtitle': 'सीधे आने वाले मेहमान दर्ज करें — निवासी की अनुमति जरूरी',
      'newWalkIn': 'नया मेहमान',
      'lblVisName': 'मेहमान का नाम',
      'lblVisPhone': 'फ़ोन नंबर',
      'lblFlat': 'फ्लैट नं.',
      'lblPurpose': 'उद्देश्य',
      'selectPurpose': 'उद्देश्य चुनें...',
      'sendApprovalReq': 'निवासी को अनुमति अनुरोध भेजें',
      'verifyOtp': 'ओटीपी कोड जांचें',
      'verifyOtpSub': 'यदि मेहमान के पास पहले से कोड है, तो यहां दर्ज करके प्रवेश दें।',
      'lblOtp': 'ओटीपी कोड',
      'verifyBtn': 'ओटीपी सत्यापित करें',
      'approvalQueue': 'अनुमोदन कतार',
      'noRequests': 'अभी तक कोई अनुरोध नहीं भेजा गया।',
      'logbook': 'आगंतुक रजिस्टर',
      'logSubtitle': 'सभी आगंतुकों का पूरा रिकॉर्ड',
      'securityAlerts': 'सुरक्षा अलर्ट',
      'smartLockers': 'मेरे पार्सल लॉकर',
      'lockersTitle': 'स्मार्ट लॉकर',
      'lockerSub': 'डिलीवरी लॉकर प्रबंधन',
      'lockerStatus': 'लॉकर की स्थिति',
      'lockerHint': 'डिलीवरी असाइन करने के लिए खाली लॉकर पर टैप करें',
      'emergency': 'आपातकाल',
      'emergencyTitle': 'आपातकालीन चेतावनी',
      'greeting': 'नमस्ते',
      'preRegisterVisitor': 'मेहमान पहले से दर्ज करें',
      'generateOtp': 'आने वाले मेहमान के लिए ओटीपी कोड बनाएं',
      'registerExpectedVisitor': 'अपेक्षित आगंतुक दर्ज करें',
      'visitorFullName': 'मेहमान का पूरा नाम',
      'visitorPhone': '10 अंकों का फोन नंबर',
      'expectedDate': 'अपेक्षित तिथि',
      'expectedTime': 'अपेक्षित समय',
      'generateOtpBtn': 'ओटीपी बनाएं और दर्ज करें',
      'shareOtpMsg': 'यह ओटीपी अपने मेहमान के साथ साझा करें:',
      'validUntilScheduled': 'निर्धारित समय तक मान्य',
      'preRegisteredVisitors': 'आपके पहले से दर्ज आगंतुक',
      'noPrereg': 'अभी कोई पूर्व-पंजीकृत मेहमान नहीं है।',
      'walkInApprovalRequests': 'सीधे आने वाले मेहमानों के अनुरोध',
      'noPendingRequests': 'गेट पर कोई लंबित आगंतुक अनुमोदन नहीं है।',
      'noPackages': 'संग्रह के लिए कोई पार्सल उपलब्ध नहीं है।',
      'addVisitorBtn': 'मेहमान जोड़ें',
      'searchPlaceholder': 'नाम, फ्लैट, फोन, उद्देश्य खोजें...',
      'statusLabel': 'स्थिति',
      'purposeLabel': 'उद्देश्य',
      'dateLabel': 'तारीख',
      'clearFilters': 'फ़िल्टर हटाएं',
      'markLeftFlat': 'फ्लैट से निकले',
      'markExited': 'गेट से बाहर',
      'settings': 'सेटिंग्स',
      'appearance': 'दिखावट और थीम',
      'darkMode': 'डार्क मोड',
      'language': 'भाषा (Language)',
      'securityPrivacy': 'सुरक्षा और गोपनीयता',
      'biometricLock': 'बायोमेट्रिक ऐप लॉक',
      'serverConnection': 'सर्वर कनेक्शन',
      'refresh': 'रिफ्रेश',
      'rateVendor': 'रेटिंग दें',
      'all': 'सभी',
      'inside': 'अंदर हैं',
      'exited': 'बाहर गए',
      'leftFlat': 'फ्लैट छोड़ा',
      'sosHold': 'एसओएस भेजने के लिए दबाए रखें',
    },
    'mr': {
      'appName': 'सिक्युअर गेट',
      'tagline': 'स्मार्ट सोसायटी आणि गेट व्यवस्थापन',
      'chooseRole': 'पुढे जाण्यासाठी आपली भूमिका निवडा',
      'securityGuard': 'सुरक्षा रक्षक',
      'societyResident': 'सोसायटी रहिवासी',
      'societyAdmin': 'सोसायटी व्यवस्थापक (Admin)',
      'guard': 'सुरक्षा रक्षक',
      'resident': 'सोसायटी रहिवासी',
      'admin': 'सोसायटी व्यवस्थापक',
      'login': 'साइन इन करा',
      'logout': 'साइन आउट',
      'username': 'वापरकर्ता नाव',
      'password': 'पासवर्ड',
      'navOverview': 'डॅशबोर्ड',
      'navEntry': 'नोंदणी',
      'navPreReg': 'आधीच नोंद',
      'navLogbook': 'नोंदवही',
      'navAlerts': 'इशारे',
      'navLockers': 'लॉकर',
      'navBlacklist': 'काळ्या यादी',
      'navAnalytics': 'आकडेवारी',
      'navEmergency': 'आपत्कालीन',
      'navVendors': 'विक्रेते',
      'trustedVendors': 'विश्वासू विक्रेते',
      'statToday': 'आजचे पाहुणे',
      'statActive': 'सध्या आत आहेत',
      'statAlerts': 'सुरक्षा इशारे',
      'statTotal': 'एकूण नोंदी',
      'pendingBannerTitle': 'गेटवरून बाहेर पडण्याची पुष्टी बाकी',
      'pendingBannerSub': 'रहिवाशांनी पाहुणे निघाल्याचे सांगितले — गेटवरून बाहेर जाताच पुष्टी करा.',
      'pendingApprovals': 'गेट मंजुरी',
      'pendingApprovalsSub': 'थेट आलेल्या पाहुण्यांसाठी रहिवाशांच्या मंजुरीची प्रतीक्षा.',
      'confirmGateExit': 'गेट बाहेर पडल्याची नोंद',
      'recentActivity': 'नुकतीच झालेली नोंद',
      'visitorEntry': 'पाहुण्यांची नोंद',
      'walkInSubtitle': 'थेट आलेल्या पाहुण्यांची नोंद करा — रहिवाशांची मंजुरी आवश्यक',
      'newWalkIn': 'नवीन पाहुणे',
      'lblVisName': 'पाहुण्याचे नाव',
      'lblVisPhone': 'फोन नंबर',
      'lblFlat': 'फ्लॅट क्र.',
      'lblPurpose': 'कारण',
      'selectPurpose': 'कारण निवडा...',
      'sendApprovalReq': 'रहिवाशाला मंजुरीची विनंती पाठवा',
      'verifyOtp': 'ओटीपी कोड तपासा',
      'verifyOtpSub': 'पाहुण्याने आधीचा कोड दाखवल्यास येथे प्रविष्ट करून प्रवेश द्या.',
      'lblOtp': 'ओटीपी कोड',
      'verifyBtn': 'ओटीपी तपासा',
      'approvalQueue': 'मंजुरी यादी',
      'noRequests': 'अद्याप कोणतीही विनंती पाठवली नाही.',
      'logbook': 'नोंदवही (लॉगबुक)',
      'logSubtitle': 'सर्व पाहुण्यांची संपूर्ण नोंद',
      'securityAlerts': 'सुरक्षा इशारे',
      'smartLockers': 'माझे पार्सल लॉकर',
      'lockersTitle': 'स्मार्ट लॉकर',
      'lockerSub': 'डिलिव्हरी लॉकर व्यवस्थापन',
      'lockerStatus': 'लॉकरची स्थिती',
      'lockerHint': 'पार्सल ठेवण्यासाठी मोकळ्या लॉकरवर टॅप करा',
      'emergency': 'आपत्कालीन',
      'emergencyTitle': 'आपत्कालीन इशारा',
      'greeting': 'स्वागत आहे',
      'preRegisterVisitor': 'पाहुण्यांची आधीच नोंद करा',
      'generateOtp': 'येणाऱ्या पाहुण्यांसाठी ओटीपी कोड तयार करा',
      'registerExpectedVisitor': 'अपेक्षित पाहुण्यांची नोंद करा',
      'visitorFullName': 'पाहुण्याचे संपूर्ण नाव',
      'visitorPhone': '10 अंकी फोन नंबर',
      'expectedDate': 'अपेक्षित तारीख',
      'expectedTime': 'अपेक्षित वेळ',
      'generateOtpBtn': 'ओटीपी तयार करा आणि नोंद करा',
      'shareOtpMsg': 'हा ओटीपी आपल्या पाहुण्याला पाठवा:',
      'validUntilScheduled': 'ठरलेल्या वेळेपर्यंत वैध',
      'preRegisteredVisitors': 'तुमचे आधीच नोंदवलेले पाहुणे',
      'noPrereg': 'कोणतेही आधी नोंदवलेले पाहुणे नाहीत.',
      'walkInApprovalRequests': 'थेट आलेल्या पाहुण्यांची मंजुरी',
      'noPendingRequests': 'गेटवर कोणतीही प्रलंबित मंजुरी नाही.',
      'noPackages': 'स्वीकारण्यासाठी कोणतेही पार्सल उपलब्ध नाही.',
      'addVisitorBtn': 'पाहुणे जोडा',
      'searchPlaceholder': 'नाव, फ्लॅट, फोन, कारण शोधा...',
      'statusLabel': 'स्थिती',
      'purposeLabel': 'कारण',
      'dateLabel': 'तारीख',
      'clearFilters': 'फिल्टर साफ करा',
      'markLeftFlat': 'फ्लॅट सोडल्याची नोंद',
      'markExited': 'गेटबाहेर पडल्याची नोंद',
      'settings': 'सेटिंग्ज',
      'appearance': 'स्वरूप आणि थीम',
      'darkMode': 'डार्क मोड',
      'language': 'भाषा (Language)',
      'securityPrivacy': 'सुरक्षा आणि गोपनीयता',
      'biometricLock': 'बायोमेट्रिक लॉक',
      'serverConnection': 'सर्व्हर कनेक्शन',
      'refresh': 'रिफ्रेश करा',
      'rateVendor': 'रेटिंग द्या',
      'all': 'सर्व',
      'inside': 'आत आहेत',
      'exited': 'बाहेर पडले',
      'leftFlat': 'फ्लॅट सोडला',
      'sosHold': 'एसओएस पाठवण्यासाठी दाबून ठेवा',
    },
  };

  String get(String key) {
    return _strings[languageCode]?[key] ??
        _strings['en']?[key] ??
        key;
  }

  // Getters
  String get appName => get('appName');
  String get tagline => get('tagline');
  String get chooseRole => get('chooseRole');
  String get securityGuard => get('securityGuard');
  String get societyResident => get('societyResident');
  String get societyAdmin => get('societyAdmin');
  String get guard => get('guard');
  String get resident => get('resident');
  String get admin => get('admin');
  String get login => get('login');
  String get logout => get('logout');
  String get username => get('username');
  String get password => get('password');
  String get overview => get('navOverview');
  String get entry => get('navEntry');
  String get preRegister => get('navPreReg');
  String get logbook => get('navLogbook');
  String get alerts => get('navAlerts');
  String get lockers => get('navLockers');
  String get vendors => get('navVendors');
  String get trustedVendors => get('trustedVendors');
  String get analytics => get('navAnalytics');
  String get emergency => get('navEmergency');
  String get statToday => get('statToday');
  String get statActive => get('statActive');
  String get statAlerts => get('statAlerts');
  String get statTotal => get('statTotal');
  String get gateApprovals => get('pendingApprovals');
  String get smartLockers => get('smartLockers');
  String get recentActivity => get('recentActivity');
  String get waitingExit => get('pendingBannerTitle');
  String get settings => get('settings');
  String get appearance => get('appearance');
  String get darkMode => get('darkMode');
  String get language => get('language');
  String get securityPrivacy => get('securityPrivacy');
  String get biometricLock => get('biometricLock');
  String get serverConnection => get('serverConnection');
  String get refresh => get('refresh');
  String get noPendingRequests => get('noPendingRequests');
  String get noPackages => get('noPackages');
  String get greeting => get('greeting');
  String get sosHold => get('sosHold');
}

final translationsProvider = Provider<AppTranslations>((ref) {
  final locale = ref.watch(localeProvider);
  return AppTranslations(locale?.languageCode ?? 'en');
});

extension TranslationsContextExtension on BuildContext {
  AppTranslations tr(WidgetRef ref) => ref.watch(translationsProvider);
}
