<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Account;
use App\Models\Category;
use App\Models\Investment;
use App\Models\Transaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class InvestmentController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $user = $request->user();
        $query = Investment::with(['currency', 'account.currency'])
            ->where('user_id', $user->id);

        if ($request->filled('type')) {
            $query->where('type', $request->query('type'));
        }

        if ($request->filled('status')) {
            $query->where('status', $request->query('status'));
        } else {
            // Default to active first, but allow all
            if ($request->query('all') !== 'true') {
                $query->where('status', 'active');
            }
        }

        $investments = $query->orderByDesc('created_at')->get();

        $items = $investments->map(function (Investment $inv) {
            $data = $inv->toArray();
            $data['analytics'] = $inv->getAnalytics();

            return $data;
        });

        // Portfolio summary calculations
        $activeItems = $investments->where('status', 'active');
        $totalInvested = $activeItems->sum(fn ($i) => (float) $i->amount);
        $totalProjectedProfit = $activeItems->sum(fn ($i) => (float) $i->getAnalytics()['projected_profit']);
        $totalCurrentEarned = $activeItems->sum(fn ($i) => (float) $i->getAnalytics()['current_earned']);
        $avgRate = $activeItems->count() > 0 ? round($activeItems->avg(fn ($i) => (float) $i->interest_rate), 2) : 0.0;

        return response()->json([
            'data' => $items,
            'summary' => [
                'total_invested' => round($totalInvested, 2),
                'total_projected_profit' => round($totalProjectedProfit, 2),
                'total_current_earned' => round($totalCurrentEarned, 2),
                'average_interest_rate' => $avgRate,
                'active_count' => $activeItems->count(),
                'deposits_count' => $activeItems->where('type', 'deposit')->count(),
                'bonds_count' => $activeItems->where('type', 'bond')->count(),
            ],
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'type' => ['required', Rule::in(['deposit', 'bond', 'stock', 'other'])],
            'title' => ['required', 'string', 'max:255'],
            'amount' => ['required', 'numeric', 'min:0.01'],
            'interest_rate' => ['required', 'numeric', 'min:0', 'max:100'],
            'currency_id' => ['required', 'exists:currencies,id'],
            'account_id' => ['nullable', 'exists:accounts,id'],
            'start_date' => ['required', 'date'],
            'end_date' => ['nullable', 'date', 'after_or_equal:start_date'],
            'payout_period' => ['nullable', Rule::in(['monthly', 'quarterly', 'semi_annual', 'annual', 'at_maturity'])],
            'is_capitalized' => ['nullable', 'boolean'],
            'notes' => ['nullable', 'string', 'max:1000'],
        ]);

        $validated['user_id'] = $request->user()->id;
        $validated['payout_period'] = $validated['payout_period'] ?? 'at_maturity';
        $validated['is_capitalized'] = (bool) ($validated['is_capitalized'] ?? false);
        $validated['status'] = 'active';

        $investment = DB::transaction(function () use ($validated, $request) {
            $investment = Investment::create($validated);

            if (! empty($validated['account_id'])) {
                $account = Account::where('user_id', $request->user()->id)->find($validated['account_id']);
                if ($account) {
                    $amount = (float) $validated['amount'];
                    $account->current_balance = (float) $account->current_balance - $amount;
                    $account->save();

                    $category = Category::firstOrCreate(
                        ['user_id' => $request->user()->id, 'name' => 'Инвестиции', 'type' => 'expense'],
                        ['icon' => 'savings', 'color' => '#00A389', 'is_system' => false]
                    );

                    Transaction::create([
                        'user_id' => $request->user()->id,
                        'account_id' => $account->id,
                        'category_id' => $category->id,
                        'currency_id' => $investment->currency_id ?? $account->currency_id,
                        'type' => 'expense',
                        'amount' => $amount,
                        'transaction_date' => $validated['start_date'] ?? now()->toDateString(),
                        'description' => "Открытие депозита «{$investment->title}»",
                    ]);
                }
            }

            return $investment;
        });
        $investment->load(['currency', 'account.currency']);

        $data = $investment->toArray();
        $data['analytics'] = $investment->getAnalytics();

        return response()->json([
            'message' => 'Инвестиция успешно создана',
            'data' => $data,
        ], 201);
    }

    public function show(Request $request, Investment $investment): JsonResponse
    {
        if ($investment->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Доступ запрещен'], 403);
        }

        $investment->load(['currency', 'account.currency']);
        $data = $investment->toArray();
        $data['analytics'] = $investment->getAnalytics();

        return response()->json(['data' => $data]);
    }

    public function update(Request $request, Investment $investment): JsonResponse
    {
        if ($investment->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Доступ запрещен'], 403);
        }

        $validated = $request->validate([
            'type' => ['sometimes', Rule::in(['deposit', 'bond', 'stock', 'other'])],
            'title' => ['sometimes', 'string', 'max:255'],
            'amount' => ['sometimes', 'numeric', 'min:0.01'],
            'interest_rate' => ['sometimes', 'numeric', 'min:0', 'max:100'],
            'currency_id' => ['sometimes', 'exists:currencies,id'],
            'account_id' => ['nullable', 'exists:accounts,id'],
            'start_date' => ['sometimes', 'date'],
            'end_date' => ['nullable', 'date'],
            'payout_period' => ['sometimes', Rule::in(['monthly', 'quarterly', 'semi_annual', 'annual', 'at_maturity'])],
            'is_capitalized' => ['sometimes', 'boolean'],
            'notes' => ['nullable', 'string', 'max:1000'],
            'status' => ['sometimes', Rule::in(['active', 'closed'])],
        ]);

        $investment->update($validated);
        $investment->load(['currency', 'account.currency']);

        $data = $investment->toArray();
        $data['analytics'] = $investment->getAnalytics();

        return response()->json([
            'message' => 'Инвестиция обновлена',
            'data' => $data,
        ]);
    }

    public function close(Request $request, Investment $investment): JsonResponse
    {
        if ($investment->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Доступ запрещен'], 403);
        }

        $investment->update(['status' => 'closed']);
        $investment->load(['currency', 'account.currency']);

        $data = $investment->toArray();
        $data['analytics'] = $investment->getAnalytics();

        return response()->json([
            'message' => 'Инвестиция закрыта',
            'data' => $data,
        ]);
    }

    public function topUp(Request $request, Investment $investment): JsonResponse
    {
        if ($investment->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Доступ запрещен'], 403);
        }

        if ($investment->status !== 'active') {
            return response()->json(['message' => 'Нельзя пополнить закрытый депозит'], 422);
        }

        $validated = $request->validate([
            'amount' => ['required', 'numeric', 'min:0.01'],
            'account_id' => ['nullable', 'exists:accounts,id'],
            'date' => ['nullable', 'date'],
            'notes' => ['nullable', 'string', 'max:500'],
        ]);

        $amount = (float) $validated['amount'];
        $user = $request->user();

        DB::transaction(function () use ($user, $investment, $validated, $amount) {
            $investment->amount = (float) $investment->amount + $amount;
            if (! empty($validated['notes'])) {
                $investment->notes = trim(($investment->notes ? $investment->notes."\n" : '').'Пополнение: +'.$amount.' ('.($validated['date'] ?? now()->toDateString()).')');
            }
            $investment->save();

            // If an account was chosen to withdraw funds from
            if (! empty($validated['account_id'])) {
                $account = Account::where('user_id', $user->id)->findOrFail($validated['account_id']);
                $account->current_balance = (float) $account->current_balance - $amount;
                $account->save();

                $category = Category::firstOrCreate(
                    ['user_id' => $user->id, 'name' => 'Инвестиции', 'type' => 'expense'],
                    ['icon' => 'savings', 'color' => '#00A389', 'is_system' => false]
                );

                Transaction::create([
                    'user_id' => $user->id,
                    'account_id' => $account->id,
                    'category_id' => $category->id,
                    'currency_id' => $investment->currency_id ?? $account->currency_id,
                    'type' => 'expense',
                    'amount' => $amount,
                    'transaction_date' => $validated['date'] ?? now()->toDateString(),
                    'description' => "Пополнение депозита «{$investment->title}»",
                ]);
            }
        });

        $investment->load(['currency', 'account.currency']);
        $data = $investment->toArray();
        $data['analytics'] = $investment->getAnalytics();

        return response()->json([
            'message' => 'Депозит успешно пополнен',
            'data' => $data,
        ]);
    }

    public function destroy(Request $request, Investment $investment): JsonResponse
    {
        if ($investment->user_id !== $request->user()->id) {
            return response()->json(['message' => 'Доступ запрещен'], 403);
        }

        $investment->delete();

        return response()->json(['message' => 'Инвестиция удалена']);
    }
}
