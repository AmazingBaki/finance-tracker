<?php

namespace App\Models;

use App\Services\LoanCalculationService;
use Carbon\Carbon;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Loan extends Model
{
    use HasFactory, HasUuids, SoftDeletes;

    private ?float $regularPaymentsTotalCache = null;

    protected $fillable = [
        'user_id',
        'currency_id',
        'account_id',
        'name',
        'bank_name',
        'total_amount',
        'down_payment',
        'principal_amount',
        'interest_rate',
        'term_months',
        'payment_type',
        'start_date',
        'payment_day',
        'monthly_payment',
        'total_interest',
        'total_payout',
        'paid_principal',
        'paid_interest',
        'recalculated_schedule',
        'schedule_principal_baseline',
        'schedule_regular_payment_baseline',
        'status',
        'notes',
    ];

    protected $casts = [
        'total_amount' => 'float',
        'down_payment' => 'float',
        'principal_amount' => 'float',
        'interest_rate' => 'float',
        'term_months' => 'integer',
        'payment_day' => 'integer',
        'monthly_payment' => 'float',
        'total_interest' => 'float',
        'total_payout' => 'float',
        'paid_principal' => 'float',
        'paid_interest' => 'float',
        'recalculated_schedule' => 'array',
        'schedule_principal_baseline' => 'float',
        'schedule_regular_payment_baseline' => 'float',
        'start_date' => 'date',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function currency(): BelongsTo
    {
        return $this->belongsTo(Currency::class);
    }

    public function account(): BelongsTo
    {
        return $this->belongsTo(Account::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(LoanPayment::class)->orderBy('payment_date', 'desc');
    }

    public function getRemainingPrincipalAttribute(): float
    {
        return round(max(0, $this->principal_amount - $this->paid_principal), 2);
    }

    public function getTotalPaidAttribute(): float
    {
        return round($this->paid_principal + $this->paid_interest, 2);
    }

    public function getProgressPercentageAttribute(): float
    {
        if ($this->principal_amount <= 0) {
            return 100.0;
        }

        return round(min(100, ($this->paid_principal / $this->principal_amount) * 100), 1);
    }

    public function getNextPaymentDateAttribute(): ?string
    {
        if ($this->status === 'paid_off' || $this->remaining_principal <= 0) {
            return null;
        }

        foreach ($this->getSchedule() as $row) {
            if (! $row['is_paid']) {
                return $row['date'];
            }
        }

        return null;
    }

    public function getDaysUntilNextPaymentAttribute(): ?int
    {
        $nextDate = $this->next_payment_date;
        if (! $nextDate) {
            return null;
        }

        return (int) Carbon::today()->diffInDays(Carbon::parse($nextDate), false);
    }

    /**
     * Generate full amortization schedule with payment matching.
     */
    public function getSchedule(): array
    {
        $schedule = $this->recalculated_schedule;
        if ($schedule === null) {
            $calculator = app(LoanCalculationService::class);
            $result = $calculator->calculate(
                $this->total_amount,
                $this->down_payment,
                $this->interest_rate,
                $this->term_months,
                $this->payment_type,
                $this->start_date->format('Y-m-d'),
                $this->payment_day
            );
            $schedule = $result['schedule'];
        }

        $regularPaymentsAfterRecalculation = max(
            0,
            $this->getRegularPaymentsTotal() - (float) $this->schedule_regular_payment_baseline
        );
        $accumulatedScheduledPayments = 0.0;

        foreach ($schedule as &$row) {
            if (($row['locked_paid'] ?? false) === true) {
                $row['is_paid'] = true;

                continue;
            }

            $accumulatedScheduledPayments += $row['payment'];
            $row['is_paid'] = $regularPaymentsAfterRecalculation >= ($accumulatedScheduledPayments - 1.0);
        }

        return $schedule;
    }

    public function getRemainingTermMonthsAttribute(): int
    {
        return count(array_filter(
            $this->getSchedule(),
            fn (array $row): bool => ! $row['is_paid']
        ));
    }

    private function getRegularPaymentsTotal(): float
    {
        if ($this->regularPaymentsTotalCache !== null) {
            return $this->regularPaymentsTotalCache;
        }

        if ($this->relationLoaded('payments')) {
            $total = $this->payments
                ->sum('scheduled_amount');
        } else {
            $total = $this->payments()
                ->sum('scheduled_amount');
        }

        return $this->regularPaymentsTotalCache = round((float) $total, 2);
    }
}
