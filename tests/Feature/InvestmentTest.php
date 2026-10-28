<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class InvestmentTest extends TestCase
{
    use RefreshDatabase;

    private array $headers;

    private string $currencyId;

    private string $accountId;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Investor User',
            'email' => 'investor@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Pixel 7',
        ])->assertCreated();

        $token = $registration->json('data.access_token');
        $this->currencyId = $registration->json('data.user.base_currency.id');
        $this->headers = ['Authorization' => "Bearer {$token}"];

        $account = $this->withHeaders($this->headers)->postJson('/api/v1/accounts', [
            'name' => 'Расчетный счет',
            'type' => 'bank_card',
            'currency_id' => $this->currencyId,
            'initial_balance' => 500000,
        ])->assertSuccessful();

        $this->accountId = $account->json('data.id');
    }

    public function test_can_create_deposit(): void
    {
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/investments', [
            'type' => 'deposit',
            'title' => 'Оптима Банк — Срочный',
            'amount' => 100000,
            'interest_rate' => 14.5,
            'currency_id' => $this->currencyId,
            'account_id' => $this->accountId,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addYear()->toDateString(),
            'payout_period' => 'monthly',
            'is_capitalized' => false,
            'notes' => 'Вклад на 1 год с ежемесячной выплатой',
        ])->assertCreated();

        $this->assertDatabaseHas('investments', [
            'title' => 'Оптима Банк — Срочный',
            'type' => 'deposit',
        ]);

        $analytics = $response->json('data.analytics');
        $this->assertNotNull($analytics);
        $this->assertGreaterThan(0, $analytics['projected_profit']);
        $this->assertGreaterThan(0, $analytics['periodic_payout']);
    }

    public function test_can_create_bond(): void
    {
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/investments', [
            'type' => 'bond',
            'title' => 'ОАО «Кыргызтелеком» Выпуск 3',
            'amount' => 50000,
            'interest_rate' => 16.0,
            'currency_id' => $this->currencyId,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addYears(2)->toDateString(),
            'payout_period' => 'quarterly',
            'is_capitalized' => false,
            'notes' => 'Корпоративные облигации',
        ])->assertCreated();

        $this->assertEquals('bond', $response->json('data.type'));
        $this->assertEquals(50000, (float) $response->json('data.amount'));
    }

    public function test_can_list_investments_with_summary(): void
    {
        $this->withHeaders($this->headers)->postJson('/api/v1/investments', [
            'type' => 'deposit',
            'title' => 'Демир Банк',
            'amount' => 100000,
            'interest_rate' => 14.0,
            'currency_id' => $this->currencyId,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addYear()->toDateString(),
            'payout_period' => 'monthly',
        ])->assertCreated();

        $this->withHeaders($this->headers)->postJson('/api/v1/investments', [
            'type' => 'bond',
            'title' => 'Гособлигации КР',
            'amount' => 50000,
            'interest_rate' => 15.0,
            'currency_id' => $this->currencyId,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addYear()->toDateString(),
            'payout_period' => 'quarterly',
        ])->assertCreated();

        $response = $this->withHeaders($this->headers)
            ->getJson('/api/v1/investments')
            ->assertSuccessful();

        $this->assertCount(2, $response->json('data'));
        $this->assertEquals(150000, (float) $response->json('summary.total_invested'));
        $this->assertEquals(1, $response->json('summary.deposits_count'));
        $this->assertEquals(1, $response->json('summary.bonds_count'));
    }

    public function test_can_close_and_delete_investment(): void
    {
        $created = $this->withHeaders($this->headers)->postJson('/api/v1/investments', [
            'type' => 'deposit',
            'title' => 'МБанк Депозит',
            'amount' => 20000,
            'interest_rate' => 12.0,
            'currency_id' => $this->currencyId,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addMonths(6)->toDateString(),
        ])->assertCreated();

        $id = $created->json('data.id');

        // Close
        $this->withHeaders($this->headers)
            ->postJson("/api/v1/investments/{$id}/close")
            ->assertSuccessful()
            ->assertJsonPath('data.status', 'closed');

        // Delete
        $this->withHeaders($this->headers)
            ->deleteJson("/api/v1/investments/{$id}")
            ->assertSuccessful();

        $this->assertSoftDeleted('investments', ['id' => $id]);
    }

    public function test_can_top_up_deposit(): void
    {
        $created = $this->withHeaders($this->headers)->postJson('/api/v1/investments', [
            'type' => 'deposit',
            'title' => 'Пополняемый депозит',
            'amount' => 50000,
            'interest_rate' => 13.0,
            'currency_id' => $this->currencyId,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addYear()->toDateString(),
        ])->assertCreated();

        $id = $created->json('data.id');

        $topUp = $this->withHeaders($this->headers)->postJson("/api/v1/investments/{$id}/top-up", [
            'amount' => 25000,
            'account_id' => $this->accountId,
            'notes' => 'Дополнительное внесение средств',
        ])->assertSuccessful();

        $this->assertEquals(75000.0, (float) $topUp->json('data.amount'));
        // Verify account balance was deducted
        $account = $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$this->accountId}")->assertSuccessful();
        $this->assertEquals(475000.0, (float) $account->json('data.current_balance'));
    }
}
