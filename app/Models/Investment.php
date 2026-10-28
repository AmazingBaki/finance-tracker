<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

class Investment extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'user_id',
        'currency_id',
        'account_id',
        'type', // deposit, bond, stock, other
        'title',
        'amount',
        'interest_rate',
        'start_date',
        'end_date',
        'payout_period', // monthly, quarterly, semi_annual, annual, at_maturity
        'is_capitalized',
        'notes',
        'status', // active, closed
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:4',
            'interest_rate' => 'decimal:4',
            'start_date' => 'date',
            'end_date' => 'date',
            'is_capitalized' => 'boolean',
        ];
    }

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

    public function getAnalytics(): array
    {
        $amount = (float) $this->amount;
        $rate = (float) $this->interest_rate;
        $start = Carbon::parse($this->start_date)->startOfDay();
        $end = $this->end_date ? Carbon::parse($this->end_date)->startOfDay() : $start->copy()->addYear();
        $today = Carbon::today();

        $totalDays = max(1, $start->diffInDays($end));
        $daysPassed = min($totalDays, max(0, $start->diffInDays($today)));
        $daysRemaining = max(0, $today->diffInDays($end, false));

        $periodsPerYear = match ($this->payout_period) {
            'monthly' => 12,
            'quarterly' => 4,
            'semi_annual' => 2,
            'annual' => 1,
            default => 1, // at_maturity
        };

        // Projected profit calculation
        $years = $totalDays / 365.0;
        if ($this->is_capitalized && $this->payout_period !== 'at_maturity') {
            $r = ($rate / 100.0) / $periodsPerYear;
            $n = $years * $periodsPerYear;
            $projectedProfit = $amount * (pow(1 + $r, $n) - 1);
        } else {
            $projectedProfit = $amount * ($rate / 100.0) * $years;
        }

        // Current earned profit to date
        $currentYears = $daysPassed / 365.0;
        if ($this->is_capitalized && $this->payout_period !== 'at_maturity') {
            $r = ($rate / 100.0) / $periodsPerYear;
            $n = $currentYears * $periodsPerYear;
            $currentEarned = $amount * (pow(1 + $r, $n) - 1);
        } else {
            $currentEarned = $amount * ($rate / 100.0) * $currentYears;
        }

        // Monthly / periodic payout amount
        $periodicPayout = match ($this->payout_period) {
            'monthly' => round(($amount * ($rate / 100.0)) / 12, 2),
            'quarterly' => round(($amount * ($rate / 100.0)) / 4, 2),
            'semi_annual' => round(($amount * ($rate / 100.0)) / 2, 2),
            'annual' => round($amount * ($rate / 100.0), 2),
            default => round($projectedProfit, 2),
        };

        // Next payout date
        $nextPayoutDate = null;
        if ($this->status === 'active' && $daysRemaining > 0) {
            if ($this->payout_period === 'at_maturity' || ! $this->end_date) {
                $nextPayoutDate = $end->toDateString();
            } else {
                $cur = $start->copy();
                $stepMonths = match ($this->payout_period) {
                    'monthly' => 1,
                    'quarterly' => 3,
                    'semi_annual' => 6,
                    'annual' => 12,
                    default => 12,
                };
                while ($cur->lessThanOrEqualTo($today)) {
                    $cur->addMonths($stepMonths);
                }
                $nextPayoutDate = $cur->lessThanOrEqualTo($end) ? $cur->toDateString() : $end->toDateString();
            }
        }

        $progressPercentage = $totalDays > 0 ? min(100.0, round(($daysPassed / $totalDays) * 100, 1)) : 0.0;

        return [
            'total_days' => $totalDays,
            'days_passed' => $daysPassed,
            'days_remaining' => $daysRemaining,
            'progress_percentage' => $progressPercentage,
            'projected_profit' => round($projectedProfit, 2),
            'total_projected_amount' => round($amount + $projectedProfit, 2),
            'current_earned' => round($currentEarned, 2),
            'periodic_payout' => $periodicPayout,
            'next_payout_date' => $nextPayoutDate,
            'is_matured' => $this->end_date && $today->greaterThanOrEqualTo($end),
        ];
    }
}
