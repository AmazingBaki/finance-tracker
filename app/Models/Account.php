<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\SoftDeletes;

class Account extends Model
{
    use HasUuids, SoftDeletes;

    protected $fillable = [
        'id', 'user_id', 'currency_id', 'name', 'type', 'initial_balance',
        'current_balance', 'color', 'icon', 'bank_logo_id', 'include_in_total', 'is_archived',
    ];

    protected function casts(): array
    {
        return [
            'initial_balance' => 'decimal:4',
            'current_balance' => 'decimal:4',
            'include_in_total' => 'boolean',
            'is_archived' => 'boolean',
        ];
    }

    public function bankLogo(): BelongsTo
    {
        return $this->belongsTo(BankLogo::class, 'bank_logo_id');
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function currency(): BelongsTo
    {
        return $this->belongsTo(Currency::class);
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class);
    }

    public function recalculateBalance(): self
    {
        $incomes = (float) $this->transactions()->where('type', 'income')->sum('amount');
        $expenses = (float) $this->transactions()->where('type', 'expense')->sum('amount');
        $transfersIn = (float) $this->transactions()->where('type', 'transfer_in')->sum('amount');
        $transfersOut = (float) $this->transactions()->where('type', 'transfer_out')->sum('amount');

        $this->current_balance = (float) $this->initial_balance + $incomes - $expenses + $transfersIn - $transfersOut;
        $this->save();

        return $this;
    }
}
