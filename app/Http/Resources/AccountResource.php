<?php

namespace App\Http\Resources;

use App\Services\ExchangeRateService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class AccountResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $user = $request->user();
        $baseCurrencyId = $user?->base_currency_id;
        $balanceInBase = (float) $this->current_balance;
        $rateToBase = 1.0;

        if ($baseCurrencyId && $this->currency_id !== $baseCurrencyId) {
            $rateService = app(ExchangeRateService::class);
            $rateToBase = $rateService->getRate($this->currency_id, $baseCurrencyId, null, $user?->id);
            $balanceInBase = round((float) $this->current_balance * $rateToBase, 4);
        }

        return [
            'id' => $this->id,
            'name' => $this->name,
            'type' => $this->type,
            'initial_balance' => $this->initial_balance,
            'current_balance' => $this->current_balance,
            'current_balance_in_base' => $balanceInBase,
            'exchange_rate_to_base' => $rateToBase,
            'currency' => $this->whenLoaded('currency'),
            'color' => $this->color,
            'icon' => $this->icon,
            'bank_logo_id' => $this->bank_logo_id,
            'bank_logo' => $this->bankLogo ? [
                'id' => $this->bankLogo->id,
                'name' => $this->bankLogo->name,
                'logo_url' => $this->bankLogo->logo_url,
                'color' => $this->bankLogo->color,
            ] : null,
            'include_in_total' => $this->include_in_total,
            'is_archived' => $this->is_archived,
            'transactions_count' => (int) ($this->transactions_count ?? $this->transactions()->count()),
            'created_at' => $this->created_at,
            'updated_at' => $this->updated_at,
        ];
    }
}
