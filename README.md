# 🐓 FarmAI: Poultry, Dairy & Goats

**Powered By AJM App Labs** | Built by **Ajm Apps** & **Tech With Waqar (@WaqarTechAI)**

[![Build FarmAI APK](https://img.shields.io/badge/Build-GitHub%20Actions-15803D?style=for-the-badge&logo=githubactions&logoColor=white)](../../actions)
[![Flutter](https://img.shields.io/badge/Flutter-100%25%20Pure%20Dart-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Backend](https://img.shields.io/badge/Backend-Back4App%20Cloud-0F766E?style=for-the-badge)](https://www.back4app.com)
[![Halal](https://img.shields.io/badge/Livestock-100%25%20Halal-CA8A04?style=for-the-badge)](#)
[![Languages](https://img.shields.io/badge/Languages-15%20%2B%20RTL-7C3AED?style=for-the-badge)](#)

**FarmAI** (`com.ajm.farmai`) is a modern, 3D glossy cartoon livestock assistant built **100% from a mobile phone** with **zero laptop** and **zero FlutLab.io storage limits** using free **GitHub Actions Cloud APK Builds**.

---

## ✨ Key Features

- **🕌 100% Halal Livestock Policy:** Dedicated care profiles for **Chicken Hen, Rooster, Goat, Cow, Sheep, Buffalo, and Duck** *(strictly zero pigs/swine)*.
- **🎬 Flagship Launch Experience:** 6-second animated Splash Screen (`"Powered By AJM App Labs"`) + 3 animated 3D Onboarding screens.
- **🎨 3D Glossy Farm Dashboard:** Custom cartoon hero banner, 4 quick-action tiles (*Care Schedule, Health Checker, Egg Tracker, Farming Tips*), wooden plank headers, `View All →` grid expansion, and custom adaptive launcher icon.
- **🐣 21-Day Chicken & 28-Day Duck Egg Hatching Tracker:** Live animated wobbling incubator ring showing Day `X/21`, remaining days, expected hatch date, temperature (`37.5 °C`), humidity, candling window, Day-18 lockdown alerts, and turning count — saved privately per user.
- **🤖 Next-Gen DeepSeek AI Vet Chat:**
  - **Camera & Gallery Animal Photo Checkup** (DeepSeek Vision via Back4App Cloud Code)
  - Auto-expanding copy/cut/paste composer box
  - Long-press actions: **Copy, Share, Edit & Resend, Delete**
  - Animated smart idea cards tailored to the app's selected language
  - Clean, short, plain-text replies (zero markdown clutter) matching the user's message language
- **🎙️ Live 3D Talking AI Vet Voice Call:**
  - Animated 3D vet head (`ai_head.png`) with blinking eyes, subtle speaking lip-sync, and glowing earpiece mic LED
  - Color-coded orbital states: **Sky Blue (Listening)**, **Purple (Thinking)**, **Emerald-Gold (Speaking)**, **Slate (Muted)**
  - Auto welcome greeting + hands-free continuous mic loop until Hang Up
  - Knows FarmAI app features and answers questions about the app
- **🌍 15 International Languages + Full RTL Support:** English, اردو (Urdu), Roman Urdu, العربية (Arabic), हिन्दी (Hindi), فارسی (Persian), Türkçe, বাংলা, Bahasa Indonesia, Bahasa Melayu, Français, Español, Deutsch, Português, Русский.
- **👤 Cloud Account Sync (Back4App `_User`):** Sign Up with *Name, Email, Country, Gallery Profile Picture & Password*; Login with *Name & Password*; full Profile Editor; Logout; Permanent Account Deletion.
- **⚙️ Sleek Half-Screen Side Settings Panel:** Real-time **System / Light / Dark Mode**, **SFX On/Off** toggle, Language Picker, Rate App, Privacy Policy, Licenses, About & Delete Account.
- **🔊 Built-in Sound Effects Engine:** Zero-MP3 pure Dart WAV synthesizer (`startup`, `tap`, `tabSwitch`, `success`, `error`, `warning`, `send`, `receive`, `delete`) + haptic feedback.

---

## 🔐 Zero Key Exposure Architecture

No AI or backend secrets are ever stored in this repository:
- **`DEEPSEEK_API_KEY`** is locked safely inside **Back4App Environment Variables** (invoked via Cloud Code function `askFarmAI`).
- **Back4App client credentials** are injected at build time via **GitHub Actions Secrets** (`--dart-define`):
  - `BACK4APP_APP_ID`
  - `BACK4APP_CLIENT_KEY`
  - `BACK4APP_SERVER_URL`

---

## ☁️ Build APK in the Cloud (No PC / Laptop Needed!)

1. Fork or clone this repository on GitHub.
2. Add your secrets in **Settings → Secrets and variables → Actions**:
   - `BACK4APP_APP_ID`
   - `BACK4APP_CLIENT_KEY`
   - `BACK4APP_SERVER_URL` *(e.g. `https://parseapi.back4app.com`)*
3. Deploy the `askFarmAI` Cloud Code function in Back4App with your `DEEPSEEK_API_KEY` env var.
4. Go to **Actions → Build FarmAI APK → Run workflow**, choose **`release`** or **`debug`**, and download your compiled APK from **Artifacts**!

---

## 📂 Project Structure

```text
farmai-app/
├── .github/workflows/build-apk.yml   # Manual cloud APK builder (Java 21 + Flutter Stable)
├── assets/images/                    # 3D glossy cartoon artwork, icons & onboarding PNGs
├── lib/
│   ├── l10n/app_translations.dart    # 15 languages + full RTL support
│   ├── models/                       # Halal livestock, EggBatch, ChatMessage & FarmUser
│   ├── services/                     # Back4App Auth, askFarmAI AI/Vision & WAV SoundService
│   ├── widgets/                      # Custom painters & half-screen side settings drawer
│   ├── screens/                      # Splash, Onboarding, Home, Egg Tracker, AI Chat, Voice Call, Auth, Profile
│   └── main.dart                     # App shell, themes, RTL & glossy bottom nav bar
└── pubspec.yaml
---

Ab isay commit karein — aur phir **FarmAI v2.2 (Live 3D AI Vet Voice Call)** wala build run karke kamal dekhein! 🚀🔥🎙️
