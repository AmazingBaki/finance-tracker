<?php

namespace App\Services;

use App\Models\Account;
use App\Models\Transaction;
use App\Models\Transfer;
use App\Models\User;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class TransferService
{
    public function create(User $user, array $data): Transfer
    {
        if ($data['from_account_id'] === $data['to_account_id']) {
            throw ValidationException::withMessages(['to_account_id' => 'Destination account must be different.']);
        }

        return DB::transaction(function () use ($user, $data) {
            $accounts = Account::query()
                ->where('user_id', $user->id)
                ->whereIn('id', [$data['from_account_id'], $data['to_account_id']])
                ->orderBy('id')
                ->lockForUpdate()
                ->get()
                ->keyBy('id');

            if ($accounts->count() !== 2) {
                abort(404, 'Account not found.');
            }

            $from = $accounts[$data['from_account_id']];
            $to = $accounts[$data['to_account_id']];
            $destinationAmount = $data['destination_amount'] ?? $data['source_amount'];
            $exchangeRate = $data['exchange_rate'] ?? (
                (float) $data['source_amount'] > 0
                    ? round((float) $destinationAmount / (float) $data['source_amount'], 8)
                    : null
            );

            $transfer = Transfer::create([
                ...$data,
                'user_id' => $user->id,
                'destination_amount' => $destinationAmount,
                'exchange_rate' => $exchangeRate,
            ]);

            Transaction::create([
                'user_id' => $user->id,
                'account_id' => $from->id,
                'currency_id' => $from->currency_id,
                'transfer_id' => $transfer->id,
                'type' => 'transfer_out',
                'amount' => $data['source_amount'],
                'exchange_rate' => $exchangeRate,
                'transaction_date' => $data['transaction_date'],
                'description' => $data['description'] ?? null,
            ]);

            Transaction::create([
                'user_id' => $user->id,
                'account_id' => $to->id,
                'currency_id' => $to->currency_id,
                'transfer_id' => $transfer->id,
                'type' => 'transfer_in',
                'amount' => $destinationAmount,
                'exchange_rate' => $exchangeRate,
                'transaction_date' => $data['transaction_date'],
                'description' => $data['description'] ?? null,
            ]);

            $from->decrement('current_balance', $data['source_amount']);
            $to->increment('current_balance', $destinationAmount);

            return $transfer->load(['fromAccount.currency', 'toAccount.currency', 'transactions']);
        });
    }

    public function update(User $user, Transfer $transfer, array $data): Transfer
    {
        return DB::transaction(function () use ($user, $transfer, $data) {
            $fromId = $data['from_account_id'] ?? $transfer->from_account_id;
            $toId = $data['to_account_id'] ?? $transfer->to_account_id;

            if ($fromId === $toId) {
                throw ValidationException::withMessages(['to_account_id' => 'Destination account must be different.']);
            }

            $allAccountIds = array_unique([
                $transfer->from_account_id,
                $transfer->to_account_id,
                $fromId,
                $toId,
            ]);

            $accounts = Account::query()
                ->where('user_id', $user->id)
                ->whereIn('id', $allAccountIds)
                ->orderBy('id')
                ->lockForUpdate()
                ->get()
                ->keyBy('id');

            if (! $accounts->has($fromId) || ! $accounts->has($toId)) {
                abort(404, 'Account not found.');
            }

            // 1. Revert old transfer impact on old accounts
            $oldFrom = $accounts[$transfer->from_account_id];
            $oldTo = $accounts[$transfer->to_account_id];
            $oldFrom->increment('current_balance', $transfer->source_amount);
            $oldTo->decrement('current_balance', $transfer->destination_amount);

            // 2. Compute new values
            $newSourceAmount = $data['source_amount'] ?? $transfer->source_amount;
            $newDestAmount = $data['destination_amount'] ?? ($data['source_amount'] ?? $transfer->destination_amount);
            $newRate = $data['exchange_rate'] ?? (
                (float) $newSourceAmount > 0
                    ? round((float) $newDestAmount / (float) $newSourceAmount, 8)
                    : null
            );
            $newDate = $data['transaction_date'] ?? $transfer->transaction_date;
            $newDesc = array_key_exists('description', $data) ? $data['description'] : $transfer->description;

            // 3. Update transfer record
            $transfer->update([
                'from_account_id' => $fromId,
                'to_account_id' => $toId,
                'source_amount' => $newSourceAmount,
                'destination_amount' => $newDestAmount,
                'exchange_rate' => $newRate,
                'transaction_date' => $newDate,
                'description' => $newDesc,
            ]);

            // 4. Update paired transactions
            $newFrom = $accounts[$fromId];
            $newTo = $accounts[$toId];

            $outTx = $transfer->transactions()->where('type', 'transfer_out')->first();
            if ($outTx) {
                $outTx->update([
                    'account_id' => $newFrom->id,
                    'currency_id' => $newFrom->currency_id,
                    'amount' => $newSourceAmount,
                    'exchange_rate' => $newRate,
                    'transaction_date' => $newDate,
                    'description' => $newDesc,
                ]);
            }

            $inTx = $transfer->transactions()->where('type', 'transfer_in')->first();
            if ($inTx) {
                $inTx->update([
                    'account_id' => $newTo->id,
                    'currency_id' => $newTo->currency_id,
                    'amount' => $newDestAmount,
                    'exchange_rate' => $newRate,
                    'transaction_date' => $newDate,
                    'description' => $newDesc,
                ]);
            }

            // 5. Apply new transfer impact on new accounts
            $newFrom->decrement('current_balance', $newSourceAmount);
            $newTo->increment('current_balance', $newDestAmount);

            return $transfer->fresh(['fromAccount.currency', 'toAccount.currency', 'transactions']);
        });
    }

    public function delete(User $user, Transfer $transfer): void
    {
        DB::transaction(function () use ($user, $transfer) {
            $accounts = Account::query()
                ->where('user_id', $user->id)
                ->whereIn('id', [$transfer->from_account_id, $transfer->to_account_id])
                ->orderBy('id')
                ->lockForUpdate()
                ->get()
                ->keyBy('id');

            if (isset($accounts[$transfer->from_account_id])) {
                $accounts[$transfer->from_account_id]->increment('current_balance', $transfer->source_amount);
            }
            if (isset($accounts[$transfer->to_account_id])) {
                $accounts[$transfer->to_account_id]->decrement('current_balance', $transfer->destination_amount);
            }

            $transfer->transactions()->forceDelete();
            $transfer->delete();
        });
    }
}
