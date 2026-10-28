<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\StoreDebtPaymentRequest;
use App\Http\Requests\StoreDebtRequest;
use App\Http\Resources\DebtPaymentResource;
use App\Http\Resources\DebtResource;
use App\Models\Account;
use App\Models\Debt;
use App\Models\DebtPayment;
use App\Models\Transaction;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;

class DebtController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        $query = Debt::query()
            ->where('user_id', $request->user()->id)
            ->with('currency')
            ->orderBy('due_date')
            ->orderBy('person_name');

        if ($request->filled('type')) {
            $query->where('type', $request->input('type'));
        }

        if ($request->input('status') === 'overdue') {
            $query->where('status', '!=', 'settled')
                ->whereNotNull('due_date')
                ->where('due_date', '<', Carbon::today()->toDateString());
        } elseif ($request->filled('status')) {
            $query->where('status', $request->input('status'));
        }

        $debts = $query->get();

        // Calculate totals across all active debts
        $allActive = Debt::query()
            ->where('user_id', $request->user()->id)
            ->where('status', 'active')
            ->get();

        $totalIOwe = (float) $allActive->where('type', 'i_owe')->sum(fn ($d) => max(0, (float) $d->amount - (float) $d->paid_amount));
        $totalTheyOwe = (float) $allActive->where('type', 'they_owe')->sum(fn ($d) => max(0, (float) $d->amount - (float) $d->paid_amount));

        return response()->json([
            'data' => DebtResource::collection($debts)->resolve($request),
            'summary' => [
                'total_i_owe' => $totalIOwe,
                'total_they_owe' => $totalTheyOwe,
                'net_balance' => round($totalTheyOwe - $totalIOwe, 4),
            ],
        ]);
    }

    public function store(StoreDebtRequest $request): JsonResponse
    {
        return DB::transaction(function () use ($request) {
            $currencyId = $request->input('currency_id') ?? $request->user()->base_currency_id;
            $type = $request->input('type');
            $amount = (float) $request->input('amount');
            $personName = $request->input('person_name');
            $accountId = $request->input('account_id');
            $issueDate = $request->input('issue_date');

            $debt = Debt::create([
                'user_id' => $request->user()->id,
                'currency_id' => $currencyId,
                'type' => $type,
                'person_name' => $personName,
                'person_phone' => $request->input('person_phone'),
                'amount' => $amount,
                'paid_amount' => $request->input('paid_amount', 0),
                'issue_date' => $issueDate,
                'due_date' => $request->input('due_date'),
                'description' => $request->input('description'),
                'status' => 'active',
            ]);

            // If account_id provided, create initial transaction and update balance
            if ($accountId) {
                $account = Account::where('user_id', $request->user()->id)->findOrFail($accountId);

                if ($type === 'they_owe') {
                    // I gave money to someone: money out of account
                    $account->current_balance = (float) $account->current_balance - $amount;
                    $account->save();

                    Transaction::create([
                        'user_id' => $request->user()->id,
                        'account_id' => $accountId,
                        'currency_id' => $account->currency_id,
                        'type' => 'expense',
                        'amount' => $amount,
                        'transaction_date' => $issueDate,
                        'description' => "Выдача долга: {$personName}",
                    ]);
                } else {
                    // I borrowed money from someone: money into account
                    $account->current_balance = (float) $account->current_balance + $amount;
                    $account->save();

                    Transaction::create([
                        'user_id' => $request->user()->id,
                        'account_id' => $accountId,
                        'currency_id' => $account->currency_id,
                        'type' => 'income',
                        'amount' => $amount,
                        'transaction_date' => $issueDate,
                        'description' => "Получен долг от: {$personName}",
                    ]);
                }
            }

            $debt->load('currency');

            return (new DebtResource($debt))
                ->response()
                ->setStatusCode(Response::HTTP_CREATED);
        });
    }

    public function show(Request $request, string $id): JsonResponse
    {
        $debt = $this->findOwned($request, $id);
        $debt->load(['currency', 'payments.account']);

        return response()->json([
            'data' => (new DebtResource($debt))->resolve($request),
            'payments' => DebtPaymentResource::collection($debt->payments)->resolve($request),
        ]);
    }

    public function update(StoreDebtRequest $request, string $id): DebtResource
    {
        $debt = $this->findOwned($request, $id);
        $debt->update($request->validated());

        if ((float) $debt->paid_amount >= (float) $debt->amount && $debt->status === 'active') {
            $debt->status = 'settled';
            $debt->save();
        }

        $debt->load('currency');

        return new DebtResource($debt);
    }

    public function destroy(Request $request, string $id): Response
    {
        $debt = $this->findOwned($request, $id);
        $debt->delete();

        return response()->noContent();
    }

    public function addPayment(StoreDebtPaymentRequest $request, string $id): JsonResponse
    {
        $debt = $this->findOwned($request, $id);

        return DB::transaction(function () use ($request, $debt) {
            $amount = (float) $request->input('amount');
            $accountId = $request->input('account_id');
            $paymentDate = $request->input('payment_date') ?? now();
            $transactionId = null;

            if ($accountId) {
                $account = Account::where('user_id', $request->user()->id)->findOrFail($accountId);

                if ($debt->type === 'they_owe') {
                    // Debt owed to me is being repaid: money IN
                    $account->current_balance = (float) $account->current_balance + $amount;
                    $account->save();

                    $transaction = Transaction::create([
                        'user_id' => $request->user()->id,
                        'account_id' => $accountId,
                        'currency_id' => $account->currency_id,
                        'type' => 'income',
                        'amount' => $amount,
                        'transaction_date' => $paymentDate,
                        'description' => "Возврат долга от: {$debt->person_name}",
                    ]);
                    $transactionId = $transaction->id;
                } else {
                    // I am repaying my debt: money OUT
                    $account->current_balance = (float) $account->current_balance - $amount;
                    $account->save();

                    $transaction = Transaction::create([
                        'user_id' => $request->user()->id,
                        'account_id' => $accountId,
                        'currency_id' => $account->currency_id,
                        'type' => 'expense',
                        'amount' => $amount,
                        'transaction_date' => $paymentDate,
                        'description' => "Погашение долга: {$debt->person_name}",
                    ]);
                    $transactionId = $transaction->id;
                }
            }

            $payment = DebtPayment::create([
                'debt_id' => $debt->id,
                'user_id' => $request->user()->id,
                'account_id' => $accountId,
                'transaction_id' => $transactionId,
                'amount' => $amount,
                'payment_date' => $paymentDate,
                'note' => $request->input('note'),
            ]);

            $newPaid = (float) $debt->paid_amount + $amount;
            $debt->paid_amount = $newPaid;
            if ($newPaid >= (float) $debt->amount) {
                $debt->status = 'settled';
            }
            $debt->save();

            $debt->load(['currency', 'payments.account']);

            return response()->json([
                'data' => (new DebtResource($debt))->resolve($request),
                'payment' => (new DebtPaymentResource($payment->load('account')))->resolve($request),
            ], Response::HTTP_CREATED);
        });
    }

    private function findOwned(Request $request, string $id): Debt
    {
        return Debt::query()
            ->where('user_id', $request->user()->id)
            ->findOrFail($id);
    }
}
