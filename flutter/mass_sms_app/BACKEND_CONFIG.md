# Backend API Configuration

## Current Backend URL
The app is configured to connect to: `http://10.0.2.2:4000`

This is the Android emulator's special IP that maps to localhost on your computer.

## To change the backend URL:

1. Open `lib/services/api_client.dart`
2. Find the line: `static const String baseUrl = 'http://10.0.2.2:4000';`
3. Replace with one of these options:

### For Android Emulator (default):
```dart
static const String baseUrl = 'http://10.0.2.2:4000';
```

### For Real Android Device on Same Network:
1. Find your computer's local IP address:
   - Windows: Run `ipconfig` and look for IPv4 Address (e.g., 192.168.1.100)
   - Mac/Linux: Run `ifconfig` or `ip addr`
2. Update the URL:
```dart
static const String baseUrl = 'http://YOUR_LOCAL_IP:4000';
// Example: static const String baseUrl = 'http://192.168.1.100:4000';
```

### For Production (with ngrok or deployed backend):
```dart
static const String baseUrl = 'https://your-backend-domain.com';
// Example with ngrok: static const String baseUrl = 'https://abc123.ngrok.io';
```

## Testing with ngrok (for M-Pesa callbacks):

1. Install ngrok: https://ngrok.com/
2. Run: `ngrok http 4000`
3. Copy the HTTPS URL (e.g., `https://abc123.ngrok.io`)
4. Update `.env` in backend with:
   ```
   MPESA_CALLBACK_URL=https://abc123.ngrok.io/api/payments/callback/mpesa
   ```
5. Restart your backend containers: `docker compose restart`
6. Update Flutter app's `api_client.dart` with the ngrok URL
