# 🌾 Farmer API Documentation

**Base URL:** `https://daapp-admin.onrender.com/api`

---

## 📱 AUTHENTICATION ENDPOINTS

All authentication uses phone number + SMS. **No email required!**

---

### 1. REQUEST OTP (Send SMS Code)

Send a 6-digit verification code to farmer's phone.

**Endpoint:** `POST /api/auth/farmer/request-otp`

**Request Body:**
```json
{
  "phone": "FarmerphoneNumber"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `phone` | string | ✅ Yes | Ethiopian phone number (format: 251XXXXXXXXX) |

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "OTP sent successfully",
  "data": {
    "phone": "FarmerphoneNumber",
    "expiresIn": 300
  }
}
```

---

### 2. VERIFY OTP & LOGIN (UNIFIED ENDPOINT)

**This single endpoint handles ALL scenarios:** registration, login with OTP, and login with password.

**Endpoint:** `POST /api/auth/farmer/verify-otp`

---

#### 🔵 **CASE A: NEW FARMER REGISTRATION**

Use this when farmer is using the app for the **first time**.

**Request:**
```json
{
  "phone": "FarmerphoneNumber",
  "code": "OTP",
  "name": "Farmer Name"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `phone` | string | ✅ Yes | Phone number used in request-otp |
| `code` | string | ✅ Yes | 6-digit SMS code received |
| `name` | string | ✅ Yes | Farmer's full name |

**What happens:**
- ✅ Code `OTP` is verified
- ✅ New farmer account created
- ✅ **Code is automatically saved as password** (hashed for security)
- ✅ Name saved to profile
- ✅ JWT token generated
- ✅ Farmer automatically logged in

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Registration successful",
  "data": {
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "farmer": {
      "id": 1,
      "name": "Farmer Name",
      "phone": "FarmerphoneNumber"
    },
    "note": "Your login password is OTP. Save it for next time!"
  }
}
```

---

#### 🟢 **CASE B: EXISTING FARMER - LOGIN WITH OTP**

Use when farmer has their SMS code handy.

**Request:**
```json
{
  "phone": "FarmerphoneNumber",
  "code": "OTP"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `phone` | string | ✅ Yes | Phone number |
| `code` | string | ✅ Yes | 6-digit SMS code |

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "farmer": {
      "id": 1,
      "name": "Farmer Name",
      "phone": "FarmerphoneNumber"
    }
  }
}
```

---

#### 🟡 **CASE C: EXISTING FARMER - LOGIN WITH PASSWORD**

Use when farmer remembers their password (which is their last OTP code).

**Request:**
```json
{
  "phone": "FarmerphoneNumber",
  "password": "OTP"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `phone` | string | ✅ Yes | Phone number |
| `password` | string | ✅ Yes | Their saved password (last OTP code) |

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "farmer": {
      "id": 1,
      "name": "Farmer Name",
      "phone": "FarmerphoneNumber"
    }
  }
}
```

---

### 3. FORGOT PASSWORD

If farmer forgets their password, request a new code to reset it.

**Endpoint:** `POST /api/auth/farmer/forgot`

**Request:**
```json
{
  "phone": "FarmerphoneNumber"
}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "If the phone number exists, a reset code will be sent"
}
```

---

### 4. RESET PASSWORD

Use the new SMS code to set a new password.

**Endpoint:** `POST /api/auth/farmer/reset`

**Request:**
```json
{
  "phone": "FarmerphoneNumber",
  "code": "newOTP",
  "newPassword": "mypassword123"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `phone` | string | ✅ Yes | Phone number |
| `code` | string | ✅ Yes | New SMS code received |
| `newPassword` | string | ✅ Yes | New password they want to use |

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Password reset successful. Please login with your new password."
}
```

---

### 5. CHANGE PASSWORD

Authenticated farmers can change their password anytime.

**Endpoint:** `PUT /api/auth/farmer/change`

**Headers:**
```
Authorization: Bearer eyJhbGciOiJIUzI1NiIs...
```

**Request:**
```json
{
  "currentPassword": "oldpass123",
  "newPassword": "newpass456"
}
```

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `currentPassword` | string | ✅ Yes | Current password |
| `newPassword` | string | ✅ Yes | New password to set |

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Password changed successfully"
}
```

---

## 👤 PROFILE ENDPOINTS

---

### 6. GET PROFILE

Get authenticated farmer's profile information.

**Endpoint:** `GET /api/farmers/profile`

**Headers:**
```
Authorization: Bearer eyJhbGciOiJIUzI1NiIs...
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "data": {
    "farmer_id": 1,
    "phone_number": "FarmerphoneNumber",
    "full_name": "Farmer Name",
    "email": null,
    "region": "Oromia",
    "woreda": "Jimma",
    "kebele": "05",
    "is_verified": true,
    "last_login": "2026-03-14T12:00:00.000Z"
  }
}
```

---

### 7. UPDATE PROFILE

Update farmer's profile information. All fields are optional.

**Endpoint:** `PUT /api/farmers/profile`

**Headers:**
```
Authorization: Bearer eyJhbGciOiJIUzI1NiIs...
Content-Type: application/json
```

**Request (send any combination):**
```json
{
  "full_name": "Farmer  Updated",
  "email": "Farmer@gmail.com",
  "region": "Amhara",
  "woreda": "Bahir Dar",
  "kebele": "02"
}
```

| Field | Type | Description |
|-------|------|-------------|
| `full_name` | string | Full name |
| `email` | string | Email address |
| `region` | string | Ethiopian region |
| `woreda` | string | District |
| `kebele` | string | Village |

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Profile updated successfully",
  "data": {
    "farmer_id": 1,
    "phone_number": "FarmerphoneNumber",
    "full_name": "Farmer Updated",
    "region": "Amhara"
  }
}
```

---

## 📊 QUICK REFERENCE TABLE

| # | Action | Endpoint | Method | Auth | Required Fields |
|---|--------|----------|--------|------|-----------------|
| 1 | Request OTP | `/auth/farmer/request-otp` | POST | No | `phone` |
| 2 | Register (New) | `/auth/farmer/verify-otp` | POST | No | `phone`, `code`, `name` |
| 3 | Login with OTP | `/auth/farmer/verify-otp` | POST | No | `phone`, `code` |
| 4 | Login with Password | `/auth/farmer/verify-otp` | POST | No | `phone`, `password` |
| 5 | Forgot Password | `/auth/farmer/forgot` | POST | No | `phone` |
| 6 | Reset Password | `/auth/farmer/reset` | POST | No | `phone`, `code`, `newPassword` |
| 7 | Change Password | `/auth/farmer/change` | PUT | Yes | `currentPassword`, `newPassword` |
| 8 | Get Profile | `/farmers/profile` | GET | Yes | - |
| 9 | Update Profile | `/farmers/profile` | PUT | Yes | Any profile fields |

---

## 🎯 COMPLETE USER FLOW EXAMPLES

### **New Farmer Flow:**
```javascript
// 1. Request code
POST https://daapp-admin.onrender.com/api/auth/farmer/request-otp 
{ "phone": "FarmerphoneNumber" }
// SMS: OTP

// 2. Register with code + name
POST https://daapp-admin.onrender.com/api/auth/farmer/verify-otp 
{
  "phone": "FarmerphoneNumber",
  "code": "OTP",
  "name": "Farmer Name"
}
// Returns token + farmer data + note: password is OTP
```

### **Returning Farmer Flow:**
```javascript
// Login with password (last OTP)
POST https://daapp-admin.onrender.com/api/auth/farmer/verify-otp 
{
  "phone": "FarmerphoneNumber",
  "password": "OTP"
}
// Returns token
```

### **Forgot Password Flow:**
```javascript
// 1. Request reset
POST https://daapp-admin.onrender.com/api/auth/farmer/forgot 
{ "phone": "FarmerphoneNumber" }
// SMS: newOTP
POST https://daapp-admin.onrender.com/api/auth/farmer/verify_otp 
{ "phone": "FarmerphoneNumber",
  "code": "otp" }
// SMS: newOTP

// 2. Reset with new password
POST https://daapp-admin.onrender.com/api/auth/farmer/reset 
{
  "phone": "FarmerphoneNumber",
 
  "newPassword": "mypassword123"
}
```

---

## ⚠️ ERROR RESPONSES

| Status | Common Messages |
|--------|-----------------|
| 400 | "Phone and code required" / "Invalid code" / "Code expired" |
| 401 | "Invalid token" / "Invalid credentials" |
| 404 | "Farmer not found" |
| 429 | "Too many OTP requests. Try again later" |
| 500 | "Internal server error" |

---

## 📝 NOTES FOR MOBILE APP DEVELOPERS

1. **Phone numbers** must be in Ethiopian format: `251XXXXXXXXX` (no + sign)
2. **OTP codes** are 6 digits and expire in 5 minutes
3. **All responses** include `success: true/false` for easy error handling
4. **JWT tokens** should be stored securely and sent in Authorization header
5. **On first registration**, show the farmer their password (the code they used) on screen
6. **Password = Last OTP** - farmers can use their last SMS code as password
7. **Base URL:** `https://daapp-admin.onrender.com/api`

---

## 🌐 OTHER PUBLIC APIs

These endpoints are also public (no authentication):

| Service | Endpoint |
|---------|----------|
| Market Prices | `GET /api/market-prices` |
| Current Weather | `GET /api/weather/current` |
| Weather Forecast | `GET /api/weather/forecast` |
| Hourly Weather | `GET /api/weather/hourly` |
| Regional Weather | `GET /api/weather/regional` |
| Weather Alerts | `GET /api/weather/alerts` |
