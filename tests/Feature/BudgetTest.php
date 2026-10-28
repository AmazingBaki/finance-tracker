<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class BudgetTest extends TestCase
{
    use RefreshDatabase;

    private array $headers;

    private string $accountId;

    private string $categoryId;

    private string $currencyId;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Budget User',
            'email' => 'budget@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test phone',
        ])->assertCreated();

        $token = $registration->json('data.access_token');
        $this->currencyId = $registration->json('data.user.base_currency.id');
        $this->headers = ['Authorization' => "Bearer {$token}"];

        $account = $this->withHeaders($this->headers)->postJson('/api/v1/accounts', [
            'name' => 'Основной счёт',
            'type' => 'bank_card',
            'currency_id' => $this->currencyId,
            'initial_balance' => 100000,
        ])->assertSuccessful();
        $this->accountId = $account->json('data.id');

        $category = $this->withHeaders($this->headers)->postJson('/api/v1/categories', [
            'name' => 'Рестораны',
            'type' => 'expense',
        ])->assertSuccessful();
        $this->categoryId = $category->json('data.id');
    }

    public function test_can_create_budget(): void
    {
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/budgets', [
            'name' => 'Питание вне дома',
            'amount' => 10000,
            'category_id' => $this->categoryId,
            'period_type' => 'monthly',
            'start_date' => '2026-10-01',
            'end_date' => '2026-10-31',
            'rollover_unused' => true,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.name', 'Питание вне дома')
            ->assertJsonPath('data.amount', 10000)
            ->assertJsonPath('data.period_type', 'monthly')
            ->assertJsonPath('data.rollover_unused', true)
            ->assertJsonPath('data.status', 'normal')
            ->assertJsonPath('data.spent', 0)
            ->assertJsonPath('data.remaining', 10000);
    }

    public function test_budget_calculates_spent_and_status(): void
    {
        // Budget of 10,000 for October
        $budget = $this->withHeaders($this->headers)->postJson('/api/v1/budgets', [
            'name' => 'Питание',
            'amount' => 10000,
            'category_id' => $this->categoryId,
            'period_type' => 'monthly',
            'start_date' => '2026-10-01',
            'end_date' => '2026-10-31',
        ])->assertCreated();
        $budgetId = $budget->json('data.id');

        // Initial: 0 spent -> normal
        $this->withHeaders($this->headers)->getJson("/api/v1/budgets/{$budgetId}")
            ->assertOk()
            ->assertJsonPath('data.spent', 0)
            ->assertJsonPath('data.status', 'normal');

        // Add 8,500 expense -> 85% spent -> status 'warning'
        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->categoryId,
            'type' => 'expense',
            'amount' => 8500,
            'transaction_date' => '2026-10-15 10:00:00',
            'description' => 'Ужин',
        ])->assertSuccessful();

        $this->withHeaders($this->headers)->getJson("/api/v1/budgets/{$budgetId}")
            ->assertOk()
            ->assertJsonPath('data.spent', 8500)
            ->assertJsonPath('data.remaining', 1500)
            ->assertJsonPath('data.percentage', 85)
            ->assertJsonPath('data.status', 'warning');

        // Add 2,000 more expense -> 10,500 total -> 105% spent -> status 'exceeded'
        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->categoryId,
            'type' => 'expense',
            'amount' => 2000,
            'transaction_date' => '2026-10-20 12:00:00',
            'description' => 'Банкет',
        ])->assertSuccessful();

        $this->withHeaders($this->headers)->getJson("/api/v1/budgets/{$budgetId}")
            ->assertOk()
            ->assertJsonPath('data.spent', 10500)
            ->assertJsonPath('data.remaining', 0)
            ->assertJsonPath('data.overspent', 500)
            ->assertJsonPath('data.percentage', 105)
            ->assertJsonPath('data.status', 'exceeded')
            ->assertJsonCount(2, 'transactions');
    }

    public function test_budget_rollover_from_previous_period(): void
    {
        // September budget: 10,000 limit, spent 6,000 -> 4,000 unused
        $this->withHeaders($this->headers)->postJson('/api/v1/budgets', [
            'name' => 'Питание сентябрь',
            'amount' => 10000,
            'category_id' => $this->categoryId,
            'period_type' => 'monthly',
            'start_date' => '2026-09-01',
            'end_date' => '2026-09-30',
        ])->assertCreated();

        $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $this->accountId,
            'category_id' => $this->categoryId,
            'type' => 'expense',
            'amount' => 6000,
            'transaction_date' => '2026-09-15 12:00:00',
        ])->assertSuccessful();

        // October budget with rollover_unused = true:
        // amount = 10,000, rollover = 4,000 -> effective_amount = 14,000!
        $octoberBudget = $this->withHeaders($this->headers)->postJson('/api/v1/budgets', [
            'name' => 'Питание октябрь',
            'amount' => 10000,
            'category_id' => $this->categoryId,
            'period_type' => 'monthly',
            'start_date' => '2026-10-01',
            'end_date' => '2026-10-31',
            'rollover_unused' => true,
        ])->assertCreated();

        $this->assertEquals(4000, $octoberBudget->json('data.rollover'));
        $this->assertEquals(14000, $octoberBudget->json('data.effective_amount'));
        $this->assertEquals(14000, $octoberBudget->json('data.remaining'));
    }

    public function test_can_update_and_delete_budget(): void
    {
        $budget = $this->withHeaders($this->headers)->postJson('/api/v1/budgets', [
            'name' => 'Временный план',
            'amount' => 5000,
            'period_type' => 'custom',
            'start_date' => '2026-10-01',
            'end_date' => '2026-10-10',
        ])->assertCreated();

        $id = $budget->json('data.id');

        $this->withHeaders($this->headers)->putJson("/api/v1/budgets/{$id}", [
            'name' => 'Обновленный план',
            'amount' => 8000,
        ])->assertOk()
            ->assertJsonPath('data.name', 'Обновленный план')
            ->assertJsonPath('data.amount', 8000);

        $this->withHeaders($this->headers)->deleteJson("/api/v1/budgets/{$id}")
            ->assertNoContent();

        $this->withHeaders($this->headers)->getJson("/api/v1/budgets/{$id}")
            ->assertNotFound();
    }
}
