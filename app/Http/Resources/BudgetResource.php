<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BudgetResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $analytics = $this->getAnalytics();

        return [
            'id' => $this->id,
            'name' => $this->name,
            'amount' => (float) $this->amount,
            'period_type' => $this->period_type,
            'start_date' => $this->start_date->toDateString(),
            'end_date' => $this->end_date->toDateString(),
            'rollover_unused' => (bool) $this->rollover_unused,
            'notify_at_80' => (bool) $this->notify_at_80,
            'notify_at_100' => (bool) $this->notify_at_100,
            'spent' => $analytics['spent'],
            'rollover' => $analytics['rollover'],
            'effective_amount' => $analytics['effective_amount'],
            'remaining' => $analytics['remaining'],
            'overspent' => $analytics['overspent'],
            'percentage' => $analytics['percentage'],
            'status' => $analytics['status'],
            'category' => $this->whenLoaded('category', fn () => [
                'id' => $this->category->id,
                'name' => $this->category->name,
                'type' => $this->category->type,
                'icon' => $this->category->icon,
                'color' => $this->category->color,
            ]),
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
