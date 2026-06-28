import 'dart:convert';
import 'package:http/http.dart' as http;
import '../api_code/login_controller.dart';

class Config {
  static String oneSignel = onesignalkey;
  static String mapkey = "AIzaSyDbBK9qmNgAVBK0-t0tEN3tRE-XhDdS4_8";

  /// Fetches the Google Maps key from the backend and updates [mapkey].
  /// Falls back to the hardcoded key if the request fails.
  static Future<void> fetchMapKey() async {
    try {
      final response = await http
          .get(Uri.parse('${baseurl}get_map_key'))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        if (data['ResponseCode'] == 200 &&
            data['Result'] == true &&
            data['google_map_key'] != null) {
          mapkey = data['google_map_key'] as String;
        }
      }
    } catch (_) {
      // keep hardcoded fallback
    }
  }

  static String imageurl = 'http://13.63.83.160/';

  static String baseurl = '${imageurl}customer/';
  static String chaturl = '${imageurl}chat/';

  static String signup = 'signup';
  static String smstypeapi = 'otp_detail';
  static String mobilecheck = 'mobile_check';
  static String msgapi = 'msg91';
  static String twilioapi = 'twilio';
  static String login = 'login';
  static String forgot = 'forgot_password';
  static String home = 'home';
  static String calculate = 'calculate';
  static String modualcalculate = 'module_calculate';
  static String couriermodualcalculate = 'courier_module_calculate';
  static String parcelmodualcalculate = 'parcel_module_calculate';
  static String payment = 'coupon_payment';
  static String changePayment = 'change_ride_payment';
  static String getOrderDetails = 'get_final_fare_details';
  static String getRazorOrderIdDetails = 'create_razorpay_order';
  static String vehicalcancelreason = 'vehicle_cancel_reason';
  static String walletreportapi = 'wallet';
  static String walletupapi = 'add_wallet';
  static String walletBannersApi = 'wallet_banners';
  static String homemap = 'home_mape';
  static String vihicalcalculate = 'vehicle_calculate';
  static String parcelcalculate = 'parcel_calculate';
  static String getreceiverparcel = 'get_receiver_details';
  static String addvihicalcalculate = 'add_vehicle_request';
  static String addparcelcalculate = 'add_parcel_request';
  static String vihicaldriverdetail = 'vehicle_driver_detail';
  static String timeoutapi = 'timeout_vehicle_request';
  static String resendrequestapi = 'resend_vehicle_request';
  static String removerequestapi = 'remove_vehicle_request';
  static String vihicalcancelride = 'vehicle_ride_cancel';
  static String vihicalmidtripcancel = 'veh_ride_cancel_midtrip';
  static String allrequest = 'all_service_request';
  static String allparcelrequest = 'all_service_request';
  static String homewallte = 'home_wallet';
  static String review = 'tbl_review';
  static String vihicalridecomplete = 'vehicle_ride_complete';
  static String onlineridecompletepayment = 'complete_online_payment';
  static String parcelvehicalridecomplete = 'parcel_ride_complete';
  static String myridedetail = 'all_ride_detail';
  static String chatlist = 'chat_list';
  static String reviewdata = 'review_data';
  static String faqapi = 'faq_data';
  static String pagelistapi = 'pages_data';
  static String legalPagesUrls = 'legal_pages_urls';
  static String legalPrivacyPolicyUrl = '${imageurl}legal/privacy_policy';
  static String referearnapi = 'refer_and_earn';
  static String editprofile = 'edit_customer';
  static String driverdetailprofile = 'driver_profile_detail';
  static String vihicalinformation = 'vehicle_information';
  static String notificationurl = 'notification';
  static String delteuseraccount = 'account_deactive';
  static String createRazorpayOrderActiveRide = 'create_razorpay_order_active_ride';
  static String verifyPaymentActiveRide = 'verify_payment_active_ride';
  static String emergencycontacts = 'emergency_contacts';
  static String emergencycontactdelete = 'delete_emergency_contact';
  static String refreshToken = 'refresh_token';
  static String googleAuth = 'google_auth';

  /// Pool Pal support SOS number — update to your company helpline
  static const String sosSupportNumber = '+919876543210';

  // Support ticket endpoints
  static String supportUrl = '${imageurl}api/support/';
  static String createTicket = 'create-ticket';
  static String sendMessage = 'send-message';
  static String getMessages = 'get-messages';
  static String myTickets = 'my-tickets';
  static String closeTicket = 'close-ticket';
  static String contactInfo = 'contact-info';

  /// Returns the full image URL.
  /// If [path] is already an absolute URL (http/https), returns it as-is.
  /// Otherwise prepends [imageurl].
  static String fullImageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    // Guard against double-prepending (e.g. path already contains the base)
    if (trimmed.contains('://')) return trimmed;
    return '$imageurl$trimmed';
  }
}
