# FinTrack — Personal Deposit, Loan & EMI Android App

A 100% offline Flutter Android app for managing **deposits (RD & FD)**, **loans**, **EMI calculations**, and **month-by-month payment/deposit tracking**.

## Download APK

- **Direct Download (Android):** [FinTrack-v1.0.0.apk](https://github.com/bipul002/fintrack-app/raw/releases/FinTrack-v1.0.0.apk) (50.8 MB)
- **SHA-256:** `c5b5c9881f837de1c35c5e380beb17db53513575ab1f373b0a508ef07f6ab8ab`
- **Package ID:** `com.fintrack.app.fintrack_apk`
- **Version:** `1.0.0` (versionCode `1`)
- **Supported Android versions:** Android 7.0 (`minSdk 24`) to Android 16 (`targetSdk 36`)
- **ABIs:** `arm64-v8a`, `armeabi-v7a`, `x86_64`

## Features

1. **Home Dashboard** — Net Position summary, total active deposits, interest earned, remaining loan balance, monthly EMI vs monthly deposit obligations, quick actions, and account progress cards.
2. **EMI Calculator** — Reducing Balance and Flat Rate modes, loan amount/interest/tenure sliders with editable number inputs, Years/Months toggle, processing fee percentage, Principal vs Interest donut chart, clipboard export, save directly to Loans, and full **monthly & yearly repayment schedule**.
3. **Deposit Calculator (Monthly RD & Fixed FD)** — Recurring monthly deposit and lump-sum Fixed Deposit modes, Monthly / Quarterly / Half-Yearly / Yearly / Simple compounding options, stacked growth bar chart, clipboard export, save directly to Deposits, and full **month-by-month deposit & interest breakdown**.
4. **Saved Records & Monthly Tracker** — Separate Deposits and Loans tabs. Open any account to tap individual months as **Completed / Paid** (or long-press to mark all previous months done), view live remaining balance / tracked balance, edit metadata, delete records, or copy the full schedule.
5. **Settings & Local Persistence** — Switch currency (`NPR Rs.`, `INR ₹`, `USD $`, `EUR €`, `GBP £`), toggle South Asian (`1,00,000`) vs International (`100,000`) grouping, choose Light / Dark / System theme, restore sample data, or clear all records. All data is persisted locally via Android `SharedPreferences` through a zero-dependency `MethodChannel`.

## Rebuild / Test Commands

```bash
flutter analyze
flutter test
flutter build apk --release
```

> **Note:** The release APK is signed with Android debug keys so it can be installed directly for testing/sideloading. For Google Play Store publishing, configure your own release keystore in `android/app/build.gradle.kts`.
