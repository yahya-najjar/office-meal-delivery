# بوابة طلبات الوجبات — Office Meal Delivery App

A multi-platform meal ordering application for **Android (APK), Web, and Windows Desktop (.exe)** built with **Flutter**, styled with the **SSF Sovereign Emerald & Royal Gold** design system (matching the Holding Complaints portal, including `ITF Qomra` Arabic typography and geometric ornament pattern), with **Arabic (RTL) as the default language** and instant Arabic ↔ English switching.

Powered by a self-hosted **Node.js + Socket.IO + SQLite** backend with real-time notifications.

---

## Features

- **Arabic (RTL) Default + Live English Toggle**: Full RTL/LTR support with bundled `ITF Qomra` Arabic fonts (`Light`, `Regular`, `Medium`) and one-tap language switching (`العربية` / `EN`) in the header.
- **SSF Visual Design System**: Sovereign Emerald (`#064239` / `#002623`) + Royal Gold (`#B9A87B`) palette, Vault Login screen with geometric ornament overlay & gold seam, deep emerald desktop sidebar with golden active rail, and translucent top bar.
- **Username & Password Login**: Admin creates departments, users, shops, and items, and sets/resets any user's password.
- **Employee Meal Ordering**: Browse shops & meals, search across shops, multi-shop cart with `+` / `-` steppers, order notes, and live order & payment status.
- **Delivery Department User (DDU)**:
  - **Real-time notifications** over WebSockets (in-app banner, audio chime, browser notifications, unread live feed).
  - **Explicit ordering rounds** (open Breakfast/Lunch/custom rounds, close ordering, mark completed, browse past rounds).
  - **By-Items Shop Preparation Summary**: Aggregates all orders across every department (e.g., `11× Cheese Pie`, `24× Potato Sandwich`), switchable between **By Shop** and **All Items**, with prepared checkboxes and expandable per-department breakdowns.
  - **Departments & Payment Status**: Shows **مدفوع بالكامل / Full Paid** vs **غير مكتمل الدفع / Not Full Paid** per department; opening a department lists every user's items and Paid/Unpaid toggle (plus one-tap Mark Whole Department Paid).
- **Admin Console**: Full management for Departments, Users & Passwords, Shops, Meals, App Name & Currency, plus live DDU order monitoring.

---

## Starter Demo Accounts

| Role | Username | Password | Department |
|---|---|---|---|
| Admin (`مدير النظام`) | `admin` | `admin123` | — |
| Delivery Dept (`قسم التوصيل`) | `delivery` | `delivery123` | Delivery Department |
| Employee (`موظف`) | `ahmed` | `123456` | Engineering |
| Employee (`موظف`) | `sara` | `123456` | Engineering |
| Employee (`موظف`) | `omar` | `123456` | Finance |
| Employee (`موظف`) | `mona` | `123456` | HR |
| Employee (`موظف`) | `khaled` | `123456` | Sales |

---

## Running the Backend & Web App

```powershell
cd backend
npm install
npm start
```

The backend listens on `http://localhost:3000` (and `http://<YOUR-LAN-IP>:3000`) and automatically serves the compiled Flutter Web app from `flutter_app/build/web`.

Rebuild the Web bundle anytime with:

```powershell
.\scripts\build-web.ps1
```

Or run the backend in Docker:

```powershell
cd backend
docker compose up -d --build
```

---

## Android APK Setup & Build

JDK 17 (`C:\src\jdk-17`) and Android SDK (`C:\src\android-sdk`) are configured and ready.

Build a fresh installable release APK anytime:

```powershell
.\scripts\build-android-apk.ps1
```

Output: `dist\MealDelivery-Android.apk` (also at `flutter_app\build\app\outputs\flutter-apk\app-release.apk`).

> **Connecting an Android phone on your office Wi-Fi:**
> Open the app, tap **عنوان الخادم / Server URL** on the Login screen, and enter your backend PC's LAN IP (e.g. `http://192.168.1.25:3000`).

---

## Windows Desktop (`.exe`) Setup & Build

Flutter's native Windows desktop compiler requires **Windows Developer Mode** and **Visual Studio 2022 (`Desktop development with C++`)**.

1. **One-time setup (Run as Administrator):**
   ```powershell
   .\scripts\setup-windows-exe.ps1
   ```
   This enables Windows Developer Mode and installs Visual Studio 2022 with the C++ Desktop workload automatically via `winget`.

2. **Build the standalone Windows `.exe` package:**
   ```powershell
   .\scripts\build-windows-exe.ps1
   ```
   Outputs:
   - `dist\MealDelivery-Windows-x64\meal_delivery_app.exe` (keep alongside its sibling DLLs & `data\` folder)
   - `dist\MealDelivery-Windows-x64.zip` (portable ZIP ready to share across office PCs)

---

## Running Tests

```powershell
# Backend REST + WebSocket integration tests
cd backend
npm test

# Flutter unit & Arabic RTL widget tests
cd flutter_app
flutter test
```
