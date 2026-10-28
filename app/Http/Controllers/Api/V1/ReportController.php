<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Account;
use App\Models\Category;
use App\Models\Transaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class ReportController extends Controller
{
    /**
     * GET /reports/summary?from=&to=
     * Total income, total expenses, net cash flow in base currency.
     */
    public function summary(Request $request): JsonResponse
    {
        $request->validate([
            'from' => 'required|date',
            'to' => 'required|date|after_or_equal:from',
        ]);

        $query = $this->baseQuery($request);

        $income = (float) (clone $query)->where('type', 'income')->sum(DB::raw('COALESCE(amount_in_base_currency, amount)'));
        $expense = (float) (clone $query)->where('type', 'expense')->sum(DB::raw('COALESCE(amount_in_base_currency, amount)'));
        $incomeCount = (clone $query)->where('type', 'income')->count();
        $expenseCount = (clone $query)->where('type', 'expense')->count();

        $baseCurrency = $request->user()->baseCurrency;

        return response()->json([
            'data' => [
                'total_income' => $income,
                'total_expense' => $expense,
                'net_cash_flow' => round($income - $expense, 4),
                'income_count' => $incomeCount,
                'expense_count' => $expenseCount,
                'total_count' => $incomeCount + $expenseCount,
                'from' => $request->input('from'),
                'to' => $request->input('to'),
                'base_currency' => [
                    'code' => $baseCurrency?->code ?? 'KGS',
                    'symbol' => $baseCurrency?->symbol ?? 'сом',
                ],
            ],
        ]);
    }

    /**
     * GET /reports/by-category?from=&to=&type=expense
     * Grouped by category with amounts in base currency.
     */
    public function byCategory(Request $request): JsonResponse
    {
        $request->validate([
            'from' => 'required|date',
            'to' => 'required|date|after_or_equal:from',
            'type' => 'required|in:income,expense',
        ]);

        $type = $request->input('type');

        $rows = $this->baseQuery($request)
            ->where('type', $type)
            ->whereNotNull('category_id')
            ->selectRaw('category_id, SUM(COALESCE(amount_in_base_currency, amount)) as total, COUNT(*) as count')
            ->groupBy('category_id')
            ->orderByDesc('total')
            ->get();

        $grandTotal = (float) $rows->sum('total');

        $categories = $rows->map(function ($row) use ($grandTotal) {
            $category = Category::find($row->category_id);

            return [
                'category_id' => $row->category_id,
                'category_name' => $category?->name ?? 'Без категории',
                'category_icon' => $category?->icon,
                'category_color' => $category?->color,
                'total' => (float) $row->total,
                'count' => (int) $row->count,
                'percentage' => $grandTotal > 0 ? round(($row->total / $grandTotal) * 100, 2) : 0,
            ];
        });

        $baseCurrency = $request->user()->baseCurrency;

        return response()->json([
            'data' => [
                'type' => $type,
                'grand_total' => (float) $grandTotal,
                'categories' => $categories->values(),
                'from' => $request->input('from'),
                'to' => $request->input('to'),
                'base_currency' => [
                    'code' => $baseCurrency?->code ?? 'KGS',
                    'symbol' => $baseCurrency?->symbol ?? 'сом',
                ],
            ],
        ]);
    }

    /**
     * GET /reports/by-account?from=&to=
     */
    public function byAccount(Request $request): JsonResponse
    {
        $request->validate([
            'from' => 'required|date',
            'to' => 'required|date|after_or_equal:from',
        ]);

        $query = $this->baseQuery($request);

        $rows = (clone $query)
            ->whereIn('type', ['income', 'expense'])
            ->selectRaw('account_id, type, SUM(amount) as total, COUNT(*) as count')
            ->groupBy('account_id', 'type')
            ->get();

        $grouped = $rows->groupBy('account_id')->map(function ($items, $accountId) {
            $account = Account::with('currency')->find($accountId);
            $income = $items->firstWhere('type', 'income');
            $expense = $items->firstWhere('type', 'expense');
            $incomeTotal = (float) ($income?->total ?? 0);
            $expenseTotal = (float) ($expense?->total ?? 0);

            return [
                'account_id' => $accountId,
                'account_name' => $account?->name ?? 'Неизвестный',
                'currency_code' => $account?->currency?->code,
                'total_income' => $incomeTotal,
                'income_count' => (int) ($income?->count ?? 0),
                'total_expense' => $expenseTotal,
                'expense_count' => (int) ($expense?->count ?? 0),
                'net' => round($incomeTotal - $expenseTotal, 4),
                'current_balance' => (float) ($account?->current_balance ?? 0),
            ];
        });

        return response()->json([
            'data' => [
                'accounts' => $grouped->values(),
                'from' => $request->input('from'),
                'to' => $request->input('to'),
            ],
        ]);
    }

    /**
     * GET /reports/monthly?year=2026
     */
    public function monthly(Request $request): JsonResponse
    {
        $request->validate([
            'year' => 'required|integer|min:2000|max:2100',
        ]);

        $year = (int) $request->input('year');
        $userId = $request->user()->id;

        $monthExpr = DB::connection()->getDriverName() === 'sqlite'
            ? "cast(strftime('%m', transaction_date) as integer) as month"
            : 'MONTH(transaction_date) as month';

        $rows = Transaction::query()
            ->where('user_id', $userId)
            ->whereIn('type', ['income', 'expense'])
            ->whereYear('transaction_date', $year)
            ->selectRaw("{$monthExpr}, type, SUM(COALESCE(amount_in_base_currency, amount)) as total, COUNT(*) as count")
            ->groupBy('month', 'type')
            ->orderBy('month')
            ->get();

        $months = [];
        for ($m = 1; $m <= 12; $m++) {
            $incomeRow = $rows->first(fn ($r) => (int) $r->month === $m && $r->type === 'income');
            $expenseRow = $rows->first(fn ($r) => (int) $r->month === $m && $r->type === 'expense');
            $incomeTotal = (float) ($incomeRow?->total ?? 0);
            $expenseTotal = (float) ($expenseRow?->total ?? 0);

            $months[] = [
                'month' => $m,
                'income' => $incomeTotal,
                'expense' => $expenseTotal,
                'net' => round($incomeTotal - $expenseTotal, 4),
                'income_count' => (int) ($incomeRow?->count ?? 0),
                'expense_count' => (int) ($expenseRow?->count ?? 0),
            ];
        }

        $baseCurrency = $request->user()->baseCurrency;

        return response()->json([
            'data' => [
                'year' => $year,
                'months' => $months,
                'base_currency' => [
                    'code' => $baseCurrency?->code ?? 'KGS',
                    'symbol' => $baseCurrency?->symbol ?? 'сом',
                ],
            ],
        ]);
    }

    /**
     * GET /reports/top-transactions?from=&to=&limit=10
     */
    public function topTransactions(Request $request): JsonResponse
    {
        $request->validate([
            'from' => 'required|date',
            'to' => 'required|date|after_or_equal:from',
            'limit' => 'sometimes|integer|min:1|max:50',
        ]);

        $limit = $request->integer('limit', 10);

        $transactions = $this->baseQuery($request)
            ->whereIn('type', ['income', 'expense'])
            ->with(['category', 'account.currency'])
            ->orderByDesc(DB::raw('COALESCE(amount_in_base_currency, amount)'))
            ->limit($limit)
            ->get()
            ->map(fn ($t) => [
                'id' => $t->id,
                'type' => $t->type,
                'amount' => (float) $t->amount,
                'amount_in_base_currency' => (float) ($t->amount_in_base_currency ?? $t->amount),
                'exchange_rate' => (float) ($t->exchange_rate ?? 1.0),
                'transaction_date' => $t->transaction_date,
                'merchant' => $t->merchant,
                'description' => $t->description,
                'category_name' => $t->category?->name,
                'account_name' => $t->account?->name,
                'currency_code' => $t->account?->currency?->code,
            ]);

        return response()->json([
            'data' => [
                'transactions' => $transactions->values(),
                'from' => $request->input('from'),
                'to' => $request->input('to'),
            ],
        ]);
    }

    /**
     * GET /reports/comparison?month=10&year=2026
     */
    public function comparison(Request $request): JsonResponse
    {
        $request->validate([
            'month' => 'required|integer|min:1|max:12',
            'year' => 'required|integer|min:2000|max:2100',
        ]);

        $month = (int) $request->input('month');
        $year = (int) $request->input('year');
        $userId = $request->user()->id;

        $currentStart = Carbon::create($year, $month, 1)->startOfMonth();
        $currentEnd = $currentStart->copy()->endOfMonth();
        $prevStart = $currentStart->copy()->subMonth()->startOfMonth();
        $prevEnd = $prevStart->copy()->endOfMonth();

        $currentData = $this->periodSummary($userId, $currentStart, $currentEnd);
        $prevData = $this->periodSummary($userId, $prevStart, $prevEnd);

        $incomeChange = $prevData['income'] > 0
            ? round((($currentData['income'] - $prevData['income']) / $prevData['income']) * 100, 2)
            : ($currentData['income'] > 0 ? 100 : 0);

        $expenseChange = $prevData['expense'] > 0
            ? round((($currentData['expense'] - $prevData['expense']) / $prevData['expense']) * 100, 2)
            : ($currentData['expense'] > 0 ? 100 : 0);

        $baseCurrency = $request->user()->baseCurrency;

        return response()->json([
            'data' => [
                'current' => [
                    'month' => $month,
                    'year' => $year,
                    'income' => $currentData['income'],
                    'expense' => $currentData['expense'],
                    'net' => $currentData['net'],
                ],
                'previous' => [
                    'month' => $prevStart->month,
                    'year' => $prevStart->year,
                    'income' => $prevData['income'],
                    'expense' => $prevData['expense'],
                    'net' => $prevData['net'],
                ],
                'change' => [
                    'income_percent' => $incomeChange,
                    'expense_percent' => $expenseChange,
                ],
                'base_currency' => [
                    'code' => $baseCurrency?->code ?? 'KGS',
                    'symbol' => $baseCurrency?->symbol ?? 'сом',
                ],
            ],
        ]);
    }

    // ─── Helpers ──────────────────────────────────────────

    private function baseQuery(Request $request)
    {
        return Transaction::query()
            ->where('user_id', $request->user()->id)
            ->where('transaction_date', '>=', $request->date('from'))
            ->where('transaction_date', '<=', $request->date('to')->endOfDay());
    }

    private function periodSummary(string $userId, Carbon $from, Carbon $to): array
    {
        $base = Transaction::query()
            ->where('user_id', $userId)
            ->whereBetween('transaction_date', [$from, $to]);

        $income = (float) (clone $base)->where('type', 'income')->sum(DB::raw('COALESCE(amount_in_base_currency, amount)'));
        $expense = (float) (clone $base)->where('type', 'expense')->sum(DB::raw('COALESCE(amount_in_base_currency, amount)'));

        return [
            'income' => $income,
            'expense' => $expense,
            'net' => round($income - $expense, 4),
        ];
    }
}
