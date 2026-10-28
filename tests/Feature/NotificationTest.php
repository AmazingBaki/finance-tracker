<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\Budget;
use App\Models\Category;
use App\Models\Currency;
use App\Models\Debt;
use App\Models\Loan;
use App\Models\User;
use App\Models\UserNotification;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class NotificationTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Currency $currency;

    private string $token;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $register = $this->postJson('/api/v1/auth/register', [
            'name' => 'Notification User',
            'email' => 'notify@example.com',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
            'base_currency' => 'KGS',
            'device_id' => 'device-test-1',
            'device_name' => 'Pixel 8',
        ])->assertCreated();

        $this->token = $register->json('data.access_token');
        $this->user = User::where('email', 'notify@example.com')->first();
        $this->currency = Currency::where('code', 'KGS')->first();
    }

    public function test_can_register_and_delete_device_token(): void
    {
        // 1. Register token
        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/devices/token', [
                'token' => 'fcm_sample_token_abc_123',
                'platform' => 'android',
                'device_name' => 'Pixel 8 Pro',
            ]);

        $response->assertOk()
            ->assertJsonPath('data.token', 'fcm_sample_token_abc_123')
            ->assertJsonPath('data.platform', 'android');

        $this->assertDatabaseHas('device_tokens', [
            'user_id' => $this->user->id,
            'token' => 'fcm_sample_token_abc_123',
            'device_name' => 'Pixel 8 Pro',
        ]);

        // 2. Delete token
        $deleteResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->deleteJson('/api/v1/devices/token', [
                'token' => 'fcm_sample_token_abc_123',
            ]);

        $deleteResponse->assertOk();

        $this->assertDatabaseMissing('device_tokens', [
            'user_id' => $this->user->id,
            'token' => 'fcm_sample_token_abc_123',
        ]);
    }

    public function test_can_list_notifications_and_filter_unread(): void
    {
        // Create 2 notifications
        UserNotification::create([
            'user_id' => $this->user->id,
            'type' => 'budget_warning',
            'title' => 'Бюджет 80%',
            'body' => 'Вы израсходовали 80% бюджета',
            'is_read' => true,
            'read_at' => now(),
        ]);

        UserNotification::create([
            'user_id' => $this->user->id,
            'type' => 'loan_payment_due',
            'title' => 'Платёж по кредиту',
            'body' => 'Срок платежа завтра',
            'is_read' => false,
        ]);

        // All notifications
        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->getJson('/api/v1/notifications');

        $response->assertOk()
            ->assertJsonPath('unread_count', 1)
            ->assertJsonCount(2, 'data');

        // Filter unread only
        $unreadResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->getJson('/api/v1/notifications?unread_only=true');

        $unreadResponse->assertOk()
            ->assertJsonPath('unread_count', 1)
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.type', 'loan_payment_due');
    }

    public function test_can_mark_single_and_all_notifications_as_read(): void
    {
        $notif1 = UserNotification::create([
            'user_id' => $this->user->id,
            'type' => 'debt_due_soon',
            'title' => 'Долг',
            'body' => 'Срок возврата долга',
            'is_read' => false,
        ]);

        $notif2 = UserNotification::create([
            'user_id' => $this->user->id,
            'type' => 'goal_reached',
            'title' => 'Цель достигнута',
            'body' => 'Поздравляем',
            'is_read' => false,
        ]);

        // Mark single as read
        $readResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson("/api/v1/notifications/{$notif1->id}/read");

        $readResponse->assertOk()
            ->assertJsonPath('data.is_read', true);

        $this->assertTrue($notif1->fresh()->is_read);
        $this->assertFalse($notif2->fresh()->is_read);

        // Mark all as read
        $allReadResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/notifications/read-all');

        $allReadResponse->assertOk()
            ->assertJsonPath('updated_count', 1);

        $this->assertTrue($notif2->fresh()->is_read);
    }

    public function test_can_get_and_update_notification_preferences(): void
    {
        $getResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->getJson('/api/v1/notifications/preferences');

        $getResponse->assertOk()
            ->assertJsonPath('data.budget_alerts', true)
            ->assertJsonPath('data.remind_days_before', 3);

        $updateResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->putJson('/api/v1/notifications/preferences', [
                'budget_alerts' => false,
                'remind_days_before' => 5,
            ]);

        $updateResponse->assertOk()
            ->assertJsonPath('data.budget_alerts', false)
            ->assertJsonPath('data.remind_days_before', 5);

        $this->assertDatabaseHas('notification_preferences', [
            'user_id' => $this->user->id,
            'budget_alerts' => false,
            'remind_days_before' => 5,
        ]);
    }

    public function test_expense_exceeding_budget_thresholds_creates_notifications(): void
    {
        $account = Account::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->currency->id,
            'name' => 'Основной счёт',
            'type' => 'bank_card',
            'balance' => 50000,
            'is_active' => true,
        ]);

        $category = Category::create([
            'user_id' => $this->user->id,
            'name' => 'Кафе и рестораны',
            'type' => 'expense',
            'color' => '#FF5722',
        ]);

        $startOfMonth = now()->startOfMonth()->toDateString();
        $endOfMonth = now()->endOfMonth()->toDateString();

        $budget = Budget::create([
            'user_id' => $this->user->id,
            'category_id' => $category->id,
            'name' => 'Кафе на месяц',
            'amount' => 1000,
            'period' => 'monthly',
            'start_date' => $startOfMonth,
            'end_date' => $endOfMonth,
            'is_active' => true,
        ]);

        // 1. Spend 550 som (55% >= 50%)
        $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/transactions', [
                'account_id' => $account->id,
                'category_id' => $category->id,
                'type' => 'expense',
                'amount' => 550,
                'transaction_date' => now()->toDateString(),
                'description' => 'Ужин',
            ])->assertCreated();

        $this->assertDatabaseHas('user_notifications', [
            'user_id' => $this->user->id,
            'type' => 'budget_warning',
        ]);
        $this->assertTrue(UserNotification::query()
            ->where('user_id', $this->user->id)
            ->where('data->threshold', 50)
            ->exists());

        // 2. Spend another 300 som (total 850 som >= 80%)
        $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/transactions', [
                'account_id' => $account->id,
                'category_id' => $category->id,
                'type' => 'expense',
                'amount' => 300,
                'transaction_date' => now()->toDateString(),
                'description' => 'Кофе',
            ])->assertCreated();

        $this->assertTrue(UserNotification::query()
            ->where('user_id', $this->user->id)
            ->where('data->threshold', 80)
            ->exists());

        // 3. Spend another 200 som (total 1050 som >= 100%)
        $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/transactions', [
                'account_id' => $account->id,
                'category_id' => $category->id,
                'type' => 'expense',
                'amount' => 200,
                'transaction_date' => now()->toDateString(),
                'description' => 'Десерт',
            ])->assertCreated();

        $this->assertDatabaseHas('user_notifications', [
            'user_id' => $this->user->id,
            'type' => 'budget_exceeded',
        ]);
    }

    public function test_reminders_command_sends_alerts_for_upcoming_loans_and_debts(): void
    {
        $account = Account::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->currency->id,
            'name' => 'Счёт',
            'type' => 'bank_card',
            'balance' => 100000,
            'is_active' => true,
        ]);

        // Upcoming Loan payment due in 2 days
        $targetDay = Carbon::today('Asia/Bishkek')->addDays(2)->day;
        Loan::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->currency->id,
            'account_id' => $account->id,
            'name' => 'Ипотека',
            'payment_type' => 'annuity',
            'total_amount' => 2000000,
            'principal_amount' => 2000000,
            'interest_rate' => 14.5,
            'term_months' => 120,
            'start_date' => now()->subMonths(2)->toDateString(),
            'payment_day' => $targetDay,
            'monthly_payment' => 31750,
            'status' => 'active',
        ]);

        // Active Debt due in 1 day
        $debtDueDate = Carbon::today('Asia/Bishkek')->addDay()->toDateString();
        Debt::create([
            'user_id' => $this->user->id,
            'currency_id' => $this->currency->id,
            'person_name' => 'Азамат',
            'type' => 'they_owe',
            'amount' => 15000,
            'paid_amount' => 0,
            'issue_date' => now()->subDays(10)->toDateString(),
            'due_date' => $debtDueDate,
            'status' => 'active',
        ]);

        // Run the command
        $exitCode = Artisan::call('finance:send-reminders');
        $this->assertEquals(0, $exitCode);

        // Verify notifications generated
        $this->assertDatabaseHas('user_notifications', [
            'user_id' => $this->user->id,
            'type' => 'loan_payment_due',
        ]);

        $this->assertDatabaseHas('user_notifications', [
            'user_id' => $this->user->id,
            'type' => 'debt_due_soon',
        ]);
    }
}
