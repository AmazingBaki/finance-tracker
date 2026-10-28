<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class LoanPayment extends Model
{
    use HasFactory, HasUuids;

    protected $fillable = [
        'loan_id',
        'user_id',
        'account_id',
        'transaction_id',
        'amount',
        'principal_part',
        'interest_part',
        'scheduled_amount',
        'payment_date',
        'is_early',
        'early_type',
        'notes',
    ];

    protected $casts = [
        'amount' => 'float',
        'principal_part' => 'float',
        'interest_part' => 'float',
        'scheduled_amount' => 'float',
        'is_early' => 'boolean',
        'payment_date' => 'datetime',
    ];

    public function loan(): BelongsTo
    {
        return $this->belongsTo(Loan::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function account(): BelongsTo
    {
        return $this->belongsTo(Account::class);
    }

    public function transaction(): BelongsTo
    {
        return $this->belongsTo(Transaction::class);
    }
}
