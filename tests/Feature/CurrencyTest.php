<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\Currency;
use App\Models\Transaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CurrencyTest extends TestCase
{
    use RefreshDatabase;

    private array $headers;

    private User $user;

    private Currency $kgs;

    private Currency $usd;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Currency User',
            'email' => 'currency@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test device',
        ])->assertCreated();

        $token = $registration->json('data.access_token');
        $this->headers = ['Authorization' => "Bearer {$token}"];

        $this->user = User::where('email', 'currency@example.com')->first();
        $this->kgs = Currency::where('code', 'KGS')->first();
        $this->usd = Currency::where('code', 'USD')->first();
    }

    public function test_can_list_currencies(): void
    {
        $response = $this->getJson('/api/v1/currencies');

        $response->assertOk()
            ->assertJsonPath('data.0.code', 'EUR'); // Ordered by code: EUR, KGS, KZT, RUB, USD

        $this->assertCount(5, $response->json('data'));
    }

    public function test_get_exchange_rates_relative_to_user_base_currency(): void
    {
        $response = $this->withHeaders($this->headers)->getJson('/api/v1/exchange-rates');

        $response->assertOk()
            ->assertJsonPath('data.base_currency.code', 'KGS');

        $rates = collect($response->json('data.rates'));
        $usdRate = $rates->firstWhere('code', 'USD');
        $this->assertNotNull($usdRate);
        $this->assertGreaterThan(80, $usdRate['rate_to_base']);
    }

    public function test_user_can_set_custom_manual_rate(): void
    {
        $payload = [
            'from_currency_id' => $this->usd->id,
            'to_currency_id' => $this->kgs->id,
            'rate' => 89.50,
        ];

        $saveRes = $this->withHeaders($this->headers)->postJson('/api/v1/exchange-rates/manual', $payload);
        $saveRes->assertOk()
            ->assertJsonPath('data.rate', 89.5)
            ->assertJsonPath('data.is_custom', true);

        // Check rates endpoint reflects custom manual rate
        $ratesRes = $this->withHeaders($this->headers)->getJson('/api/v1/exchange-rates');
        $rates = collect($ratesRes->json('data.rates'));
        $usdRate = $rates->firstWhere('code', 'USD');

        $this->assertEquals(89.5, $usdRate['rate_to_base']);
        $this->assertTrue($usdRate['is_custom']);
    }

    public function test_sync_exchange_rates(): void
    {
        $response = $this->withHeaders($this->headers)->postJson('/api/v1/exchange-rates/sync');

        $response->assertOk()
            ->assertJsonPath('message', 'Курсы валют успешно обновлены');

        $this->assertGreaterThan(0, $response->json('count'));
    }

    public function test_foreign_currency_transaction_automatically_calculates_base_amount(): void
    {
        // Create USD account
        $account = Account::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->usd->id,
            'name' => 'Долларовый счёт',
            'type' => 'bank_card',
            'initial_balance' => 1000,
            'current_balance' => 1000,
        ]);

        // Create transaction in USD without specifying rate
        $txRes = $this->withHeaders($this->headers)->postJson('/api/v1/transactions', [
            'account_id' => $account->id,
            'type' => 'expense',
            'amount' => 100,
            'transaction_date' => '2026-10-20 12:00:00',
            'description' => 'Покупка за доллары',
        ]);

        $txRes->assertCreated();

        $amountInBase = $txRes->json('data.amount_in_base_currency');
        $rate = $txRes->json('data.exchange_rate');

        $this->assertNotNull($amountInBase);
        $this->assertGreaterThan(8000, $amountInBase); // 100 USD * ~87.5 = 8750
        $this->assertGreaterThan(80, $rate);
    }

    public function test_account_resource_contains_balance_in_base_currency(): void
    {
        $account = Account::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->usd->id,
            'name' => 'USD Card',
            'type' => 'bank_card',
            'initial_balance' => 500,
            'current_balance' => 500,
        ]);

        $res = $this->withHeaders($this->headers)->getJson("/api/v1/accounts/{$account->id}");

        $res->assertOk();
        $baseBalance = $res->json('data.current_balance_in_base');
        $this->assertGreaterThan(40000, $baseBalance); // 500 USD * 87.5 = 43750 KGS
    }

    public function test_user_can_change_base_currency_and_recalculate_history(): void
    {
        // Create USD account and transaction
        $account = Account::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->usd->id,
            'name' => 'USD Card',
            'type' => 'bank_card',
            'initial_balance' => 200,
            'current_balance' => 200,
        ]);

        $tx = Transaction::create([
            'user_id' => $this->user->id,
            'account_id' => $account->id,
            'currency_id' => $this->usd->id,
            'type' => 'expense',
            'amount' => 50,
            'amount_in_base_currency' => 4375, // in KGS
            'exchange_rate' => 87.5,
            'transaction_date' => '2026-10-20 12:00:00',
        ]);

        // Change base currency to USD
        $changeRes = $this->withHeaders($this->headers)->patchJson('/api/v1/user/base-currency', [
            'currency_id' => $this->usd->id,
            'recalculate_history' => true,
        ]);

        $changeRes->assertOk()
            ->assertJsonPath('data.base_currency.code', 'USD');

        // Refresh transaction: since account is USD and base is now USD, amount_in_base_currency should be 50.0
        $tx->refresh();
        $this->assertEquals(50.0, (float) $tx->amount_in_base_currency);
        $this->assertEquals(1.0, (float) $tx->exchange_rate);
    }
}
