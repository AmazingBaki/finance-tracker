<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ContributeGoalRequest;
use App\Http\Requests\StoreFinancialGoalRequest;
use App\Http\Resources\FinancialGoalResource;
use App\Http\Resources\GoalContributionResource;
use App\Models\Account;
use App\Models\FinancialGoal;
use App\Models\GoalContribution;
use App\Models\Transaction;
use App\Services\NotificationDispatcherService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;

class GoalController extends Controller
{
    public function index(Request $request): AnonymousResourceCollection
    {
        $query = FinancialGoal::query()
            ->where('user_id', $request->user()->id)
            ->with('currency')
            ->orderBy('target_date')
            ->orderBy('name');

        if ($request->filled('status')) {
            $query->where('status', $request->input('status'));
        }

        return FinancialGoalResource::collection($query->get());
    }

    public function store(StoreFinancialGoalRequest $request): JsonResponse
    {
        $currencyId = $request->input('currency_id') ?? $request->user()->base_currency_id;

        $goal = FinancialGoal::create([
            'user_id' => $request->user()->id,
            'currency_id' => $currencyId,
            'name' => $request->input('name'),
            'target_amount' => $request->input('target_amount'),
            'current_amount' => $request->input('current_amount', 0),
            'target_date' => $request->input('target_date'),
            'color' => $request->input('color'),
            'icon' => $request->input('icon'),
            'status' => $request->input('status', 'active'),
        ]);

        $goal->load('currency');

        return (new FinancialGoalResource($goal))
            ->response()
            ->setStatusCode(Response::HTTP_CREATED);
    }

    public function show(Request $request, string $id): JsonResponse
    {
        $goal = $this->findOwned($request, $id);
        $goal->load(['currency', 'contributions.account']);

        return response()->json([
            'data' => (new FinancialGoalResource($goal))->resolve($request),
            'contributions' => GoalContributionResource::collection($goal->contributions)->resolve($request),
        ]);
    }

    public function update(StoreFinancialGoalRequest $request, string $id): FinancialGoalResource
    {
        $goal = $this->findOwned($request, $id);
        $goal->update($request->validated());

        if ((float) $goal->current_amount >= (float) $goal->target_amount && $goal->status === 'active') {
            $goal->status = 'completed';
            $goal->save();

            try {
                app(NotificationDispatcherService::class)->checkGoalMilestone($goal);
            } catch (\Throwable) {
                // Ignore error in notification dispatch
            }
        }

        $goal->load('currency');

        return new FinancialGoalResource($goal);
    }

    public function destroy(Request $request, string $id): Response
    {
        $goal = $this->findOwned($request, $id);
        $goal->delete();

        return response()->noContent();
    }

    public function contribute(ContributeGoalRequest $request, string $id): JsonResponse
    {
        $goal = $this->findOwned($request, $id);

        return DB::transaction(function () use ($request, $goal) {
            $amount = (float) $request->input('amount');
            $accountId = $request->input('account_id');
            $date = $request->input('date') ?? now();
            $transactionId = null;

            if ($accountId) {
                $account = Account::where('user_id', $request->user()->id)->findOrFail($accountId);
                // Deduct from account balance if depositing, or add back if withdrawing
                $account->current_balance = (float) $account->current_balance - $amount;
                $account->save();

                $transaction = Transaction::create([
                    'user_id' => $request->user()->id,
                    'account_id' => $accountId,
                    'currency_id' => $account->currency_id,
                    'type' => $amount > 0 ? 'expense' : 'income',
                    'amount' => abs($amount),
                    'transaction_date' => $date,
                    'description' => "Пополнение цели: {$goal->name}",
                ]);
                $transactionId = $transaction->id;
            }

            $contribution = GoalContribution::create([
                'goal_id' => $goal->id,
                'user_id' => $request->user()->id,
                'account_id' => $accountId,
                'transaction_id' => $transactionId,
                'amount' => $amount,
                'date' => $date,
                'note' => $request->input('note'),
            ]);

            $newCurrent = max(0.0, (float) $goal->current_amount + $amount);
            $goal->current_amount = $newCurrent;
            if ($newCurrent >= (float) $goal->target_amount) {
                $goal->status = 'completed';
            } elseif ($goal->status === 'completed' && $newCurrent < (float) $goal->target_amount) {
                $goal->status = 'active';
            }
            $goal->save();

            try {
                app(NotificationDispatcherService::class)->checkGoalMilestone($goal);
            } catch (\Throwable) {
                // Ignore error in notification dispatch
            }

            $goal->load(['currency', 'contributions.account']);

            return response()->json([
                'data' => (new FinancialGoalResource($goal))->resolve($request),
                'contribution' => (new GoalContributionResource($contribution->load('account')))->resolve($request),
            ], Response::HTTP_CREATED);
        });
    }

    private function findOwned(Request $request, string $id): FinancialGoal
    {
        return FinancialGoal::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);
    }
}
