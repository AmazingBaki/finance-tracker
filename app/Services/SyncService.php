<?php

namespace App\Services;

use App\Models\Account;
use App\Models\Category;
use App\Models\SyncMutation;
use App\Models\Transaction;
use App\Models\User;
use Carbon\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Validator;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class SyncService
{
    public function __construct(
        protected TransactionService $transactionService
    ) {}

    /**
     * Pull incremental server changes since a given timestamp.
     */
    public function pull(User $user, ?string $since): array
    {
        $serverTime = Carbon::now()->toIso8601String();
        $sinceDate = null;
        if ($since) {
            $cleanSince = str_replace(' ', '+', trim($since));
            try {
                $sinceDate = Carbon::parse($cleanSince);
            } catch (\Throwable) {
                $sinceDate = null;
            }
        }

        // Accounts
        $accountsQuery = Account::withTrashed()
            ->with(['currency'])
            ->where('user_id', $user->id);
        if ($sinceDate) {
            $accountsQuery->where(function ($q) use ($sinceDate) {
                $q->where('updated_at', '>', $sinceDate)
                    ->orWhere('deleted_at', '>', $sinceDate);
            });
        }
        $accounts = $accountsQuery->get()->map(function ($acc) {
            return [
                'id' => $acc->id,
                'name' => $acc->name,
                'type' => $acc->type,
                'currency_id' => $acc->currency_id,
                'currency_code' => $acc->currency?->code ?? 'KGS',
                'currency_symbol' => $acc->currency?->symbol ?? 'сом',
                'initial_balance' => (float) $acc->initial_balance,
                'current_balance' => (float) $acc->current_balance,
                'is_archived' => (bool) $acc->is_archived,
                'include_in_total' => (bool) $acc->include_in_total,
                'color' => $acc->color,
                'icon' => $acc->icon,
                'created_at' => $acc->created_at?->toIso8601String(),
                'updated_at' => $acc->updated_at?->toIso8601String(),
                'deleted_at' => $acc->deleted_at?->toIso8601String(),
            ];
        });

        // Categories
        $categories = Category::where('user_id', $user->id)
            ->orWhereNull('user_id')
            ->get()
            ->map(function ($cat) {
                return [
                    'id' => $cat->id,
                    'name' => $cat->name,
                    'type' => $cat->type,
                    'icon' => $cat->icon,
                    'color' => $cat->color,
                ];
            });

        // Transactions
        $transactionsQuery = Transaction::withTrashed()
            ->with(['account.currency', 'category'])
            ->where('user_id', $user->id);
        if ($sinceDate) {
            $transactionsQuery->where(function ($q) use ($sinceDate) {
                $q->where('updated_at', '>', $sinceDate)
                    ->orWhere('deleted_at', '>', $sinceDate);
            });
        }
        $transactions = $transactionsQuery->get()->map(function ($tx) {
            return [
                'id' => $tx->id,
                'account_id' => $tx->account_id,
                'category_id' => $tx->category_id,
                'category_name' => $tx->category?->name,
                'type' => $tx->type,
                'amount' => (float) $tx->amount,
                'exchange_rate' => $tx->exchange_rate ? (float) $tx->exchange_rate : null,
                'amount_in_base_currency' => $tx->amount_in_base_currency ? (float) $tx->amount_in_base_currency : null,
                'transaction_date' => $tx->transaction_date?->toIso8601String(),
                'merchant' => $tx->merchant,
                'description' => $tx->description,
                'transfer_id' => $tx->transfer_id,
                'created_at' => $tx->created_at?->toIso8601String(),
                'updated_at' => $tx->updated_at?->toIso8601String(),
                'deleted_at' => $tx->deleted_at?->toIso8601String(),
            ];
        });

        return [
            'server_time' => $serverTime,
            'accounts' => $accounts,
            'categories' => $categories,
            'transactions' => $transactions,
        ];
    }

    /**
     * Push client mutations in atomic transaction with conflict resolution and idempotency.
     */
    public function push(User $user, array $mutations): array
    {
        return DB::transaction(function () use ($user, $mutations) {
            $results = [];

            foreach ($mutations as $m) {
                $mutationId = $m['client_mutation_id'] ?? null;
                $action = strtolower($m['action'] ?? '');
                $entityType = strtolower($m['entity_type'] ?? '');
                $entityId = $m['entity_id'] ?? null;

                if (! $mutationId) {
                    continue;
                }

                // Check idempotency
                $existing = SyncMutation::where('user_id', $user->id)
                    ->where('client_mutation_id', $mutationId)
                    ->first();

                if ($existing) {
                    $results[] = [
                        'client_mutation_id' => $mutationId,
                        'status' => $existing->status,
                        'entity_id' => $existing->entity_id,
                        'message' => 'Мутация уже была применена ранее (идемпотентно)',
                    ];

                    continue;
                }

                try {
                    $payload = $this->validatedMutationPayload(
                        $entityType,
                        $action,
                        $m['payload'] ?? [],
                    );
                    $resolvedEntityId = null;

                    if ($entityType === 'transaction') {
                        $resolvedEntityId = $this->handleTransactionMutation($user, $action, $entityId, $payload);
                    } elseif ($entityType === 'account') {
                        $resolvedEntityId = $this->handleAccountMutation($user, $action, $entityId, $payload);
                    } else {
                        throw new \InvalidArgumentException("Неизвестный тип сущности: {$entityType}");
                    }

                    SyncMutation::create([
                        'user_id' => $user->id,
                        'client_mutation_id' => $mutationId,
                        'entity_type' => $entityType,
                        'entity_id' => $resolvedEntityId,
                        'action' => $action,
                        'status' => 'applied',
                    ]);

                    $results[] = [
                        'client_mutation_id' => $mutationId,
                        'status' => 'applied',
                        'entity_id' => $resolvedEntityId,
                        'message' => 'Успешно применено',
                    ];
                } catch (\Throwable $e) {
                    SyncMutation::create([
                        'user_id' => $user->id,
                        'client_mutation_id' => $mutationId,
                        'entity_type' => $entityType,
                        'entity_id' => $entityId,
                        'action' => $action,
                        'status' => 'failed',
                        'error_message' => $e->getMessage(),
                    ]);

                    $results[] = [
                        'client_mutation_id' => $mutationId,
                        'status' => 'failed',
                        'entity_id' => $entityId,
                        'message' => $e->getMessage(),
                    ];
                }
            }

            return [
                'server_time' => Carbon::now()->toIso8601String(),
                'results' => $results,
            ];
        });
    }

    protected function handleTransactionMutation(User $user, string $action, ?string $entityId, array $payload): ?string
    {
        switch ($action) {
            case 'create':
                $txId = $payload['id'] ?? $entityId ?? (string) Str::uuid();

                // If transaction already exists with this ID, treat as update
                $existing = Transaction::withTrashed()->where('id', $txId)->first();
                if ($existing) {
                    if ($existing->user_id !== $user->id) {
                        throw new \InvalidArgumentException('Идентификатор операции уже занят.');
                    }

                    return $existing->id;
                }

                $account = Account::where('id', $payload['account_id'])
                    ->where('user_id', $user->id)
                    ->firstOrFail();

                $tx = $this->transactionService->create($user, [
                    'id' => $txId,
                    'account_id' => $account->id,
                    'category_id' => $payload['category_id'] ?? null,
                    'type' => $payload['type'] ?? 'expense',
                    'amount' => (float) $payload['amount'],
                    'transaction_date' => $payload['transaction_date'] ?? Carbon::now()->toDateString(),
                    'description' => $payload['description'] ?? null,
                    'merchant' => $payload['merchant'] ?? null,
                ]);

                return $tx->id;

            case 'update':
                $tx = Transaction::where('id', $entityId)
                    ->where('user_id', $user->id)
                    ->firstOrFail();

                $updated = $this->transactionService->update($user, $tx, $payload);

                return $updated->id;

            case 'delete':
                $tx = Transaction::where('id', $entityId)
                    ->where('user_id', $user->id)
                    ->first();

                if ($tx) {
                    $this->transactionService->delete($user, $tx);
                }

                return $entityId;

            default:
                throw new \InvalidArgumentException("Неизвестное действие {$action} для транзакции");
        }
    }

    protected function handleAccountMutation(User $user, string $action, ?string $entityId, array $payload): ?string
    {
        switch ($action) {
            case 'create':
                $accId = $payload['id'] ?? $entityId ?? (string) Str::uuid();
                $existing = Account::withTrashed()->where('id', $accId)->first();
                if ($existing) {
                    if ($existing->user_id !== $user->id) {
                        throw new \InvalidArgumentException('Идентификатор счёта уже занят.');
                    }

                    return $existing->id;
                }

                $currencyId = $payload['currency_id'] ?? $user->base_currency_id;
                $initial = (float) ($payload['initial_balance'] ?? 0.0);

                $account = Account::create([
                    'id' => $accId,
                    'user_id' => $user->id,
                    'currency_id' => $currencyId,
                    'name' => $payload['name'] ?? 'Новый счёт',
                    'type' => $payload['type'] ?? 'cash',
                    'initial_balance' => $initial,
                    'current_balance' => $initial,
                    'color' => $payload['color'] ?? null,
                    'icon' => $payload['icon'] ?? null,
                    'include_in_total' => $payload['include_in_total'] ?? true,
                ]);

                return $account->id;

            case 'update':
                $account = Account::where('id', $entityId)
                    ->where('user_id', $user->id)
                    ->firstOrFail();

                $initialBalanceChanged = array_key_exists('initial_balance', $payload)
                    && (float) $payload['initial_balance'] !== (float) $account->initial_balance;

                $account->update(array_filter([
                    'name' => $payload['name'] ?? null,
                    'type' => $payload['type'] ?? null,
                    'initial_balance' => $payload['initial_balance'] ?? null,
                    'color' => $payload['color'] ?? null,
                    'icon' => $payload['icon'] ?? null,
                    'is_archived' => isset($payload['is_archived']) ? (bool) $payload['is_archived'] : null,
                    'include_in_total' => isset($payload['include_in_total']) ? (bool) $payload['include_in_total'] : null,
                ], fn ($v) => $v !== null));

                if ($initialBalanceChanged) {
                    $account->recalculateBalance();
                }

                return $account->id;

            case 'delete':
                $account = Account::where('id', $entityId)
                    ->where('user_id', $user->id)
                    ->first();

                if ($account) {
                    $account->delete();
                }

                return $entityId;

            default:
                throw new \InvalidArgumentException("Неизвестное действие {$action} для счёта");
        }
    }

    /**
     * @param  array<string, mixed>  $payload
     * @return array<string, mixed>
     */
    protected function validatedMutationPayload(
        string $entityType,
        string $action,
        array $payload,
    ): array {
        if ($action === 'delete') {
            return [];
        }

        $creating = $action === 'create';
        $rules = match ($entityType) {
            'transaction' => [
                'id' => ['sometimes', 'uuid'],
                'account_id' => [$creating ? 'required' : 'sometimes', 'uuid'],
                'category_id' => ['nullable', 'uuid'],
                'type' => [$creating ? 'required' : 'sometimes', Rule::in(['income', 'expense'])],
                'amount' => [$creating ? 'required' : 'sometimes', 'numeric', 'gt:0'],
                'exchange_rate' => ['nullable', 'numeric', 'gt:0'],
                'transaction_date' => [$creating ? 'required' : 'sometimes', 'date'],
                'merchant' => ['nullable', 'string', 'max:255'],
                'description' => ['nullable', 'string', 'max:2000'],
            ],
            'account' => [
                'id' => ['sometimes', 'uuid'],
                'name' => [$creating ? 'required' : 'sometimes', 'string', 'max:100'],
                'type' => [$creating ? 'required' : 'sometimes', Rule::in([
                    'cash', 'bank_card', 'bank_account', 'deposit',
                    'credit_card', 'electronic_wallet', 'investment',
                ])],
                'currency_id' => [$creating ? 'required' : 'sometimes', 'uuid', 'exists:currencies,id'],
                'initial_balance' => [$creating ? 'required' : 'sometimes', 'numeric'],
                'color' => ['nullable', 'string', 'max:16'],
                'icon' => ['nullable', 'string', 'max:64'],
                'include_in_total' => ['sometimes', 'boolean'],
                'is_archived' => ['sometimes', 'boolean'],
            ],
            default => [],
        };

        return Validator::make($payload, $rules)->validate();
    }
}
