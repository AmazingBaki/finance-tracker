<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReportTest extends TestCase
{
    use RefreshDatabase;

    private array $headers;

    private string $accountId;

    private string $incomeCategoryId;

    private string $expenseCategoryId;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Report User',
            'email' => 'report@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test phone',
        ])->assertCreated();

        $token = $registration->json('data.access_token');
        $currencyId = $registration->json('data.user.base_currency.id');
        $this->headers = ['Authorization' => "Bearer {$token}"];

        $account = $this->withHeaders($this->headers)->postJson('/api/v1/accounts', [
            'name' => 'Основной счёт',
            'type' => 'bank_card',
            'currency_id' => $currencyId,
            'initial_balance' => 100000,
        ])->assertSuccessful();
        $this->accountId = $account->json('data.id');

        $incomeCat = $this->withHeaders($this->headers)->postJson('/api/v1/categories', [
            'name' => 'Зарплата',
            'type' => 'income',
        ])->assertSuccessful();
        $this->incomeCategoryId = $incomeCat->json('data.id');

        $expenseCat = $this->withHeaders($this->headers)->postJson('/api/v1/categories', [
            'name' => 'Еда и напитки',
            'type' => 'expense',
        ])->assertSuccessful();
        $this->expenseCategoryId = $expenseCat->json('data.id');

        // Create transactions in October 2026
        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->incomeCategoryId,
            'type' => 'income',
            'amount' => 50000,
            'transaction_date' => '2026-10-15 10:00:00',
            'description' => 'Зарплата октябрь',
        ])->assertSuccessful();

        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->expenseCategoryId,
            'type' => 'expense',
            'amount' => 5000,
            'transaction_date' => '2026-10-16 12:00:00',
            'description' => 'Продукты',
        ])->assertSuccessful();

        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->expenseCategoryId,
            'type' => 'expense',
            'amount' => 3000,
            'transaction_date' => '2026-10-17 14:00:00',
            'description' => 'Кафе',
        ])->assertSuccessful();

        // Create transactions in September 2026
        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->incomeCategoryId,
            'type' => 'income',
            'amount' => 45000,
            'transaction_date' => '2026-09-15 10:00:00',
            'description' => 'Зарплата сентябрь',
        ])->assertSuccessful();

        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->expenseCategoryId,
            'type' => 'expense',
            'amount' => 7000,
            'transaction_date' => '2026-09-20 12:00:00',
            'description' => 'Кафе сентябрь',
        ])->assertSuccessful();
    }

    public function test_transactions_can_be_filtered_by_category_and_paginated(): void
    {
        $firstPage = $this->withHeaders($this->headers)->getJson('/api/v1/transactions?'.http_build_query([
            'category_id' => $this->expenseCategoryId,
            'type' => 'expense',
            'from' => '2026-10-01',
            'to' => '2026-10-31',
            'per_page' => 1,
            'page' => 1,
        ]));

        $firstPage->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('meta.current_page', 1)
            ->assertJsonPath('meta.last_page', 2)
            ->assertJsonPath('data.0.category.id', $this->expenseCategoryId);

        $secondPage = $this->withHeaders($this->headers)->getJson('/api/v1/transactions?'.http_build_query([
            'category_id' => $this->expenseCategoryId,
            'type' => 'expense',
            'from' => '2026-10-01',
            'to' => '2026-10-31',
            'per_page' => 1,
            'page' => 2,
        ]));

        $secondPage->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('meta.current_page', 2)
            ->assertJsonPath('data.0.category.id', $this->expenseCategoryId);
    }

    public function test_summary_returns_correct_totals(): void
    {
        $response = $this->withHeaders($this->headers)->getJson('/api/v1/reports/summary?from=2026-10-01&to=2026-10-31');

        $response->assertOk()
            ->assertJsonPath('data.total_income', 50000)
            ->assertJsonPath('data.total_expense', 8000)
            ->assertJsonPath('data.net_cash_flow', 42000)
            ->assertJsonPath('data.income_count', 1)
            ->assertJsonPath('data.expense_count', 2)
            ->assertJsonPath('data.total_count', 3);
    }

    public function test_by_category_groups_expenses(): void
    {
        $response = $this->withHeaders($this->headers)->getJson(
            '/api/v1/reports/by-category?from=2026-10-01&to=2026-10-31&type=expense'
        );

        $response->assertOk()
            ->assertJsonPath('data.type', 'expense')
            ->assertJsonPath('data.grand_total', 8000)
            ->assertJsonPath('data.categories.0.category_name', 'Еда и напитки')
            ->assertJsonPath('data.categories.0.total', 8000)
            ->assertJsonPath('data.categories.0.percentage', 100);
    }

    public function test_by_account_returns_breakdown(): void
    {
        $response = $this->withHeaders($this->headers)->getJson(
            '/api/v1/reports/by-account?from=2026-10-01&to=2026-10-31'
        );

        $response->assertOk()
            ->assertJsonCount(1, 'data.accounts')
            ->assertJsonPath('data.accounts.0.total_income', 50000)
            ->assertJsonPath('data.accounts.0.total_expense', 8000)
            ->assertJsonPath('data.accounts.0.account_name', 'Основной счёт');
    }

    public function test_monthly_returns_12_months(): void
    {
        $response = $this->withHeaders($this->headers)->getJson(
            '/api/v1/reports/monthly?year=2026'
        );

        $response->assertOk()
            ->assertJsonPath('data.year', 2026)
            ->assertJsonCount(12, 'data.months')
            ->assertJsonPath('data.months.9.income', 50000)
            ->assertJsonPath('data.months.9.expense', 8000)
            ->assertJsonPath('data.months.8.income', 45000)
            ->assertJsonPath('data.months.8.expense', 7000);
    }

    public function test_top_transactions_ordered_by_amount(): void
    {
        $response = $this->withHeaders($this->headers)->getJson(
            '/api/v1/reports/top-transactions?from=2026-10-01&to=2026-10-31&limit=5'
        );

        $response->assertOk()
            ->assertJsonCount(3, 'data.transactions')
            ->assertJsonPath('data.transactions.0.amount', 50000)
            ->assertJsonPath('data.transactions.1.amount', 5000)
            ->assertJsonPath('data.transactions.2.amount', 3000);
    }

    public function test_comparison_current_vs_previous_month(): void
    {
        $response = $this->withHeaders($this->headers)->getJson(
            '/api/v1/reports/comparison?month=10&year=2026'
        );

        $response->assertOk()
            ->assertJsonPath('data.current.income', 50000)
            ->assertJsonPath('data.current.expense', 8000)
            ->assertJsonPath('data.previous.income', 45000)
            ->assertJsonPath('data.previous.expense', 7000);
    }

    public function test_summary_requires_dates(): void
    {
        $response = $this->withHeaders($this->headers)->getJson('/api/v1/reports/summary');
        $response->assertUnprocessable();
    }

    public function test_unauthenticated_returns_401(): void
    {
        $this->flushHeaders();
        $response = $this->getJson('/api/v1/reports/summary?from=2026-10-01&to=2026-10-31');
        $response->assertUnauthorized();
    }
}
