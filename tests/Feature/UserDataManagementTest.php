<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\Category;
use App\Models\Currency;
use App\Models\Debt;
use App\Models\FinancialGoal;
use App\Models\Investment;
use App\Models\Loan;
use App\Models\Transaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Tests\TestCase;

class UserDataManagementTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();
    }

    public function test_user_can_export_all_financial_data(): void
    {
        $currency = Currency::where('code', 'KGS')->firstOrFail();
        $user = User::create([
            'name' => 'Data Export User',
            'email' => 'export@example.com',
            'password' => Hash::make('Password123!'),
            'base_currency_id' => $currency->id,
            'timezone' => 'Asia/Bishkek',
        ]);

        $account = Account::create([
            'user_id' => $user->id,
            'currency_id' => $currency->id,
            'name' => 'Основной счёт',
            'type' => 'card',
            'initial_balance' => 5000,
            'current_balance' => 5000,
        ]);

        $category = Category::create([
            'user_id' => $user->id,
            'name' => 'Продукты',
            'type' => 'expense',
            'icon' => 'shopping',
            'color' => '#FF5733',
        ]);

        Transaction::create([
            'user_id' => $user->id,
            'account_id' => $account->id,
            'category_id' => $category->id,
            'currency_id' => $currency->id,
            'type' => 'expense',
            'amount' => 1200,
            'amount_in_base_currency' => 1200,
            'transaction_date' => now(),
            'description' => 'Супермаркет',
        ]);

        Debt::create([
            'user_id' => $user->id,
            'currency_id' => $currency->id,
            'person_name' => 'Азамат',
            'type' => 'they_owe',
            'amount' => 3000,
            'remaining_amount' => 3000,
            'issue_date' => now()->toDateString(),
            'due_date' => now()->addMonth()->toDateString(),
            'status' => 'active',
        ]);

        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'export@example.com',
            'password' => 'Password123!',
        ])->assertOk();

        $token = $login->json('data.access_token');

        $response = $this->withHeader('Authorization', "Bearer $token")
            ->getJson('/api/v1/auth/export-data');

        $response->assertOk()
            ->assertHeader('Content-Disposition')
            ->assertJsonStructure([
                'status',
                'data' => [
                    'metadata',
                    'user',
                    'accounts',
                    'categories',
                    'transactions',
                    'transfers',
                    'budgets',
                    'goals',
                    'debts',
                    'loans',
                    'investments',
                ],
            ]);

        $this->assertCount(1, $response->json('data.accounts'));
        $this->assertCount(1, $response->json('data.categories'));
        $this->assertCount(1, $response->json('data.transactions'));
        $this->assertCount(1, $response->json('data.debts'));
        $this->assertEquals('export@example.com', $response->json('data.user.email'));
    }

    public function test_user_can_delete_account_with_password(): void
    {
        $currency = Currency::where('code', 'KGS')->firstOrFail();
        $user = User::create([
            'name' => 'Delete Me',
            'email' => 'deleteme@example.com',
            'password' => Hash::make('DeletePass123!'),
            'base_currency_id' => $currency->id,
        ]);

        $account = Account::create([
            'user_id' => $user->id,
            'currency_id' => $currency->id,
            'name' => 'Счёт на удаление',
            'type' => 'cash',
            'initial_balance' => 100,
            'current_balance' => 100,
        ]);

        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'deleteme@example.com',
            'password' => 'DeletePass123!',
        ])->assertOk();

        $token = $login->json('data.access_token');

        $response = $this->withHeader('Authorization', "Bearer $token")
            ->deleteJson('/api/v1/auth/delete-account', [
                'password' => 'DeletePass123!',
            ]);

        $response->assertOk()
            ->assertJsonPath('status', 'success');

        $this->assertDatabaseMissing('users', ['id' => $user->id]);
        $this->assertDatabaseMissing('accounts', ['id' => $account->id]);
    }

    public function test_user_cannot_delete_account_with_incorrect_password(): void
    {
        $currency = Currency::where('code', 'KGS')->firstOrFail();
        $user = User::create([
            'name' => 'Wrong Pass',
            'email' => 'wrongpass@example.com',
            'password' => Hash::make('RealPass123!'),
            'base_currency_id' => $currency->id,
        ]);

        $login = $this->postJson('/api/v1/auth/login', [
            'email' => 'wrongpass@example.com',
            'password' => 'RealPass123!',
        ])->assertOk();

        $token = $login->json('data.access_token');

        $response = $this->withHeader('Authorization', "Bearer $token")
            ->deleteJson('/api/v1/auth/delete-account', [
                'password' => 'IncorrectPass!',
            ]);

        $response->assertStatus(422)
            ->assertJsonValidationErrors(['password']);

        $this->assertDatabaseHas('users', ['id' => $user->id]);
    }

    public function test_oauth_user_without_password_can_delete_with_confirmation_phrase(): void
    {
        $currency = Currency::where('code', 'KGS')->firstOrFail();
        $user = User::create([
            'name' => 'Google User Without Pass',
            'email' => 'google_delete@example.com',
            'google_id' => 'google_998877',
            'password' => null,
            'base_currency_id' => $currency->id,
        ]);

        $jwt = app(\App\Services\JwtService::class);
        $tokens = $jwt->createTokenPair($user);
        $token = $tokens['access_token'];

        $response = $this->withHeader('Authorization', "Bearer $token")
            ->deleteJson('/api/v1/auth/delete-account', [
                'confirmation' => 'DELETE',
            ]);

        $response->assertOk()
            ->assertJsonPath('status', 'success');

        $this->assertDatabaseMissing('users', ['id' => $user->id]);
    }
}
