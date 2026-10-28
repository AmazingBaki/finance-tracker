<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

class FinancialGoal extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'user_id',
        'currency_id',
        'name',
        'target_amount',
        'current_amount',
        'target_date',
        'color',
        'icon',
        'status',
    ];

    protected function casts(): array
    {
        return [
            'target_amount' => 'decimal:4',
            'current_amount' => 'decimal:4',
            'target_date' => 'date',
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

    public function contributions(): HasMany
    {
        return $this->hasMany(GoalContribution::class, 'goal_id')->orderByDesc('date');
    }

    public function getAnalytics(): array
    {
        $target = (float) $this->target_amount;
        $current = (float) $this->current_amount;
        $remaining = max(0.0, round($target - $current, 4));
        $percentage = $target > 0 ? min(100.0, round(($current / $target) * 100, 2)) : 0.0;

        $today = Carbon::today();
        $targetDate = Carbon::parse($this->target_date)->startOfDay();
        $daysRemaining = max(0, $today->diffInDays($targetDate, false));
        $monthsRemaining = max(1, (int) ceil($daysRemaining / 30.44));

        $monthlyRequired = $remaining > 0 ? round($remaining / $monthsRemaining, 2) : 0.0;

        // Project completion date based on contribution rate
        $projectedDate = null;
        $totalDeposits = (float) $this->contributions()->where('amount', '>', 0)->sum('amount');
        $firstDeposit = $this->contributions()->orderBy('date')->first();

        if ($firstDeposit && $totalDeposits > 0 && $remaining > 0) {
            $daysActive = max(1, $firstDeposit->date->diffInDays(now()));
            $dailyRate = $totalDeposits / $daysActive;
            if ($dailyRate > 0) {
                $daysNeeded = (int) ceil($remaining / $dailyRate);
                $projectedDate = now()->addDays($daysNeeded)->toDateString();
            }
        } elseif ($remaining == 0) {
            $projectedDate = $today->toDateString();
        }

        return [
            'remaining_amount' => $remaining,
            'percentage' => $percentage,
            'days_remaining' => $daysRemaining,
            'months_remaining' => $monthsRemaining,
            'monthly_required' => $monthlyRequired,
            'projected_date' => $projectedDate,
        ];
    }
}
