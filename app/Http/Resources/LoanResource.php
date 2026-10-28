<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class LoanResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $data = [
            'id' => $this->id,
            'name' => $this->name,
            'bank_name' => $this->bank_name,
            'currency_id' => $this->currency_id,
            'currency_code' => $this->currency?->code ?? 'KGS',
            'currency_symbol' => $this->currency?->symbol ?? 'сом',
            'account_id' => $this->account_id,
            'account_name' => $this->account?->name,
            'total_amount' => (float) $this->total_amount,
            'down_payment' => (float) $this->down_payment,
            'principal_amount' => (float) $this->principal_amount,
            'interest_rate' => (float) $this->interest_rate,
            'term_months' => (int) $this->term_months,
            'remaining_term_months' => $this->remaining_term_months,
            'payment_type' => $this->payment_type,
            'start_date' => $this->start_date?->format('Y-m-d'),
            'payment_day' => (int) $this->payment_day,
            'monthly_payment' => (float) $this->monthly_payment,
            'total_interest' => (float) $this->total_interest,
            'total_payout' => (float) $this->total_payout,
            'paid_principal' => (float) $this->paid_principal,
            'paid_interest' => (float) $this->paid_interest,
            'total_paid' => $this->total_paid,
            'remaining_principal' => $this->remaining_principal,
            'progress_percentage' => $this->progress_percentage,
            'next_payment_date' => $this->next_payment_date,
            'days_until_next_payment' => $this->days_until_next_payment,
            'status' => $this->status,
            'notes' => $this->notes,
            'payments_count' => $this->payments()->count(),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];

        // Include amortization schedule and payments in show / single detail context
        if ($request->routeIs('loans.show') || $request->boolean('include_schedule')) {
            $data['schedule'] = $this->getSchedule();
            $data['payments'] = LoanPaymentResource::collection($this->payments);
        }

        return $data;
    }
}
