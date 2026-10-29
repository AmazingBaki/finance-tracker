<?php

use App\Http\Controllers\Api\V1\AccountController;
use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\BankLogoController;
use App\Http\Controllers\Api\V1\BudgetController;
use App\Http\Controllers\Api\V1\CategoryController;
use App\Http\Controllers\Api\V1\CurrencyController;
use App\Http\Controllers\Api\V1\DebtController;
use App\Http\Controllers\Api\V1\DeviceTokenController;
use App\Http\Controllers\Api\V1\GoalController;
use App\Http\Controllers\Api\V1\ImportController;
use App\Http\Controllers\Api\V1\InvestmentController;
use App\Http\Controllers\Api\V1\LoanController;
use App\Http\Controllers\Api\V1\NotificationController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\SyncController;
use App\Http\Controllers\Api\V1\TransactionAttachmentController;
use App\Http\Controllers\Api\V1\TransactionController;
use App\Http\Controllers\Api\V1\TransferController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function () {
    Route::get('currencies', [CurrencyController::class, 'index']);
    Route::get('bank-logos', [BankLogoController::class, 'index']);

    Route::post('loans/calculate', [LoanController::class, 'calculate']);

    Route::prefix('auth')->group(function () {
        Route::post('register', [AuthController::class, 'register'])->middleware('throttle:5,1');
        Route::post('login', [AuthController::class, 'login'])->middleware('throttle:10,1');
        Route::post('google', [AuthController::class, 'googleAuth'])->middleware('throttle:10,1');
        Route::post('refresh', [AuthController::class, 'refresh'])->middleware('throttle:30,1');
        Route::post('forgot-password', [AuthController::class, 'forgotPassword'])->middleware('throttle:5,1');
        Route::post('reset-password', [AuthController::class, 'resetPassword'])->middleware('throttle:5,1');
    });

    Route::middleware('auth.jwt')->group(function () {
        Route::get('auth/me', [AuthController::class, 'me']);
        Route::post('auth/logout', [AuthController::class, 'logout']);
        Route::get('auth/sessions', [AuthController::class, 'sessions']);
        Route::delete('auth/sessions/{id}', [AuthController::class, 'revokeSession']);
        Route::post('auth/logout-all', [AuthController::class, 'logoutAll']);
        Route::post('auth/change-password', [AuthController::class, 'changePassword']);
        Route::get('auth/export-data', [AuthController::class, 'exportData']);
        Route::delete('auth/delete-account', [AuthController::class, 'deleteAccount']);
        Route::patch('accounts/{account}/archive', [AccountController::class, 'archive']);
        Route::patch('accounts/{account}/unarchive', [AccountController::class, 'unarchive']);
        Route::apiResource('accounts', AccountController::class)->names('api.accounts');
        Route::apiResource('categories', CategoryController::class)->except('show');
        Route::post('bank-logos', [BankLogoController::class, 'store'])->middleware('admin');
        Route::delete('bank-logos/{id}', [BankLogoController::class, 'destroy'])->middleware('admin');
        Route::apiResource('transactions', TransactionController::class);
        Route::post('transactions/{transaction}/attachments', [TransactionAttachmentController::class, 'store']);
        Route::get('transaction-attachments/{attachment}/download', [TransactionAttachmentController::class, 'download'])
            ->name('transaction-attachments.download');
        Route::delete('transaction-attachments/{attachment}', [TransactionAttachmentController::class, 'destroy']);
        Route::apiResource('transfers', TransferController::class)->except(['index']);
        Route::apiResource('budgets', BudgetController::class);
        Route::post('goals/{goal}/contribute', [GoalController::class, 'contribute']);
        Route::apiResource('goals', GoalController::class);
        Route::post('debts/{debt}/payments', [DebtController::class, 'addPayment']);
        Route::apiResource('debts', DebtController::class);
        Route::post('loans/{loan}/payments', [LoanController::class, 'addPayment']);
        Route::patch('loans/{loan}/payments/{payment}/early', [LoanController::class, 'convertPaymentToEarly']);
        Route::apiResource('loans', LoanController::class);
        Route::post('investments/{investment}/close', [InvestmentController::class, 'close']);
        Route::post('investments/{investment}/top-up', [InvestmentController::class, 'topUp']);
        Route::apiResource('investments', InvestmentController::class);

        // Currencies & Exchange Rates
        Route::get('exchange-rates', [CurrencyController::class, 'rates']);
        Route::post('exchange-rates/manual', [CurrencyController::class, 'setManualRate']);
        Route::post('exchange-rates/sync', [CurrencyController::class, 'syncRates']);
        Route::patch('user/base-currency', [CurrencyController::class, 'updateBaseCurrency']);
        Route::post('user/recalculate-base-amounts', [CurrencyController::class, 'recalculate']);

        // Bank Statement Imports
        Route::prefix('imports')->group(function () {
            Route::post('preview', [ImportController::class, 'preview']);
            Route::post('confirm', [ImportController::class, 'confirm']);
            Route::get('/', [ImportController::class, 'index']);
            Route::get('{id}', [ImportController::class, 'show']);
        });

        // Offline Sync
        Route::prefix('sync')->group(function () {
            Route::get('pull', [SyncController::class, 'pull']);
            Route::post('push', [SyncController::class, 'push']);
        });

        // Device Tokens (FCM)
        Route::post('devices/token', [DeviceTokenController::class, 'store']);
        Route::delete('devices/token', [DeviceTokenController::class, 'destroy']);

        // Notifications & Preferences
        Route::prefix('notifications')->group(function () {
            Route::get('/', [NotificationController::class, 'index']);
            Route::post('test', [NotificationController::class, 'sendTest']);
            Route::post('read-all', [NotificationController::class, 'markAllAsRead']);
            Route::get('preferences', [NotificationController::class, 'getPreferences']);
            Route::put('preferences', [NotificationController::class, 'updatePreferences']);
            Route::post('{id}/read', [NotificationController::class, 'markAsRead']);
            Route::delete('{id}', [NotificationController::class, 'destroy']);
        });

        // Reports & Analytics
        Route::prefix('reports')->group(function () {
            Route::get('summary', [ReportController::class, 'summary']);
            Route::get('by-category', [ReportController::class, 'byCategory']);
            Route::get('by-account', [ReportController::class, 'byAccount']);
            Route::get('monthly', [ReportController::class, 'monthly']);
            Route::get('top-transactions', [ReportController::class, 'topTransactions']);
            Route::get('comparison', [ReportController::class, 'comparison']);
        });
    });
});
