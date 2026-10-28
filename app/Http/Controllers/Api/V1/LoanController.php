<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\CalculateLoanRequest;
use App\Http\Requests\StoreLoanPaymentRequest;
use App\Http\Requests\StoreLoanRequest;
use App\Http\Requests\UpdateLoanRequest;
use App\Http\Resources\LoanPaymentResource;
use App\Http\Resources\LoanResource;
use App\Models\Account;
use App\Models\Category;
use App\Models\Loan;
use App\Models\LoanPayment;
use App\Models\Transaction;
use App\Services\LoanCalculationService;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class LoanController extends Controller
{
    public function __construct(
        protected LoanCalculationService $calculator
    ) {}

    /**
     * POST /loans/calculate
     * Standalone calculation without saving.
     */
    public function calculate(CalculateLoanRequest $request): JsonResponse
    {
        $result = $this->calculator->calculate(
            (float) $request->input('total_amount'),
            (float) $request->input('down_payment', 0),
            (float) $request->input('interest_rate'),
            (int) $request->input('term_months'),
            $request->input('payment_type', 'annuity'),
            $request->input('start_date'),
            (int) $request->input('payment_day', 1)
        );

        return response()->json(['data' => $result]);
    }

    /**
     * GET /loans
     */
    public function index(Request $request): JsonResponse
    {
        $loans = Loan::query()
            ->where('user_id', $request->user()->id)
            ->with(['currency', 'account'])
            ->orderBy('created_at', 'desc')
            ->get();

        $activeLoans = $loans->where('status', 'active');
        $totalDebtRemaining = $activeLoans->sum(fn ($l) => $l->remaining_principal);
        $totalMonthlyCommitment = $activeLoans->sum('monthly_payment');

        return response()->json([
            'data' => [
                'total_loans' => $loans->count(),
                'active_loans' => $activeLoans->count(),
                'total_debt_remaining' => round($totalDebtRemaining, 2),
                'total_monthly_commitment' => round($totalMonthlyCommitment, 2),
                'items' => LoanResource::collection($loans),
            ],
        ]);
    }

    /**
     * POST /loans
     */
    public function store(StoreLoanRequest $request): JsonResponse
    {
        $totalAmount = (float) $request->input('total_amount');
        $downPayment = (float) $request->input('down_payment', 0);
        $principal = max(0, $totalAmount - $downPayment);
        $interestRate = (float) $request->input('interest_rate');
        $termMonths = (int) $request->input('term_months');
        $paymentType = $request->input('payment_type', 'annuity');
        $startDate = $request->input('start_date');
        $paymentDay = (int) $request->input('payment_day', 1);

        // Precalculate loan totals
        $calc = $this->calculator->calculate(
            $totalAmount,
            $downPayment,
            $interestRate,
            $termMonths,
            $paymentType,
            $startDate,
            $paymentDay
        );

        $currencyId = $request->input('currency_id') ?? $request->user()->base_currency_id;

        $loan = Loan::create([
            'user_id' => $request->user()->id,
            'currency_id' => $currencyId,
            'account_id' => $request->input('account_id'),
            'name' => $request->input('name'),
            'bank_name' => $request->input('bank_name'),
            'total_amount' => $totalAmount,
            'down_payment' => $downPayment,
            'principal_amount' => $principal,
            'interest_rate' => $interestRate,
            'term_months' => $termMonths,
            'payment_type' => $paymentType,
            'start_date' => $startDate,
            'payment_day' => $paymentDay,
            'monthly_payment' => $calc['monthly_payment'],
            'total_interest' => $calc['total_interest'],
            'total_payout' => $calc['total_payout'],
            'paid_principal' => 0,
            'paid_interest' => 0,
            'status' => 'active',
            'notes' => $request->input('notes'),
        ]);

        $loan->load(['currency', 'account']);

        return (new LoanResource($loan))
            ->response()
            ->setStatusCode(201);
    }

    /**
     * GET /loans/{id}
     */
    public function show(Request $request, string $id): JsonResponse
    {
        $loan = $this->findOwned($request, $id);
        $loan->load(['currency', 'account', 'payments.account']);

        return response()->json([
            'data' => (new LoanResource($loan))->resolve($request),
        ]);
    }

    /**
     * PUT /loans/{id}
     */
    public function update(UpdateLoanRequest $request, string $id): JsonResponse
    {
        $loan = $this->findOwned($request, $id);

        $loan->update($request->only([
            'name',
            'bank_name',
            'account_id',
            'payment_day',
            'status',
            'notes',
        ]));

        $loan->load(['currency', 'account']);

        return response()->json([
            'data' => (new LoanResource($loan))->resolve($request),
        ]);
    }

    /**
     * DELETE /loans/{id}
     */
    public function destroy(Request $request, string $id): Response
    {
        $loan = $this->findOwned($request, $id);
        $loan->delete();

        return response()->noContent();
    }

    /**
     * POST /loans/{id}/payments
     */
    public function addPayment(StoreLoanPaymentRequest $request, string $id): JsonResponse
    {
        $loan = $this->findOwned($request, $id);

        return DB::transaction(function () use ($request, $loan) {
            $amount = (float) $request->input('amount');
            $accountId = $request->input('account_id') ?? $loan->account_id;
            $paymentDate = $request->input('payment_date') ?? now();
            $isEarly = (bool) $request->boolean('is_early');
            $earlyType = $isEarly ? $request->input('early_type', 'reduce_term') : null;
            $remainingPrincipalBeforePayment = $loan->remaining_principal;
            $currentSchedule = $loan->getSchedule();
            $unpaidSchedule = array_values(array_filter(
                $currentSchedule,
                fn (array $row): bool => ! $row['is_paid']
            ));

            if ($loan->status !== 'active' || $remainingPrincipalBeforePayment <= 0) {
                throw ValidationException::withMessages([
                    'amount' => 'Кредит уже погашен. Новый платёж добавить нельзя.',
                ]);
            }

            $nextScheduledAmount = (float) ($unpaidSchedule[0]['payment'] ?? $loan->monthly_payment);
            $maximumRegularPayment = max((float) $loan->monthly_payment, $nextScheduledAmount);
            if (! $isEarly && $amount > ($maximumRegularPayment + 0.01)) {
                throw ValidationException::withMessages([
                    'amount' => 'Сумма больше планового платежа. Используйте «Досрочно», чтобы корректно пересчитать срок или ежемесячный платёж.',
                ]);
            }

            if ($isEarly && $amount > ($remainingPrincipalBeforePayment + 0.01)) {
                throw ValidationException::withMessages([
                    'amount' => 'Сумма досрочного погашения не может превышать остаток основного долга.',
                ]);
            }

            $principalPart = $request->input('principal_part');
            $interestPart = $request->input('interest_part');

            if ($principalPart === null && $interestPart === null) {
                if ($isEarly) {
                    // Early payment by default goes 100% to principal
                    $principalPart = $amount;
                    $interestPart = 0.0;
                } else {
                    // Regular payment: estimate interest portion from remaining balance
                    $monthlyRate = ($loan->interest_rate / 100) / 12;
                    $estInterest = round($loan->remaining_principal * $monthlyRate, 2);
                    $interestPart = min($amount, $estInterest);
                    $principalPart = round($amount - $interestPart, 2);
                }
            } else {
                $principalPart = (float) ($principalPart ?? 0);
                $interestPart = (float) ($interestPart ?? 0);
            }

            if (abs(($principalPart + $interestPart) - $amount) > 0.01) {
                throw ValidationException::withMessages([
                    'amount' => 'Сумма основного долга и процентов должна совпадать с суммой платежа.',
                ]);
            }

            if ($principalPart > ($remainingPrincipalBeforePayment + 0.01)) {
                throw ValidationException::withMessages([
                    'principal_part' => 'Погашение основного долга превышает его остаток.',
                ]);
            }

            $transactionId = null;

            if ($accountId) {
                $account = Account::where('user_id', $request->user()->id)->findOrFail($accountId);

                // Deduct from account balance
                $account->current_balance = (float) $account->current_balance - $amount;
                $account->save();

                // Find or create category for loan payments
                $category = Category::firstOrCreate(
                    [
                        'user_id' => $request->user()->id,
                        'name' => 'Кредиты',
                        'type' => 'expense',
                    ],
                    [
                        'icon' => 'account_balance',
                        'color' => '#E53935',
                    ]
                );

                $label = $isEarly ? 'Досрочное погашение кредита' : 'Платёж по кредиту';
                $transaction = Transaction::create([
                    'user_id' => $request->user()->id,
                    'account_id' => $accountId,
                    'category_id' => $category->id,
                    'currency_id' => $account->currency_id,
                    'type' => 'expense',
                    'amount' => $amount,
                    'transaction_date' => $paymentDate,
                    'description' => "{$label}: {$loan->name}",
                ]);

                $transactionId = $transaction->id;
            }

            $payment = LoanPayment::create([
                'loan_id' => $loan->id,
                'user_id' => $request->user()->id,
                'account_id' => $accountId,
                'transaction_id' => $transactionId,
                'amount' => $amount,
                'principal_part' => $principalPart,
                'interest_part' => $interestPart,
                'scheduled_amount' => $isEarly ? 0 : $amount,
                'payment_date' => $paymentDate,
                'is_early' => $isEarly,
                'early_type' => $earlyType,
                'notes' => $request->input('notes'),
            ]);

            // Update loan accumulated paid values
            $loan->paid_principal = (float) $loan->paid_principal + $principalPart;
            $loan->paid_interest = (float) $loan->paid_interest + $interestPart;

            if ($loan->remaining_principal <= 0) {
                $loan->status = 'paid_off';
                $loan->recalculated_schedule = array_values(array_map(
                    static fn (array $row): array => [...$row, 'locked_paid' => true, 'is_paid' => true],
                    array_filter($currentSchedule, static fn (array $row): bool => $row['is_paid'])
                ));
                $loan->schedule_principal_baseline = (float) $loan->paid_principal;
                $loan->schedule_regular_payment_baseline = (float) $loan->payments()
                    ->sum('scheduled_amount');
            } elseif ($isEarly) {
                $this->recalculateFutureSchedule($loan, $currentSchedule, $paymentDate, $earlyType);
            }
            $loan->save();

            $loan->load(['currency', 'account']);
            $payment->load('account');

            return response()->json([
                'data' => [
                    'payment' => (new LoanPaymentResource($payment))->resolve($request),
                    'loan' => (new LoanResource($loan))->resolve($request),
                ],
            ], 201);
        });
    }

    /**
     * Convert a legacy oversized regular payment into an early repayment.
     */
    public function convertPaymentToEarly(Request $request, string $id, string $paymentId): JsonResponse
    {
        $validated = $request->validate([
            'early_type' => ['required', 'in:reduce_term,reduce_payment'],
        ]);
        $loan = $this->findOwned($request, $id);
        $payment = $loan->payments()->whereKey($paymentId)->firstOrFail();

        if ($payment->is_early) {
            throw ValidationException::withMessages([
                'payment' => 'Этот платёж уже учтён как досрочный.',
            ]);
        }

        return DB::transaction(function () use ($request, $loan, $payment, $validated) {
            $scheduledAmount = min(
                (float) $payment->amount,
                (float) $loan->monthly_payment
            );
            $payment->update([
                'is_early' => true,
                'early_type' => $validated['early_type'],
                'scheduled_amount' => $scheduledAmount,
            ]);

            $loan->refresh();
            $currentSchedule = $loan->getSchedule();
            $this->recalculateFutureSchedule(
                $loan,
                $currentSchedule,
                $payment->payment_date,
                $validated['early_type']
            );
            $loan->save();
            $loan->load(['currency', 'account', 'payments.account']);

            return response()->json([
                'data' => [
                    'payment' => (new LoanPaymentResource($payment->fresh('account')))->resolve($request),
                    'loan' => (new LoanResource($loan))->resolve($request),
                ],
            ]);
        });
    }

    private function recalculateFutureSchedule(
        Loan $loan,
        array $currentSchedule,
        mixed $paymentDate,
        string $earlyType
    ): void {
        $paidRows = array_values(array_map(
            static fn (array $row): array => [...$row, 'locked_paid' => true, 'is_paid' => true],
            array_filter($currentSchedule, static fn (array $row): bool => $row['is_paid'])
        ));
        $remainingMonths = max(1, count(array_filter(
            $currentSchedule,
            static fn (array $row): bool => ! $row['is_paid']
        )));
        $scheduleStartDate = $paidRows === []
            ? Carbon::parse($paymentDate)->format('Y-m-d')
            : (string) $paidRows[array_key_last($paidRows)]['date'];
        $recalculation = $this->calculator->recalculateAfterEarlyPayment(
            $loan->remaining_principal,
            (float) $loan->interest_rate,
            $remainingMonths,
            $loan->payment_type,
            (float) $loan->monthly_payment,
            $scheduleStartDate,
            (int) $loan->payment_day,
            $earlyType
        );

        $monthOffset = count($paidRows);
        $futureRows = array_map(
            static function (array $row) use ($monthOffset): array {
                $row['month'] = $monthOffset + (int) $row['month'];
                $row['is_paid'] = false;

                return $row;
            },
            $recalculation['schedule']
        );

        $loan->recalculated_schedule = [...$paidRows, ...$futureRows];
        $loan->schedule_principal_baseline = (float) $loan->paid_principal;
        $loan->schedule_regular_payment_baseline = (float) $loan->payments()
            ->sum('scheduled_amount');
        $loan->monthly_payment = $recalculation['monthly_payment'];
        $loan->total_interest = round((float) $loan->paid_interest + $recalculation['total_interest'], 2);
        $loan->total_payout = round(
            $loan->total_paid + $loan->remaining_principal + $recalculation['total_interest'],
            2
        );
    }

    private function findOwned(Request $request, string $id): Loan
    {
        return Loan::where('user_id', $request->user()->id)->findOrFail($id);
    }
}
