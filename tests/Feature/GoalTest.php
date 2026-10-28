<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class GoalTest extends TestCase
{
    use RefreshDatabase;

    private array $headers;

    private string $accountId;

    private string $currencyId;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Goal User',
            'email' => 'goal@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test phone',
        ])->assertCreated();

        $token = $registration->json('data.access_token');
        $this->currencyId = $registration->json('data.user.base_currency.id');
        $this->headers = ['Authorization' => "Bearer {$token}"];

        $account = $this->withHeaders($this->headers)->postJson('/api/v1/accounts', [
            'name' => 'Накопительный счёт',
            'type' => 'bank_card',
            'currency_id' => $this->currencyId,
            'initial_balance' => 100000,
        ])->assertSuccessful();
        $this->accountId = $account->json('data.id');
    }

    public function test_can_create_financial_goal(): void
    {
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/goals', [
            'name' => 'Накопить на автомобиль',
            'target_amount' => 500000,
            'current_amount' => 50000,
            'target_date' => now()->addMonths(10)->toDateString(),
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.name', 'Накопить на автомобиль')
            ->assertJsonPath('data.target_amount', 500000)
            ->assertJsonPath('data.current_amount', 50000)
            ->assertJsonPath('data.remaining_amount', 450000)
            ->assertJsonPath('data.percentage', 10)
            ->assertJsonPath('data.status', 'active');

        $this->assertGreaterThan(0, $response->json('data.monthly_required'));
    }

    public function test_can_contribute_to_goal_from_account(): void
    {
        // 1. Create goal
        $goal = $this->withHeaders($this->headers)->postJson('/api/v1/goals', [
            'name' => 'Отпуск',
            'target_amount' => 100000,
            'current_amount' => 20000,
            'target_date' => now()->addMonths(5)->toDateString(),
        ])->assertCreated();
        $goalId = $goal->json('data.id');

        // Initial account balance is 100,000
        $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$this->accountId}")
            ->assertJsonPath('data.current_balance', '100000.0000');

        // 2. Contribute 30,000 from account
        $contribution = $this->withHeaders($this->headers)->postJson("/api/v1/goals/{$goalId}/contribute", [
            'amount' => 30000,
            'account_id' => $this->accountId,
            'note' => 'Зарплатное отчисление',
        ])->assertCreated();

        $contribution->assertJsonPath('data.current_amount', 50000)
            ->assertJsonPath('data.remaining_amount', 50000)
            ->assertJsonPath('data.percentage', 50)
            ->assertJsonPath('contribution.amount', 30000)
            ->assertJsonPath('contribution.note', 'Зарплатное отчисление');

        // 3. Verify account balance was deducted (100,000 - 30,000 = 70,000)
        $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$this->accountId}")
            ->assertJsonPath('data.current_balance', '70000.0000');

        // 4. Verify transaction was recorded
        $this->withHeaders($this->headers)->getJson('/api/v1/transactions')
            ->assertOk()
            ->assertJsonPath('data.0.amount', '30000.0000')
            ->assertJsonPath('data.0.description', 'Пополнение цели: Отпуск');
    }

    public function test_goal_completes_when_target_reached(): void
    {
        $goal = $this->withHeaders($this->headers)->postJson('/api/v1/goals', [
            'name' => 'Новый ноутбук',
            'target_amount' => 80000,
            'current_amount' => 70000,
            'target_date' => now()->addMonths(2)->toDateString(),
        ])->assertCreated();
        $goalId = $goal->json('data.id');

        // Add 15,000 -> current becomes 85,000 (exceeds 80,000)
        $res = $this->withHeaders($this->headers)->postJson("/api/v1/goals/{$goalId}/contribute", [
            'amount' => 15000,
        ])->assertCreated();

        $res->assertJsonPath('data.current_amount', 85000)
            ->assertJsonPath('data.status', 'completed')
            ->assertJsonPath('data.percentage', 100);
    }

    public function test_can_update_and_delete_goal(): void
    {
        $goal = $this->withHeaders($this->headers)->postJson('/api/v1/goals', [
            'name' => 'Ремонт',
            'target_amount' => 200000,
            'target_date' => now()->addYear()->toDateString(),
        ])->assertCreated();
        $goalId = $goal->json('data.id');

        $this->withHeaders($this->headers)->putJson("/api/v1/goals/{$goalId}", [
            'name' => 'Капитальный ремонт',
            'target_amount' => 300000,
        ])->assertOk()
            ->assertJsonPath('data.name', 'Капитальный ремонт')
            ->assertJsonPath('data.target_amount', 300000);

        $this->withHeaders($this->headers)->deleteJson("/api/v1/goals/{$goalId}")
            ->assertNoContent();

        $this->withHeaders($this->headers)->getJson("/api/v1/goals/{$goalId}")
            ->assertNotFound();
    }
}
