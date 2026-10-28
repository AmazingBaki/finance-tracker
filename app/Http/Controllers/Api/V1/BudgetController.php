<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreBudgetRequest;
use App\Http\Resources\BudgetResource;
use App\Http\Resources\TransactionResource;
use App\Models\Budget;
use App\Models\Transaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;

class BudgetController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $query = Budget::query()
            ->where('user_id', $request->user()->id)
            ->with(['category', 'currency'])
            ->orderBy('end_date')
            ->orderBy('name');

        if ($request->boolean('active_only')) {
            $today = now()->toDateString();
            $query->where('start_date', '<=', $today)
                ->where('end_date', '>=', $today);
        }

        if ($request->filled('period_type')) {
            $query->where('period_type', $request->input('period_type'));
        }

        $budgets = $query->get();

        return BudgetResource::collection($budgets);
    }

    public function store(StoreBudgetRequest $request): JsonResponse
    {
        $currencyId = $request->input('currency_id') ?? $request->user()->base_currency_id;

        $budget = Budget::create([
            'user_id' => $request->user()->id,
            'category_id' => $request->input('category_id'),
            'currency_id' => $currencyId,
            'name' => $request->input('name'),
            'amount' => $request->input('amount'),
            'period_type' => $request->input('period_type', 'monthly'),
            'start_date' => $request->input('start_date'),
            'end_date' => $request->input('end_date'),
            'rollover_unused' => $request->boolean('rollover_unused', false),
            'notify_at_80' => $request->boolean('notify_at_80', true),
            'notify_at_100' => $request->boolean('notify_at_100', true),
        ]);

        $budget->load(['category', 'currency']);

        return (new BudgetResource($budget))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    public function show(Request $request, string $id): JsonResponse
    {
        $budget = $this->findOwned($request, $id);
        $budget->load(['category', 'currency']);

        // Fetch matching expense transactions
        $txQuery = Transaction::query()
            ->where('user_id', $request->user()->id)
            ->where('type', 'expense')
            ->where('transaction_date', '>=', $budget->start_date->startOfDay())
            ->where('transaction_date', '<=', $budget->end_date->endOfDay())
            ->with(['account.currency', 'category'])
            ->latest('transaction_date');

        if ($budget->category_id !== null) {
            $txQuery->where('category_id', $budget->category_id);
        }

        $transactions = $txQuery->limit(50)->get();

        return response()->json([
            'data' => (new BudgetResource($budget))->resolve($request),
            'transactions' => TransactionResource::collection($transactions)->resolve($request),
        ]);
    }

    public function update(StoreBudgetRequest $request, string $id): BudgetResource
    {
        $budget = $this->findOwned($request, $id);
        $budget->update($request->validated());
        $budget->load(['category', 'currency']);

        return new BudgetResource($budget);
    }

    public function destroy(Request $request, string $id): Response
    {
        $budget = $this->findOwned($request, $id);
        $budget->delete();

        return response()->noContent();
    }

    private function findOwned(Request $request, string $id): Budget
    {
        return Budget::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);
    }
}
