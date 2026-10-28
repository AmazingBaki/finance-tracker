<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;
use Illuminate\Support\Carbon;

class Debt extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'user_id',
        'currency_id',
        'type', // 'i_owe', 'they_owe'
        'person_name',
        'person_phone',
        'amount',
        'paid_amount',
        'issue_date',
        'due_date',
        'description',
        'status', // 'active', 'settled', 'cancelled'
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:4',
            'paid_amount' => 'decimal:4',
            'issue_date' => 'date',
            'due_date' => 'date',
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

    public function payments(): HasMany
    {
        return $this->hasMany(DebtPayment::class, 'debt_id')->orderByDesc('payment_date');
    }

    public function getAnalytics(): array
    {
        $amount = (float) $this->amount;
        $paid = (float) $this->paid_amount;
        $remaining = max(0.0, round($amount - $paid, 4));
        $percentage = $amount > 0 ? min(100.0, round(($paid / $amount) * 100, 2)) : 0.0;
        $isSettled = $this->status === 'settled' || $remaining <= 0;

        $isOverdue = false;
        $daysUntilDue = null;

        if ($this->due_date) {
            $today = Carbon::today();
            $dueDate = Carbon::parse($this->due_date)->startOfDay();
            $daysUntilDue = $today->diffInDays($dueDate, false);
            $isOverdue = ! $isSettled && $daysUntilDue < 0;
        }

        return [
            'remaining_amount' => $remaining,
            'percentage' => $percentage,
            'is_settled' => $isSettled,
            'is_overdue' => $isOverdue,
            'days_until_due' => $daysUntilDue,
        ];
    }
}
