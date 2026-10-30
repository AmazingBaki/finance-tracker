<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\BankLogo;
use App\Models\Category;
use App\Models\Currency;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class WebAndAdminTest extends TestCase
{
    use RefreshDatabase;

    private User $user;
    private User $admin;
    private Currency $currency;

    protected function setUp(): void
    {
        parent::setUp();

        $this->currency = Currency::create([
            'code' => 'KGS',
            'name' => 'Kyrgyzstani Som',
            'symbol' => 'сом',
            'decimal_places' => 2,
            'is_active' => true,
        ]);

        $this->user = User::create([
            'name' => 'Обычный Пользователь',
            'email' => 'user@example.com',
            'password' => bcrypt('password123'),
            'base_currency_id' => $this->currency->id,
            'is_admin' => false,
        ]);

        $this->admin = User::create([
            'name' => 'Администратор',
            'email' => 'admin@example.com',
            'password' => bcrypt('admin12345'),
            'base_currency_id' => $this->currency->id,
            'is_admin' => true,
        ]);
    }

    public function test_guest_can_view_login_and_register_pages(): void
    {
        $this->get('/login')->assertOk()->assertSee('Вход в Finance Tracker');
        $this->get('/register')->assertOk()->assertSee('Создать аккаунт');
    }

    public function test_user_can_login_via_web(): void
    {
        $response = $this->post('/login', [
            'email' => 'user@example.com',
            'password' => 'password123',
        ]);

        $response->assertRedirect('/dashboard');
        $this->assertAuthenticatedAs($this->user);
    }

    public function test_authenticated_user_can_view_dashboard(): void
    {
        $this->actingAs($this->user);

        $response = $this->get('/dashboard');
        $response->assertOk();
        $response->assertSee('Дашборд и Затраты');
    }

    public function test_user_can_create_expense_transaction_from_web(): void
    {
        $this->actingAs($this->user);

        $account = Account::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->currency->id,
            'name' => 'Наличка',
            'type' => 'cash',
            'initial_balance' => 1000,
            'current_balance' => 1000,
        ]);

        $category = Category::create([
            'name' => 'Кафе',
            'type' => 'expense',
            'is_system' => true,
        ]);

        $response = $this->post('/transactions', [
            'account_id' => $account->id,
            'category_id' => $category->id,
            'type' => 'expense',
            'amount' => 250,
            'transaction_date' => now()->toDateString(),
            'note' => 'Обед в столовой',
        ]);

        $response->assertRedirect('/dashboard');
        $response->assertSessionHas('success');

        $this->assertDatabaseHas('transactions', [
            'user_id' => $this->user->id,
            'account_id' => $account->id,
            'category_id' => $category->id,
            'amount' => 250,
            'type' => 'expense',
        ]);

        $this->assertEquals(750, (float) $account->fresh()->current_balance);
    }

    public function test_account_duplicate_name_shows_warning_unless_confirmed(): void
    {
        $this->actingAs($this->user);

        Account::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->currency->id,
            'name' => 'MBank',
            'type' => 'bank_card',
            'initial_balance' => 500,
            'current_balance' => 500,
        ]);

        // Attempt to create another account with the same name without confirmation
        $response = $this->post('/accounts', [
            'name' => 'MBank',
            'type' => 'bank_card',
            'currency_id' => $this->currency->id,
            'initial_balance' => 100,
            'allow_duplicate' => 0,
        ]);

        $response->assertSessionHas('duplicate_warning');
        $this->assertEquals(1, Account::where('user_id', $this->user->id)->where('name', 'MBank')->count());

        // Now confirm duplicate creation
        $responseWithConfirm = $this->post('/accounts', [
            'name' => 'MBank',
            'type' => 'bank_card',
            'currency_id' => $this->currency->id,
            'initial_balance' => 200,
            'allow_duplicate' => 1,
        ]);

        $responseWithConfirm->assertRedirect('/accounts');
        $responseWithConfirm->assertSessionHas('success');
        $this->assertEquals(2, Account::where('user_id', $this->user->id)->where('name', 'MBank')->count());
    }

    public function test_non_admin_cannot_access_admin_panel(): void
    {
        $this->actingAs($this->user);

        $response = $this->get('/admin');
        $response->assertForbidden();
    }

    public function test_admin_can_access_admin_panel_and_manage_categories_with_bank_logos(): void
    {
        $this->actingAs($this->admin);

        $response = $this->get('/admin');
        $response->assertOk();
        $response->assertSee('Панель управления администратора');

        $bankLogo = BankLogo::create([
            'name' => 'Optima Bank',
            'code' => 'optima',
            'color' => '#EF4444',
            'logo_path' => 'https://example.com/optima.svg',
        ]);

        // Admin adds a category with bank logo
        $categoryResponse = $this->post('/admin/categories', [
            'name' => 'Платежи Оптима',
            'type' => 'expense',
            'color' => '#EF4444',
            'bank_logo_id' => $bankLogo->id,
        ]);

        $categoryResponse->assertRedirect();
        $this->assertDatabaseHas('categories', [
            'name' => 'Платежи Оптима',
            'bank_logo_id' => $bankLogo->id,
            'is_system' => true,
        ]);
    }
}

