<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\Category;
use App\Models\Currency;
use App\Models\Transaction;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class SyncTest extends TestCase
{
    use RefreshDatabase;

    protected string $token;

    protected User $user;

    protected Account $account;

    protected Category $category;

    protected function setUp(): void
    {
        parent::setUp();
        $this->seed();

        $register = $this->postJson('/api/v1/auth/register', [
            'name' => 'Sync User',
            'email' => 'sync@example.com',
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Sync phone',
        ])->assertCreated();

        $this->token = $register->json('data.access_token');
        $this->user = User::where('email', 'sync@example.com')->first();

        $currency = Currency::where('code', 'KGS')->first();
        $this->account = Account::create([
            'user_id' => $this->user->id,
            'name' => 'Основной счёт',
            'type' => 'bank_card',
            'currency_id' => $currency->id,
            'initial_balance' => 20000,
            'current_balance' => 20000,
        ]);

        $this->category = Category::create([
            'user_id' => $this->user->id,
            'name' => 'Кафе',
            'type' => 'expense',
            'icon' => 'restaurant',
            'color' => '#FF5722',
        ]);
    }

    public function test_can_pull_full_and_incremental_sync_state(): void
    {
        $currency = Currency::where('code', 'KGS')->first();
        $tx = Transaction::create([
            'user_id' => $this->user->id,
            'account_id' => $this->account->id,
            'category_id' => $this->category->id,
            'currency_id' => $currency->id,
            'type' => 'expense',
            'amount' => 500,
            'transaction_date' => Carbon::now()->toDateString(),
            'description' => 'Обед',
        ]);

        // Full pull
        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->getJson('/api/v1/sync/pull');

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success');

        $data = $response->json('data');
        $this->assertNotEmpty($data['server_time']);
        $this->assertCount(1, $data['accounts']);
        $this->assertCount(1, $data['transactions']);
        $this->assertSame($tx->id, $data['transactions'][0]['id']);
        $this->assertSame('Кафе', $data['transactions'][0]['category_name']);

        // Incremental pull in the future should return 0 modified transactions
        $future = Carbon::now()->addHour()->toIso8601String();
        $incrementalResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->getJson("/api/v1/sync/pull?since={$future}");

        $incrementalResponse->assertStatus(200);
        $this->assertCount(0, $incrementalResponse->json('data.transactions'));
    }

    public function test_can_push_offline_account_update_and_recalculate_balance(): void
    {
        $payload = [
            'mutations' => [
                [
                    'client_mutation_id' => 'mut-account-update-001',
                    'entity_type' => 'account',
                    'entity_id' => $this->account->id,
                    'action' => 'update',
                    'payload' => [
                        'name' => 'Обновлённый счёт',
                        'type' => 'cash',
                        'initial_balance' => 25000,
                    ],
                ],
            ],
        ];

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/sync/push', $payload);

        $response->assertOk()
            ->assertJsonPath('data.results.0.status', 'applied');
        $this->account->refresh();
        $this->assertSame('Обновлённый счёт', $this->account->name);
        $this->assertSame('cash', $this->account->type);
        $this->assertSame(25000.0, (float) $this->account->initial_balance);
        $this->assertSame(25000.0, (float) $this->account->current_balance);
    }

    public function test_can_push_offline_transaction_creation_and_balance_updates(): void
    {
        $clientTxId = (string) Str::uuid();
        $mutationId = 'mut-tx-001';

        $payload = [
            'mutations' => [
                [
                    'client_mutation_id' => $mutationId,
                    'entity_type' => 'transaction',
                    'entity_id' => $clientTxId,
                    'action' => 'create',
                    'payload' => [
                        'id' => $clientTxId,
                        'account_id' => $this->account->id,
                        'category_id' => $this->category->id,
                        'type' => 'expense',
                        'amount' => 1500,
                        'transaction_date' => '2026-10-25',
                        'description' => 'Офлайн покупка',
                    ],
                ],
            ],
        ];

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/sync/push', $payload);

        $response->assertStatus(200)
            ->assertJsonPath('status', 'success')
            ->assertJsonPath('data.results.0.status', 'applied');

        // Verify transaction exists in DB
        $this->assertDatabaseHas('transactions', [
            'id' => $clientTxId,
            'amount' => 1500,
            'description' => 'Офлайн покупка',
        ]);

        // Verify account balance updated: 20000 - 1500 = 18500
        $this->account->refresh();
        $this->assertEquals(18500, (float) $this->account->current_balance);
    }

    public function test_push_is_idempotent_when_retried(): void
    {
        $clientTxId = (string) Str::uuid();
        $mutationId = 'mut-tx-retry-999';

        $payload = [
            'mutations' => [
                [
                    'client_mutation_id' => $mutationId,
                    'entity_type' => 'transaction',
                    'entity_id' => $clientTxId,
                    'action' => 'create',
                    'payload' => [
                        'id' => $clientTxId,
                        'account_id' => $this->account->id,
                        'category_id' => $this->category->id,
                        'type' => 'expense',
                        'amount' => 300,
                        'transaction_date' => '2026-10-25',
                        'description' => 'Кофе',
                    ],
                ],
            ],
        ];

        // First push
        $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/sync/push', $payload)
            ->assertStatus(200);

        $this->account->refresh();
        $this->assertEquals(19700, (float) $this->account->current_balance);

        // Retry identical push (e.g. timeout / network dropped)
        $retryResponse = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/sync/push', $payload);

        $retryResponse->assertStatus(200);

        // Balance must still be 19700 (not deducted twice!)
        $this->account->refresh();
        $this->assertEquals(19700, (float) $this->account->current_balance);
        $this->assertEquals(1, Transaction::where('id', $clientTxId)->count());
    }

    public function test_can_push_offline_transaction_deletion_and_reverse_balance(): void
    {
        $currency = Currency::where('code', 'KGS')->first();
        $tx = Transaction::create([
            'user_id' => $this->user->id,
            'account_id' => $this->account->id,
            'category_id' => $this->category->id,
            'currency_id' => $currency->id,
            'type' => 'expense',
            'amount' => 2000,
            'transaction_date' => Carbon::now()->toDateString(),
            'description' => 'Будет удалено офлайн',
        ]);
        $this->account->decrement('current_balance', 2000);
        $this->assertEquals(18000, (float) $this->account->fresh()->current_balance);

        $payload = [
            'mutations' => [
                [
                    'client_mutation_id' => 'mut-del-001',
                    'entity_type' => 'transaction',
                    'entity_id' => $tx->id,
                    'action' => 'delete',
                ],
            ],
        ];

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/sync/push', $payload);

        $response->assertStatus(200)
            ->assertJsonPath('data.results.0.status', 'applied');

        // Transaction is soft-deleted
        $this->assertSoftDeleted('transactions', ['id' => $tx->id]);

        // Balance reversed: 18000 + 2000 = 20000
        $this->account->refresh();
        $this->assertEquals(20000, (float) $this->account->current_balance);
    }

    public function test_push_rejects_invalid_offline_payload_without_creating_transaction(): void
    {
        $transactionId = (string) Str::uuid();

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/sync/push', [
                'mutations' => [[
                    'client_mutation_id' => 'mut-invalid-amount',
                    'entity_type' => 'transaction',
                    'entity_id' => $transactionId,
                    'action' => 'create',
                    'payload' => [
                        'id' => $transactionId,
                        'account_id' => $this->account->id,
                        'type' => 'expense',
                        'amount' => -100,
                        'transaction_date' => '2026-10-25',
                    ],
                ]],
            ]);

        $response->assertOk()
            ->assertJsonPath('data.results.0.status', 'failed');
        $this->assertDatabaseMissing('transactions', ['id' => $transactionId]);
    }

    public function test_push_cannot_claim_transaction_id_owned_by_another_user(): void
    {
        $currency = Currency::query()->where('code', 'KGS')->firstOrFail();
        $otherUser = User::factory()->create(['base_currency_id' => $currency->id]);
        $otherAccount = Account::create([
            'user_id' => $otherUser->id,
            'currency_id' => $currency->id,
            'name' => 'Чужой счёт',
            'type' => 'cash',
            'initial_balance' => 1000,
            'current_balance' => 1000,
        ]);
        $otherTransaction = Transaction::create([
            'user_id' => $otherUser->id,
            'account_id' => $otherAccount->id,
            'currency_id' => $currency->id,
            'type' => 'expense',
            'amount' => 10,
            'transaction_date' => '2026-10-25',
        ]);

        $response = $this->withHeader('Authorization', "Bearer {$this->token}")
            ->postJson('/api/v1/sync/push', [
                'mutations' => [[
                    'client_mutation_id' => 'mut-foreign-id',
                    'entity_type' => 'transaction',
                    'entity_id' => $otherTransaction->id,
                    'action' => 'create',
                    'payload' => [
                        'id' => $otherTransaction->id,
                        'account_id' => $this->account->id,
                        'type' => 'expense',
                        'amount' => 100,
                        'transaction_date' => '2026-10-25',
                    ],
                ]],
            ]);

        $response->assertOk()
            ->assertJsonPath('data.results.0.status', 'failed');
        $this->assertSame(1, Transaction::query()
            ->whereKey($otherTransaction->id)
            ->where('user_id', $otherUser->id)
            ->count());
    }
}
