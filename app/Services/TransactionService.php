<?php

namespace App\Services;

use App\Models\Account;
use App\Models\Category;
use App\Models\Transaction;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class TransactionService
{
    public function __construct(
        protected ExchangeRateService $rateService
    ) {}

    public function create(User $user, array $data): Transaction
    {
        return DB::transaction(function () use ($user, $data) {
            $account = $this->accountForUpdate($user, $data['account_id']);
            $this->validateCategory($user, $data['category_id'] ?? null, $data['type']);
            $this->resolveBaseAmountAndRate($user, $account, $data);

            $transaction = Transaction::create([
                ...$data,
                'user_id' => $user->id,
                'currency_id' => $account->currency_id,
            ]);

            $this->applyBalance($account, $data['type'], $data['amount']);

            $loaded = $transaction->load(['account.currency', 'category']);
            try {
                app(NotificationDispatcherService::class)->checkBudgetLimits($loaded);
            } catch (\Throwable) {
                // Do not fail transaction creation if notification dispatch encounters an issue
            }

            return $loaded->load('attachments');
        });
    }

    public function update(User $user, Transaction $transaction, array $data): Transaction
    {
        if ($transaction->transfer_id !== null) {
            throw ValidationException::withMessages(['transaction' => 'Transfer transactions must be changed through the transfer endpoint.']);
        }

        return DB::transaction(function () use ($user, $transaction, $data) {
            $oldAccount = $this->accountForUpdate($user, $transaction->account_id);
            $this->reverseBalance($oldAccount, $transaction->type, $transaction->amount);

            $merged = array_merge($transaction->only([
                'account_id', 'category_id', 'type', 'amount', 'exchange_rate',
                'transaction_date', 'merchant', 'description',
            ]), $data);

            $newAccount = $merged['account_id'] === $oldAccount->id
                ? $oldAccount
                : $this->accountForUpdate($user, $merged['account_id']);

            $this->validateCategory($user, $merged['category_id'] ?? null, $merged['type']);
            $merged['currency_id'] = $newAccount->currency_id;
            $this->resolveBaseAmountAndRate($user, $newAccount, $merged);

            $transaction->update($merged);
            $this->applyBalance($newAccount, $merged['type'], $merged['amount']);

            return $transaction->fresh(['account.currency', 'category', 'attachments']);
        });
    }

    public function delete(User $user, Transaction $transaction): void
    {
        if ($transaction->transfer_id !== null) {
            throw ValidationException::withMessages(['transaction' => 'Transfer transactions must be deleted through the transfer endpoint.']);
        }

        DB::transaction(function () use ($user, $transaction) {
            $account = $this->accountForUpdate($user, $transaction->account_id);
            $this->reverseBalance($account, $transaction->type, $transaction->amount);
            $transaction->delete();
        });
    }

    private function accountForUpdate(User $user, string $accountId): Account
    {
        return Account::query()
            ->where('user_id', $user->id)
            ->whereKey($accountId)
            ->lockForUpdate()
            ->firstOrFail();
    }

    private function validateCategory(User $user, ?string $categoryId, string $type): void
    {
        if ($categoryId === null) {
            return;
        }

        $exists = Category::query()
            ->whereKey($categoryId)
            ->where('type', $type)
            ->where(fn ($query) => $query->whereNull('user_id')->orWhere('user_id', $user->id))
            ->exists();

        if (! $exists) {
            throw ValidationException::withMessages(['category_id' => 'Category is unavailable or has a different type.']);
        }
    }

    private function applyBalance(Account $account, string $type, string|float|int $amount): void
    {
        $type === 'income' ? $account->increment('current_balance', $amount) : $account->decrement('current_balance', $amount);
    }

    private function reverseBalance(Account $account, string $type, string|float|int $amount): void
    {
        $type === 'income' ? $account->decrement('current_balance', $amount) : $account->increment('current_balance', $amount);
    }

    private function resolveBaseAmountAndRate(User $user, Account $account, array &$data): void
    {
        if (! $user->base_currency_id || $account->currency_id === $user->base_currency_id) {
            $data['exchange_rate'] = 1.0;
            $data['amount_in_base_currency'] = $data['amount'];

            return;
        }

        if (empty($data['exchange_rate'])) {
            $data['exchange_rate'] = $this->rateService->getRate(
                $account->currency_id,
                $user->base_currency_id,
                $data['transaction_date'] ?? null,
                $user->id
            );
        }

        $rate = (float) $data['exchange_rate'];
        $data['amount_in_base_currency'] = round((float) $data['amount'] * $rate, 4);
    }
}
