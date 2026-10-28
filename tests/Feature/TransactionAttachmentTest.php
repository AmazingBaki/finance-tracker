<?php

namespace Tests\Feature;

use App\Models\Account;
use App\Models\Currency;
use App\Models\Transaction;
use App\Models\TransactionAttachment;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class TransactionAttachmentTest extends TestCase
{
    use RefreshDatabase;

    public function test_user_can_upload_download_and_delete_own_receipt(): void
    {
        Storage::fake('local');
        $this->seed();
        [$user, $token] = $this->registerUser('owner@example.com');
        $transaction = $this->createTransaction($user);
        $file = UploadedFile::fake()->create(
            'receipt.pdf',
            100,
            'application/pdf',
        );

        $uploadResponse = $this->withHeader('Authorization', "Bearer {$token}")
            ->postJson("/api/v1/transactions/{$transaction->id}/attachments", [
                'file' => $file,
            ]);

        $uploadResponse->assertCreated()
            ->assertJsonPath('data.original_name', 'receipt.pdf')
            ->assertJsonPath('data.mime_type', 'application/pdf');
        $attachment = TransactionAttachment::query()->firstOrFail();
        Storage::disk('local')->assertExists($attachment->path);

        $this->withHeader('Authorization', "Bearer {$token}")
            ->get("/api/v1/transaction-attachments/{$attachment->id}/download")
            ->assertOk()
            ->assertDownload('receipt.pdf');

        $this->withHeader('Authorization', "Bearer {$token}")
            ->deleteJson("/api/v1/transaction-attachments/{$attachment->id}")
            ->assertNoContent();
        $this->assertDatabaseMissing('transaction_attachments', [
            'id' => $attachment->id,
        ]);
        Storage::disk('local')->assertMissing($attachment->path);
    }

    public function test_user_cannot_access_another_users_receipt(): void
    {
        Storage::fake('local');
        $this->seed();
        [$owner, $ownerToken] = $this->registerUser('owner@example.com');
        [, $otherToken] = $this->registerUser('other@example.com');
        $transaction = $this->createTransaction($owner);
        $upload = $this->withHeader('Authorization', "Bearer {$ownerToken}")
            ->postJson("/api/v1/transactions/{$transaction->id}/attachments", [
                'file' => UploadedFile::fake()->create(
                    'receipt.pdf',
                    100,
                    'application/pdf',
                ),
            ])
            ->assertCreated();
        $attachmentId = $upload->json('data.id');

        $this->withHeader('Authorization', "Bearer {$otherToken}")
            ->getJson("/api/v1/transaction-attachments/{$attachmentId}/download")
            ->assertNotFound();
        $this->withHeader('Authorization', "Bearer {$otherToken}")
            ->deleteJson("/api/v1/transaction-attachments/{$attachmentId}")
            ->assertNotFound();
    }

    /**
     * @return array{User, string}
     */
    private function registerUser(string $email): array
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'Receipt User',
            'email' => $email,
            'password' => 'secret123',
            'password_confirmation' => 'secret123',
            'base_currency' => 'KGS',
            'device_name' => 'Test phone',
        ])->assertCreated();

        return [
            User::query()->where('email', $email)->firstOrFail(),
            $response->json('data.access_token'),
        ];
    }

    private function createTransaction(User $user): Transaction
    {
        $currency = Currency::query()->where('code', 'KGS')->firstOrFail();
        $account = Account::create([
            'user_id' => $user->id,
            'currency_id' => $currency->id,
            'name' => 'Карта',
            'type' => 'bank_card',
            'initial_balance' => 1000,
            'current_balance' => 900,
        ]);

        return Transaction::create([
            'user_id' => $user->id,
            'account_id' => $account->id,
            'currency_id' => $currency->id,
            'type' => 'expense',
            'amount' => 100,
            'transaction_date' => now(),
        ]);
    }
}
