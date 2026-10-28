<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FinanceFlowTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_register_create_account_and_record_expense(): void
    {
        $this->seed();

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Bakyt',
            'email' => 'bakyt@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test phone',
        ])->assertCreated();

        $accessToken = $registration->json('data.access_token');
        $currencyId = $registration->json('data.user.base_currency.id');
        $headers = ['Authorization' => "Bearer {$accessToken}"];

        $account = $this->withHeaders($headers)->postJson('/api/v1/accounts', [
            'name' => 'Наличные',
            'type' => 'cash',
            'currency_id' => $currencyId,
            'initial_balance' => 10000,
        ])->assertSuccessful();

        $accountId = $account->json('data.id');

        $category = $this->withHeaders($headers)->postJson('/api/v1/categories', [
            'name' => 'Тестовые расходы',
            'type' => 'expense',
        ])->assertSuccessful();

        $this->withHeaders($headers)->postJson('/api/v1/transactions', [
            'account_id' => $accountId,
            'category_id' => $category->json('data.id'),
            'type' => 'expense',
            'amount' => 1000,
            'transaction_date' => '2026-10-23 10:00:00',
            'description' => 'Покупка продуктов',
        ])->assertSuccessful()
            ->assertJsonPath('data.amount', '1000.0000');

        $this->withHeaders($headers)->getJson("/api/v1/accounts/{$accountId}")
            ->assertOk()
            ->assertJsonPath('data.current_balance', '9000.0000');

        // Cannot delete account with transactions
        $this->withHeaders($headers)->deleteJson("/api/v1/accounts/{$accountId}")
            ->assertStatus(422)
            ->assertJsonValidationErrors(['account']);

        // Archive account
        $this->withHeaders($headers)->patchJson("/api/v1/accounts/{$accountId}/archive")
            ->assertOk()
            ->assertJsonPath('data.is_archived', true);

        // Unarchive account
        $this->withHeaders($headers)->patchJson("/api/v1/accounts/{$accountId}/unarchive")
            ->assertOk()
            ->assertJsonPath('data.is_archived', false);

        // Adjust initial balance from 10000 to 15000 -> current_balance should become 14000 (15000 - 1000)
        $this->withHeaders($headers)->putJson("/api/v1/accounts/{$accountId}", [
            'name' => 'Наличные обновлено',
            'type' => 'cash',
            'initial_balance' => 15000,
        ])->assertOk()
            ->assertJsonPath('data.name', 'Наличные обновлено')
            ->assertJsonPath('data.current_balance', '14000.0000');

        // Create second account for transfer testing
        $secondAccount = $this->withHeaders($headers)->postJson('/api/v1/accounts', [
            'name' => 'Карта',
            'type' => 'bank_card',
            'currency_id' => $currencyId,
            'initial_balance' => 5000,
        ])->assertSuccessful();
        $secondAccountId = $secondAccount->json('data.id');

        // Test transfer: 3000 from cash to card
        $transfer = $this->withHeaders($headers)->postJson('/api/v1/transfers', [
            'from_account_id' => $accountId,
            'to_account_id' => $secondAccountId,
            'source_amount' => 3000,
            'transaction_date' => '2026-10-23 11:00:00',
            'description' => 'Пополнение карты',
        ])->assertCreated();
        $transferId = $transfer->json('data.id');

        // Cash: 14000 - 3000 = 11000, Card: 5000 + 3000 = 8000
        $this->withHeaders($headers)->getJson("/api/v1/accounts/{$accountId}")
            ->assertJsonPath('data.current_balance', '11000.0000');
        $this->withHeaders($headers)->getJson("/api/v1/accounts/{$secondAccountId}")
            ->assertJsonPath('data.current_balance', '8000.0000');

        // Update transfer to 1000
        $this->withHeaders($headers)->putJson("/api/v1/transfers/{$transferId}", [
            'from_account_id' => $accountId,
            'to_account_id' => $secondAccountId,
            'source_amount' => 1000,
            'transaction_date' => '2026-10-23 11:00:00',
        ])->assertOk();

        // Cash: 14000 - 1000 = 13000, Card: 5000 + 1000 = 6000
        $this->withHeaders($headers)->getJson("/api/v1/accounts/{$accountId}")
            ->assertJsonPath('data.current_balance', '13000.0000');
        $this->withHeaders($headers)->getJson("/api/v1/accounts/{$secondAccountId}")
            ->assertJsonPath('data.current_balance', '6000.0000');

        // Delete (cancel) transfer
        $this->withHeaders($headers)->deleteJson("/api/v1/transfers/{$transferId}")
            ->assertNoContent();

        // Cash: 14000, Card: 5000
        $this->withHeaders($headers)->getJson("/api/v1/accounts/{$accountId}")
            ->assertJsonPath('data.current_balance', '14000.0000');
        $this->withHeaders($headers)->getJson("/api/v1/accounts/{$secondAccountId}")
            ->assertJsonPath('data.current_balance', '5000.0000');

        // Delete empty second account succeeds
        $this->withHeaders($headers)->deleteJson("/api/v1/accounts/{$secondAccountId}")
            ->assertNoContent();
    }

    public function test_refresh_token_is_rotated(): void
    {
        $this->seed();

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Test',
            'email' => 'refresh@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
        ])->assertCreated();

        $oldToken = $registration->json('data.refresh_token');

        $this->postJson('/api/v1/auth/refresh', ['refresh_token' => $oldToken])
            ->assertOk()
            ->assertJsonStructure(['data' => ['access_token', 'refresh_token', 'expires_in']]);

        $this->postJson('/api/v1/auth/refresh', ['refresh_token' => $oldToken])->assertUnauthorized();
    }
}
