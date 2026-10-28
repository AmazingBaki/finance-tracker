<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class GoalContributionResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'goal_id' => $this->goal_id,
            'account_id' => $this->account_id,
            'amount' => (float) $this->amount,
            'date' => $this->date->toIso8601String(),
            'note' => $this->note,
            'account' => $this->whenLoaded('account', fn () => [
                'id' => $this->account->id,
                'name' => $this->account->name,
            ]),
            'created_at' => $this->created_at?->toISOString(),
        ];
    }
}
