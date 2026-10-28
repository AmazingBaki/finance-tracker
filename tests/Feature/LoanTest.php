<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\Loan;
use App\Models\LoanPayment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class LoanTest extends TestCase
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
            'name' => 'Loan User',
            'email' => 'loan@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test phone',
        ])->assertCreated();

        $token = $registration->json('data.access_token');
        $this->currencyId = $registration->json('data.user.base_currency.id');
        $this->headers = ['Authorization' => "Bearer {$token}"];

        $account = $this->withHeaders($this->headers)->postJson('/api/v1/accounts', [
            'name' => 'Основная карта',
            'type' => 'bank_card',
            'currency_id' => $this->currencyId,
            'initial_balance' => 200000,
        ])->assertSuccessful();

        $this->accountId = $account->json('data.id');
    }

    public function test_calculate_annuity_loan(): void
    {
        $response = $this->postJson('/api/v1/loans/calculate', [
            'total_amount' => 1200000,
            'down_payment' => 200000,
            'interest_rate' => 12.0,
            'term_months' => 12,
            'payment_type' => 'annuity',
            'start_date' => '2026-10-01',
            'payment_day' => 15,
        ]);

        $response->assertOk()
            ->assertJsonPath('data.term_months', 12)
            ->assertJsonPath('data.payment_type', 'annuity')
            ->assertJsonCount(12, 'data.schedule');

        $this->assertEquals(1000000, $response->json('data.principal_amount'));

        $monthlyPayment = $response->json('data.monthly_payment');
        $this->assertGreaterThan(88000, $monthlyPayment);
        $this->assertLessThan(89000, $monthlyPayment);

        // Schedule check
        $lastRow = $response->json('data.schedule.11');
        $this->assertEquals(0.0, $lastRow['remaining_balance']);
    }

    public function test_calculate_differentiated_loan(): void
    {
        $response = $this->postJson('/api/v1/loans/calculate', [
            'total_amount' => 600000,
            'down_payment' => 0,
            'interest_rate' => 10.0,
            'term_months' => 6,
            'payment_type' => 'differentiated',
            'start_date' => '2026-10-01',
        ]);

        $response->assertOk()
            ->assertJsonPath('data.payment_type', 'differentiated')
            ->assertJsonCount(6, 'data.schedule');

        $this->assertEquals(600000, $response->json('data.principal_amount'));

        $first = $response->json('data.first_month_payment');
        $last = $response->json('data.last_month_payment');
        $this->assertGreaterThan($last, $first);
    }

    public function test_can_create_and_view_saved_loan(): void
    {
        $payload = [
            'name' => 'Ипотека на квартиру',
            'bank_name' => 'Демир Банк',
            'account_id' => $this->accountId,
            'total_amount' => 3000000,
            'down_payment' => 600000,
            'interest_rate' => 14.0,
            'term_months' => 120,
            'payment_type' => 'annuity',
            'start_date' => '2026-10-01',
            'payment_day' => 10,
            'notes' => '3-комнатная квартира',
        ];

        $createRes = $this->withHeaders($this->headers)->postJson('/api/v1/loans', $payload);

        $createRes->assertCreated()
            ->assertJsonPath('data.name', 'Ипотека на квартиру')
            ->assertJsonPath('data.status', 'active');

        $this->assertEquals(2400000, $createRes->json('data.principal_amount'));

        $loanId = $createRes->json('data.id');

        // View single loan with schedule
        $showRes = $this->withHeaders($this->headers)->getJson("/api/v1/loans/{$loanId}");
        $showRes->assertOk()
            ->assertJsonPath('data.id', $loanId)
            ->assertJsonPath('data.bank_name', 'Демир Банк')
            ->assertJsonCount(120, 'data.schedule');
    }

    public function test_regular_payment_deducts_from_account_and_records_transaction(): void
    {
        $user = User::where('email', 'loan@example.com')->first();

        $loan = Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'account_id' => $this->accountId,
            'name' => 'Автокредит',
            'total_amount' => 500000,
            'down_payment' => 100000,
            'principal_amount' => 400000,
            'interest_rate' => 12.0,
            'term_months' => 24,
            'payment_type' => 'annuity',
            'start_date' => '2026-10-01',
            'payment_day' => 5,
            'monthly_payment' => 18829.0,
            'total_interest' => 51896.0,
            'total_payout' => 451896.0,
            'paid_principal' => 0,
            'paid_interest' => 0,
            'status' => 'active',
        ]);

        $paymentRes = $this->withHeaders($this->headers)->postJson("/api/v1/loans/{$loan->id}/payments", [
            'amount' => 18829.0,
            'account_id' => $this->accountId,
            'payment_date' => '2026-10-05 10:00:00',
            'is_early' => false,
            'notes' => 'Платёж за 1-й месяц',
        ]);

        $paymentRes->assertCreated()
            ->assertJsonPath('data.payment.is_early', false);

        $this->assertEquals(18829, $paymentRes->json('data.payment.amount'));

        // Account balance was deducted: 200,000 - 18,829 = 181,171
        $account = Account::find($this->accountId);
        $this->assertEquals(181171.0, (float) $account->current_balance);

        // Loan paid principal & interest increased
        $loan->refresh();
        $this->assertGreaterThan(0, $loan->paid_principal);
        $this->assertGreaterThan(0, $loan->paid_interest);
        $this->assertLessThan(400000.0, $loan->remaining_principal);
    }

    public function test_regular_payment_advances_next_payment_to_first_unpaid_schedule_row(): void
    {
        $user = User::where('email', 'loan@example.com')->first();

        $loan = Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'account_id' => $this->accountId,
            'name' => 'Автокредит',
            'total_amount' => 500000,
            'down_payment' => 100000,
            'principal_amount' => 400000,
            'interest_rate' => 12.0,
            'term_months' => 24,
            'payment_type' => 'annuity',
            'start_date' => '2026-10-01',
            'payment_day' => 5,
            'monthly_payment' => 18829.0,
            'total_interest' => 51896.0,
            'total_payout' => 451896.0,
            'status' => 'active',
        ]);

        $this->withHeaders($this->headers)->postJson("/api/v1/loans/{$loan->id}/payments", [
            'amount' => 18829.0,
            'payment_date' => '2026-10-28 10:00:00',
        ])->assertCreated();

        $loan->refresh();

        $this->assertTrue($loan->getSchedule()[0]['is_paid']);
        $this->assertEquals('2026-12-05', $loan->next_payment_date);
    }

    public function test_large_regular_payment_requires_early_repayment_flow(): void
    {
        $user = User::where('email', 'loan@example.com')->first();

        $loan = Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'name' => 'Автокредит',
            'total_amount' => 1200000,
            'principal_amount' => 1200000,
            'interest_rate' => 14.5,
            'term_months' => 60,
            'payment_type' => 'annuity',
            'start_date' => '2026-10-01',
            'payment_day' => 1,
            'monthly_payment' => 28233.94,
            'status' => 'active',
        ]);

        $this->withHeaders($this->headers)->postJson("/api/v1/loans/{$loan->id}/payments", [
            'amount' => 280000,
            'payment_date' => '2026-10-28 10:00:00',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors('amount');

        $this->assertDatabaseCount('loan_payments', 0);
    }

    public function test_partial_early_repayment_recalculates_payment_or_term(): void
    {
        $user = User::where('email', 'loan@example.com')->first();

        foreach (['reduce_payment', 'reduce_term'] as $earlyType) {
            $loan = Loan::create([
                'user_id' => $user->id,
                'currency_id' => $this->currencyId,
                'name' => "Кредит {$earlyType}",
                'total_amount' => 1200000,
                'principal_amount' => 1200000,
                'interest_rate' => 14.5,
                'term_months' => 60,
                'payment_type' => 'annuity',
                'start_date' => '2026-10-01',
                'payment_day' => 1,
                'monthly_payment' => 28233.94,
                'total_interest' => 494036.4,
                'total_payout' => 1694036.4,
                'status' => 'active',
            ]);

            $response = $this->withHeaders($this->headers)->postJson("/api/v1/loans/{$loan->id}/payments", [
                'amount' => 280000,
                'payment_date' => '2026-10-28 10:00:00',
                'is_early' => true,
                'early_type' => $earlyType,
            ]);

            $response->assertCreated()
                ->assertJsonPath('data.payment.is_early', true)
                ->assertJsonPath('data.payment.early_type', $earlyType)
                ->assertJsonPath('data.loan.remaining_principal', 920000);

            $loan->refresh();
            $schedule = $loan->getSchedule();

            $this->assertNotEmpty($schedule);
            $this->assertEquals('2026-11-01', $loan->next_payment_date);

            if ($earlyType === 'reduce_payment') {
                $this->assertCount(60, $schedule);
                $this->assertLessThan(28233.94, (float) $loan->monthly_payment);
            } else {
                $this->assertLessThan(60, count($schedule));
                $this->assertLessThanOrEqual(28233.94, (float) $loan->monthly_payment);
            }
        }
    }

    public function test_legacy_large_payment_can_be_converted_to_early_repayment(): void
    {
        $user = User::where('email', 'loan@example.com')->first();
        $loan = Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'name' => 'Avto',
            'total_amount' => 1200000,
            'principal_amount' => 1200000,
            'interest_rate' => 14.5,
            'term_months' => 60,
            'payment_type' => 'annuity',
            'start_date' => '2026-10-01',
            'payment_day' => 1,
            'monthly_payment' => 28233.94,
            'total_interest' => 494036.4,
            'total_payout' => 1694036.4,
            'paid_principal' => 265734,
            'paid_interest' => 14500,
            'status' => 'active',
        ]);
        $payment = LoanPayment::create([
            'loan_id' => $loan->id,
            'user_id' => $user->id,
            'amount' => 280234,
            'principal_part' => 265734,
            'interest_part' => 14500,
            'payment_date' => '2026-10-28 10:00:00',
            'is_early' => false,
        ]);

        $response = $this->withHeaders($this->headers)->patchJson(
            "/api/v1/loans/{$loan->id}/payments/{$payment->id}/early",
            ['early_type' => 'reduce_term']
        );

        $response->assertOk()
            ->assertJsonPath('data.payment.is_early', true)
            ->assertJsonPath('data.payment.early_type', 'reduce_term')
            ->assertJsonPath('data.loan.remaining_principal', 934266);

        $loan->refresh();
        $payment->refresh();

        $this->assertTrue($payment->is_early);
        $this->assertEquals(43, $loan->remaining_term_months);
        $this->assertEquals('2026-12-01', $loan->next_payment_date);
    }

    public function test_early_repayment_closes_loan(): void
    {
        $user = User::where('email', 'loan@example.com')->first();

        $loan = Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'account_id' => $this->accountId,
            'name' => 'Мелкий кредит',
            'total_amount' => 50000,
            'down_payment' => 0,
            'principal_amount' => 50000,
            'interest_rate' => 10.0,
            'term_months' => 6,
            'payment_type' => 'annuity',
            'start_date' => '2026-10-01',
            'monthly_payment' => 8578.0,
            'status' => 'active',
        ]);

        // Full early repayment
        $paymentRes = $this->withHeaders($this->headers)->postJson("/api/v1/loans/{$loan->id}/payments", [
            'amount' => 50000.0,
            'account_id' => $this->accountId,
            'payment_date' => '2026-10-10 12:00:00',
            'is_early' => true,
            'notes' => 'Полное досрочное закрытие',
        ]);

        $paymentRes->assertCreated();

        $loan->refresh();
        $this->assertEquals('paid_off', $loan->status);
        $this->assertEquals(0.0, $loan->remaining_principal);
    }

    public function test_loans_index_returns_summary(): void
    {
        $user = User::where('email', 'loan@example.com')->first();

        Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'name' => 'Кредит 1',
            'total_amount' => 100000,
            'principal_amount' => 100000,
            'interest_rate' => 12.0,
            'term_months' => 12,
            'monthly_payment' => 8884.0,
            'paid_principal' => 20000,
            'status' => 'active',
            'start_date' => '2026-10-01',
        ]);

        Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'name' => 'Кредит 2',
            'total_amount' => 50000,
            'principal_amount' => 50000,
            'interest_rate' => 10.0,
            'term_months' => 6,
            'monthly_payment' => 8578.0,
            'paid_principal' => 50000,
            'status' => 'paid_off',
            'start_date' => '2026-05-01',
        ]);

        $res = $this->withHeaders($this->headers)->getJson('/api/v1/loans');

        $res->assertOk()
            ->assertJsonPath('data.total_loans', 2)
            ->assertJsonPath('data.active_loans', 1)
            ->assertJsonCount(2, 'data.items');

        $this->assertEquals(80000, $res->json('data.total_debt_remaining'));
        $this->assertEquals(8884, $res->json('data.total_monthly_commitment'));
    }

    public function test_can_update_and_delete_loan(): void
    {
        $user = User::where('email', 'loan@example.com')->first();

        $loan = Loan::create([
            'user_id' => $user->id,
            'currency_id' => $this->currencyId,
            'name' => 'Кредит на технику',
            'total_amount' => 70000,
            'principal_amount' => 70000,
            'interest_rate' => 15.0,
            'term_months' => 12,
            'monthly_payment' => 6320.0,
            'status' => 'active',
            'start_date' => '2026-10-01',
        ]);

        $updateRes = $this->withHeaders($this->headers)->putJson("/api/v1/loans/{$loan->id}", [
            'name' => 'Кредит на ноутбук',
            'notes' => 'Обновленная заметка',
        ]);

        $updateRes->assertOk()
            ->assertJsonPath('data.name', 'Кредит на ноутбук')
            ->assertJsonPath('data.notes', 'Обновленная заметка');

        $deleteRes = $this->withHeaders($this->headers)->deleteJson("/api/v1/loans/{$loan->id}");
        $deleteRes->assertNoContent();

        $this->assertSoftDeleted('loans', ['id' => $loan->id]);
    }
}
