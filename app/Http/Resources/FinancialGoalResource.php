<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class FinancialGoalResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $analytics = $this->getAnalytics();

        return [
            'id' => $this->id,
            'name' => $this->name,
            'target_amount' => (float) $this->target_amount,
            'current_amount' => (float) $this->current_amount,
            'target_date' => $this->target_date->toDateString(),
            'color' => $this->color,
            'icon' => $this->icon,
            'status' => $this->status,
            'remaining_amount' => $analytics['remaining_amount'],
            'percentage' => $analytics['percentage'],
            'days_remaining' => $analytics['days_remaining'],
            'months_remaining' => $analytics['months_remaining'],
            'monthly_required' => $analytics['monthly_required'],
            'projected_date' => $analytics['projected_date'],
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
