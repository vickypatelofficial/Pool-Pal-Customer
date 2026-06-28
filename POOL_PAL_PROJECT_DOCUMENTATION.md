# Pool-Pal Customer App - Complete Project Documentation

## 🚗 Project Overview

**Pool-Pal** (formerly named "ZippyGo" in the code) is a comprehensive **ride-sharing and transportation Flutter mobile application** that connects customers with drivers for various transportation services. It's a multi-platform solution supporting both regular rides and specialized services like carpooling, goods/parcel delivery, and courier services.

### Key Features:
- **Multi-service platform**: Regular rides, carpooling, goods transport, parcel delivery
- **Real-time tracking**: Live GPS tracking of rides and drivers
- **Multiple payment options**: Wallet, Razorpay, and other payment gateways
- **Multi-language support**: Supports multiple languages with localization
- **Real-time messaging**: Chat functionality between customers and drivers
- **Rating & Reviews**: Customer feedback system
- **Refer & Earn**: Referral program for users
- **Push notifications**: Firebase Cloud Messaging integration

---

## 🏗️ Project Architecture

### Platform Support
- **Android** (Primary)
- **iOS**
- **Web**
- **Windows**
- **macOS**
- **Linux**

### Tech Stack
- **Framework**: Flutter (Dart)
- **State Management**: GetX + Provider
- **Backend**: RESTful APIs (PHP/Laravel based)
- **Database**: MySQL (inferred from API responses)
- **Real-time Communication**: Socket.IO
- **Maps**: Google Maps Platform
- **Push Notifications**: Firebase Cloud Messaging
- **Authentication**: Firebase Auth + Custom backend

---

## 🔧 Third-Party Integrations

### 1. **Firebase Services**
- **Firebase Core**: App initialization and configuration
- **Firebase Authentication**: User authentication system
- **Firebase Cloud Messaging (FCM)**: Push notifications
- **Firebase Storage**: File and image storage
- **Project ID**: `poolpal-ad561`

### 2. **Payment Gateway Integrations**
- **Razorpay**: Primary payment processor
  - Integration via `razorpay_flutter: ^1.4.0`
  - Handles online payments, wallet top-ups
  - Test/Live mode switching capability
- **PayPal** (Configured but not actively used)
- **Stripe** (Configured but not actively used)  
- **PayStack** (Configured but not actively used)
- **FlutterWave** (Configured but not actively used)

### 3. **SMS/OTP Services**
- **MSG91**: Primary SMS service for OTP verification
- **Twilio**: Alternative SMS service provider
- Both services integrated with fallback mechanism

### 4. **Google Services**
- **Google Maps Platform**: 
  - API Key: `AIzaSyDLVwCSkXWOjo49WNNwx7o0DSwomoFvbP0`
  - Maps display, route calculation, geocoding
- **Google Places API**: Location search and autocomplete
- **Google Fonts**: Typography and font management

### 5. **Real-time Communication**
- **Socket.IO Client**: Real-time bidirectional communication
  - Driver tracking updates
  - Ride status notifications
  - Chat messaging system

### 6. **Location Services**
- **Geolocator**: GPS location tracking
- **Geocoding**: Address to coordinates conversion
- **Permission Handler**: Location permission management

### 7. **UI/UX Libraries**
- **Lottie**: Animated illustrations and micro-interactions
- **Shimmer**: Loading skeleton screens
- **Flutter SVG**: Vector graphics support
- **Google Fonts**: Custom typography
- **Screen Util**: Responsive design adaptation

### 8. **Utility Services**
- **Image Picker**: Camera and gallery access
- **Share Plus**: Social sharing functionality
- **URL Launcher**: External link handling
- **PDF Generation**: Receipt and invoice creation
- **Image Compression**: Optimize image uploads
- **Local Notifications**: In-app notification system

---

## 🔥 Firebase Usage & Configuration

### Why Firebase is Used:

1. **Scalable Infrastructure**: Firebase provides Google's scalable cloud infrastructure
2. **Real-time Capabilities**: Firestore and FCM enable real-time updates
3. **Cross-platform**: Single configuration works across Android/iOS/Web
4. **Authentication**: Secure, scalable user authentication system
5. **Push Notifications**: Reliable message delivery system
6. **Analytics**: User behavior tracking and app performance monitoring
7. **Cloud Storage**: Secure file and image storage with CDN

### Firebase Configuration:

```dart
// Project Details
Project ID: poolpal-ad561
Storage Bucket: poolpal-ad561.firebasestorage.app
Sender ID: 156818444683

// Platform-specific App IDs
Android: 1:156818444683:android:397415eb56272c1a715f8e
iOS: 1:156818444683:ios:9358ca4928b2b329715f8e
Web: 1:156818444683:web:b9ba72901404ebac715f8e
```

### Firebase Services Implementation:

1. **Authentication Flow**:
   ```dart
   - Phone number verification
   - OTP validation through Firebase Auth
   - Custom backend integration for user data
   ```

2. **Cloud Messaging**:
   ```dart
   - Ride request notifications
   - Driver assignment alerts
   - Payment confirmations
   - Promotional messages
   ```

3. **Storage**:
   ```dart
   - User profile images
   - Vehicle documents
   - Trip receipts/invoices
   ```

---

## 📡 Complete API Documentation

### Base Configuration
```dart
Base URL: https://poolpal.techlanditsolutions.com/customer/
Chat URL: https://poolpal.techlanditsolutions.com/chat/
Image URL: https://poolpal.techlanditsolutions.com/
```

### 🔐 Authentication APIs

#### 1. **User Registration**
- **Endpoint**: `POST /signup`
- **Purpose**: Create new customer account
- **Parameters**:
  ```json
  {
    "phone": "string",
    "name": "string", 
    "email": "string",
    "password": "string",
    "ccode": "string"
  }
  ```

#### 2. **Mobile Check**
- **Endpoint**: `POST /mobile_check`
- **Purpose**: Verify if mobile number exists
- **Parameters**:
  ```json
  {
    "phone": "string",
    "ccode": "string"
  }
  ```

#### 3. **User Login**
- **Endpoint**: `POST /login`
- **Purpose**: Authenticate user and get session
- **Parameters**:
  ```json
  {
    "phone": "string",
    "password": "string", 
    "ccode": "string"
  }
  ```

#### 4. **OTP Services**
- **MSG91 OTP**: `POST /msg91`
- **Twilio OTP**: `POST /twilio`
- **OTP Details**: `GET /otp_detail`

#### 5. **Forgot Password**
- **Endpoint**: `POST /forgot_password`
- **Purpose**: Reset user password

### 🏠 Core App APIs

#### 6. **Home Dashboard**
- **Endpoint**: `POST /home`
- **Purpose**: Get app configuration and user dashboard data
- **Parameters**:
  ```json
  {
    "uid": "string",
    "lat": "string",
    "lon": "string"
  }
  ```

#### 7. **Home Map Data**
- **Endpoint**: `POST /home_mape`
- **Purpose**: Get nearby drivers and map data

### 🚗 Ride Management APIs

#### 8. **Ride Calculation**
- **Endpoint**: `POST /calculate`
- **Purpose**: Calculate fare for regular rides
- **Parameters**:
  ```json
  {
    "pickup_lat": "string",
    "pickup_lng": "string",
    "drop_lat": "string", 
    "drop_lng": "string",
    "vehicle_type": "string"
  }
  ```

#### 9. **Module Calculate**
- **Endpoint**: `POST /module_calculate`
- **Purpose**: Calculate fare for different service modules

#### 10. **Vehicle Calculate**
- **Endpoint**: `POST /vehicle_calculate`
- **Purpose**: Get available vehicles and fare calculation

#### 11. **Add Vehicle Request**
- **Endpoint**: `POST /add_vehicle_request`
- **Purpose**: Book a ride request

#### 12. **Vehicle Driver Detail**
- **Endpoint**: `POST /vehicle_driver_detail`
- **Purpose**: Get assigned driver information

#### 13. **Driver Profile Detail**
- **Endpoint**: `POST /driver_profile_detail`
- **Purpose**: Get detailed driver profile

### 📦 Parcel/Goods Delivery APIs

#### 14. **Parcel Calculate**
- **Endpoint**: `POST /parcel_calculate`
- **Purpose**: Calculate parcel delivery fare

#### 15. **Courier Module Calculate**
- **Endpoint**: `POST /courier_module_calculate`
- **Purpose**: Calculate courier service fare

#### 16. **Add Parcel Request**
- **Endpoint**: `POST /add_parcel_request`
- **Purpose**: Book parcel delivery

#### 17. **Get Receiver Details**
- **Endpoint**: `POST /get_receiver_details`
- **Purpose**: Get parcel receiver information

### 💰 Payment APIs

#### 18. **Coupon Payment**
- **Endpoint**: `POST /coupon_payment`
- **Purpose**: Apply coupon and process payment

#### 19. **Change Ride Payment**
- **Endpoint**: `POST /change_ride_payment`
- **Purpose**: Modify payment method for ongoing ride

#### 20. **Get Final Fare Details**
- **Endpoint**: `POST /get_final_fare_details`
- **Purpose**: Get complete fare breakdown

#### 21. **Create Razorpay Order**
- **Endpoint**: `POST /create_razorpay_order`
- **Purpose**: Generate Razorpay order ID for payment

#### 22. **Complete Online Payment**
- **Endpoint**: `POST /complete_online_payment`
- **Purpose**: Confirm successful online payment

### 💳 Wallet APIs

#### 23. **Wallet Report**
- **Endpoint**: `POST /wallet`
- **Purpose**: Get wallet balance and transaction history

#### 24. **Add Wallet Balance**
- **Endpoint**: `POST /add_wallet`
- **Purpose**: Top up wallet balance

#### 25. **Home Wallet**
- **Endpoint**: `POST /home_wallet`
- **Purpose**: Get wallet info for home screen

### 📋 Ride Management APIs

#### 26. **All Service Requests**
- **Endpoint**: `POST /all_service_request`
- **Purpose**: Get all user's ride requests

#### 27. **All Ride Details**
- **Endpoint**: `POST /all_ride_detail`
- **Purpose**: Get detailed ride history

#### 28. **Vehicle Ride Complete**
- **Endpoint**: `POST /vehicle_ride_complete`
- **Purpose**: Mark ride as completed

#### 29. **Parcel Ride Complete**
- **Endpoint**: `POST /parcel_ride_complete`
- **Purpose**: Complete parcel delivery

### ❌ Cancellation APIs

#### 30. **Vehicle Cancel Reason**
- **Endpoint**: `GET /vehicle_cancel_reason`
- **Purpose**: Get available cancellation reasons

#### 31. **Vehicle Ride Cancel**
- **Endpoint**: `POST /vehicle_ride_cancel`
- **Purpose**: Cancel an active ride

#### 32. **Remove Vehicle Request**
- **Endpoint**: `POST /remove_vehicle_request`
- **Purpose**: Remove pending ride request

#### 33. **Timeout Vehicle Request**
- **Endpoint**: `POST /timeout_vehicle_request`
- **Purpose**: Handle request timeout

#### 34. **Resend Vehicle Request**
- **Endpoint**: `POST /resend_vehicle_request`
- **Purpose**: Resend ride request to drivers

### ⭐ Review & Feedback APIs

#### 35. **Submit Review**
- **Endpoint**: `POST /tbl_review`
- **Purpose**: Submit ride rating and review

#### 36. **Review Data**
- **Endpoint**: `POST /review_data`
- **Purpose**: Get review history

### 💬 Chat APIs

#### 37. **Chat List**
- **Endpoint**: `POST /chat_list`
- **Purpose**: Get chat conversations with drivers

### 👤 Profile Management APIs

#### 38. **Edit Customer Profile**
- **Endpoint**: `POST /edit_customer`
- **Purpose**: Update customer profile information

#### 39. **Vehicle Information**
- **Endpoint**: `POST /vehicle_information`
- **Purpose**: Get vehicle details

### 📱 App Content APIs

#### 40. **FAQ Data**
- **Endpoint**: `GET /faq_data`
- **Purpose**: Get frequently asked questions

#### 41. **Pages Data**
- **Endpoint**: `GET /pages_data`
- **Purpose**: Get app pages content (Terms, Privacy, etc.)

#### 42. **Refer and Earn**
- **Endpoint**: `POST /refer_and_earn`
- **Purpose**: Get referral program details

#### 43. **Notifications**
- **Endpoint**: `POST /notification`
- **Purpose**: Get user notifications

#### 44. **Account Deactivation**
- **Endpoint**: `POST /account_deactive`
- **Purpose**: Deactivate user account

---

## 🔧 Key Implementation Details

### Real-time Tracking System
```dart
// Socket.IO implementation for live tracking
class RideTrackingService {
  - Real-time driver location updates
  - Customer location sharing
  - Ride status synchronization
  - Chat message delivery
}
```

### Payment Integration Flow
```dart
// Multi-gateway payment processing
1. Fare calculation API call
2. Payment method selection
3. Gateway-specific processing (Razorpay/Wallet)
4. Payment confirmation
5. Ride completion
```

### Location Services
```dart
// Comprehensive location handling
- GPS positioning
- Address geocoding
- Route calculation
- Geofencing for pickup/drop points
```

### Notification System
```dart
// Multi-layered notification approach
- FCM for remote notifications
- Local notifications for app states
- Socket.IO for real-time updates
- SMS for critical alerts
```

---

## 📱 App Structure

### Main Modules:
1. **Authentication** (`auth_screen/`)
2. **Home & Navigation** (`app_screen/`)
3. **Ride Management** (`app_screen/ride_screen/`)
4. **Car Pooling** (`app_screen/car_pooling/`)
5. **Parcel Services** (`parcel_screens/`)
6. **Payment Processing** (`payment_screen/`)
7. **API Controllers** (`api_code/`)
8. **Common Components** (`common_code/`)

### Key Features:
- Multi-language support with GetX translations
- Responsive design with ScreenUtil
- Dark/Light theme support
- Offline capability with local storage
- Error handling and retry mechanisms
- Performance optimization with image compression

---

## 🚀 Getting Started

### Prerequisites:
1. Flutter SDK (>=3.2.0)
2. Android Studio / VS Code
3. Firebase account and project setup
4. Google Maps API key
5. Razorpay merchant account

### Configuration Steps:
1. Clone the repository
2. Run `flutter pub get`
3. Configure Firebase (`firebase.json`, `google-services.json`)
4. Set up Google Maps API key
5. Configure payment gateway credentials
6. Run `flutter run`

---

## 🔒 Security Features

- **API Authentication**: Token-based authentication
- **Data Encryption**: Secure data transmission
- **Permission Handling**: Granular location and device permissions  
- **Payment Security**: PCI DSS compliant payment processing
- **User Verification**: Phone number and OTP verification

---

This documentation provides a comprehensive overview of the Pool-Pal customer application, its integrations, and API structure. The app is designed as a scalable, multi-service transportation platform with robust real-time features and secure payment processing.