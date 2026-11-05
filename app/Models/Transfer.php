<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Transfer extends Model
{
    use HasUuids;

    protected $fillable = [
        'user_id', 'from_account_id', 'to_account_id', 'source_amount',
        'destination_amount', 'exchange_rate', 'transaction_date', 'description',
    ];

    protected function casts(): array
    {
        return [
            'source_amount' => 'decimal:4',
            'destination_amount' => 'decimal:4',
            'exchange_rate' => 'decimal:8',
            'transaction_date' => 'datetime',
        ];
    }

    public function fromAccount(): BelongsTo
    {
        return $this->belongsTo(Account::class, 'from_account_id')->withTrashed();
    }

    public function toAccount(): BelongsTo
    {
        return $this->belongsTo(Account::class, 'to_account_id')->withTrashed();
    }

    public function transactions(): HasMany
    {
        return $this->hasMany(Transaction::class);
    }
}
