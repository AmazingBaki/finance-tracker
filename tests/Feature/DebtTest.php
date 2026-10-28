<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class DebtTest extends TestCase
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
            'name' => 'Debt User',
            'email' => 'debt@example.com',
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
            'initial_balance' => 50000,
        ])->assertSuccessful();
        $this->accountId = $account->json('data.id');
    }

    public function test_can_create_they_owe_debt_with_account_deduction(): void
    {
        // I lent 10,000 to Азамат from my account (50,000 -> 40,000)
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/debts', [
            'type' => 'they_owe',
            'person_name' => 'Азамат',
            'person_phone' => '+996555123456',
            'amount' => 10000,
            'issue_date' => '2026-10-20',
            'due_date' => '2026-11-20',
            'account_id' => $this->accountId,
            'description' => 'В долг до зарплаты',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.type', 'they_owe')
            ->assertJsonPath('data.person_name', 'Азамат')
            ->assertJsonPath('data.amount', 10000)
            ->assertJsonPath('data.paid_amount', 0)
            ->assertJsonPath('data.remaining_amount', 10000)
            ->assertJsonPath('data.status', 'active')
            ->assertJsonPath('data.is_settled', false);

        // Account balance is now 40,000
        $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$this->accountId}")
            ->assertJsonPath('data.current_balance', '40000.0000');
    }

    public function test_can_create_i_owe_debt_with_account_credit(): void
    {
        // I borrowed 20,000 from Бакыт into my account (50,000 -> 70,000)
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/debts', [
            'type' => 'i_owe',
            'person_name' => 'Бакыт',
            'amount' => 20000,
            'issue_date' => '2026-10-23',
            'account_id' => $this->accountId,
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.type', 'i_owe')
            ->assertJsonPath('data.amount', 20000)
            ->assertJsonPath('data.remaining_amount', 20000);

        // Account balance is now 70,000
        $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$this->accountId}")
            ->assertJsonPath('data.current_balance', '70000.0000');
    }

    public function test_can_make_partial_and_full_debt_repayment(): void
    {
        // Debt: Азамат owes me 10,000
        $debt = $this->withHeaders($this->headers)->postJson('/api/v1/debts', [
            'type' => 'they_owe',
            'person_name' => 'Азамат',
            'amount' => 10000,
            'issue_date' => '2026-10-10',
            'account_id' => $this->accountId,
        ])->assertCreated();
        $debtId = $debt->json('data.id');

        // Account balance is 40,000
        // Partial repayment: Азамат returns 4,000 -> account becomes 44,000
        $payment1 = $this->withHeaders($this->headers)->postJson("/api/v1/debts/{$debtId}/payments", [
            'amount' => 4000,
            'account_id' => $this->accountId,
            'note' => 'Первая часть',
        ]);

        $payment1->assertCreated()
            ->assertJsonPath('data.paid_amount', 4000)
            ->assertJsonPath('data.remaining_amount', 6000)
            ->assertJsonPath('data.percentage', 40)
            ->assertJsonPath('data.status', 'active');

        $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$this->accountId}")
            ->assertJsonPath('data.current_balance', '44000.0000');

        // Full repayment: Азамат returns remaining 6,000 -> debt settled, account becomes 50,000
        $payment2 = $this->withHeaders($this->headers)->postJson("/api/v1/debts/{$debtId}/payments", [
            'amount' => 6000,
            'account_id' => $this->accountId,
            'note' => 'Окончательный расчет',
        ]);

        $payment2->assertCreated()
            ->assertJsonPath('data.paid_amount', 10000)
            ->assertJsonPath('data.remaining_amount', 0)
            ->assertJsonPath('data.percentage', 100)
            ->assertJsonPath('data.status', 'settled')
            ->assertJsonPath('data.is_settled', true);

        $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$this->accountId}")
            ->assertJsonPath('data.current_balance', '50000.0000');
    }

    public function test_debts_index_returns_totals_and_summary(): void
    {
        // 1. I owe 15,000
        $this->withHeaders($this->headers)->postJson('/api/v1/debts', [
            'type' => 'i_owe',
            'person_name' => 'Банк / Друг',
            'amount' => 15000,
            'issue_date' => '2026-10-01',
        ])->assertCreated();

        // 2. Someone owes me 25,000
        $this->withHeaders($this->headers)->postJson('/api/v1/debts', [
            'type' => 'they_owe',
            'person_name' => 'Коллега',
            'amount' => 25000,
            'issue_date' => '2026-10-05',
        ])->assertCreated();

        $response = $this->withHeaders($this->headers)->getJson('/api/v1/debts');

        $response->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('summary.total_i_owe', 15000)
            ->assertJsonPath('summary.total_they_owe', 25000)
            ->assertJsonPath('summary.net_balance', 10000);
    }

    public function test_overdue_debt_detected(): void
    {
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/debts', [
            'type' => 'they_owe',
            'person_name' => 'Должник с просрочкой',
            'amount' => 5000,
            'issue_date' => '2026-09-01',
            'due_date' => '2026-10-01', // in the past
        ])->assertCreated();

        $this->assertTrue($response->json('data.is_overdue'));
        $this->assertLessThan(0, $response->json('data.days_until_due'));
    }

    public function test_can_update_and_delete_debt(): void
    {
        $debt = $this->withHeaders($this->headers)->postJson('/api/v1/debts', [
            'type' => 'they_owe',
            'person_name' => 'Временный',
            'amount' => 3000,
            'issue_date' => '2026-10-23',
        ])->assertCreated();
        $id = $debt->json('data.id');

        $this->withHeaders($this->headers)->putJson("/api/v1/debts/{$id}", [
            'person_name' => 'Обновленный',
            'amount' => 4500,
        ])->assertOk()
            ->assertJsonPath('data.person_name', 'Обновленный')
            ->assertJsonPath('data.amount', 4500);

        $this->withHeaders($this->headers)->deleteJson("/api/v1/debts/{$id}")
            ->assertNoContent();

        $this->withHeaders($this->headers)->getJson("/api/v1/debts/{$id}")
            ->assertNotFound();
    }
}
