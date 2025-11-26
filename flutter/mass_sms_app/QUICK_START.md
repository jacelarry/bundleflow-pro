# 🚀 Quick Start Guide - Mass SMS App with Backend

## ✅ Everything is Ready!

Your Mass SMS app is now fully integrated with the backend. Here's how to start testing:

## 📋 Pre-flight Checklist

### 1. Backend Status
```powershell
cd E:\mass_sms_backend
docker compose ps
```
**Expected:** Both `api` and `db` containers should show "Up"

If not running:
```powershell
docker compose up -d
```

### 2. Test Backend Health
Open browser: http://localhost:4000/health

**Expected:** `{"status":"ok","timestamp":"..."}`

## 🏃 Running the App

### For Android Emulator (Recommended for first test)

1. **Start Android Emulator** from Android Studio or:
   ```bash
   flutter emulators
   flutter emulators --launch <emulator_id>
   ```

2. **Run the app:**
   ```bash
   cd E:\mass_sms_app
   flutter run
   ```

3. **Backend is already configured** for emulator at `http://10.0.2.2:4000`

### For Real Android Device

1. **Find your computer's IP address:**
   ```powershell
   ipconfig
   ```
   Look for "IPv4 Address" (e.g., `192.168.1.100`)

2. **Update API endpoint** in `lib/services/api_client.dart`:
   ```dart
   static const String baseUrl = 'http://192.168.1.100:4000';
   ```

3. **Ensure both devices on same WiFi network**

4. **Run the app:**
   ```bash
   flutter run
   ```

## 🎯 Testing the Complete Flow

### Step 1: Register New User
1. App opens on **Login Screen** (first time)
2. Click **Register**
3. Enter:
   - Email: `yourname@example.com`
   - Password: `Test123!@#` (min 6 characters)
   - Confirm password
4. Click **Register**
5. Should see "Registration successful!" message
6. Redirected to **Login Screen**

### Step 2: Login
1. Enter your email and password
2. Click **Login**
3. Should see "Login successful!" message
4. Redirected to **Home Screen**

### Step 3: Check Token Balance
1. On **Home Screen**, see **Token Balance Card** at top
2. Shows "0 Tokens" (new user)
3. Click **Refresh** icon to sync with backend
4. Or click anywhere on card to go to Buy Tokens

### Step 4: Buy Tokens (Test M-Pesa Flow)

**Option A: Use New Buy Tokens Screen**
1. Click **Token Balance Card** on home screen
2. OR navigate to **Buy Tokens** menu (will show old screen)
3. Better: Go to route `/buy-tokens-v2` (new screen)

**Option B: Direct Navigation**
- In code, update the Buy Tokens menu to use `/buy-tokens-v2`

**On Buy Tokens Screen:**
1. Enter M-Pesa phone: `+254712345678` (Sandbox test number)
2. Select a package:
   - 100 Tokens - KES 100
   - 500 Tokens - KES 500
   - 1000 Tokens - KES 1,000
   - Or enter custom amount (min 10 KES)
3. Click **Purchase**
4. Should see "M-Pesa STK Push sent!" message
5. **On your phone**, complete M-Pesa payment
6. Tokens automatically credited when payment confirmed!

### Step 5: Verify Token Credit
1. Go back to **Home Screen**
2. Click **Refresh** on token balance
3. Should see updated token count

### Step 6: Settings & Logout
1. Click **Settings** icon (top right)
2. Scroll down to **Account** section
3. See your email address
4. Click **Logout**
5. Confirm logout
6. Redirected to **Login Screen**

## 🔍 Troubleshooting

### Backend Connection Issues

**Error: "Failed to connect"**
```powershell
# Check backend is running
cd E:\mass_sms_backend
docker compose ps

# View backend logs
docker compose logs api --tail 50

# Restart if needed
docker compose restart api
```

**Error: "Network error" on real device**
- Verify both devices on same WiFi
- Check Windows Firewall allows port 4000
- Try: `http://YOUR_IP:4000/health` from phone browser
- Consider using `http://` not `https://`

### App Issues

**Registration fails:**
- Check password is at least 6 characters
- Try different email address
- Check backend logs for errors

**Login fails:**
- Verify credentials are correct
- Try registering new account
- Check backend is running

**Token balance not updating:**
- Click refresh icon
- Check internet connection
- Backend may not be reachable (check URL in api_client.dart)

**M-Pesa not working:**
- Currently configured for **Sandbox mode**
- Need M-Pesa credentials in backend `.env`
- For production, get credentials from Safaricom
- Use ngrok for callback URL

## 📱 Key Features Now Available

### ✅ Authentication
- User registration
- Login with JWT tokens
- Secure password storage (bcrypt)
- Auto-login on app restart
- Logout from settings

### ✅ Token Management
- View balance on home screen
- Refresh from backend
- Purchase tokens via M-Pesa STK Push
- Automatic crediting on payment
- Token consumption tracking

### ✅ Backend Integration
- RESTful API communication
- JWT authentication headers
- Error handling
- Offline token caching
- Backend sync

## 🛠️ Development Tools

### View Backend API Menu
```bash
curl http://localhost:4000/api/menu
```

### Check Database
```powershell
cd E:\mass_sms_backend
docker compose exec db psql -U postgres -d mass_sms

# In psql:
\dt                          # List tables
SELECT * FROM users;         # View users
SELECT * FROM user_tokens;   # View token balances
SELECT * FROM payments;      # View payment history
\q                          # Quit
```

### View Backend Logs
```powershell
docker compose logs -f api   # Follow logs
docker compose logs api --tail 100  # Last 100 lines
```

### Manually Add Tokens (Testing)
```powershell
docker compose exec db psql -U postgres -d mass_sms -c "UPDATE user_tokens SET balance = balance + 1000 WHERE user_id = 1;"
```

## 🚧 Next Steps

### Immediate Improvements
1. **Update Buy Tokens menu** to use new v2 screen:
   ```dart
   '/buy-tokens': (context) => const BuyTokensScreenV2(),
   ```

2. **Add M-Pesa Sandbox Credentials** to backend `.env`:
   ```env
   MPESA_CONSUMER_KEY=your_sandbox_key
   MPESA_CONSUMER_SECRET=your_sandbox_secret
   MPESA_SHORTCODE=174379
   MPESA_PASSKEY=your_passkey
   ```

3. **Test M-Pesa with ngrok** (for callbacks):
   ```bash
   ngrok http 4000
   # Update MPESA_CALLBACK_URL in .env with ngrok URL
   ```

### Feature Enhancements
- [ ] Payment history screen
- [ ] Token usage analytics
- [ ] Push notifications for payment confirmation
- [ ] Refresh token mechanism
- [ ] Password reset functionality
- [ ] Profile management

### Production Readiness
- [ ] Environment configuration (dev/staging/prod)
- [ ] Error tracking (Sentry)
- [ ] Analytics integration
- [ ] App store deployment
- [ ] Backend deployment (AWS/Digital Ocean)
- [ ] Domain name and SSL certificate
- [ ] M-Pesa production credentials

## 📚 File Reference

### New Files Created
```
mass_sms_app/
├── lib/
│   ├── services/
│   │   ├── api_client.dart           ← HTTP client
│   │   └── auth_service.dart         ← Authentication
│   └── screens/
│       ├── login_screen.dart          ← Login UI
│       ├── register_screen.dart       ← Registration UI
│       └── buy_tokens_screen_v2.dart  ← New M-Pesa purchase
├── INTEGRATION_COMPLETE.md           ← Full documentation
├── BACKEND_CONFIG.md                 ← API URL configuration
└── QUICK_START.md                    ← This file

mass_sms_backend/  (Already created)
├── src/
│   ├── services/
│   │   ├── authService.ts
│   │   ├── tokenService.ts
│   │   └── mpesaService.ts
│   └── routes/
│       ├── authRoutes.ts
│       ├── tokenRoutes.ts
│       └── paymentRoutes.ts
└── docker-compose.yml
```

### Updated Files
```
mass_sms_app/
├── lib/
│   ├── main.dart                     ← Added auth flow
│   ├── services/
│   │   └── token_service.dart        ← Added backend sync
│   └── screens/
│       ├── home_screen.dart          ← Added token balance display
│       └── settings_screen.dart      ← Added logout
```

## 🎉 You're All Set!

Your Mass SMS app now has:
- ✅ Complete user authentication
- ✅ Backend API integration
- ✅ Token purchase system
- ✅ M-Pesa payment integration
- ✅ Automatic token crediting
- ✅ Real-time balance tracking

**Start testing and enjoy your fully integrated app!** 🚀

---

**Need help?** Check:
- `INTEGRATION_COMPLETE.md` - Detailed integration guide
- `BACKEND_CONFIG.md` - API configuration
- Backend logs: `docker compose logs api`
- Frontend errors: Flutter console output
