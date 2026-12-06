# DAPKICKS Flutter

Flutter Android client for the DAPKICKS REST API.

## Run on Chrome

Start the backend and MySQL first. Chrome uses the local backend at
`http://localhost:3000/api` by default.

```powershell
flutter run -d chrome
```

## Run on Android Emulator

Start the backend and MySQL first. The default API URL targets the Android
Emulator host bridge (`http://10.0.2.2:3000/api`).

```powershell
flutter pub get
flutter run
```

For a physical Android device, set the API URL to the computer's LAN address:

```powershell
flutter run -d <device-id> --dart-define=API_BASE_URL=http://10.2.12.25:3000/api
```

Replace `10.2.12.25` with the computer's current LAN IP. Keep the phone and
computer on the same Wi-Fi. Use the actual backend host and port for your
environment. The Android app allows cleartext HTTP for local development; use
HTTPS for production.

## Features

- JWT login and registration, with tokens stored using `flutter_secure_storage`.
- Role-specific Customer and Admin navigation.
- API-backed catalog, category filters, search, product detail, and pagination.
- Local cart and database checkout (no payment gateway).
- Customer order history and Admin order status management.
- Admin product/category CRUD and multipart product-image uploads.
- Product imagery uses the Cloudinary URL returned by the backend, with a
  locally drawn sneaker fallback when an image is unavailable.

The backend contract and configurable base URL are in `lib/config/api_config.dart`.
