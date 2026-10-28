<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DebtResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $analytics = $this->getAnalytics();

        return [
            'id' => $this->id,
            'type' => $this->type,
            'person_name' => $this->person_name,
            'person_phone' => $this->person_phone,
            'amount' => (float) $this->amount,
            'paid_amount' => (float) $this->paid_amount,
            'remaining_amount' => $analytics['remaining_amount'],
            'percentage' => $analytics['percentage'],
            'issue_date' => $this->issue_date->toDateString(),
            'due_date' => $this->due_date?->toDateString(),
            'description' => $this->description,
            'status' => $this->status,
            'is_settled' => $analytics['is_settled'],
            'is_overdue' => $analytics['is_overdue'],
            'days_until_due' => $analytics['days_until_due'],
            'currency' => $this->whenLoaded('currency', fn () => [
                'id' => $this->currency->id,
                'code' => $this->currency->code,
                'symbol' => $this->currency->symbol,
            ]),
            'created_at' => $this->created_at?->toISOString(),
            'updated_at' => $this->updated_at?->toISOString(),
        ];
    }
}
