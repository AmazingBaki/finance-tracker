<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\SoftDeletes;

class Budget extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'user_id',
        'category_id',
        'currency_id',
        'name',
        'amount',
        'period_type',
        'start_date',
        'end_date',
        'rollover_unused',
        'notify_at_80',
        'notify_at_100',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:4',
            'start_date' => 'date',
            'end_date' => 'date',
            'rollover_unused' => 'boolean',
            'notify_at_80' => 'boolean',
            'notify_at_100' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(Category::class);
    }

    public function currency(): BelongsTo
    {
        return $this->belongsTo(Currency::class);
    }

    public function calculateSpent(): float
    {
        $query = Transaction::query()
            ->where('user_id', $this->user_id)
            ->where('type', 'expense')
            ->where('transaction_date', '>=', $this->start_date->startOfDay())
            ->where('transaction_date', '<=', $this->end_date->endOfDay());

        if ($this->category_id !== null) {
            $query->where('category_id', $this->category_id);
        }

        return (float) $query->sum('amount');
    }

    public function calculateRollover(): float
    {
        if (! $this->rollover_unused) {
            return 0.0;
        }

        $prev = self::query()
            ->where('user_id', $this->user_id)
            ->where('id', '!=', $this->id)
            ->where('category_id', $this->category_id)
            ->where('end_date', '<', $this->start_date)
            ->orderByDesc('end_date')
            ->first();

        if (! $prev) {
            return 0.0;
        }

        $prevSpent = $prev->calculateSpent();
        $prevLimit = (float) $prev->amount;

        return max(0.0, round($prevLimit - $prevSpent, 4));
    }

    public function getAnalytics(): array
    {
        $spent = $this->calculateSpent();
        $rollover = $this->calculateRollover();
        $effectiveAmount = (float) $this->amount + $rollover;
        $remaining = max(0.0, round($effectiveAmount - $spent, 4));
        $overspent = max(0.0, round($spent - $effectiveAmount, 4));
        $percentage = $effectiveAmount > 0 ? round(($spent / $effectiveAmount) * 100, 2) : 0.0;

        $status = 'normal';
        if ($percentage >= 100.0) {
            $status = 'exceeded';
        } elseif ($percentage >= 80.0) {
            $status = 'warning';
        }

        return [
            'spent' => $spent,
            'rollover' => $rollover,
            'effective_amount' => $effectiveAmount,
            'remaining' => $remaining,
            'overspent' => $overspent,
            'percentage' => $percentage,
            'status' => $status,
        ];
    }
}
