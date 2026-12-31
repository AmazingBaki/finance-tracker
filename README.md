# Finance Tracker

[![CI](https://github.com/AmazingBaki/finance-tracker/actions/workflows/ci.yml/badge.svg)](https://github.com/AmazingBaki/finance-tracker/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/AmazingBaki/finance-tracker)](https://github.com/AmazingBaki/finance-tracker/releases)

A self-hosted, open-source personal finance platform combining a **Laravel 13 REST API** backend and a **cross-platform Flutter** client (Android, iOS, Web, Desktop) with offline-first sync, multi-currency accounting, budgeting, loan/debt tracking, and bank statement imports.

## Architecture

```mermaid
flowchart LR
  Client["Flutter Client\n(Android / iOS / Web / Desktop)"] -->|REST JSON + JWT| API["Laravel 13 API\n(PHP 8.4)"]
  Client -->|Local Cache| SQLite["Local SQLite\n(Offline Sync Queue)"]
  API --> DB["MySQL 8.4 / SQLite"]
  API --> Redis["Redis Cache & Queue"]
  API --> FCM["Firebase Cloud Messaging"]
```

## Key Features

- **Multi-Currency Accounts & Transfers:** Track cash, cards, and savings accounts with automatic exchange rate conversion and inter-account transfers.
- **Offline-First Sync:** Local SQLite storage on the Flutter client with idempotent sync mutations (`SyncController` / `SyncService`).
- **Budgets & Financial Goals:** Monthly category budgets, progress tracking, and goal contributions.
- **Debts, Loans & Investments:** Loan payment calculators, amortization tracking, personal debt ledgers, and investment portfolios.
- **Bank Statement Import:** Preview and confirm bulk imports from `.csv`, `.xls`, and `.xlsx` bank statements (`StatementImportService`).
- **Attachments & Reports:** Receipt/file attachments (local or S3-compatible storage) and analytical financial reports (`fl_chart`).
- **Security & Auth:** JWT access tokens with rotating refresh tokens, Google Sign-In, biometric local auth on mobile, and password reset emails.
- **Notifications:** Scheduled financial reminders (`SendFinancialReminders`) delivered via Firebase Cloud Messaging (FCM).

## Tech Stack

- **Backend:** PHP 8.4, Laravel 13, Eloquent ORM, `firebase/php-jwt`, MySQL 8.4 / SQLite, Redis, Docker Compose, Nginx
- **Client:** Flutter (Dart), `provider`, `go_router`, `dio`, `sqflite`, `fl_chart`, `flutter_secure_storage`, `local_auth`, Firebase Messaging
- **Testing:** 15+ Laravel PHPUnit feature/unit test suites + 17+ Flutter unit/widget test suites

## Quick Start

### 1. Backend (Local with SQLite)

```bash
git clone https://github.com/AmazingBaki/finance-tracker.git
cd finance-tracker
composer install
cp .env.example .env
php artisan key:generate
php artisan migrate --seed
php artisan serve
```

### 2. Backend (Docker Compose)

```bash
cp .env.example .env
docker compose up -d --build
```

### 3. Flutter Client

```bash
cd mobile
flutter pub get
flutter run
```

## Running Tests

### Backend (PHPUnit)

```bash
php artisan test
```

### Mobile / Cross-Platform (Flutter)

```bash
cd mobile
flutter test
```

## Project Structure

- `app/Http/Controllers/Api/V1/` — Versioned REST API controllers (Auth, Accounts, Transactions, Transfers, Budgets, Goals, Debts, Loans, Investments, Imports, Reports, Sync, Notifications)
- `app/Services/` — Domain services (JWT, Sync, Statement Import, Loan Calculations, Exchange Rates, FCM)
- `database/migrations/` — Full relational schema with UUIDs
- `tests/Feature/` & `tests/Unit/` — Automated Laravel test suite
- `mobile/` — Flutter application and Dart test suite (`mobile/test/`)
- `docker/` & `docker-compose.yml` — Containerized production/dev environment

## Contributing & Security

- Please read [CONTRIBUTING.md](CONTRIBUTING.md) and our [Code of Conduct](CODE_OF_CONDUCT.md) before opening a Pull Request.
- To report a security issue, see [SECURITY.md](SECURITY.md).

## License

Licensed under the [MIT License](LICENSE).
