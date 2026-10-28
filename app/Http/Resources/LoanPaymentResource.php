<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class LoanPaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'loan_id' => $this->loan_id,
            'account_id' => $this->account_id,
            'account_name' => $this->account?->name,
            'transaction_id' => $this->transaction_id,
            'amount' => (float) $this->amount,
            'principal_part' => (float) $this->principal_part,
            'interest_part' => (float) $this->interest_part,
            'scheduled_amount' => (float) $this->scheduled_amount,
            'payment_date' => $this->payment_date?->toISOString(),
            'is_early' => (bool) $this->is_early,
            'early_type' => $this->early_type,
            'notes' => $this->notes,
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
